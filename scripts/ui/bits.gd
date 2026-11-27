class_name Bits
extends RefCounted
## Small shared pieces: a page header, a paper card, the postcard (stamp,
## handwriting, and what it could change), and the date dial.


static func header(title: String, back_icon: String, on_back: Callable, back_name: String = "BackButton") -> HBoxContainer:
	var head := UI.hbox(10)
	var back := UI.icon_button(back_icon, 52.0, "secondary")
	back.name = back_name
	back.sound = "back"
	back.pressed.connect(on_back)
	head.add_child(back)
	var t := UI.label(title, 22, Pal.INK_DEEP, true, HORIZONTAL_ALIGNMENT_LEFT)
	t.name = "PageTitle"
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if UI.font_display != null:
		t.add_theme_font_override("font", UI.font_display)
	head.add_child(t)
	return head


static func paper(pad: float = 14.0, bg: Color = Pal.PAPER) -> PanelContainer:
	return UI.card(pad, bg, false)


static func wrap(text: String, px: float, color: Color = Pal.INK_DEEP, bold: bool = false, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := UI.label(text, px, color, bold, align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## A postcard: a stamp with the year, the message in handwriting, and the landmark it could change.
class Postcard extends PanelContainer:
	signal chosen
	var picked: bool = false:
		set(v):
			picked = v
			_restyle()
	var _mark: Label

	func _init(message: String, could: String, year: int, to: String) -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		_restyle()
		var col := UI.vbox(6)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(col)
		var top := UI.hbox(8)
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(top)
		var addr := UI.label(to, 14, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_LEFT)
		addr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		addr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		addr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_child(addr)
		top.add_child(Stamp.new(year))
		var msg := Hand.label(message, 21, Pal.INK_DEEP)
		msg.name = "Message"
		msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(msg)
		var hint := UI.label(could, 14, Pal.RUST_DEEP, true, HORIZONTAL_ALIGNMENT_LEFT)
		hint.name = "Could"
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(hint)
		_mark = UI.label("", 15, Pal.SAGE_DEEP.darkened(0.2), true, HORIZONTAL_ALIGNMENT_LEFT)
		_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(_mark)

	func _restyle() -> void:
		add_theme_stylebox_override("panel", UI.box_style(Pal.PAPER if not picked else Color("FBF5E8"), 10.0, 14.0, Pal.RUST if picked else Pal.PARCHMENT_DEEP, 4 if picked else 2))
		if _mark != null:
			_mark.text = "✓ Chosen" if picked else ""

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			chosen.emit()
			accept_event()


## A little postage stamp with the year on it.
class Stamp extends Control:
	var year: int

	func _init(p_year: int) -> void:
		year = p_year
		custom_minimum_size = Vector2(48, 56)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := Rect2(Vector2(2, 2), size - Vector2(4, 4))
		draw_rect(r, Pal.WHITE)
		for i in 7:
			draw_circle(Vector2(r.position.x + r.size.x * i / 6.0, r.position.y), 2.0, Pal.PARCHMENT)
			draw_circle(Vector2(r.position.x + r.size.x * i / 6.0, r.end.y), 2.0, Pal.PARCHMENT)
		var inner := r.grow(-5.0)
		draw_rect(inner, Pal.SAGE)
		draw_circle(inner.get_center() + Vector2(0, -6), 7.0, Pal.LAMP)
		if UI.font_bold != null:
			Draw.text(self, UI.font_bold, inner.get_center() + Vector2(0, 11), str(year), 12, Pal.WHITE)


## The date dial: drag it sideways (or tap a year) to choose a year between two limits.
class YearDial extends Control:
	signal changed(year: float)
	var lo: int = 1950
	var hi: int = 2025
	var value: float = 1950.0
	var marks: Dictionary = {}       # year -> a short label (the chapters)
	var _down: bool = false
	var _from_x: float
	var _from_v: float

	func _init() -> void:
		custom_minimum_size = Vector2(0, 92)
		mouse_filter = Control.MOUSE_FILTER_STOP

	## How many pixels one year takes.
	func ppy() -> float:
		return clampf(size.x / 30.0, 9.0, 16.0)

	func set_year(v: float) -> void:
		value = clampf(v, float(lo), float(hi))
		changed.emit(value)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var e := event as InputEventMouseButton
			if e.pressed:
				_down = true
				_from_x = e.position.x
				_from_v = value
			else:
				_down = false
				# settle on a whole year
				set_year(roundf(value))
			accept_event()
		elif event is InputEventMouseMotion and _down:
			set_year(_from_v - ((event as InputEventMouseMotion).position.x - _from_x) / ppy())
			accept_event()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		Draw.rounded_rect(self, r, Pal.INK, 16.0)
		var mid := size.x * 0.5
		var y0 := 10.0
		var first := int(floor(value - mid / ppy())) - 1
		var last := int(ceil(value + mid / ppy())) + 1
		for yr in range(maxi(first, lo), mini(last, hi) + 1):
			var x := mid + (float(yr) - value) * ppy()
			var big := yr % 5 == 0
			draw_line(Vector2(x, y0), Vector2(x, y0 + (22.0 if big else 10.0)), Draw.alpha(Pal.PAPER, 0.9 if big else 0.45), 2.0 if big else 1.0)
			if big and UI.font_bold != null and yr % 10 == 0:
				Draw.text(self, UI.font_bold, Vector2(x, y0 + 36.0), str(yr), UI.fs(13), Pal.PAPER)
			if marks.has(yr):
				Draw.star(self, Vector2(x, y0 + 54.0), 6.0, Pal.LAMP, 2.6)
		# the needle
		Draw.triangle(self, Vector2(mid - 9, size.y), Vector2(mid + 9, size.y), Vector2(mid, size.y - 16), Pal.RUST)
		draw_line(Vector2(mid, 4), Vector2(mid, size.y - 12), Pal.RUST, 3.0)
		# fades at the ends
		Draw.rounded_rect(self, Rect2(0, 0, 24, size.y), Draw.alpha(Pal.INK, 0.6), 16.0)
		Draw.rounded_rect(self, Rect2(size.x - 24, 0, 24, size.y), Draw.alpha(Pal.INK, 0.6), 16.0)
