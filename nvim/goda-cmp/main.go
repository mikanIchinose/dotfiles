package main

import (
	"github.com/Shougo/goda-cmp-ext/ext/filter/matcherhead"
	"github.com/Shougo/goda-cmp-ext/ext/filter/sorterlength"
	"github.com/Shougo/goda-cmp-ext/ext/filter/sortertext"
	"github.com/Shougo/goda-cmp-ext/ext/source/around"
	"github.com/Shougo/goda-cmp-ui-native.vim/ext/ui/native"
	"github.com/Shougo/goda-cmp.vim/cmp"

	"goda-cmp-config/nvimlsp"
)

func main() {
	b := cmp.New()
	b.AddUI(native.New())
	b.AddSource(around.New(around.Params{MinLength: 2}))
	b.AddFilter(matcherhead.New(matcherhead.Params{}))
	b.AddFilter(sorterlength.New())
	// LSP の補完。nvim がすでに起動している LSP サーバーに頼む（サーバーを別に起動しない）
	b.AddSource(nvimlsp.New())
	b.AddFilter(sortertext.New())
	b.PatchGlobal(cmp.Config{
		UI:      "native",
		Sources: []string{"around"},
		SourceOptions: map[string]cmp.SourceOption{
			"_":      {Matchers: []string{"matcherhead"}, Sorters: []string{"sorterlength"}},
			"around": {Mark: "A"},
		},
	})
	b.PatchFiletypes([]string{"go", "gomod", "scala", "sbt"}, cmp.Config{
		Sources: []string{"nvimlsp", "around"},
		SourceOptions: map[string]cmp.SourceOption{
			"nvimlsp": {
				Mark:                   "LSP",
				ForceCompletionPattern: `\.\w*`,    // "." の直後は1文字目から補完する
				Matchers:               []string{}, // サーバーの絞り込みと並びをそのまま使う
				Sorters:                []string{"sortertext"},
			},
		},
	})
	b.Main()
}
