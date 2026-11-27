extends Node
## Boot: load content and the save file, configure the UI kit, start the flow.

const HOW_TO_PLAY := "It is 1950, and the old postbox by the village green sends letters to tomorrow.\n\nEach chapter, something in the village is about to change. Read what is happening, then choose one of two postcards to send. Each postcard says which part of the village it could change - but not how.\n\nSend it, and watch the street move forward through the years to the next chapter. Compare the street before and after, and drag the date dial to see the village in any year to come.\n\nThere is no wrong choice and no game over. After five postcards the village reaches its future in 2025, shaped by everything you sent.\n\nIn the scrapbook, ask \"What if?\" of any chapter you have lived through: you can send the other postcard and follow where it leads, collecting postcards and futures - without changing your own timeline."


func _ready() -> void:
	GameData.load_all()
	Save.setup(Progress.DEFAULTS, Progress.SAVE_VERSION, Callable(), Progress.sanitize)
	var body: FontFile = load("res://assets/fonts/Nunito-Variable.ttf")
	var display: FontFile = load("res://assets/fonts/Lora-Variable.ttf")
	UI.configure(Pal.ui(), UI.weight(body, 600), UI.weight(body, 800), UI.weight(display, 700), 18.0)
	UI.text_scale = 1.15 if bool(Save.setting("large_text", false)) else 1.0
	App.set_meta("hand_font", load("res://assets/fonts/PatrickHand-Regular.ttf"))
	App.start(self, {
		"screens": {
			"home": load("res://scenes/home.tscn"),
			"village": load("res://scenes/village.tscn"),
			"writer": load("res://scenes/writer.tscn"),
			"outcome": load("res://scenes/outcome.tscn"),
			"preview": load("res://scenes/preview.tscn"),
			"scrapbook": load("res://scenes/scrapbook.tscn"),
			"history": load("res://scenes/history.tscn"),
		},
		"first": "home",
		"bg": Pal.PARCHMENT,
		"pause_modal": _pause_modal,
		"how_to_play": _how_to_play,
		"version": "Postcards to Tomorrow %s" % str(ProjectSettings.get_setting("application/config/version", "1.0.0")),
		"credits": "Postcards to Tomorrow\nGame design, story, code, art and sound are original to this project.\n\nFonts: Nunito, Lora and Patrick Hand, used under the SIL Open Font License 1.1.",
	})


func _how_to_play() -> void:
	App.push_modal(Panels.text_modal("How to play", HOW_TO_PLAY))


func _pause_modal() -> KitModal:
	var m := KitModal.new("Paused", true, 340.0)
	var l := UI.label("Time stands still. Your timeline is kept exactly as it is.", 15, Pal.INK_SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.add(l)
	m.add_button("Resume", "primary", "resume", Callable(), "play")
	m.add_action("Settings", "secondary", func() -> void: Panels.open_settings(), "gear")
	m.add_action("Save & go home", "ghost", func() -> void:
		if App.current != null and App.current.has_method("leave_to_home"):
			App.current.call("leave_to_home")
		else:
			App.go("home", {}), "home", "PauseHome")
	return m
