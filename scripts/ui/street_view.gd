class_name StreetView
extends Control
## Thornbury's high street, the same view in every year: the green, the
## cottages and the old postbox, the bakery, the station, the brook and its
## bridge, and Nell somewhere on the pavement, growing up. Each landmark
## takes the state a timeline gives it; between two snapshots the street
## morphs (`k` 0..1): years count, landmarks cross-fade, trees grow, lamps
## and cars and roofs change with the times, and the sepia of 1950 warms to
## full colour. Drawn in a 400 x 300 design space scaled to fit.

const W := 400.0
const H := 300.0

var from: Dictionary = {}       # a town snapshot (Timeline.town)
var to: Dictionary = {}
var k: float = 1.0               # 0 = from, 1 = to
var area: Rect2 = Rect2()        # empty: draw into own rect
var calm: bool = false
var highlight: String = ""       # a landmark to ring (the writer's "could change")
var frame: bool = true

var _t: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func show_town(snap: Dictionary) -> void:
	from = snap
	to = snap
	k = 1.0


func year() -> float:
	return lerpf(float(from.get("year", 1950)), float(to.get("year", 1950)), k)


# ---- design space -> screen ---------------------------------------------------------------------------
func box() -> Rect2:
	var r := area if area.size.x > 0.0 else Rect2(Vector2.ZERO, size)
	var s := minf(r.size.x / W, r.size.y / H)
	var sz := Vector2(W, H) * s
	return Rect2(r.position + (r.size - sz) * 0.5, sz)


func sc() -> float:
	return box().size.x / W


func P(x: float, y: float) -> Vector2:
	return box().position + Vector2(x, y) * sc()


