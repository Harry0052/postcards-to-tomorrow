extends Bot
## Play-test bot: starts the real game and plays it with real touch events -
## the guided first postcard, the street moving through the years (skipped
## with a tap), the outcome with the street before and after compared pixel
## by pixel where the landmark is (T05), the date dial dragged, a postcard
## picked and the app sent to the background (still picked: T02), all five
## chapters to the ending, a "what if?" of chapter 3 played to its own ending
## (your timeline untouched: T04) and played again (nothing doubled: T03),
## the scrapbook and the history. On every screen, every piece of text is
## checked for size and contrast, and for being cut off (T06 - run at the
## smallest screen with larger text too).
##   tools/run_bot.sh bot_smoke.gd <shots dir> 390x844

const MIN_PX := 13


func _t() -> Timeline:
	return App.current.get("t")


func _text(node_name: String) -> String:
	var n := find(node_name)
	if n is Label:
		return (n as Label).text
	if n is Button:
		return (n as Button).text
	return ""


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.store.path, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _coach_text() -> String:
	var coach: Array = App.current.find_children("*", "Coach", true, false)
	if coach.is_empty() or not (coach[0] as Coach).is_showing():
		return ""
	return (coach[0] as Coach).text


## Every visible label and button: big enough, and readable against what's behind it.
func _audit_text(where: String) -> void:
	var small: PackedStringArray = []
	var faint: PackedStringArray = []
	for n in App.get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.5 or c.get_global_rect().size.x < 1.0:
			continue
		var text := ""
		if c is Label:
			text = (c as Label).text
		elif c is Button:
			text = (c as Button).text
		if text.strip_edges().is_empty():
			continue
		var px := c.get_theme_font_size("font_size")
		if px < MIN_PX:
			small.append("'%s' %d px" % [text.left(24), px])
		var fg := c.get_theme_color("font_color")
		var ratio := _contrast(fg, _background(c))
		var need := 3.0 if px >= 19 else 4.5
		if ratio < need:
			faint.append("'%s' %.1f:1" % [text.left(24), ratio])
	expect(small.is_empty(), "%s: no text smaller than %d px %s" % [where, MIN_PX, ", ".join(small)])
	expect(faint.is_empty(), "%s: every text has enough contrast %s" % [where, ", ".join(faint)])


## T06: no text is cut off - wrapped labels show all their lines, single lines fit their width.
func _audit_clip(where: String) -> void:
	var cut: PackedStringArray = []
	for n in App.get_tree().root.find_children("*", "Label", true, false):
		var l := n as Label
		if not l.is_visible_in_tree() or l.text.strip_edges().is_empty() or l.size.x < 1.0:
			continue
		if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
			if l.get_line_count() > l.get_visible_line_count():
				cut.append("'%s' shows %d of %d lines" % [l.text.left(24), l.get_visible_line_count(), l.get_line_count()])
		else:
			var f := l.get_theme_font("font")
			var w := f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
			if w > l.size.x + 2.0:
				cut.append("'%s' needs %d px, has %d" % [l.text.left(24), int(w), int(l.size.x)])
	expect(cut.is_empty(), "%s: no text is cut off %s" % [where, ", ".join(cut)])


func _background(c: Control) -> Color:
	var node: Node = c
	while node != null:
		if node is Button:
			var sb := (node as Button).get_theme_stylebox("normal")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		if node is PanelContainer:
			var sb := (node as PanelContainer).get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		node = node.get_parent()
	return Pal.PARCHMENT


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(f.call(c.r)) + 0.7152 * float(f.call(c.g)) + 0.0722 * float(f.call(c.b))


static func _contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _screen() -> void:
	audit_layout()
	var where := App.screen_name if App.modal_count() == 0 else str(App.top_modal().name)
	_audit_text(where)
	_audit_clip(where)


