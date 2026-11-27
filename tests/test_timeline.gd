extends TestCase
## The story's rules: the blueprint tests that live in the rules (T01-T05;
## T06 - text that scales without clipping - is checked on every screen by
## the play-test bot at the smallest size with larger text) and the story
## itself: five linked chapters, a landmark each, endings from every choice.


func _db() -> Dictionary:
	return GameData.db()


func _t() -> Timeline:
	return Timeline.new(_db(), {})


func _send(t: Timeline, branch: String, cid: String) -> Dictionary:
	t.draft(branch, cid)
	return t.send(branch)


## All 32 ways through the story.
func _all_paths() -> Array:
	var out: Array = []
	for n in 32:
		var p := {}
		for i in 5:
			p["ch%d" % (i + 1)] = "a" if (n >> i) & 1 == 0 else "b"
		out.append(p)
	return out


# ---- the story -------------------------------------------------------------------------------------------
func test_the_story_matches_the_blueprint() -> void:
	var t := _t()
	eq(t.chapters().size(), 5, "five linked chapters")
	var props := {}
	var last_year := 0
	for i in t.chapters().size():
		var ch := t.chapter(i)
		eq((ch["choices"] as Array).size(), 2, "%s: two postcards" % str(ch["id"]))
		gt(float(ch["year"]), float(last_year), "%s: later than the chapter before" % str(ch["id"]))
		last_year = int(ch["year"])
		props[str(ch["prop"])] = true
		for c in ch["choices"]:
			ok(not str(c["card"]).is_empty() and not str(c["outcome"]).is_empty() and not str(c["epilogue"]).is_empty(), "%s%s: a message, an outcome and an epilogue line" % [str(ch["id"]), str(c["id"])])
			ne(str(c["state"]), str(t.prop_def(str(ch["prop"]))["default"]), "%s%s: changes its landmark" % [str(ch["id"]), str(c["id"])])
		ne(str(ch["choices"][0]["state"]), str(ch["choices"][1]["state"]), "%s: the two postcards lead to different futures" % str(ch["id"]))
	ge(props.size(), 4, "at least four changing town landmarks")
	ok(not str(t.story()["nell"]["name"]).is_empty(), "one recurring character, Nell")
	var lived := 0
	for i in t.chapters().size():
		if str(t.chapter(i)["scene"]).contains("Nell") or str(t.chapter(i)["choices"][0]["outcome"]).contains("Nell") or str(t.chapter(i)["choices"][0]["card"]).contains("Nell"):
			lived += 1
	ge(lived, 4, "Nell is part of most chapters")
	eq((t.story()["endings"] as Array).size(), 3, "three futures")


func test_every_path_reaches_an_ending_that_reflects_it() -> void:
	var t := _t()
	var reached := {}
	for p in _all_paths():
		var e := t.ending(p)
		ok(not e.is_empty(), "every path reaches an ending")
		reached[str(e["id"])] = true
		eq(t.epilogue(p).size(), 5, "and every postcard adds its own line to it")
		# the ending is the cumulative choice: by the count of postcards that kept the old ways
		var n := t.old_count(p)
		var want := "quiet" if n >= 4 else ("between" if n >= 2 else "busy")
		eq(str(e["id"]), want, "%d old-ways postcards -> %s" % [n, want])
	eq(reached.size(), 3, "all three futures can be reached")


# ---- T01 -----------------------------------------------------------------------------------------------------
func test_t01_a_postcard_says_what_it_could_change_without_spoiling_how() -> void:
	var t := _t()
	for i in t.chapters().size():
		var ch := t.chapter(i)
		var hint := t.hint_text(i)
		# the prediction is true: what differs between the two futures is exactly what the postcard names
		var base := {}
		for k in i:
			base[str(t.chapter(k)["id"])] = "a"
		var pa := base.duplicate()
		pa[str(ch["id"])] = "a"
		var pb := base.duplicate()
		pb[str(ch["id"])] = "b"
		var differ: Array = []
		var ta := t.town(pa, t.end_year())
		var tb := t.town(pb, t.end_year())
		for prop in t.story()["props"]:
			if ta[prop] != tb[prop]:
				differ.append(str(prop))
		eq(differ, t.could_change(i), "%s: the two postcards differ in exactly what they say they could change" % str(ch["id"]))
		for prop in t.could_change(i):
			ok(hint.contains(str(t.prop_def(str(prop))["name"])), "%s: the hint names %s: '%s'" % [str(ch["id"]), str(prop), hint])
		# ...without spoilers: the same words on both postcards, and no outcome in them
		for c in ch["choices"]:
			no(hint.to_lower().contains(str(c["state"])), "%s: the hint doesn't give away '%s'" % [str(ch["id"]), str(c["state"])])
		for c in ch["choices"]:
			no(hint.contains(str(c["outcome"]).left(20)), "%s: the hint doesn't quote an outcome" % str(ch["id"]))


