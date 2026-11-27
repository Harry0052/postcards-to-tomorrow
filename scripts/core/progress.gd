class_name Progress
extends RefCounted
## SaveV1: what Postcards to Tomorrow keeps between sessions - your own
## timeline (every postcard sent, the one picked but not yet sent, an outcome
## not yet read - blueprint T02), a "what if?" timeline if one is open (kept
## apart from yours: T04), and the collections: postcards, futures reached
## (each once: T03).

const SAVE_VERSION := 1

const DEFAULTS := {
	"settings": {},
	# empty on purpose: the save store keeps an empty-default dictionary whole, and Timeline.repair()
	# checks every field of it (a listed key here would make the store drop every unlisted one)
	"timeline": {},
}


static func sanitize(d: Dictionary) -> void:
	if typeof(d.get("timeline")) != TYPE_DICTIONARY:
		d["timeline"] = {}
	var t := Timeline.new(GameData.db(), d["timeline"])
	if typeof(d.get("completed_level_ids")) == TYPE_ARRAY:
		for i in t.index("main"):
			var id := str(t.chapter(i)["id"])
			if not (d["completed_level_ids"] as Array).has(id):
				(d["completed_level_ids"] as Array).append(id)
	if typeof(d.get("unlocked_content_ids")) == TYPE_ARRAY:
		for k in (t.s["postcards"] as Array) + (t.s["futures"] as Array):
			if not (d["unlocked_content_ids"] as Array).has(str(k)):
				(d["unlocked_content_ids"] as Array).append(str(k))


static func timeline(d: Dictionary) -> Timeline:
	return Timeline.new(GameData.db(), d["timeline"])


static func has_played(d: Dictionary) -> bool:
	var t := timeline(d)
	return t.index("main") > 0 or not str(t.b("main")["draft"]).is_empty()