## How different two regions of the screen look: the mean colour difference, sampled on a grid.
func _region_diff(img: Image, a: Rect2, b: Rect2) -> float:
	var total := 0.0
	var n := 0
	var sx := float(img.get_width()) / get_viewport().get_visible_rect().size.x
	var sy := float(img.get_height()) / get_viewport().get_visible_rect().size.y
	for i in 24:
		for j in 24:
			var fa := a.position + a.size * Vector2((i + 0.5) / 24.0, (j + 0.5) / 24.0)
			var fb := b.position + b.size * Vector2((i + 0.5) / 24.0, (j + 0.5) / 24.0)
			var ca := img.get_pixel(clampi(int(fa.x * sx), 0, img.get_width() - 1), clampi(int(fa.y * sy), 0, img.get_height() - 1))
			var cb := img.get_pixel(clampi(int(fb.x * sx), 0, img.get_width() - 1), clampi(int(fb.y * sy), 0, img.get_height() - 1))
			total += (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) / 3.0
			n += 1
	return total / float(n)


## How different the same region of two screenshots is.
func _image_diff(a: Image, b: Image, r: Rect2) -> float:
	return _region_diff_two(a, b, r)


func _region_diff_two(a: Image, b: Image, r: Rect2) -> float:
	var total := 0.0
	var n := 0
	var sx := float(a.get_width()) / get_viewport().get_visible_rect().size.x
	var sy := float(a.get_height()) / get_viewport().get_visible_rect().size.y
	for i in 24:
		for j in 24:
			var f := r.position + r.size * Vector2((i + 0.5) / 24.0, (j + 0.5) / 24.0)
			var px := clampi(int(f.x * sx), 0, a.get_width() - 1)
			var py := clampi(int(f.y * sy), 0, a.get_height() - 1)
			var ca := a.get_pixel(px, py)
			var cb := b.get_pixel(px, py)
			total += (absf(ca.r - cb.r) + absf(ca.g - cb.g) + absf(ca.b - cb.b)) / 3.0
			n += 1
	return total / float(n)


func _tap_in_list(node_name: String) -> bool:
	var c := await wait_for(node_name)
	if c == null:
		return false
	var sc := _scroll_parent(c)
	if sc != null:
		sc.ensure_control_visible(c)
		await wait(0.25)
	await tap(c.get_global_rect().get_center())
	await wait(0.2)
	return true


## One chapter with real taps: write, pick, send, skip the years, read the outcome, go on.
func _chapter(cid: String, label: String) -> void:
	await tap_node("WriteButton")
	await wait_screen("writer")
	await wait(0.3)
	await _tap_in_list("Postcard%s" % cid.to_upper())
	await tap_node("SendButton")
	await wait_screen("village")
	await wait(0.3)
	await tap(App.viewport_size() * Vector2(0.5, 0.4))
	expect(await wait_screen("outcome"), "%s: the outcome" % label)
	await wait(0.3)
	await tap_node("NextButton")
	await wait_screen("village")
	await wait(0.3)


