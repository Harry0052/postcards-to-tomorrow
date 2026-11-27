extends TestCase
## Boots the real main scene headless and walks the whole flow: BOOT -> HOME
## -> the village (TUTORIAL) -> the writer: a postcard picked -> the app
## closed and reopened (still picked: T02) -> sent -> the years go by,
## skipped -> the outcome, before and after -> PAUSED -> PLAYING -> the date
## dial -> the rest of the chapters -> the ending -> the scrapbook -> a
## "what if?" (your timeline untouched: T04) -> HOME -> reset.

var _main: Node


func _wait(cond: Callable, max_frames: int = 1800) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await tree.process_frame
	return bool(cond.call())


func _button(node_name: String) -> BaseButton:
	for n in tree.root.find_children(node_name, "BaseButton", true, false):
		if (n as BaseButton).is_visible_in_tree():
			return n
	return null


func _press(node_name: String) -> bool:
	var b := _button(node_name)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await tree.process_frame
	return true


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.path_override, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _boot() -> void:
	App.reset_for_tests()
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	add(_main)


func _close_app() -> void:
	Save.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_main.queue_free()
	await tree.process_frame
	await tree.process_frame
	App.reset_for_tests()


func _on(screen: String) -> bool:
	return await _wait(func() -> bool: return App.screen_name == screen and not App.transitioning)


func _t() -> Timeline:
	return App.current.get("t")


## From the village: write, pick, send, skip the years, read the outcome, and come back.
func _chapter(cid: String) -> void:
	ok(await _press("WriteButton"), "write")
	ok(await _on("writer"), "the writer")
	App.current.call("choose", cid)
	ok(await _press("SendButton"), "send")
	ok(await _on("village"), "the years go by")
	App.current.call("skip")
	ok(await _on("outcome"), "the outcome")
	ok(await _press("NextButton"), "on")
	ok(await _on("village"), "back in the village")


func test_full_screen_flow_and_state_machine() -> void:
	Save.path_override = temp_path("flow")
	App.clock.synthetic = true
	App.clock.reset()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "boots to HOME")
	eq((_button("PlayButton") as Button).text, "PLAY", "a new player is offered PLAY")
	ok(App.state_log.has("BOOT>HOME"), "BOOT>HOME transition recorded")
	ok(await _press("PlayButton"), "PLAY")
	ok(await _on("village"), "the village")
	eq(App.state, "TUTORIAL", "a first visit is guided")
	ok(await _press("WriteButton"), "write a postcard")
	ok(await _on("writer"), "the writer")
	ok((_button("SendButton") as BaseButton).disabled, "Send waits for a postcard to be picked")
	App.current.call("choose", "a")
	no((_button("SendButton") as BaseButton).disabled, "a postcard picked")

	# ---- T02: a picked postcard survives a restart
	await _close_app()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "reopened to HOME")
	eq((_button("PlayButton") as Button).text, "CONTINUE", "CONTINUE is offered")
	ok(await _press("PlayButton"), "CONTINUE")
	ok(await _on("village"), "the village")
	ok(await _press("WriteButton"), "back to the writer")
	ok(await _on("writer"), "the writer")
	eq(str(_t().b("main")["draft"]), "a", "the picked postcard is still picked (T02)")
	ok(((App.current.get("cards") as Array)[0] as Bits.Postcard).picked, "and shown as chosen")
	ok(await _press("SendButton"), "send")
	ok(await _on("village"), "the village, the years going by")
	ok(bool(App.current.get("advancing")), "the street is moving through the years")
	ok(bool(_disk()["tutorial_complete"]), "the guide is done, and that is saved")
	eq(_disk()["timeline"]["main"]["picks"], {"ch1": "a"}, "the postcard is saved before the years finish going by")
	App.current.call("skip")
	ok(await _on("outcome"), "skipped: the outcome")
	var before: StreetView = App.current.get("before")
	var after: StreetView = App.current.get("after")
	ne(before.to["green"]["state"], after.to["green"]["state"], "the green is different before and after (T05)")
	eq(int(before.to["year"]), 1950, "before is 1950")
	eq(int(after.to["year"]), 1962, "after is 1962")

	# ---- pause
	App.handle_back()
	ok(await _on("village"), "back goes to the village from the outcome")
	App.handle_back()
	eq(App.state, "PAUSED", "the back button pauses in the village")
	ok(await _press("ResumeButton"), "Resume")
	ok(await _wait(func() -> bool: return App.state == "PLAYING"), "playing again")

	# ---- the date dial
	ok(await _press("PreviewButton"), "look ahead")
	ok(await _on("preview"), "the future preview")
	var dial: Bits.YearDial = App.current.get("dial")
	dial.set_year(2025)
	var street: StreetView = App.current.get("street")
	eq(str(street.to["green"]["state"]), "oak", "in 2025 the oak still stands")
	eq(str(street.to["bridge"]["state"]), "crumbling", "and the bridge's future is not decided yet")
	ok(((App.current.get("_status") as Node).get_child(1) as Label).text.contains("not decided"), "which the preview says")
	dial.set_year(1955)
	ok(int(street.to["year"]) == 1956 and street.k == 0.0, "the dial moves through the years")
	App.handle_back()
	ok(await _on("village"), "back to the village")

	# ---- the rest of the story, then the ending
	for cid in ["b", "a", "a", "b"]:
		await _chapter(cid)
	ok(_t().done("main"), "every postcard sent")
	ok(await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == "EndingModal"), "the ending")
	eq(_t().s["futures"], ["between"], "one future reached")
	ok(await _press("OpenScrapbookButton"), "the scrapbook")
	ok(await _on("scrapbook"), "scrapbook screen")

	# ---- T04: a what if, kept apart
	var mine: Dictionary = (_t().picks("main") as Dictionary).duplicate()
	App.current.call("what_if", 0)
	ok(await _on("village"), "a what if, from chapter 1")
	eq(str(App.current.get("branch")), "whatif", "on the other timeline")
	ok(_button("EndWhatIfButton") != null, "with a way back to yours")
	ok(await _press("WriteButton"), "write")
	ok(await _on("writer"), "the writer")
	App.current.call("choose", "b")
	ok(await _press("SendButton"), "send the other postcard")
	ok(await _on("village"), "the years go by on the other timeline")
	App.current.call("skip")
	ok(await _on("outcome"), "its outcome")
	eq(_t().picks("main"), mine, "your own timeline is untouched (T04)")
	eq(_disk()["timeline"]["main"]["picks"], mine, "on disk too")
	ok((_t().s["postcards"] as Array).has("ch1b"), "the other postcard is collected")
	ok(await _press("NextButton"), "on")
	ok(await _on("village"), "the what if's village")
	ok(await _press("EndWhatIfButton"), "back to my timeline")
	ok(await _on("scrapbook"), "the scrapbook")
	no(_t().in_whatif(), "the what if is closed")
	App.handle_back()
	ok(await _on("village"), "the village")
	eq(str(App.current.get("branch")), "main", "your own timeline")
	ok(await _press("HomeButton"), "home")
	ok(await _on("home"), "home")

	# ---- reset
	Save.reset_progress()
	App.go("village", {})
	ok(await _on("village"), "the village after a reset")
	eq(App.state, "TUTORIAL", "the guide is offered again")
	eq(_t().index("main"), 0, "back to 1950")

	App.reset_for_tests()
	App.clock.synthetic = false
	App.clock.reset()
	Save.path_override = ""
