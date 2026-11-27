class_name StoryPanels
extends RefCounted
## The story's dialogs: the ending a timeline reaches.


static func ending(t: Timeline, branch: String) -> KitModal:
	var p := t.picks(branch)
	var e := t.ending(p)
	var md := KitModal.new("Thornbury, %d" % t.end_year(), true, 420.0)
	md.name = "EndingModal"
	var title := UI.label(str(e["title"]), 22, Pal.RUST_DEEP, true, HORIZONTAL_ALIGNMENT_CENTER)
	title.name = "EndingTitle"
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if UI.font_display != null:
		title.add_theme_font_override("font", UI.font_display)
	md.add(title)
	md.add(Bits.wrap(str(e["text"]), 16, Pal.INK_DEEP, false, HORIZONTAL_ALIGNMENT_CENTER))
	var v := StreetView.new()
	v.custom_minimum_size = Vector2(0, 170)
	v.show_town(t.town(p, t.end_year()))
	md.add(v)
	for line in t.epilogue(p):
		md.add(Bits.wrap("- %s" % line, 15, Pal.INK_SOFT))
	if branch == "main":
		var fin := Hand.label(str(t.story()["finale"]), 19, Pal.INK_DEEP)
		fin.name = "Finale"
		md.add(fin)
	else:
		md.add(Bits.wrap("A future from a \"what if?\" - your own timeline is unchanged.", 15, Pal.SAGE_DEEP.darkened(0.2), true))
	md.add_button("Open the scrapbook", "primary", "open_scrapbook", Callable(), "book")
	md.add_button("Close", "secondary", "ok")
	return md
