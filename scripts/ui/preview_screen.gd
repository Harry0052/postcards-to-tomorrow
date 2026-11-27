extends Screen
## The future preview: the street, and the date dial under it. Drag the dial
## (or tap the arrows) to walk the village through the years, as this
## timeline makes it: the street morphs smoothly from one year to the next.
## Landmarks not decided yet are listed as such - the preview never guesses.

var t: Timeline
var branch: String = "main"
var street: StreetView
var dial: Bits.YearDial
var _year: Label
var _status: VBoxContainer
var _leaving: bool = false


func _enter() -> void:
	t = Progress.timeline(Save.data)
	branch = str(screen_args.get("branch", "main"))
	if branch == "whatif" and not t.in_whatif():
		branch = "main"
	App.set_state("PLAYING")
	var bg := ColorRect.new()
	bg.color = Pal.PARCHMENT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 560.0)
	add_child(safe)
	var col := UI.vbox(8)
	safe.add_child(col)
	var head := Bits.header("Thornbury", "back", func() -> void: leave_to("village", {"branch": branch}))
	_year = head.get_node("PageTitle") as Label
	col.add_child(head)
	street = StreetView.new()
	street.name = "Street"
	street.size_flags_vertical = Control.SIZE_EXPAND_FILL
	street.custom_minimum_size = Vector2(0, 220)
	col.add_child(street)
	var row := UI.hbox(8)
	col.add_child(row)
	var minus := UI.icon_button("arrow_left", 52.0, "secondary")
	minus.name = "EarlierButton"
	minus.pressed.connect(func() -> void: dial.set_year(roundf(dial.value) - 5.0))
	row.add_child(minus)
	dial = Bits.YearDial.new()
	dial.name = "YearDial"
	dial.lo = t.start_year()
	dial.hi = t.end_year()
	dial.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ch in t.chapters():
		dial.marks[int(ch["year"])] = str(ch["title"])
	dial.changed.connect(func(_y: float) -> void: _show())
	row.add_child(dial)
	var plus := UI.icon_button("arrow_right", 52.0, "secondary")
	plus.name = "LaterButton"
	plus.pressed.connect(func() -> void: dial.set_year(roundf(dial.value) + 5.0))
	row.add_child(plus)
	var card := Bits.paper(12.0)
	card.name = "StatusCard"
	_status = UI.vbox(4)
	card.add_child(_status)
	col.add_child(card)
	var i := t.index(branch)
	dial.value = float(t.chapter(i)["year"]) if i < t.chapters().size() else float(t.end_year())
	_show()


## The street at the dial's year: between two whole years it is part-way between their snapshots.
func _show() -> void:
	var y := dial.value
	var y0 := int(floor(y))
	street.from = t.town_of(branch, y0)
	street.to = t.town_of(branch, mini(y0 + 1, t.end_year()))
	street.k = y - float(y0)
	_year.text = "Thornbury, %d" % int(roundf(y))
	for c in _status.get_children():
		_status.remove_child(c)
		c.queue_free()
	var snap := t.town_of(branch, int(roundf(y)))
	for i in t.chapters().size():
		var ch := t.chapter(i)
		var prop := str(ch["prop"])
		var text := ""
		var id := str(ch["id"])
		if not t.picks(branch).has(id):
			text = "%s: not decided yet (%d)" % [str(t.prop_def(prop)["short"]), int(ch["year"])]
		elif int(roundf(y)) <= int(ch["year"]):
			text = "%s: your postcard arrives in %d" % [str(t.prop_def(prop)["short"]), int(ch["year"])]
		else:
			text = "%s: %s" % [str(t.prop_def(prop)["short"]), _describe(prop, str(snap[prop]["state"]), int(roundf(y)) - int(ch["year"]))]
		var l := Bits.wrap(text, 14, Pal.INK_DEEP if t.picks(branch).has(id) else Pal.INK_SOFT)
		l.name = "Status%d" % (i + 1)
		_status.add_child(l)


func _describe(prop: String, state: String, years: int) -> String:
	var d := {
		"oak": "an oak, %d years old" % years, "mill": "the mill yard", "stone": "the old bridge, mended",
		"road": "a road bridge and a bus", "nell": "Nell's bakery", "chain": "a corner shop",
		"library": "a library in the old station", "path": "a green path where the rails were",
		"square": "lanterns across the street", "brook": "lanterns on the brook",
	}
	return str(d.get(state, state))


func _process(_d: float) -> void:
	if street != null:
		street.calm = App.reduced_motion()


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
