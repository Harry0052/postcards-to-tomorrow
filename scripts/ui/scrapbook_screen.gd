extends Screen
## The scrapbook: a page for every chapter lived through - the landmark it
## restored, the postcard you sent, the other one (once found in a "what if?"),
## and the button to ask "what if?" again - and the futures reached. Every
## postcard and future is collected once, however often you revisit (T03).

var t: Timeline
var _leaving: bool = false


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	t = Progress.timeline(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.PARCHMENT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 560.0)
	add_child(safe)
	var col := UI.vbox(8)
	safe.add_child(col)
	col.add_child(Bits.header("Scrapbook", "back", func() -> void: leave_to("village", {"branch": "main"})))
	var list := UI.vbox(10)
	list.name = "Pages"
	col.add_child(UI.scroll(list))
	var total := t.chapters().size() * 2
	var counts := Bits.wrap("Postcards %d of %d   ·   Landmarks %d of %d   ·   Futures %d of %d" % [(t.s["postcards"] as Array).size(), total, t.landmarks().size(), t.chapters().size(), (t.s["futures"] as Array).size(), (t.story()["endings"] as Array).size()], 15, Pal.INK_DEEP, true)
	counts.name = "Counts"
	list.add_child(counts)
	if t.in_whatif():
		var w := Bits.paper(12.0, Pal.SAGE_PALE)
		w.name = "OpenWhatIf"
		var wc := UI.vbox(6)
		w.add_child(wc)
		wc.add_child(Bits.wrap("A \"what if?\" is open, from chapter %d." % (int(t.b("whatif")["from"]) + 1), 15, Pal.INK_DEEP, true))
		var go := UI.button("Carry on with it", "primary", "play")
		go.name = "ResumeWhatIfButton"
		go.pressed.connect(func() -> void: leave_to("village", {"branch": "whatif"}))
		wc.add_child(go)
		var close := UI.button("Close it", "secondary", "close")
		close.name = "CloseWhatIfButton"
		close.pressed.connect(func() -> void:
			t.end_whatif()
			Save.flush()
			leave_to("scrapbook", {}))
		wc.add_child(close)
		list.add_child(w)
	list.add_child(UI.label("CHAPTERS", 13, Pal.RUST_DEEP, true, HORIZONTAL_ALIGNMENT_LEFT))
	for i in t.chapters().size():
		list.add_child(_page(i))
	list.add_child(UI.label("FUTURES", 13, Pal.RUST_DEEP, true, HORIZONTAL_ALIGNMENT_LEFT))
	for e in t.story()["endings"]:
		var have := (t.s["futures"] as Array).has(str(e["id"]))
		var card := Bits.paper(12.0, Pal.PAPER if have else Pal.PARCHMENT_DEEP)
		card.name = "Future%s" % str(e["id"]).to_pascal_case()
		card.add_child(Bits.wrap("%s - %s" % [str(e["title"]), str(e["text"])] if have else "A future not reached yet.", 15, Pal.INK_DEEP if have else Pal.INK_DEEP))
		list.add_child(card)


func _page(i: int) -> PanelContainer:
	var ch := t.chapter(i)
	var id := str(ch["id"])
	var lived := i < t.index("main")
	var card := Bits.paper(12.0, Pal.PAPER if lived else Pal.PARCHMENT_DEEP)
	card.name = "Page%d" % (i + 1)
	var c := UI.vbox(6)
	card.add_child(c)
	c.add_child(Bits.wrap("%d - %s" % [int(ch["year"]), str(ch["title"])], 18, Pal.INK_DEEP, true))
	if not lived:
		c.add_child(Bits.wrap("A chapter still to come.", 15, Pal.INK_DEEP))
		return card
	var mine := str(t.picks("main")[id])
	c.add_child(UI.label("YOUR POSTCARD", 13, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_LEFT))
	c.add_child(Hand.label(str(t.choice(i, mine)["card"]), 18, Pal.INK_DEEP))
	c.add_child(Bits.wrap("Landmark restored: %s." % str(t.prop_def(str(ch["prop"]))["name"]), 14, Pal.SAGE_DEEP.darkened(0.25), true))
	var other := t.other(mine)
	c.add_child(UI.label("THE OTHER POSTCARD", 13, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_LEFT))
	if (t.s["postcards"] as Array).has(Timeline.postcard_id(id, other)):
		var o := Hand.label(str(t.choice(i, other)["card"]), 18, Pal.INK_DEEP)
		o.name = "Other%d" % (i + 1)
		c.add_child(o)
	else:
		c.add_child(Bits.wrap("Not sent yet. Ask \"what if?\" to send it.", 15, Pal.INK_DEEP))
	var w := UI.button("What if?", "secondary", "retry")
	w.name = "WhatIf%dButton" % (i + 1)
	w.pressed.connect(func() -> void: what_if(i))
	c.add_child(w)
	return card


func what_if(i: int) -> void:
	var r := t.start_whatif(i)
	if not bool(r["ok"]):
		App.toast(str(r["text"]))
		return
	Audio.play("pick")
	Save.flush()
	leave_to("village", {"branch": "whatif"})


func leave_to(screen: String, args: Dictionary = {}) -> void:
	if _leaving:
		return
	_leaving = true
	Save.flush()
	App.go(screen, args)


func on_back() -> bool:
	leave_to("village", {"branch": "main"})
	return true
