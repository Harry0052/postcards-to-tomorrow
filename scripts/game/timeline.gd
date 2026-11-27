class_name Timeline
extends RefCounted
## The story's rules. A timeline is the postcards sent so far, one per
## chapter, in order. Your own timeline ("main") is only ever written
## forwards, one postcard per chapter (blueprint T02: what you chose is
## kept). From the scrapbook you can ask "what if?" of any chapter you have
## lived through: that starts a separate timeline from a clean checkpoint -
## your postcards before that chapter - and nothing done in it ever touches
## your own (T04). Postcards sent and futures reached in either are collected
## once each, however often you revisit (T03).
## The town at any year is worked out from a timeline's postcards (T05), and
## each postcard says which landmark it could change - the same for both
## postcards of a chapter, so it never gives the answer away (T01).

const BRANCHES := ["main", "whatif"]

var db: Dictionary
var s: Dictionary
var events: Array[Dictionary] = []


func _init(p_db: Dictionary, state: Dictionary) -> void:
	db = p_db
	s = state
	repair()
	events.clear()


# ---- content -----------------------------------------------------------------------------------------
func story() -> Dictionary:
	return db["story"]


func chapters() -> Array:
	return story()["chapters"]


func chapter(i: int) -> Dictionary:
	return chapters()[i] if i >= 0 and i < chapters().size() else {}


func chapter_index(id: String) -> int:
	for i in chapters().size():
		if str(chapters()[i]["id"]) == id:
			return i
	return -1


func choice(i: int, cid: String) -> Dictionary:
	for c in chapter(i).get("choices", []):
		if str(c["id"]) == cid:
			return c
	return {}


func other(cid: String) -> String:
	return "b" if cid == "a" else "a"


func prop_def(prop: String) -> Dictionary:
	return story()["props"].get(prop, {})


func start_year() -> int:
	return int(story()["start_year"])


func end_year() -> int:
	return int(story()["end_year"])


## The year after a chapter: when the next chapter happens (or the end of the story).
func next_year(i: int) -> int:
	return int(chapter(i + 1)["year"]) if i + 1 < chapters().size() else end_year()


static func postcard_id(chapter_id: String, cid: String) -> String:
	return "%s%s" % [chapter_id, cid]


# ---- branches ------------------------------------------------------------------------------------------
func b(branch: String) -> Dictionary:
	return s[branch]


func picks(branch: String) -> Dictionary:
	return b(branch).get("picks", {})


func in_whatif() -> bool:
	return not (s["whatif"] as Dictionary).is_empty()


## The chapter a timeline is on: how many chapters it has sent a postcard for.
func index(branch: String) -> int:
	if branch == "whatif" and not in_whatif():
		return -1
	var p := picks(branch)
	var n := 0
	while n < chapters().size() and p.has(str(chapters()[n]["id"])):
		n += 1
	return n


func done(branch: String) -> bool:
	return index(branch) >= chapters().size()


## Picks a postcard (not yet sent). Kept with the timeline, so it is still picked after a restart.
func draft(branch: String, cid: String) -> Dictionary:
	if branch == "whatif" and not in_whatif():
		return _no("none", "")
	if done(branch):
		return _no("done", "Every postcard on this timeline has been sent.")
	if choice(index(branch), cid).is_empty():
		return _no("unknown", "")
	b(branch)["draft"] = cid
	return {"ok": true}


