package nvimlsp

import "testing"

func TestGathered(t *testing.T) {
	two := 2
	g := gathered("  xs.ma", 5, 1, []item{
		{Label: "map", InsertText: "map(${1:f})", Format: 2, Kind: 2},
		{Label: "s.max", NewText: "s.max", Start: &two}, // starts before the keyword
		{Label: ""}, // dropped
	})
	if g.Start != 2 || len(g.Items) != 2 {
		t.Fatalf("got start %d, %d items", g.Start, len(g.Items))
	}
	if w := g.Items[0].Word; w != "xs.map(f)" {
		t.Errorf("snippet item word %q", w)
	}
	if w, k := g.Items[1].Word, g.Items[1].UserData.(ref).idx; w != "s.max" || k != 2 {
		t.Errorf("edit item word %q idx %d", w, k)
	}
}
