extends Bot
## Captures the store-listing screenshots at full device resolution.
##   tools/run_bot.sh bot_store_shots.gd store/screenshots 430x932
## (Helpers here must not be named _start or _finish: those belong to Bot.)

const SIZE := Vector2i(1290, 2796)


func _t() -> Timeline:
	return Progress.timeline(Save.data)


func run() -> void:
	await wait_state("HOME")
	await wait(1.5)
	await shot_hires("01_a_village_in_1950", SIZE)
	Save.data["tutorial_complete"] = true
	App.go("writer", {"branch": "main"})
	await wait_screen("writer")
	await wait(0.5)
	App.current.call("choose", "a")
	await wait(0.8)
	await shot_hires("02_two_postcards_one_choice", SIZE)
	App.current.call("send")
	await wait_screen("village")
	await wait(1.7)
	await shot_hires("03_watch_the_years_go_by", SIZE)
	App.current.call("skip")
	await wait_screen("outcome")
	await wait(1.0)
	await shot_hires("04_before_and_after", SIZE)
	# a few chapters further on
	var t := _t()
	for cid in ["b", "a"]:
		t.draft("main", cid)
		t.send("main")
		t.seen_outcome("main")
	Save.flush()
	App.go("preview", {"branch": "main"})
	await wait_screen("preview")
	await wait(0.4)
	(App.current.get("dial") as Bits.YearDial).set_year(1988)
	await wait(0.8)
	await shot_hires("05_drag_through_the_years", SIZE)
	App.go("village", {"branch": "main"})
	await wait_screen("village")
	await wait(1.0)
	await shot_hires("06_every_chapter_a_new_problem", SIZE)
	t = _t()
	for cid in ["a", "b"]:
		t.draft("main", cid)
		t.send("main")
		t.seen_outcome("main")
	Save.flush()
	App.go("village", {"branch": "main", "ending": true})
	await wait_screen("village")
	await wait_for("EndingModal")
	await wait(1.0)
	await shot_hires("07_a_future_of_your_making", SIZE)
	App.go("scrapbook", {})
	await wait_screen("scrapbook")
	await wait(0.8)
	await shot_hires("08_ask_what_if", SIZE)
