extends Screen
## Home: the street as your timeline has made it, the title, one big PLAY /
## CONTINUE button, a progress badge and settings.

var _street: StreetView


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	var t := Progress.timeline(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.PARCHMENT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(20.0, 520.0)
	add_child(safe)
	var col := UI.vbox(10)
	safe.add_child(col)
	var top := UI.hbox(8)
	col.add_child(top)
	var badge := UI.badge("Chapter %d of %d" % [mini(t.index("main") + 1, t.chapters().size()), t.chapters().size()] if not t.done("main") else "Every postcard sent", Pal.PAPER, Pal.INK_DEEP, 15)
	badge.name = "ProgressBadge"
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(badge)
	top.add_child(UI.spacer(true))
	var settings := UI.icon_button("gear", 52.0, "secondary")
	settings.name = "SettingsButton"
	settings.pressed.connect(func() -> void: Panels.open_settings())
	top.add_child(settings)
	var logo := UI.vbox(0)
	logo.name = "Logo"
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(logo)
	logo.add_child(UI.snug(UI.fit(UI.title("Postcards", 44.0 / UI.text_scale, Pal.INK_DEEP)), 0.8))
	logo.add_child(UI.snug(UI.fit(UI.title("to Tomorrow", 34.0 / UI.text_scale, Pal.RUST_DEEP)), 0.8))
	var tag := UI.label("Tiny choices, a whole village of years.", 16, Pal.INK_DEEP, true)
	tag.name = "Tagline"
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(tag)
	_street = StreetView.new()
	_street.name = "HomeStreet"
	_street.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_street.custom_minimum_size = Vector2(0, 160)
	var i := t.index("main")
	_street.show_town(t.town_of("main", int(t.chapter(i)["year"]) if i < t.chapters().size() else t.end_year()))
	col.add_child(_street)
	var next := UI.card(10.0, Pal.PAPER, false)
	next.name = "NextCard"
	var line := UI.label(_progress_line(t), 15, Pal.INK_DEEP, true, HORIZONTAL_ALIGNMENT_LEFT)
	line.name = "ProgressLine"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next.add_child(line)
	col.add_child(next)
	var play := UI.button("CONTINUE" if Progress.has_played(Save.data) else "PLAY", "primary", "play")
	play.name = "PlayButton"
	play.custom_minimum_size.y = 68
	play.pressed.connect(func() -> void: App.go("village", {"branch": "main"}))
	col.add_child(play)
	Fx.rise_in(play, 0.05)


func _progress_line(t: Timeline) -> String:
	if not Progress.has_played(Save.data):
		return "Thornbury, 1950. The old postbox by the green sends letters to tomorrow."
	if t.done("main"):
		return "%s. Ask \"what if?\" in the scrapbook to find the other futures." % str(t.ending(t.picks("main"))["title"])
	var ch := t.chapter(t.index("main"))
	return "Next: %s, %d." % [str(ch["title"]), int(ch["year"])]


func _process(_d: float) -> void:
	if _street != null:
		_street.calm = App.reduced_motion()


func on_back() -> bool:
	return false
