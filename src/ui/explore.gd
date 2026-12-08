extends Control
## Hub for everything beyond "play". Grouped so no screen has a wall of buttons.

var args: Dictionary = {}

const SECTIONS := [
	["hub_learn", [["btn_codex", "codex"], ["btn_review", "review"], ["btn_tutor", "tutor"], ["nb_btn", "notebook"], ["btn_vocab", "vocab"], ["gl_title", "glossary"], ["ws_title", "worksheet"], ["exm_title", "exam"], ["dyn_title", "dynasties"]]],
	["hub_play", [["explore_games_btn", "minigames"], ["g2_title", "minigames2"], ["btn_order", "order"], ["hub_endless", "endless"], ["cr_title", "crossroads"], ["duel_title", "duel"], ["cq_title", "classquiz"], ["fc_title", "factcheck"]]],
	["hub_discover", [["hub_album", "album"], ["explore_map_btn", "vnmap"], ["explore_people_btn", "people"], ["cert_title", "certificate"], ["yl_title", "yearline"], ["td_title", "today"]]],
]


func _ready() -> void:
	var back := str(args.get("back", "menu"))
	var body := UI.page(self, Loc.t("hub_title"), back)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	scroll.add_child(col)
	for sec in SECTIONS:
		var head := UI.label(Loc.t(sec[0]), 26, UI.RED, HORIZONTAL_ALIGNMENT_LEFT, false)
		col.add_child(head)
		var grid := GridContainer.new()
		grid.columns = 4
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 10)
		col.add_child(grid)
		for it in sec[1]:
			var route: String = it[1]
			var b := UI.button(Loc.t(it[0]), func(): Fx.goto(route, {"back": "explore"}), Vector2(0, 58))
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(b)
		var sp := Control.new()
		sp.custom_minimum_size = Vector2(0, 4)
		col.add_child(sp)
