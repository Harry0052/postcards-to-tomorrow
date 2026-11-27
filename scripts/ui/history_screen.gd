extends Screen
## The choices history: every postcard sent on a timeline, in order - the
## year, who it went to, what it said, and what came of it - and the chapters
## still to come.

var _leaving: bool = false


func _enter() -> void:
	App.set_state("HOME")
	var t := Progress.timeline(Save.data)
	var branch := str(screen_args.get("branch", "main"))
	if branch == "whatif" and not t.in_whatif():
		branch = "main"
	var bg := ColorRect.new()
	bg.color = Pal.PARCHMENT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 560.0)
	add_child(safe)
	var col := UI.vbox(8)
	safe.add_child(col)
	col.add_child(Bits.header("Your timeline" if branch == "main" else "This \"what if?\"", "back", func() -> void: _back(branch)))
	var list := UI.vbox(10)
	list.name = "Entries"
	col.add_child(UI.scroll(list))
	for i in t.chapters().size():
		var ch := t.chapter(i)
		var id := str(ch["id"])
		var card := Bits.paper(12.0, Pal.PAPER if t.picks(branch).has(id) else Pal.PARCHMENT_DEEP)
		card.name = "Entry%d" % (i + 1)
		var c := UI.vbox(4)
		card.add_child(c)
		c.add_child(Bits.wrap("%d - %s" % [int(ch["year"]), str(ch["title"])], 17, Pal.INK_DEEP, true))
		if t.picks(branch).has(id):
			var cc := t.choice(i, str(t.picks(branch)[id]))
			c.add_child(Bits.wrap(str(ch["to"]), 14, Pal.INK_SOFT, true))
			c.add_child(Hand.label(str(cc["card"]), 18, Pal.INK_DEEP))
			c.add_child(Bits.wrap(str(cc["outcome"]), 15, Pal.INK_DEEP))
			if branch == "whatif" and i < int(t.b("whatif")["from"]):
				c.add_child(Bits.wrap("(from your own timeline)", 14, Pal.INK_SOFT, true))
		else:
			c.add_child(Bits.wrap("Not written yet.", 15, Pal.INK_DEEP))
		list.add_child(card)


func _back(branch: String) -> void:
	if _leaving:
		return
	_leaving = true
	App.go("village", {"branch": branch})


func on_back() -> bool:
	_back("main")
	return true
