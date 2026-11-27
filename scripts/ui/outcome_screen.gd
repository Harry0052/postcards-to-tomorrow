extends Screen
## A chapter's outcome: the street before and after the postcard (blueprint
## T05 - the change is right there to compare), what happened, and the way
## on: the next chapter, or the future.

var t: Timeline
var branch: String = "main"
var chapter: int = 0
var before: StreetView
var after: StreetView
var _leaving: bool = false


func _enter() -> void:
	t = Progress.timeline(Save.data)
	branch = str(screen_args.get("branch", "main"))
	chapter = int(screen_args.get("chapter", -1))
	if (branch == "whatif" and not t.in_whatif()) or chapter < 0 or chapter >= t.index(branch):
		_leave_soon.call_deferred()
		return
	App.set_state("PLAYING")
	var ch := t.chapter(chapter)
	var cid := str(t.picks(branch)[str(ch["id"])])
	var c := t.choice(chapter, cid)
	var bg := ColorRect.new()
	bg.color = Pal.PARCHMENT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 560.0)
	add_child(safe)
	var outer := UI.vbox(8)
	safe.add_child(outer)
	outer.add_child(Bits.header("%d to %d" % [int(ch["year"]), t.next_year(chapter)], "back", func() -> void: leave_to("village", {"branch": branch})))
	var body := UI.vbox(8)
	body.name = "Body"
	var sc := UI.scroll(body)
	sc.name = "BodyScroll"
	outer.add_child(sc)
	var p := (t.picks(branch) as Dictionary).duplicate()
	before = _view(body, "BEFORE - %d" % int(ch["year"]), t.town(_without(p, str(ch["id"])), int(ch["year"])), "Before")
	after = _view(body, "AFTER - %d" % t.next_year(chapter), t.town(p, t.next_year(chapter)), "After")
	after.highlight = str(ch["prop"])
	var card := Bits.paper(12.0)
	card.name = "OutcomeCard"
	var col := UI.vbox(6)
	card.add_child(col)
	col.add_child(Bits.wrap(str(c["outcome"]), 17, Pal.INK_DEEP, true))
	var sent := Hand.label("\"%s\"" % str(c["card"]), 18, Pal.INK_SOFT)
	sent.name = "SentCard"
	col.add_child(sent)
	body.add_child(card)
	var row := UI.hbox(8)
	outer.add_child(row)
	var look := UI.icon_button("clock", 52.0, "secondary")
	look.name = "PreviewButton"
	look.pressed.connect(func() -> void: leave_to("preview", {"branch": branch}))
	row.add_child(look)
	var last := chapter + 1 >= t.chapters().size()
	var next := UI.button("See the future" if last else "On to %d" % t.next_year(chapter), "primary", "arrow_right")
	next.name = "NextButton"
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.pressed.connect(func() -> void: leave_to("village", {"branch": branch, "ending": last and t.done(branch)}))
	row.add_child(next)
	t.seen_outcome(branch)
	Save.flush()


func _leave_soon() -> void:
	App.go("village", {"branch": "main"})


func _without(p: Dictionary, id: String) -> Dictionary:
	var q := p.duplicate()
	q.erase(id)
	return q


func _view(parent: Control, title: String, snap: Dictionary, node: String) -> StreetView:
	parent.add_child(UI.label(title, 13, Pal.RUST_DEEP, true, HORIZONTAL_ALIGNMENT_LEFT))
	var v := StreetView.new()
	v.name = node
	v.custom_minimum_size = Vector2(0, 200)
	v.show_town(snap)
	parent.add_child(v)
	return v


func _process(_d: float) -> void:
	if before != null:
		before.calm = App.reduced_motion()
		after.calm = App.reduced_motion()
		# each street as wide as the page: tall enough for its 4:3 picture
		for v in [before, after]:
			var h := maxf(160.0, (v as Control).size.x * 0.75)
			if absf((v as Control).custom_minimum_size.y - h) > 1.0:
				(v as Control).custom_minimum_size.y = h


func leave_to(screen: String, args: Dictionary = {}) -> void:
	if _leaving:
		return
	_leaving = true
	Save.flush()
	App.go(screen, args)


func leave_to_home() -> void:
	leave_to("home")


func on_back() -> bool:
	leave_to("village", {"branch": branch})
	return true