# ---- T02 -----------------------------------------------------------------------------------------------------
func test_t02_the_chosen_branch_persists() -> void:
	var data: Dictionary = Progress.DEFAULTS.duplicate(true)
	var t := Timeline.new(_db(), data["timeline"])
	_send(t, "main", "a")
	_send(t, "main", "b")
	t.draft("main", "a")
	t.start_whatif(1)
	_send(t, "whatif", "a")
	var before := JSON.stringify(t.s)
	var back: Variant = JSON.parse_string(JSON.stringify(data))
	var t2 := Timeline.new(_db(), back["timeline"])
	eq(t2.picks("main"), {"ch1": "a", "ch2": "b"}, "your postcards are kept")
	eq(str(t2.b("main")["draft"]), "a", "the postcard picked but not sent is still picked")
	eq(t2.pending_outcome("main"), "ch2", "the outcome not yet read is still waiting")
	ok(t2.in_whatif(), "the open \"what if?\" is kept")
	eq(t2.picks("whatif"), {"ch1": "a", "ch2": "a"}, "with its own postcards")
	eq(JSON.stringify(JSON.parse_string(JSON.stringify(t2.s))), JSON.stringify(JSON.parse_string(before)), "everything comes back exactly")
	# and a choice, once sent, is for good
	var r := t2.draft("main", "b")
	ok(bool(r["ok"]), "picking for the next chapter is fine")
	eq(t2.index("main"), 2, "but the chapters already sent stay sent")
	no(bool(Timeline.new(_db(), {"main": {"picks": {"ch1": "a", "ch2": "b", "ch3": "a", "ch4": "a", "ch5": "b"}}}).send("main")["ok"]), "a finished timeline takes no more postcards")


# ---- T03 -----------------------------------------------------------------------------------------------------
func test_t03_revisiting_the_timeline_never_doubles_an_unlock() -> void:
	var t := _t()
	for cid in ["a", "a", "a", "a", "a"]:
		_send(t, "main", cid)
	eq((t.s["postcards"] as Array).size(), 5, "five postcards")
	eq(t.s["futures"], ["quiet"], "one future")
	eq(t.landmarks().size(), 5, "five landmarks restored")
	# the same "what if?" twice, sending the same postcards: nothing new the second time
	for run in 2:
		ok(bool(t.start_whatif(2)["ok"]), "what if, from chapter 3 (run %d)" % run)
		eq(t.picks("whatif"), {"ch1": "a", "ch2": "a"}, "starts from the clean checkpoint every time")
		for cid in ["b", "b", "b"]:
			var r := _send(t, "whatif", cid)
			if run == 1:
				no(bool(r["new_postcard"]), "run 2: the postcard is already collected")
		eq((t.s["postcards"] as Array).size(), 8, "run %d: eight postcards, not more" % run)
		eq(t.s["futures"], ["quiet", "between"], "run %d: two futures, each once" % run)
		t.end_whatif()
	eq(t.landmarks().size(), 5, "landmarks come only from your own timeline, never doubled")
	# the same future reached again on another path is not a new one
	t.start_whatif(0)
	for cid in ["a", "a", "a", "a", "b"]:
		_send(t, "whatif", cid)
	eq(t.s["futures"], ["quiet", "between"], "reaching a known future again adds nothing")


# ---- T04 -----------------------------------------------------------------------------------------------------
func test_t04_a_what_if_is_kept_apart_from_your_timeline() -> void:
	var t := _t()
	_send(t, "main", "a")
	_send(t, "main", "b")
	_send(t, "main", "a")
	t.draft("main", "b")
	var main_before: Dictionary = (t.b("main") as Dictionary).duplicate(true)
	no(bool(t.start_whatif(3)["ok"]), "no \"what if?\" of a chapter not yet lived")
	no(bool(t.start_whatif(-1)["ok"]), "or of nonsense")
	ok(bool(t.start_whatif(1)["ok"]), "what if, from chapter 2")
	eq(t.picks("whatif"), {"ch1": "a"}, "the checkpoint: your postcards before chapter 2, nothing after")
	eq(str(t.b("whatif")["draft"]), "", "with nothing picked")
	for cid in ["a", "b", "b", "a"]:
		_send(t, "whatif", cid)
	eq(t.b("main"), main_before, "your own timeline is untouched by everything sent in the what if")
	ne(t.town_of("whatif", 2000), t.town_of("main", 2000), "the two timelines' villages differ")
	t.end_whatif()
	no(t.in_whatif(), "closed")
	eq(t.b("main"), main_before, "and still untouched after closing it")
	no(bool(t.send("whatif")["ok"]), "nothing can be sent to a closed what if")
	# your own timeline goes on as if nothing happened
	ok(bool(t.send("main")["ok"]), "your picked postcard still sends")
	eq(t.picks("main"), {"ch1": "a", "ch2": "b", "ch3": "a", "ch4": "b"}, "your timeline, exactly")