func run() -> void:
	step("cold start: home")
	await wait_state("HOME")
	await wait(0.8)
	_screen()
	await shot("home")
	expect(_text("PlayButton") == "PLAY", "a new player is offered PLAY")

	step("settings from home")
	await tap_node("SettingsButton")
	await wait_for("SettingsModal")
	await wait(0.4)
	_screen()
	await tap_node("ReducedMotionToggle")
	expect(bool(Save.setting("reduced_motion")), "reduce-motion toggle switches on")
	await tap_node("ReducedMotionToggle")
	expect(not bool(Save.setting("reduced_motion")), "and off again")
	var slider := await wait_for("SfxSlider")
	if slider != null:
		var r := slider.get_global_rect()
		await drag(Vector2(r.position.x + r.size.x * 0.9, r.get_center().y), Vector2(r.position.x + r.size.x * 0.3, r.get_center().y), 0.2)
		expect(float(Save.setting("sfx")) < 0.6, "dragging the SFX slider lowers the volume (now %.2f)" % float(Save.setting("sfx")))
	await tap_node("DoneButton")
	await wait(0.3)

	# ---- the first postcard, guided --------------------------------------------------------------------------
	step("the village, 1950")
	await tap_node("PlayButton")
	await wait_screen("village")
	await wait(0.6)
	expect(App.state == "TUTORIAL", "a first visit is guided")
	expect(_text("PageTitle") == "Thornbury, 1950", "Thornbury, 1950")
	expect(_coach_text().contains("postcard"), "the guide points at writing a postcard: '%s'" % _coach_text())
	_screen()
	await shot("village")
	await tap_node("WriteButton")
	await wait_screen("writer")
	await wait(0.4)
	_screen()
	expect(_coach_text().contains("Tap a postcard"), "the guide: pick a postcard")
	var coulds: Array = []
	for n in App.current.find_children("Could", "Label", true, false):
		coulds.append((n as Label).text)
	expect(coulds.size() == 2 and coulds[0] == coulds[1] and str(coulds[0]).contains("green"), "both postcards say the same thing about what could change (T01): %s" % str(coulds))
	await shot("writer")
	await tap_node("PostcardA")
	await wait(0.3)
	expect(str(_t().b("main")["draft"]) == "a", "the first postcard is picked")
	expect(_coach_text().contains("Send"), "the guide: send it")
	step("T02: picked, then the app goes to the background")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(0.2)
	expect(str(_disk()["timeline"]["main"]["draft"]) == "a", "the pick is on disk")
	await shot("picked")
	await tap_node("SendButton")
	await wait_screen("village")
	await wait(1.0)
	step("the years go by")
	expect(bool(App.current.get("advancing")), "the street is moving through the years")
	var mid_year := int(_text("PageTitle").right(4))
	expect(mid_year > 1950 and mid_year < 1962, "part-way: %d" % mid_year)
	await shot("years_going_by")
	await tap(App.viewport_size() * Vector2(0.5, 0.4))
	expect(await wait_screen("outcome"), "one tap skips to the outcome")
	await wait(0.6)

	step("T05: the street before and after, compared")
	_screen()
	await shot("outcome")
	var before: StreetView = App.current.get("before")
	var after: StreetView = App.current.get("after")
	var img := get_viewport().get_texture().get_image()
	var at_green := _region_diff(img, Rect2(before.get_global_rect().position + before.prop_rect("green").position, before.prop_rect("green").size), Rect2(after.get_global_rect().position + after.prop_rect("green").position, after.prop_rect("green").size))
	expect(at_green > 0.025, "the green looks different after the postcard (%.3f)" % at_green)
	# the cleanest measure: the same year, with and without the postcard - only what it changed may differ
	var scroller := _scroll_parent(after)
	if scroller != null:
		scroller.ensure_control_visible(after)
		await wait(0.3)
	after.calm = true
	var with_card: Dictionary = after.to
	await wait_frames(3)
	var img_with := get_viewport().get_texture().get_image()
	after.show_town(_t().town({}, int(with_card["year"])))
	await wait_frames(3)
	var img_without := get_viewport().get_texture().get_image()
	after.show_town(with_card)
	var green_rect := Rect2(after.get_global_rect().position + after.prop_rect("green").position, after.prop_rect("green").size)
	var station_rect := Rect2(after.get_global_rect().position + after.prop_rect("station").position, after.prop_rect("station").size)
	var green_change := _image_diff(img_with, img_without, green_rect)
	var station_change := _image_diff(img_with, img_without, station_rect)
	expect(green_change > 0.03, "in 1962, the postcard's green shows plainly (%.3f)" % green_change)
	expect(station_change < 0.005, "and the untouched station is exactly the same (%.4f)" % station_change)

	step("the date dial")
	await tap_node("PreviewButton")
	await wait_screen("preview")
	await wait(0.4)
	_screen()
	var dial := find("YearDial")
	var y0 := int(_text("PageTitle").right(4))
	var dr := dial.get_global_rect()
	await drag(dr.get_center(), dr.get_center() - Vector2(dr.size.x * 0.45, 0), 0.6, 14)
	await wait(0.3)
	var y1 := int(_text("PageTitle").right(4))
	expect(y1 > y0, "dragging the dial left moves forward in time (%d -> %d)" % [y0, y1])
	for i in 16:
		if _text("PageTitle") == "Thornbury, 2025":
			break
		await tap_node("LaterButton")
	await wait(0.3)
	expect(_text("PageTitle") == "Thornbury, 2025", "the arrows reach 2025")
	expect(_text("Status1").contains("oak"), "the green in 2025: '%s'" % _text("Status1"))
	expect(_text("Status2").contains("not decided"), "the bridge isn't decided yet: '%s'" % _text("Status2"))
	_screen()
	await shot("preview_2025")
	await tap_node("BackButton")
	await wait_screen("village")
	await wait(0.3)
	expect(App.state == "PLAYING", "the guide is done")

	step("pause")
	App.handle_back()
	await wait_for("PauseModal")
	expect(App.state == "PAUSED", "the back button pauses")
	_screen()
	await tap_node("ResumeButton")
	await wait(0.4)

	# ---- the rest of the story ---------------------------------------------------------------------------------
	var path := ["b", "a", "a", "b"]
	for i in path.size():
		step("chapter %d" % (i + 2))
		await _chapter(str(path[i]), "chapter %d" % (i + 2))
		if i == 1:
			_screen()
			await shot("chapter_4_village")
	step("the ending")
	expect(await wait_for("EndingModal") != null, "the ending")
	await wait(0.4)
	_screen()
	await shot("ending")
	expect(_text("EndingTitle") == "The Village In Between", "three old-ways postcards: the village in between")
	expect(find("Finale") != null, "with Nell's last postcard")
	var mine: Dictionary = (_t().picks("main") as Dictionary).duplicate()
	await tap_node("OpenScrapbookButton")
	await wait_screen("scrapbook")
	await wait(0.4)
	_screen()
	await shot("scrapbook")
	expect(_text("Counts").begins_with("Postcards 5 of 10"), "five postcards collected: '%s'" % _text("Counts"))

	step("T04: what if, from chapter 3")
	await _tap_in_list("WhatIf3Button")
	await wait_screen("village")
	await wait(0.4)
	expect(find("WhatIfBanner") != null, "a what if, clearly marked")
	expect(_text("PageTitle") == "Thornbury, 1975", "back in 1975")
	_screen()
	await shot("what_if")
	for cid in ["b", "b", "b"]:
		await _chapter(cid, "what if")
	expect(await wait_for("EndingModal") != null, "the what if reaches its own ending")
	expect(_text("EndingTitle") == "The Town That Grew", "a different future: the town that grew")
	await tap_node("OkButton")
	await wait(0.3)
	expect(_t().picks("main") == mine, "your own timeline is exactly as you left it")
	expect(_disk()["timeline"]["main"]["picks"] == mine, "on disk too")
	var cards := (_t().s["postcards"] as Array).size()
	var futures := (_t().s["futures"] as Array).size()

	step("T03: the same what if again doubles nothing")
	await tap_node("EndWhatIfButton")
	await wait_screen("scrapbook")
	await wait(0.3)
	await _tap_in_list("WhatIf3Button")
	await wait_screen("village")
	await wait(0.3)
	for cid in ["b", "b", "b"]:
		await _chapter(cid, "what if again")
	expect((_t().s["postcards"] as Array).size() == cards, "no postcard collected twice (%d)" % cards)
	expect((_t().s["futures"] as Array).size() == futures, "no future counted twice (%d)" % futures)
	if find("EndingModal") != null:
		await tap_node("OkButton")
		await wait(0.3)
	await tap_node("EndWhatIfButton")
	await wait_screen("scrapbook")
	await wait(0.4)
	expect(_text("Counts").contains("Futures 2 of 3"), "two futures in the scrapbook: '%s'" % _text("Counts"))
	expect(find("Other3") != null, "chapter 3's other postcard is in the scrapbook")
	_screen()
	await shot("scrapbook_more")
	await tap_node("BackButton")
	await wait_screen("village")
	await wait(0.3)

	step("the history")
	await tap_node("HistoryButton")
	await wait_screen("history")
	await wait(0.4)
	_screen()
	await shot("history")
	await tap_node("BackButton")
	await wait_screen("village")
	await wait(0.3)
	await tap_node("HomeButton")
	await wait_screen("home")
	await wait(0.5)
	_screen()
	expect(_text("PlayButton") == "CONTINUE", "CONTINUE on the way back")
	expect(_text("ProgressLine").contains("In Between"), "home names your future: '%s'" % _text("ProgressLine"))
	await shot("home_done")
