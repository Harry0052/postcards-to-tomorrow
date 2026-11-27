extends Screen
## The village: Thornbury's street in the year a timeline has reached, and
## the chapter's card - what is happening, and the way to the postcards.
## Arriving with {"advance": i}, the street moves forward from chapter i's
## year to the next (any tap skips it; instant with reduce motion), then the
## chapter's outcome opens. In a "what if?" timeline a banner says so, and
## your own timeline is never touched.

var t: Timeline
var branch: String = "main"
var street: StreetView
var advancing: bool = false
var adv_k: float = 0.0
var adv_from: int = 0
var adv_to: int = 0

var _coach: Coach
var _year: Label
var _leaving: bool = false
var _skip: Control


func _enter() -> void:
	t = Progress.timeline(Save.data)
	branch = str(screen_args.get("branch", "main"))
	if branch == "whatif" and not t.in_whatif():
		branch = "main"
	App.set_state("TUTORIAL" if not bool(Save.data["tutorial_complete"]) else "PLAYING")
	Audio.play_music("theme")
	var bg := ColorRect.new()
	bg.color = Pal.PARCHMENT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 560.0)
	add_child(safe)
	var col := UI.vbox(8)
	safe.add_child(col)
	var head := Bits.header("", "home", leave_to_home, "HomeButton")
	_year = head.get_node("PageTitle") as Label
	var hist := UI.icon_button("list", 52.0, "secondary")
	hist.name = "HistoryButton"
	hist.pressed.connect(func() -> void: leave_to("history", {"branch": branch}))
	head.add_child(hist)
	var book := UI.icon_button("book", 52.0, "secondary")
	book.name = "ScrapbookButton"
	book.pressed.connect(func() -> void: leave_to("scrapbook", {}))
	head.add_child(book)
	col.add_child(head)
	if branch == "whatif":
		var banner := Bits.paper(10.0, Pal.SAGE_PALE)
		banner.name = "WhatIfBanner"
		var row := UI.hbox(8)
		banner.add_child(row)
		row.add_child(Bits.wrap("What if...? A timeline of its own, from chapter %d. Yours is safe." % (int(t.b("whatif")["from"]) + 1), 15, Pal.INK_DEEP, true))
		var leave := UI.button("Mine", "secondary", "back")
		leave.name = "EndWhatIfButton"
		leave.pressed.connect(func() -> void:
			t.end_whatif()
			Save.flush()
			leave_to("scrapbook", {}))
		row.add_child(leave)
		col.add_child(banner)
	street = StreetView.new()
	street.name = "Street"
	street.size_flags_vertical = Control.SIZE_EXPAND_FILL
	street.custom_minimum_size = Vector2(0, 200)
	col.add_child(street)
	col.add_child(_chapter_card())
	_skip = Control.new()
	_skip.name = "SkipLayer"
	_skip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_skip.mouse_filter = Control.MOUSE_FILTER_STOP
	_skip.visible = false
	_skip.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and (e as InputEventMouseButton).pressed and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			skip())
	add_child(_skip)
	_coach = Coach.new()
	_coach.max_width = 260.0
	_coach.font_size = 16.0
	_coach.bubble_color = Pal.INK
	_coach.text_color = Pal.PAPER
	add_child(_coach)
	var year := present_year()
	street.show_town(t.town_of(branch, year))
	if screen_args.has("advance"):
		var i := int(screen_args["advance"])
		adv_from = int(t.chapter(i)["year"])
		adv_to = t.next_year(i)
		street.from = t.town(_picks_before(i), adv_from)
		street.to = t.town_of(branch, adv_to)
		street.k = 0.0
		advancing = true
		adv_k = 0.0
		_skip.visible = true
		Audio.play("advance")
		if App.reduced_motion():
			skip()
	_refresh_year()
	if bool(screen_args.get("ending", false)) and t.done(branch):
		show_ending.call_deferred()


## The year a timeline stands in: the next chapter's year, or the end of the story.
func present_year() -> int:
	var i := t.index(branch)
	return int(t.chapter(i)["year"]) if i < t.chapters().size() else t.end_year()


func _picks_before(i: int) -> Dictionary:
	var p := (t.picks(branch) as Dictionary).duplicate()
	p.erase(str(t.chapter(i)["id"]))
	return p


func _refresh_year() -> void:
	var y := int(roundf(street.year())) if advancing else present_year()
	_year.text = "Thornbury, %d" % y