func R(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(P(x, y), Vector2(w, h) * sc())


## Where each landmark is drawn (in this control's coordinates), for rings and for the screenshot checks.
func prop_rect(prop: String) -> Rect2:
	match prop:
		"green":
			return R(6, 92, 112, 110)
		"bakery":
			return R(206, 112, 72, 88)
		"station":
			return R(282, 104, 116, 98)
		"bridge":
			return R(150, 228, 104, 66)
		"lanterns":
			return R(0, 100, 400, 200)
	return Rect2()


# ---- drawing ---------------------------------------------------------------------------------------------------
func _draw() -> void:
	if to.is_empty():
		return
	var y := year()
	var era := clampf((y - 1950.0) / 75.0, 0.0, 1.0)
	var b := box()
	if frame:
		Draw.shadow(self, b, 10.0, Vector2(0, 5), 8.0, 0.25)
	# sky and hills
	Draw.v_gradient(self, R(0, 0, W, 150), [Color("E8D9BE").lerp(Color("A9CCE0"), era), Color("F3E7D0").lerp(Color("DCEBF0"), era)])
	_cloud(Vector2(70 + fmod(_t * (0.0 if calm else 3.0), 60.0), 34), 1.0)
	_cloud(Vector2(290 - fmod(_t * (0.0 if calm else 2.0), 40.0), 52), 0.8)
	_poly([P(0, 128), P(80, 98), P(170, 118), P(250, 92), P(340, 112), P(400, 100), P(400, 160), P(0, 160)], _tint(Color("9DB58A").darkened(0.12), era))
	# the church spire on the hill: always there
	draw_rect(R(336, 70, 14, 34), _tint(Pal.STONE, era))
	_poly([P(333, 70), P(343, 44), P(353, 70)], _tint(Color("7D7466"), era))
	# the street and pavement
	draw_rect(R(0, 160, W, 42), _tint(Color("D8C6A6"), era))
	draw_rect(R(0, 202, W, 26), _tint(Color("9A938A").lerp(Color("6E6E72"), era), era))
	for i in 8:
		draw_rect(R(20 + i * 50, 214, 24, 2.5), Draw.alpha(Pal.WHITE, 0.5 * era))
	# the brook along the front
	_brook(era)
	# the landmarks (cross-faded between snapshots) and the cottages
	_prop("green", era)
	_cottages(y, era)
	_prop("bakery", era)
	_prop("station", era)
	_prop("bridge", era)
	_postbox()
	_lamps(y, era)
	_cars(y, era)
	_nell(y, era)
	_prop("lanterns", era)
	if not highlight.is_empty():
		Draw.rounded_outline(self, prop_rect(highlight).grow(3.0), Draw.alpha(Pal.RUST, 0.7 + (0.0 if calm else 0.3 * sin(_t * 4.0))), 8.0, 3.0)
	# a little paper grain and the sepia of the early years
	Draw.rounded_rect(self, b, Draw.alpha(Color("B08A55"), 0.22 * (1.0 - era)), 2.0)
	if frame:
		Draw.rounded_outline(self, b, Pal.PAPER, 2.0, 5.0 * maxf(1.0, sc()))


func _tint(c: Color, era: float) -> Color:
	# early years: softer, browner; later: full colour
	return c.lerp(Color(c.r * 0.85 + 0.12, c.g * 0.8 + 0.1, c.b * 0.65 + 0.05), (1.0 - era) * 0.6)


func _poly(pts: Array, c: Color) -> void:
	draw_colored_polygon(PackedVector2Array(pts), c)


func _cloud(p: Vector2, s: float) -> void:
	for o in [Vector2(-14, 2), Vector2(0, -4), Vector2(14, 2), Vector2(4, 5)]:
		draw_circle(P(p.x + o.x * s, p.y + o.y * s), 10.0 * s * sc(), Draw.alpha(Pal.WHITE, 0.75))


## Draws a landmark: its state in each snapshot, cross-faded if they differ.
func _prop(prop: String, era: float) -> void:
	var a: Dictionary = from.get(prop, {"state": "", "since": 1950})
	var bb: Dictionary = to.get(prop, {"state": "", "since": 1950})
	if str(a["state"]) == str(bb["state"]):
		_draw_state(prop, str(bb["state"]), int(bb["since"]), era, 1.0)
	else:
		_draw_state(prop, str(a["state"]), int(a["since"]), era, 1.0 - k)
		_draw_state(prop, str(bb["state"]), int(bb["since"]), era, k)


func _a(c: Color, alpha: float) -> Color:
	return Draw.alpha(c, c.a * alpha)


func _draw_state(prop: String, state: String, since: int, era: float, al: float) -> void:
	if al <= 0.01:
		return
	var y := year()
	match prop:
		"green":
			draw_rect(R(6, 176, 112, 26), _a(_tint(Pal.GRASS, era), al))
			match state:
				"meadow":
					draw_rect(R(30, 186, 30, 4), _a(Color("7D5A3E"), al))
					draw_rect(R(32, 190, 3, 8), _a(Color("7D5A3E"), al))
					draw_rect(R(55, 190, 3, 8), _a(Color("7D5A3E"), al))
				"oak":
					# the oak grows from a sapling to a great tree
					var g := clampf(0.3 + (y - float(since)) / 45.0, 0.3, 1.0)
					var trunk_h := 10.0 + 34.0 * g
					draw_rect(R(60 - 3 * g - 1, 196 - trunk_h, 2 + 6 * g, trunk_h), _a(_tint(Color("6B4A2E"), era), al))
					var cr := 6.0 + 40.0 * g
					var c := Vector2(61, 196 - trunk_h - cr * 0.5)
					for o in [Vector2(-0.6, 0.1), Vector2(0.6, 0.1), Vector2(0, -0.4), Vector2(0, 0.2)]:
						draw_circle(P(c.x + o.x * cr, c.y + o.y * cr), cr * 0.62 * sc(), _a(_tint(Color("5E8B57"), era), al))
					if g > 0.6:
						draw_rect(R(78, 188, 22, 3), _a(Color("7D5A3E"), al))
				"mill":
					var r := R(16, 120, 92, 80)
					Draw.rounded_rect(self, r, _a(_tint(Pal.BRICK, era), al), 3.0)
					draw_rect(R(22, 150, 20, 22), _a(Color("4A3A30"), al))
					draw_rect(R(70, 150, 28, 50), _a(Color("5A4A40"), al))
					draw_rect(R(84, 92, 12, 30), _a(_tint(Color("8E5A48"), era), al))
					if not calm:
						for i in 3:
							var sm := fmod(_t * 6.0 + i * 8.0, 24.0)
							draw_circle(P(90 + sm * 0.4, 88 - sm), (3.0 + sm * 0.25) * sc(), _a(Draw.alpha(Color("C9C2B8"), 0.6 * (1.0 - sm / 24.0)), al))
					if y > 1995:
						draw_rect(R(30, 128, 60, 10), _a(Pal.SAGE_DEEP, al))
		"bakery":
			var r := R(208, 120, 68, 80)
			var wall: Color = {"penn": Color("D9B48A"), "nell": Color("E8B9A0"), "chain": Color("D8DCE0")}.get(state, Color("D9B48A"))
			Draw.rounded_rect(self, r, _a(_tint(wall, era), al), 3.0)
			_poly([P(204, 122), P(242, 104), P(280, 122)], _a(_tint(Color("8E5A48"), era), al))
			var awning: Color = {"penn": Color("B96E65"), "nell": Color("7D9B87"), "chain": Color("E0563F")}.get(state, Pal.RUST)
			for i in 6:
				draw_rect(R(210 + i * 11, 150, 11, 8), _a(awning if i % 2 == 0 else Pal.PAPER, al))
			draw_rect(R(214, 160, 32, 26), _a(Color("F3E2B8") if state != "chain" else Color("CFE6F2"), al))
			draw_rect(R(252, 160, 16, 40), _a(Color("6B4A2E"), al))
			var sign: String = {"penn": "PENN'S", "nell": "NELL'S", "chain": "QUIKSHOP"}.get(state, "")
			draw_rect(R(212, 130, 60, 14), _a(Color("4A3A30") if state != "chain" else Color("2E6FA8"), al))
			if UI.font_bold != null and not str(sign).is_empty():
				Draw.text(self, UI.font_bold, P(242, 137.5), str(sign), maxi(7, int(9.0 * sc())), _a(Pal.LAMP if state != "chain" else Pal.WHITE, al))
			if state != "chain":
				# loaves in the window
				for i in 3:
					Draw.ellipse(self, P(220 + i * 9, 180), Vector2(4, 3) * sc(), _a(Color("C98A44"), al), 10)
		"station":
			var bld := R(286, 130, 64, 70)
			var wall := Color("C4A27E") if state != "library" else Color("B9A6C9")
			Draw.rounded_rect(self, bld, _a(_tint(wall, era), al), 3.0)
			_poly([P(282, 132), P(318, 112), P(354, 132)], _a(_tint(Color("6E5A4A"), era), al))
			draw_circle(P(318, 122), 5.0 * sc(), _a(Pal.PAPER, al))
			draw_line(P(318, 122), P(318, 119), _a(Pal.INK_DEEP, al), 1.2)
			draw_line(P(318, 122), P(320, 122), _a(Pal.INK_DEEP, al), 1.2)
			draw_rect(R(294, 160, 14, 40), _a(Color("5A4A40"), al))
			match state:
				"trains":
					draw_rect(R(352, 192, 48, 8), _a(Color("8A8070"), al))
					for i in 6:
						draw_rect(R(350 + i * 8, 198, 2, 4), _a(Color("5A4A40"), al))
					if fmod(y, 10.0) < 6.0:
						Draw.rounded_rect(self, R(356, 168, 40, 24), _a(_tint(Color("3E5A44"), era), al), 4.0)
						draw_rect(R(360, 172, 10, 8), _a(Pal.LAMP, al))
						draw_rect(R(376, 172, 10, 8), _a(Pal.LAMP, al))
				"library":
					draw_rect(R(314, 152, 30, 22), _a(Color("F3E2B8"), al))
					for i in 5:
						draw_rect(R(316 + i * 5.5, 156, 4, 16), _a([Pal.RUST, Pal.SAGE, Pal.INK, Pal.LAMP, Pal.RUST_DEEP][i], al))
					draw_rect(R(352, 182, 40, 18), _a(_tint(Pal.GRASS, era), al))
					Draw.rounded_rect(self, R(358, 186, 26, 4), _a(Color("7D5A3E"), al), 1.0)
				"path":
					var path := [P(350, 200), P(400, 186), P(400, 200)]
					_poly(path, _a(_tint(Color("C9B48A"), era), al))
					draw_rect(R(352, 184, 48, 4), _a(_tint(Pal.GRASS, era), al))
					# a cyclist
					var cx := 360.0 + (0.0 if calm else fmod(_t * 8.0, 30.0))
					Draw.ring(self, P(cx, 194), 3.5 * sc(), _a(Pal.INK_DEEP, al), 1.2)
					Draw.ring(self, P(cx + 10, 194), 3.5 * sc(), _a(Pal.INK_DEEP, al), 1.2)
					draw_line(P(cx, 194), P(cx + 6, 186), _a(Pal.RUST, al), 1.5)
					draw_circle(P(cx + 6, 182), 2.5 * sc(), _a(Color("E7C9A9"), al))
		"bridge":
			match state:
				"crumbling", "stone":
					var col := _tint(Pal.STONE if state == "stone" else Color("A39C8C"), 0.0)
					Draw.arc(self, P(202, 262), 40.0 * sc(), PI, TAU, _a(col, al), 12.0 * sc())
					draw_rect(R(160, 246, 84, 8), _a(col, al))
					if state == "crumbling":
						draw_rect(R(186, 244, 10, 10), _a(_tint(Pal.WATER, era), al))
						draw_rect(R(214, 246, 6, 8), _a(_tint(Pal.WATER, era), al))
						for i in 3:
							draw_rect(R(180 + i * 12, 268 + i * 3, 5, 4), _a(col, al))
					else:
						for i in 6:
							draw_line(P(164 + i * 14, 246), P(164 + i * 14, 254), _a(col.darkened(0.2), al), 1.0)
				"road":
					draw_rect(R(150, 240, 104, 14), _a(_tint(Color("8C8C8C"), era), al))
					draw_rect(R(150, 254, 8, 30), _a(Color("7A7A7A"), al))
					draw_rect(R(246, 254, 8, 30), _a(Color("7A7A7A"), al))
					for i in 6:
						draw_rect(R(156 + i * 16, 236, 2, 6), _a(Color("5A5A5A"), al))
					# the bus stop and the red bus
					draw_rect(R(262, 184, 2, 18), _a(Color("5A5A5A"), al))
					draw_circle(P(263, 182), 4.0 * sc(), _a(Color("C9504F"), al))
					if fmod(y, 4.0) < 2.5:
						Draw.rounded_rect(self, R(150, 202, 50, 20), _a(Color("C9504F"), al), 3.0)
						for i in 4:
							draw_rect(R(154 + i * 11, 206, 8, 6), _a(Color("DCEBF0"), al))
		"lanterns":
			match state:
				"square":
					for row in 2:
						var y0 := 108.0 + row * 16.0
						var pts: Array = []
						for i in 9:
							pts.append(P(10 + i * 47.5, y0 + (8.0 if i % 2 == 1 else 0.0)))
						draw_polyline(PackedVector2Array(pts), _a(Color("5A4A40"), al), 1.0)
						for i in 8:
							var m: Vector2 = ((pts[i] as Vector2) + (pts[i + 1] as Vector2)) * 0.5 + Vector2(0, 3) * sc()
							var glow := 0.75 + (0.0 if calm else 0.25 * sin(_t * 2.0 + i + row))
							Draw.glow(self, m, 7.0 * sc(), _a(Draw.alpha(Pal.LAMP, 0.4 * glow), al), 10)
							Draw.ellipse(self, m, Vector2(3.2, 4.2) * sc(), _a([Pal.RUST, Pal.LAMP, Pal.SAGE][(i + row) % 3], al), 10)
				"brook":
					for i in 14:
						var x := fmod(12.0 + i * 31.0 + (0.0 if calm else _t * 6.0), 400.0)
						var yy := 266.0 + 14.0 * sin(i * 1.7)
						Draw.glow(self, P(x, yy), 7.0 * sc(), _a(Draw.alpha(Pal.LAMP, 0.45), al), 10)
						Draw.ellipse(self, P(x, yy), Vector2(3, 2.2) * sc(), _a(Pal.LAMP, al), 8)


func _brook(era: float) -> void:
	_poly([P(0, 228), P(400, 228), P(400, 300), P(0, 300)], _tint(Pal.GRASS.darkened(0.05), era))
	var pts: Array = [P(0, 250)]
	for i in 11:
		pts.append(P(i * 40.0, 252.0 + 8.0 * sin(i * 0.9)))
	pts.append(P(400, 300))
	pts.append(P(0, 300))
	_poly(pts, _tint(Pal.WATER, era))
	for i in 6:
		var x := fmod(i * 70.0 + (0.0 if calm else _t * 10.0), 400.0)
		draw_line(P(x, 276 + i % 3 * 7), P(x + 16, 276 + i % 3 * 7), Draw.alpha(Pal.WHITE, 0.45), 1.2)


func _cottages(y: float, era: float) -> void:
	var cols := [Color("D9C3A0"), Color("C9A98C")]
	for i in 2:
		var x := 124.0 + i * 41.0
		var r := R(x, 132, 38, 68)
		Draw.rounded_rect(self, r, _tint(cols[i], era), 2.0)
		_poly([P(x - 3, 134), P(x + 19, 112), P(x + 41, 134)], _tint(Color("7D5A48"), era))
		draw_rect(R(x + 6, 146, 10, 10), Color("F3E2B8") if y < 1980 else Color("FBEFC8"))
		draw_rect(R(x + 22, 146, 10, 10), Color("F3E2B8"))
		draw_rect(R(x + 14, 176, 10, 24), _tint(Color("5A7A66") if i == 0 else Color("8E4E47"), era))
		draw_rect(R(x + 26, 108, 6, 14), _tint(Color("8E5A48"), era))
		# the times on the rooftops: aerials from the sixties, a dish in the nineties, solar panels after 2015
		if y >= 1960:
			draw_line(P(x + 10, 120), P(x + 10, 104), Pal.INK_DEEP, 1.0)
			draw_line(P(x + 5, 106), P(x + 15, 106), Pal.INK_DEEP, 1.0)
		if y >= 1995 and i == 1:
			Draw.ellipse(self, P(x + 6, 128), Vector2(4, 3) * sc(), Pal.WHITE, 10)
		if y >= 2015:
			_poly([P(x + 22, 126), P(x + 34, 120), P(x + 38, 132), P(x + 26, 136)], Color("2E4A6A"))


func _postbox() -> void:
	Draw.rounded_rect(self, R(116, 182, 8, 18), Color("C0392B"), 2.0)
	Draw.ellipse(self, P(120, 182), Vector2(4.5, 2.5) * sc(), Color("A93226"), 10)
	draw_rect(R(117, 186, 6, 1.5), Color("2B2B2B"))


func _lamps(y: float, era: float) -> void:
	for x in [100.0, 200.0, 280.0]:
		draw_line(P(x, 202), P(x, 168), Pal.INK_DEEP, 1.6)
		var lit := y < 1970
		if y < 1970:
			_poly([P(x - 3, 168), P(x + 3, 168), P(x + 2, 162), P(x - 2, 162)], Pal.INK_DEEP)
			draw_circle(P(x, 166), 2.0 * sc(), Pal.LAMP)
		elif y < 2010:
			draw_line(P(x, 168), P(x + 6, 166), Pal.INK_DEEP, 1.6)
			draw_circle(P(x + 7, 167), 2.2 * sc(), Color("F7D98C"))
		else:
			draw_line(P(x, 168), P(x + 6, 166), Pal.INK_DEEP, 1.6)
			draw_rect(R(x + 4, 166, 6, 2), Color("EAF4FF"))
		if lit:
			Draw.glow(self, P(x, 166), 10.0 * sc(), Draw.alpha(Pal.LAMP, 0.3), 10)


func _cars(y: float, era: float) -> void:
	if y < 1958:
		# a horse and cart in the early years
		Draw.rounded_rect(self, R(30, 208, 26, 10), Color("7D5A3E"), 2.0)
		Draw.ring(self, P(36, 220), 4.0 * sc(), Color("4A3A30"), 1.5)
		Draw.ring(self, P(50, 220), 4.0 * sc(), Color("4A3A30"), 1.5)
		Draw.ellipse(self, P(66, 210), Vector2(8, 5) * sc(), Color("8E6E52"), 10)
		draw_rect(R(70, 202, 3, 8), Color("8E6E52"))
		return
	var n := 1 if y < 1975 else (2 if y < 2000 else 3)
	var colours := [Color("3E5A7A"), Color("C9A23E"), Color("7A3E4E")]
	for i in n:
		var x := 40.0 + i * 120.0 + (0.0 if calm else fmod(_t * 12.0 + i * 40.0, 60.0))
		var c: Color = colours[i]
		var w := 30.0 if y < 1990 else 34.0
		Draw.rounded_rect(self, R(x, 208, w, 10), c, 3.0)
		Draw.rounded_rect(self, R(x + 6, 202, w - 14, 8), c.lightened(0.15), 3.0)
		draw_circle(P(x + 7, 219), 3.0 * sc(), Color("2B2B2B"))
		draw_circle(P(x + w - 7, 219), 3.0 * sc(), Color("2B2B2B"))


## Nell, on the pavement by the postbox: a girl in 1950, then grown, then grey.
func _nell(y: float, era: float) -> void:
	var age := y - float(GameData.db()["story"]["nell"]["born"])
	var h := clampf(14.0 + (age - 8.0) * 1.2, 14.0, 26.0)
	if age > 70.0:
		h -= 2.0
	var base := P(134, 201)
	var s := sc()
	var hair := Color("D9773E").lerp(Color("C8C4C0"), clampf((age - 50.0) / 20.0, 0.0, 1.0))
	var coat := Pal.SAGE_DEEP if age < 30.0 else (Pal.RUST if age < 60.0 else Color("8E7AA8"))
	draw_rect(Rect2(base + Vector2(-2.5, -h * 0.35) * s, Vector2(2, h * 0.35) * s), Pal.INK_DEEP)
	draw_rect(Rect2(base + Vector2(0.5, -h * 0.35) * s, Vector2(2, h * 0.35) * s), Pal.INK_DEEP)
	_poly([base + Vector2(-5, -h * 0.32) * s, base + Vector2(5, -h * 0.32) * s, base + Vector2(3, -h * 0.78) * s, base + Vector2(-3, -h * 0.78) * s], coat)
	var head := base + Vector2(0, -h * 0.9) * s
	draw_circle(head, 3.6 * s, Color("E7C9A9"))
	Draw.arc(self, head + Vector2(0, -0.5) * s, 3.8 * s, PI * 0.9, PI * 2.1, hair, 2.4 * s)
	if age < 14.0:
		draw_circle(head + Vector2(4, 1) * s, 1.6 * s, hair)
		draw_circle(head + Vector2(-4, 1) * s, 1.6 * s, hair)
	elif age > 60.0:
		draw_circle(head + Vector2(0, -3.5) * s, 2.0 * s, hair)
	if age > 70.0:
		draw_line(base + Vector2(6, 0) * s, base + Vector2(5, -h * 0.5) * s, Color("6B4A2E"), 1.2)
