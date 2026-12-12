package main

import (
	"github.com/Shougo/goda-fi-ext/ext/filter/matchersubstring"
	kindfile "github.com/Shougo/goda-fi-ext/ext/kind/file"
	"github.com/Shougo/goda-fi-ext/ext/source/buffer"
	"github.com/Shougo/goda-fi-ext/ext/source/fileexternal"
	"github.com/Shougo/goda-fi-ui-ff.vim/ui/ff"
	"github.com/Shougo/goda-fi.vim/fi"
)

func main() {
	b := fi.New()
	b.AddUI(ff.New())
	// gitignore されたファイルを除くため rg に一覧を作らせる
	b.AddSource(fileexternal.New(fileexternal.Params{Cmd: []string{"rg", "--files", "--hidden", "--glob", "!.git"}}))
	b.AddSource(buffer.New())
	b.AddFilter(matchersubstring.New(matchersubstring.Params{}))
	b.AddKind(kindfile.New())
	b.PatchGlobal(fi.Options{
		UI: "ff",
		SourceOptions: map[string]fi.SourceOptions{
			"_": {Matchers: []string{"matchersubstring"}},
		},
		KindOptions: map[string]fi.KindOptions{
			"file": {DefaultAction: "open"},
		},
	})
	b.Main()
}
