// Package nvimlsp is a completion source that asks the language servers
// Neovim already runs (vim.lsp), instead of starting its own like
// goda-cmp-ext's lsp source. The Neovim half is nvimlsp.lua.
package nvimlsp

import (
	"context"
	_ "embed"
	"regexp"
	"strings"
	"time"

	"github.com/Shougo/goda-cmp.vim/cmp"
	"github.com/Shougo/goda.vim/sdk"
)

//go:embed nvimlsp.lua
var lua string

const mod = `package.loaded.goda_cmp_nvimlsp`

type Source struct{}

func New() *Source { return &Source{} }

func (*Source) Name() string { return "nvimlsp" }

// Init loads the Neovim half.
func (*Source) Init(ctx context.Context, h sdk.Host) error {
	_, err := h.Call(ctx, "luaeval", `(function(src) `+mod+` = loadstring(src)() end)(_A)`, lua)
	return err
}

type item struct {
	Label       string `json:"label"`
	InsertText  string `json:"insertText"`
	NewText     string `json:"newText"`
	Start       *int   `json:"start"`
	Format      int    `json:"format"`
	Kind        int    `json:"kind"`
	Detail      string `json:"detail"`
	LabelDetail string `json:"labelDetail"`
	FilterText  string `json:"filterText"`
	SortText    string `json:"sortText"`
}

// ref is the UserData of an item: where the Neovim half keeps it.
type ref struct{ id, idx int }

func (s *Source) Gather(ctx context.Context, h sdk.Host, c *cmp.Context) (cmp.Gathered, error) {
	return cmp.Collect(ctx, h, c, s)
}

// GatherStream emits once, when the server answers. Being a StreamSource
// keeps it alive past hideTimeout: metals often takes longer than 200ms.
func (*Source) GatherStream(ctx context.Context, h sdk.Host, c *cmp.Context, emit func(cmp.Gathered) error) error {
	ks := c.KeywordStart()
	v, err := h.Call(ctx, "luaeval", mod+`.start(_A)`, map[string]any{
		"bufnr": c.Bufnr, "lnum": c.Lnum, "input": c.Input, "ks": ks, "manual": c.Manual,
	})
	if err != nil {
		return err
	}
	var id int
	if err := sdk.Decode(v, &id); err != nil || id < 0 {
		return err
	}
	// ponytail: vim.lsp の応答はコールバックで来るので、届くまで 5ms ごとに取りに行く
	for {
		select {
		case <-ctx.Done():
			_ = h.Notify(context.WithoutCancel(ctx), "luaeval", mod+`.cancel(_A)`, id)
			return ctx.Err()
		case <-time.After(5 * time.Millisecond):
		}
		if v, err = h.Call(ctx, "luaeval", mod+`.poll(_A)`, id); err != nil {
			return err
		}
		if v != nil {
			break
		}
	}
	var raws []item
	if err := sdk.Decode(v, &raws); err != nil {
		return err
	}
	return emit(gathered(c.Input, ks, id, raws))
}

// gathered converts the server's items. complete() replaces one range for
// all items, so the text between the leftmost start and an item's own start
// goes in front of its word.
func gathered(input string, ks, id int, raws []item) cmp.Gathered {
	type conv struct {
		it    cmp.Item
		start int
	}
	var convs []conv
	minStart := ks
	for i, r := range raws {
		start := ks
		text := r.InsertText
		if r.NewText != "" {
			text = r.NewText
		}
		if r.Start != nil && *r.Start <= len(input) {
			start = *r.Start
		}
		if text == "" {
			text = r.Label
		}
		if r.Format == 2 {
			text = stripSnippet(text)
		}
		if j := strings.IndexAny(text, "\r\n"); j >= 0 {
			text = text[:j] // complete() inserts one line
		}
		if text == "" {
			continue
		}
		it := cmp.Item{
			Word:       text,
			Kind:       kind(r.Kind),
			Info:       r.Detail,
			FilterText: r.FilterText,
			SortText:   r.SortText,
			Dup:        1,
			UserData:   ref{id, i + 1},
		}
		if abbr := r.Label + r.LabelDetail; abbr != text {
			it.Abbr = abbr
		}
		convs = append(convs, conv{it, start})
		minStart = min(minStart, start)
	}
	items := make([]cmp.Item, len(convs))
	for i, cv := range convs {
		it := cv.it
		if pre := input[minStart:cv.start]; pre != "" {
			if it.Abbr == "" {
				it.Abbr = it.Word
			}
			it.Word = pre + it.Word
			if it.FilterText != "" {
				it.FilterText = pre + it.FilterText
			}
		}
		items[i] = it
	}
	// The server filters itself: ask it again on every keystroke.
	return cmp.Gathered{Start: minStart, Items: items, Incomplete: true}
}

// OnCompleteDone applies the item's additionalTextEdits (an import, ...).
func (*Source) OnCompleteDone(ctx context.Context, h sdk.Host, a cmp.DoneArgs) error {
	r, ok := a.Item.UserData.(ref)
	if !ok {
		return nil
	}
	_, err := h.Call(ctx, "luaeval", mod+`.done(_A)`, map[string]any{"id": r.id, "idx": r.idx})
	return err
}

// ponytail: placeholders keep their default text and tab stops go; the
// cursor ends after the word. Use vim.snippet if jumping matters.
var snippet = regexp.MustCompile(`\$\{\d+:([^}]*)\}|\$\{\d+\}|\$\d+`)

func stripSnippet(s string) string { return snippet.ReplaceAllString(s, "$1") }

var kinds = []string{"", "Text", "Method", "Function", "Constructor", "Field", "Variable",
	"Class", "Interface", "Module", "Property", "Unit", "Value", "Enum", "Keyword",
	"Snippet", "Color", "File", "Reference", "Folder", "EnumMember", "Constant",
	"Struct", "Event", "Operator", "TypeParameter"}

func kind(k int) string {
	if k > 0 && k < len(kinds) {
		return kinds[k]
	}
	return ""
}

var (
	_ cmp.StreamSource  = (*Source)(nil)
	_ cmp.Initializer   = (*Source)(nil)
	_ cmp.CompleteDoner = (*Source)(nil)
)