# ---- T05 -----------------------------------------------------------------------------------------------------
func test_t05_every_postcard_visibly_changes_the_street() -> void:
	var t := _t()
	for i in t.chapters().size():
		var ch := t.chapter(i)
		var prop := str(ch["prop"])
		var base := {}
		for k in i:
			base[str(t.chapter(k)["id"])] = "a"
		var pa := base.duplicate()
		pa[str(ch["id"])] = "a"
		var pb := base.duplicate()
		pb[str(ch["id"])] = "b"
		eq(t.town(pa, int(ch["year"])), t.town(pb, int(ch["year"])), "%s: the street is the same in %d, before the postcard arrives" % [str(ch["id"]), int(ch["year"])])
		var next := t.next_year(i)
		ne(t.town(pa, next)[prop]["state"], t.town(pb, next)[prop]["state"], "%s: by %d the two postcards have made %s different" % [str(ch["id"]), next, prop])
		ne(t.town(pa, next)[prop]["state"], t.town(base, next)[prop]["state"], "%s: and different from the street with no postcard" % str(ch["id"]))
		# the street at the chapter's year and at the next differ exactly where the postcard reached
		var before := t.town(pa, int(ch["year"]))
		var after := t.town(pa, next)
		for p in t.story()["props"]:
			if str(p) != prop:
				eq(before[p], after[p], "%s: nothing else changes (%s)" % [str(ch["id"]), str(p)])
	# Nell grows up across the years
	eq(int(t.town({}, 1950)["nell_age"]), 8, "Nell is eight in 1950")
	eq(int(t.town({}, 2025)["nell_age"]), 83, "and eighty-three in 2025")


# ---- repair and random play --------------------------------------------------------------------------------------------
func test_a_damaged_save_is_repaired() -> void:
	var bad := {"junk": 1, "postcards": ["ch1a", "ch1a", "zz", 3, "ch3b"], "futures": ["busy", "nope"],
		"main": {"picks": {"ch1": "b", "ch2": "x", "ch3": "a"}, "draft": "q", "outcome": "ch3"},
		"whatif": {"from": 3, "picks": {"ch1": "a"}}}
	var t := Timeline.new(_db(), bad)
	eq(t.picks("main"), {"ch1": "b"}, "picks: only a run from the first chapter, each a real postcard")
	eq(str(t.b("main")["draft"]), "", "a nonsense draft is dropped")
	eq(t.pending_outcome("main"), "", "an outcome for a chapter not sent is dropped")
	no(t.in_whatif(), "a what if from a chapter not lived through is closed")
	eq(t.s["postcards"], ["ch1a", "ch3b", "ch1b"], "postcards: known, once, and every one on your timeline")
	eq(t.s["futures"], ["busy"], "futures: known only")
	no(t.s.has("junk"), "unknown keys dropped")
	var copy: Dictionary = t.s.duplicate(true)
	t.repair()
	eq(t.s, copy, "repair is stable")
	var mismatch := {"main": {"picks": {"ch1": "a", "ch2": "a"}}, "whatif": {"from": 1, "picks": {"ch1": "b"}}}
	no(Timeline.new(_db(), mismatch).in_whatif(), "a what if that doesn't start from your own checkpoint is closed")


func test_random_play_never_tangles_the_timelines() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1717
	for run in 30:
		var t := _t()
		var model := {}       # what your own timeline should be, from the main actions alone
		for k in 200:
			match rng.randi() % 7:
				0, 1:
					t.draft("main", "a" if rng.randf() < 0.5 else "b")
				2:
					var i := t.index("main")
					var cid := str(t.b("main")["draft"])
					if bool(t.send("main")["ok"]):
						model[str(t.chapter(i)["id"])] = cid
				3:
					t.start_whatif(rng.randi_range(-1, 5))
				4:
					t.draft("whatif", "a" if rng.randf() < 0.5 else "b")
					t.send("whatif")
				5:
					t.end_whatif()
				6:
					t.seen_outcome("main" if rng.randf() < 0.5 else "whatif")
			if t.picks("main") != model:
				fail("run %d: your timeline changed by something other than your own postcards at step %d" % [run, k])
				break
			if t.in_whatif():
				var from := int(t.b("whatif")["from"])
				for j in from:
					var id := str(t.chapter(j)["id"])
					if t.picks("whatif").get(id) != t.picks("main").get(id):
						fail("run %d: a what if lost its checkpoint" % run)
		var copy: Dictionary = t.s.duplicate(true)
		t.repair()
		eq(t.s, copy, "run %d: random play leaves a state repair doesn't need to touch" % run)
		var cards := t.s["postcards"] as Array
		var uniq := {}
		for c in cards:
			uniq[c] = true
		eq(uniq.size(), cards.size(), "run %d: no postcard collected twice" % run)