func _chapter_card() -> PanelContainer:
	var card := Bits.paper(14.0)
	card.name = "ChapterCard"
	var c := UI.vbox(8)
	card.add_child(c)
	var i := t.index(branch)
	if t.done(branch):
		var e := t.ending(t.picks(branch))
		c.add_child(UI.label("THE FUTURE", 13, Pal.RUST_DEEP, true, HORIZONTAL_ALIGNMENT_LEFT))
		c.add_child(Bits.wrap(str(e["title"]), 20, Pal.INK_DEEP, true))
		c.add_child(Bits.wrap(str(e["text"]), 15, Pal.INK_SOFT))
		var end := UI.button("Read the ending", "primary", "doc")
		end.name = "EndingButton"
		end.pressed.connect(show_ending)
		c.add_child(end)
		var look := UI.button("Walk through the years", "secondary", "clock")
		look.name = "PreviewButton"
		look.pressed.connect(func() -> void: leave_to("preview", {"branch": branch}))
		c.add_child(look)
		return card
	var ch := t.chapter(i)
	var pending := t.pending_outcome(branch)
	c.add_child(UI.label("CHAPTER %d OF %d - %s" % [i + 1, t.chapters().size(), str(ch["title"]).to_upper()], 13, Pal.RUST_DEEP, true, HORIZONTAL_ALIGNMENT_LEFT))
	var scene := Bits.wrap(str(ch["scene"]), 16, Pal.INK_DEEP)
	scene.name = "SceneText"
	c.add_child(scene)
	if not pending.is_empty():
		var o := UI.button("See what happened", "primary", "eye")
		o.name = "OutcomeButton"
		o.pressed.connect(func() -> void: leave_to("outcome", {"branch": branch, "chapter": t.chapter_index(pending)}))
		c.add_child(o)
	var row := UI.hbox(8)
	c.add_child(row)
	var write := UI.button("Write a postcard", "primary" if pending.is_empty() else "secondary", "doc")
	write.name = "WriteButton"
	write.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	write.pressed.connect(func() -> void: leave_to("writer", {"branch": branch}))
	row.add_child(write)
	var look := UI.icon_button("clock", 52.0, "secondary")
	look.name = "PreviewButton"
	look.pressed.connect(func() -> void: leave_to("preview", {"branch": branch}))
	row.add_child(look)
	return card


# ---- the years going by ------------------------------------------------------------------------------------
func _process(delta: float) -> void:
	if _leaving:
		return
	street.calm = App.reduced_motion()
	if advancing:
		var secs := float(GameData.db()["tuning"]["advance_secs"])
		adv_k = minf(1.0, adv_k + delta / secs)
		street.k = ease(adv_k, -1.6)
		if adv_k >= 1.0:
			_end_advance()
	_refresh_year()
	_update_tutorial()


## Ends the years going by at once, exactly where they would have ended.
func skip() -> void:
	if advancing:
		adv_k = 1.0
		street.k = 1.0
		_end_advance()


func _end_advance() -> void:
	advancing = false
	_skip.visible = false
	street.show_town(t.town_of(branch, adv_to))
	_refresh_year()
	var pending := t.pending_outcome(branch)
	if not pending.is_empty():
		leave_to("outcome", {"branch": branch, "chapter": t.chapter_index(pending)})


func show_ending() -> void:
	var m := StoryPanels.ending(t, branch)
	m.closed.connect(func(r: String) -> void:
		if r == "open_scrapbook":
			leave_to("scrapbook", {}))
	App.push_modal(m)


# ---- the guide: at most three touches ----------------------------------------------------------------------------
func _update_tutorial() -> void:
	if App.state != "TUTORIAL" or App.modal_count() > 0 or advancing:
		_coach.hide_hint()
		return
	var w := find_child("WriteButton", true, false) as Control
	if w != null and t.index("main") == 0:
		# high enough to sit over the street, not over the chapter's text
		var card := find_child("ChapterCard", true, false) as Control
		_coach.gap = maxf(60.0, w.get_global_rect().get_center().y - card.get_global_rect().position.y + 40.0)
		_coach.show_hint("Something is about to change. Write a postcard about it", w.get_global_rect().get_center(), "tap", "above")
	else:
		_coach.hide_hint()


# ---- leaving -------------------------------------------------------------------------------------------------
func leave_to(screen: String, args: Dictionary = {}) -> void:
	if _leaving:
		return
	if advancing:
		skip()
		if _leaving:
			return
	_leaving = true
	Save.flush()
	App.go(screen, args)


func leave_to_home() -> void:
	leave_to("home")


func on_back() -> bool:
	if advancing:
		skip()
		return true
	return false