## Sends the picked postcard: the chapter's choice is made, for good, on this timeline.
func send(branch: String) -> Dictionary:
	if branch == "whatif" and not in_whatif():
		return _no("none", "There is no other timeline open.")
	if done(branch):
		return _no("done", "Every postcard on this timeline has been sent.")
	var i := index(branch)
	var cid := str(b(branch).get("draft", ""))
	if choice(i, cid).is_empty():
		return _no("nothing", "Choose one of the two postcards first.")
	var ch := chapter(i)
	(b(branch)["picks"] as Dictionary)[str(ch["id"])] = cid
	b(branch)["draft"] = ""
	b(branch)["outcome"] = str(ch["id"])
	var pid := postcard_id(str(ch["id"]), cid)
	var new_card := not (s["postcards"] as Array).has(pid)
	if new_card:
		(s["postcards"] as Array).append(pid)
	var out := {"ok": true, "chapter": i, "choice": cid, "new_postcard": new_card, "ending": ""}
	events.append({"type": "sent", "branch": branch, "chapter": i, "choice": cid})
	if done(branch):
		var e := ending(picks(branch))
		out["ending"] = str(e["id"])
		out["new_future"] = not (s["futures"] as Array).has(str(e["id"]))
		if bool(out["new_future"]):
			(s["futures"] as Array).append(str(e["id"]))
		events.append({"type": "ending", "branch": branch, "ending": str(e["id"])})
	return out


## The outcome of the last postcard sent has been read.
func seen_outcome(branch: String) -> void:
	if branch == "main" or in_whatif():
		b(branch)["outcome"] = ""


func pending_outcome(branch: String) -> String:
	if branch == "whatif" and not in_whatif():
		return ""
	return str(b(branch).get("outcome", ""))


## Opens "what if?" at a chapter already lived through, from a clean checkpoint: your own postcards
## before that chapter, and nothing after. Your own timeline is never touched (T04).
func start_whatif(i: int) -> Dictionary:
	if i < 0 or i >= index("main"):
		return _no("not_yet", "You can only ask \"what if?\" of a chapter you have already lived through.")
	var p := {}
	for k in i:
		var id := str(chapters()[k]["id"])
		p[id] = str(picks("main")[id])
	s["whatif"] = {"from": i, "picks": p, "draft": "", "outcome": ""}
	events.append({"type": "whatif", "from": i})
	return {"ok": true}


func end_whatif() -> void:
	s["whatif"] = {}


# ---- the town at any year ---------------------------------------------------------------------------------------
## Every landmark's state at a year, from a timeline's postcards: what was chosen and since when.
## A landmark whose chapter hasn't been decided (or hasn't happened yet that year) keeps its old state.
func town(p: Dictionary, year: int) -> Dictionary:
	var out := {}
	for i in chapters().size():
		var ch := chapter(i)
		var prop := str(ch["prop"])
		var id := str(ch["id"])
		if p.has(id) and year > int(ch["year"]):
			out[prop] = {"state": str(choice(i, str(p[id]))["state"]), "since": int(ch["year"])}
		else:
			out[prop] = {"state": str(prop_def(prop)["default"]), "since": start_year()}
	out["year"] = year
	out["nell_age"] = year - int(story()["nell"]["born"])
	return out


func town_of(branch: String, year: int) -> Dictionary:
	return town(picks(branch), year)


## What a postcard could change, named without saying how (T01): the chapter's landmark.
func could_change(i: int) -> Array:
	return [str(chapter(i)["prop"])]


func hint_text(i: int) -> String:
	var names: PackedStringArray = []
	for p in could_change(i):
		names.append(str(prop_def(str(p))["name"]))
	return "Could change: %s" % ", ".join(names)


# ---- endings ---------------------------------------------------------------------------------------------------
func old_count(p: Dictionary) -> int:
	var n := 0
	for i in chapters().size():
		var id := str(chapter(i)["id"])
		if p.has(id) and bool(choice(i, str(p[id])).get("old", false)):
			n += 1
	return n


## The ending a complete timeline reaches: by how many postcards kept the old ways.
func ending(p: Dictionary) -> Dictionary:
	var n := old_count(p)
	var best: Dictionary = {}
	for e in story()["endings"]:
		if n >= int(e["min_old"]) and (best.is_empty() or int(e["min_old"]) > int(best["min_old"])):
			best = e
	return best


