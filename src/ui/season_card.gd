extends RefCounted
## Menu card for the current / upcoming holiday (see core/seasons.gd). Static helper, no class_name:
##   const SeasonCard = preload("res://src/ui/season_card.gd")
##   var c := SeasonCard.make()   # null when no holiday is today or within 3 days
##   if c: right.add_child(c)

const Seasons := preload("res://src/core/seasons.gd")
const Today := preload("res://src/core/today.gd")


static func make(date: Dictionary = {}) -> Control:
	var dt: Dictionary = date if not date.is_empty() else Today.today_date()
	var a := Seasons.active(dt)
	if a.is_empty():
		return null
	var soon := bool(a["soon"])
	var head := Loc.t("se_card_head_soon" if soon else "se_card_head_now")
	if soon:
		var n := int(a["days_to"])
		head += " (" + (Loc.t("se_soon_tomorrow") if n == 1 else Loc.t("se_soon_days") % n) + ")"
	elif Seasons.is_done(str(a["id"]), int(a["year"])):
		head += " (" + Loc.t("se_done_tag") + ")"
	var b := UI.button("%s\n%s" % [head, Loc.pick(a["title"])], func(): Fx.goto("season", {"back": "menu", "id": str(a["id"]), "year": int(a["year"]), "soon": soon}), Vector2(330, 64))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_theme_font_size_override("font_size", UI.fs(17))
	return b
