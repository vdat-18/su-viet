extends Control
## Hub for the side activities, so the title screen stays short.

var args: Dictionary = {}


func _ready() -> void:
	var back := str(args.get("back", "menu"))
	var body := UI.page(self, Loc.t("hub_title"), back)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 20)
	grid.add_theme_constant_override("v_separation", 18)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(grid)
	for it in [
		["hub_album", "album"], ["explore_map_btn", "vnmap"],
		["explore_games_btn", "minigames"], ["explore_people_btn", "people"],
		["btn_order", "order"], ["btn_vocab", "vocab"],
		["hub_endless", "endless"], ["nb_btn", "notebook"],
		["g2_title", "minigames2"], ["cert_title", "certificate"],
	]:
		var route: String = it[1]
		grid.add_child(UI.button(Loc.t(it[0]), func(): Fx.goto(route, {"back": "explore"}), Vector2(420, 96)))
