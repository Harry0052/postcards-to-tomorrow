extends SceneTree
## Content report: the whole story checked. For each chapter: both postcards
## say the same thing about what they could change, that is exactly what
## differs between their futures, and the street before the postcard arrives
## is the same either way. Then all 32 paths through the story: every one
## reaches an ending, each ending is reachable, and how many paths lead to
## each.
##   godot --headless --path . --script res://tools/story_report.gd
## Writes docs/story_report.txt.

var _out: PackedStringArray = []


func _initialize() -> void:
	GameData.load_all()
	var db := GameData.db()
	var t := Timeline.new(db, {})
	var ok := true
	_say("Postcards to Tomorrow content report: the whole story.")
	_say("")
	for i in t.chapters().size():
		var ch := t.chapter(i)
		var base := {}
		for k in i:
			base[str(t.chapter(k)["id"])] = "a"
		var pa := base.duplicate()
		pa[str(ch["id"])] = "a"
		var pb := base.duplicate()
		pb[str(ch["id"])] = "b"
		var differ: PackedStringArray = []
		var ta := t.town(pa, t.end_year())
		var tb := t.town(pb, t.end_year())
		for prop in t.story()["props"]:
			if ta[prop] != tb[prop]:
				differ.append(str(prop))
		var same_before := t.town(pa, int(ch["year"])) == t.town(pb, int(ch["year"]))
		var honest := Array(differ) == t.could_change(i)
		var good := honest and same_before
		if not good:
			ok = false
		_say("  %d %-13s %s  hint: \"%s\" (same on both postcards); futures differ in: %s; same street before: %s; A -> %s, B -> %s" % [
			int(ch["year"]), str(ch["title"]), "OK  " if good else "FAIL", t.hint_text(i), ", ".join(differ), "yes" if same_before else "NO",
			str(ch["choices"][0]["state"]), str(ch["choices"][1]["state"])])
	_say("")
	var counts := {}
	for n in 32:
		var p := {}
		for i in 5:
			p[str(t.chapter(i)["id"])] = "a" if (n >> i) & 1 == 0 else "b"
		var e := t.ending(p)
		if e.is_empty():
			ok = false
			continue
		counts[str(e["id"])] = int(counts.get(str(e["id"]), 0)) + 1
	for e in t.story()["endings"]:
		var c := int(counts.get(str(e["id"]), 0))
		if c == 0:
			ok = false
		_say("  Future \"%s\": reached by %d of the 32 paths" % [str(e["title"]), c])
	_say("")
	_say("RESULT: %s" % ("every postcard says truthfully what it could change, without giving it away, and every path reaches a future" if ok else "the story needs work"))
	var f := FileAccess.open("res://docs/story_report.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out) + "\n")
	f.close()
	quit(0 if ok else 1)


func _say(line: String) -> void:
	_out.append(line)
	print(line)