func epilogue(p: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for i in chapters().size():
		var id := str(chapter(i)["id"])
		if p.has(id):
			out.append(str(choice(i, str(p[id]))["epilogue"]))
	return out


func ending_def(id: String) -> Dictionary:
	for e in story()["endings"]:
		if str(e["id"]) == id:
			return e
	return {}


## Landmarks restored: one for each chapter lived through on your own timeline.
func landmarks() -> Array:
	var out: Array = []
	for i in index("main"):
		out.append(str(chapter(i)["prop"]))
	return out


# ---- repair -----------------------------------------------------------------------------------------------------
func repair() -> void:
	s["started"] = true
	s["main"] = _repair_branch(s.get("main"), false)
	s["whatif"] = _repair_branch(s.get("whatif"), true)
	# a "what if?" must start from your own timeline's checkpoint: a chapter you lived through, with your postcards before it
	if in_whatif():
		var from := int(s["whatif"]["from"])
		var ok := from < index("main")
		for k in from:
			var id := str(chapter(k)["id"])
			if str(picks("whatif").get(id, "")) != str(picks("main").get(id, "")):
				ok = false
		if not ok:
			s["whatif"] = {}
	var pids: Array = []
	for ch in chapters():
		for c in ch["choices"]:
			pids.append(postcard_id(str(ch["id"]), str(c["id"])))
	s["postcards"] = _clean(s.get("postcards"), pids)
	# every postcard on your own timeline is in the collection (a damaged save can't lose one)
	for id in picks("main"):
		var pid := postcard_id(str(id), str(picks("main")[id]))
		if not (s["postcards"] as Array).has(pid):
			(s["postcards"] as Array).append(pid)
	var eids: Array = []
	for e in story()["endings"]:
		eids.append(str(e["id"]))
	s["futures"] = _clean(s.get("futures"), eids)
	if done("main") and not (s["futures"] as Array).has(str(ending(picks("main"))["id"])):
		(s["futures"] as Array).append(str(ending(picks("main"))["id"]))
	var told_ok: Array = ["intro", "finale"]
	for ch in chapters():
		told_ok.append(str(ch["id"]))
	s["told"] = _clean(s.get("told"), told_ok)
	for k in s.keys():
		if not ["started", "main", "whatif", "postcards", "futures", "told"].has(k):
			s.erase(k)


func _repair_branch(v: Variant, is_whatif: bool) -> Dictionary:
	var d: Dictionary = v if typeof(v) == TYPE_DICTIONARY else {}
	if is_whatif and d.is_empty():
		return {}
	# picks: only a run of chapters from the first, each a real postcard
	var raw: Dictionary = d.get("picks", {}) if typeof(d.get("picks")) == TYPE_DICTIONARY else {}
	var p := {}
	for i in chapters().size():
		var id := str(chapter(i)["id"])
		if raw.has(id) and typeof(raw[id]) == TYPE_STRING and not choice(i, str(raw[id])).is_empty():
			p[id] = str(raw[id])
		else:
			break
	var out := {"picks": p, "draft": "", "outcome": ""}
	var n := p.size()
	if n < chapters().size() and typeof(d.get("draft")) == TYPE_STRING and not choice(n, str(d["draft"])).is_empty():
		out["draft"] = str(d["draft"])
	if typeof(d.get("outcome")) == TYPE_STRING and n > 0 and str(d["outcome"]) == str(chapter(n - 1)["id"]):
		out["outcome"] = str(d["outcome"])
	if is_whatif:
		var from := int(_num(d.get("from"), -1.0))
		if from < 0 or from >= chapters().size() or from > n:
			return {}
		out["from"] = from
	return out


static func _clean(v: Variant, known: Array) -> Array:
	var out: Array = v if typeof(v) == TYPE_ARRAY else []
	var seen := {}
	for item in out.duplicate():
		if typeof(item) != TYPE_STRING or not known.has(str(item)) or seen.has(str(item)):
			out.erase(item)
		else:
			seen[str(item)] = true
	return out


static func _num(v: Variant, fallback: float) -> float:
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return float(v) if is_finite(float(v)) else fallback
	return fallback


func _no(why: String, text: String) -> Dictionary:
	return {"ok": false, "why": why, "text": text}
