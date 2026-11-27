extends Screen
## The postcard writer: who it's to, what is happening, and two postcards.
## Each says, in the same words, which part of the village it could change -
## never how (blueprint T01). Tap one to choose it (the choice is kept, even
## after a restart), then Send: the choice is made for good on this timeline.

var t: Timeline
var branch: String = "main"
var cards: Array = []

var _send: KitButton
var _coach: Coach
var _leaving: bool = false


func _enter() -> void:
	t = Progress.timeline(Save.data)
	branch = str(screen_args.get("branch", "main"))
	if (branch == "whatif" and not t.in_whatif()) or t.done(branch):
		_leave_soon.call_deferred()
		return
	App.set_state("TUTORIAL" if not bool(Save.data["tutorial_complete"]) else "PLAYING")
	var i := t.index(branch)
	var ch := t.chapter(i)
	var bg := ColorRect.new()
	bg.color = Pal.PARCHMENT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 560.0)
	add_child(safe)
	var outer := UI.vbox(8)
	safe.add_child(outer)
	outer.add_child(Bits.header("%s, %d" % [str(ch["title"]), int(ch["year"])], "back", func() -> void: leave_to("village", {"branch": branch})))
	var body := UI.vbox(10)
	body.name = "Body"
	var sc := UI.scroll(body)
	sc.name = "BodyScroll"
	outer.add_child(sc)
	var scene := Bits.paper(12.0, Pal.PAPER)
	scene.add_child(Bits.wrap(str(ch["scene"]), 16, Pal.INK_DEEP))
	body.add_child(scene)
	body.add_child(UI.label("CHOOSE ONE POSTCARD TO SEND", 13, Pal.RUST_DEEP, true, HORIZONTAL_ALIGNMENT_LEFT))
	for c in ch["choices"]:
		var cid := str(c["id"])
		var card := Bits.Postcard.new(str(c["card"]), t.hint_text(i), int(ch["year"]), str(ch["to"]))
		card.name = "Postcard%s" % cid.to_upper()
		card.chosen.connect(func() -> void: choose(cid))
		body.add_child(card)
		cards.append(card)
	_send = UI.button("Send it to tomorrow", "primary", "arrow_right")
	_send.name = "SendButton"
	_send.pressed.connect(send)
	outer.add_child(_send)
	_coach = Coach.new()
	_coach.max_width = 260.0
	_coach.font_size = 16.0
	_coach.bubble_color = Pal.INK
	_coach.text_color = Pal.PAPER
	add_child(_coach)
	_refresh()


func _leave_soon() -> void:
	App.go("village", {"branch": "main"})


func draft() -> String:
	return str(t.b(branch).get("draft", ""))


func _refresh() -> void:
	for c in cards:
		(c as Bits.Postcard).picked = str(c.name).to_lower().ends_with(draft())  and not draft().is_empty()
	_send.disabled = draft().is_empty()


func choose(cid: String) -> void:
	if bool(t.draft(branch, cid)["ok"]):
		Audio.play("pick")
		Save.flush()
	_refresh()


func send() -> void:
	var i := t.index(branch)
	var r := t.send(branch)
	if not bool(r["ok"]):
		App.toast(str(r["text"]))
		return
	t.events.clear()
	Audio.play("send")
	App.haptic(25)
	if App.state == "TUTORIAL":
		Save.data["tutorial_complete"] = true
		App.set_state("PLAYING")
	Save.flush()
	leave_to("village", {"branch": branch, "advance": i})


func _process(_d: float) -> void:
	if App.state != "TUTORIAL" or App.modal_count() > 0 or _leaving or cards.is_empty():
		if _coach != null:
			_coach.hide_hint()
		return
	if draft().is_empty():
		# pointing at the top card from below its message, between the two cards
		var r := (cards[0] as Control).get_global_rect()
		_coach.gap = 14.0
		_coach.show_hint("Tap a postcard to choose it", Vector2(r.get_center().x, r.end.y - 10.0), "tap", "below")
	else:
		_coach.gap = 60.0
		_coach.show_hint("Send it, and see what happens", _send.get_global_rect().get_center(), "tap", "above")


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
