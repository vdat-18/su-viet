# Godot 4.7 polished 2D UI (code-built, GL Compatibility, canvas_items 1280x720, single-threaded web) and free icon sets

Research date: 2026-12-08. Code snippets under "Inferences" are written from API knowledge plus the cited docs; they were not run.

## 1. StyleBoxTexture 9-slice, theme type variations, procedural textures, shadows

### Takeaway
Build one Theme in code, use type variations for button/panel kinds, and use StyleBoxFlat (built-in shadow, rounded or bevelled corners) by default; use StyleBoxTexture only for textured parchment or wood frames.

### Cited Findings
- StyleBoxTexture: `texture_margin_left/right/top/bottom` define the 3x3 borders (`set_texture_margin_all()`); if content margins are negative they fall back to the texture margins — [StyleBoxTexture](https://docs.godotengine.org/en/stable/classes/class_styleboxtexture.html)
- Also: `axis_stretch_horizontal/vertical` (STRETCH, TILE, TILE_FIT), `expand_margin_*`, `region_rect` (atlas sub-region), `draw_center`, `modulate_color` — [StyleBoxTexture](https://docs.godotengine.org/en/stable/classes/class_styleboxtexture.html)
- StyleBoxFlat shadows: `shadow_size` (default 0 = none), `shadow_color` (default black 60%), `shadow_offset` — [StyleBoxFlat](https://docs.godotengine.org/en/stable/classes/class_styleboxflat.html)
- `corner_detail`: suggested 4-5 for radius under 10, 8-12 under 30; value 1 gives bevelled corners (disable anti_aliasing then for crisper result) — [StyleBoxFlat](https://docs.godotengine.org/en/stable/classes/class_styleboxflat.html)
- Expand margins draw outside the rect but do not enlarge the clickable area — [StyleBoxFlat](https://docs.godotengine.org/en/stable/classes/class_styleboxflat.html)
- A type variation extends a base type, overrides some items, inherits the rest, and can chain — [Theme type variations](https://docs.godotengine.org/en/stable/tutorials/ui/gui_theme_type_variations.html)
- `theme_type_variation` gets highest lookup priority, with class-name fallback still applying — [Control](https://docs.godotengine.org/en/stable/classes/class_control.html)

### Inferences
```gdscript
var t := Theme.new()
var sb := StyleBoxFlat.new()
sb.bg_color = Color("#8a2d1c")
sb.set_corner_radius_all(14)
sb.set_border_width_all(3)
sb.border_color = Color("#e9c46a")
sb.shadow_size = 6
sb.shadow_offset = Vector2(0, 4)
sb.shadow_color = Color(0, 0, 0, 0.35)
sb.set_content_margin_all(14)

t.set_type_variation(&"PrimaryButton", &"Button")
t.set_stylebox(&"normal", &"PrimaryButton", sb)
var pressed := sb.duplicate() as StyleBoxFlat
pressed.shadow_size = 2
pressed.shadow_offset = Vector2(0, 1)
t.set_stylebox(&"pressed", &"PrimaryButton", pressed)
# also set hover, disabled, focus
root_control.theme = t              # inherited by children
button.theme_type_variation = &"PrimaryButton"

var st := StyleBoxTexture.new()
st.texture = preload("res://assets/ui/parchment.png")
st.set_texture_margin_all(24)
st.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
st.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
st.set_content_margin_all(28)

# procedural gradient
var g := Gradient.new()
g.set_color(0, Color("#f6e7c1")); g.set_color(1, Color("#d9b779"))
var gt := GradientTexture2D.new()
gt.gradient = g; gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1)

# procedural grain: do once at startup and cache
var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
var rng := RandomNumberGenerator.new(); rng.seed = 1
for y in 64:
    for x in 64:
        var v := rng.randf_range(-0.03, 0.03)
        img.set_pixel(x, y, Color(0.93 + v, 0.85 + v, 0.66 + v))
var tex := ImageTexture.create_from_image(img)
```
- Keep procedural images small (tiled) because single-threaded web runs this on the main thread.
- StyleBox shadows avoid custom shaders, which suits the Compatibility renderer.
- Switching states only changes the stylebox; keep content margins equal across states (or shift deliberately by a few px) to avoid layout jumps.

### Gaps
- The type-variation tutorial covers only the editor; `Theme.set_type_variation()` usage is from API knowledge, not fetched.
- No source fetched for GradientTexture2D / ImageTexture APIs.

## 2. Tween patterns for press/hover/transitions

### Takeaway
Godot 4.7 adds Control "offset transforms", which let you animate position/scale/rotation of a control inside a Container without breaking layout; use them instead of tweening `scale`/`position`.

### Cited Findings
- 4.7 highlights Control offset transforms: translate, rotate or scale a Control without affecting the rest of the container — [Godot 4.7 release](https://godotengine.org/releases/4.7/)
- Properties: `offset_transform_enabled`, `_position`, `_position_ratio`, `_rotation`, `_scale`, `_pivot`, `_pivot_ratio` (default 0.5,0.5), `_visual_only` (default true: input rect is not moved) — [Control](https://docs.godotengine.org/en/stable/classes/class_control.html)
- Classic `scale` on a Container child gets reset to (1,1) (docs suggest awaiting a frame at instantiation) — [Control](https://docs.godotengine.org/en/stable/classes/class_control.html)
- `pivot_offset_ratio = Vector2(0.5, 0.5)` pivots around the centre; default pivot is top-left — [Control](https://docs.godotengine.org/en/stable/classes/class_control.html)
- Tweens must be created with `create_tween()`; they are not reusable; two tweens on one property conflict and the last created wins; `bind_node` tweens die with the node — [Tween](https://docs.godotengine.org/en/stable/classes/class_tween.html)
- Default transition is LINEAR, ease IN_OUT; default pause mode follows the bound node — [Tween](https://docs.godotengine.org/en/stable/classes/class_tween.html)
- A forum thread reports jitter when changing transforms on 4.7.0/4.7.1 (surfaced by search; not read in full) — [Forum](https://forum.godotengine.org/t/jitter-when-changing-transform/141838)

### Inferences
```gdscript
static func juice(b: BaseButton) -> void:
    b.offset_transform_enabled = true   # pivot ratio already 0.5,0.5
    var go := func(s: float, d: float) -> void:
        if b.has_meta(&"tw"):
            (b.get_meta(&"tw") as Tween).kill()
        var tw := b.create_tween()
        tw.tween_property(b, "offset_transform_scale", Vector2(s, s), d)\
            .set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
        b.set_meta(&"tw", tw)
    b.mouse_entered.connect(func(): if not b.disabled: go.call(1.05, 0.12))
    b.mouse_exited.connect(func(): go.call(1.0, 0.12))
    b.button_down.connect(func(): go.call(0.94, 0.06))
    b.button_up.connect(func(): go.call(1.0, 0.18))

func transition(old: Control, new: Control) -> void:
    new.modulate.a = 0.0
    new.offset_transform_enabled = true
    new.offset_transform_position = Vector2(40, 0)
    var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tw.tween_property(new, "modulate:a", 1.0, 0.25)
    tw.tween_property(new, "offset_transform_position", Vector2.ZERO, 0.25)
    if old:
        tw.tween_property(old, "modulate:a", 0.0, 0.18)
        tw.chain().tween_callback(old.queue_free)
```
- On touch there is no real hover, and an emulated mouse can leave a control looking hovered; keep the press animation as the primary feedback and gate hover scaling on `not DisplayServer.is_touchscreen_available()` if it sticks.
- Block input on the outgoing screen during transitions (a full-rect Control with MOUSE_FILTER_STOP) to prevent double taps.
- If the game changes `Engine.time_scale` (slow-mo or fast battles), add `set_ignore_time_scale(true)` to UI tweens.

### Gaps
- No measured data on offset-transform performance in web builds.

## 3. Fonts

### Takeaway
Bundle a TTF/OTF with full Vietnamese coverage (do not rely on system fonts on web), use FontVariation for weights, and keep default grayscale rasterisation rather than MSDF for small body text.

### Cited Findings
- FontVariation: variable axes (weight etc.), embolden (0.5-1.2 recommended), faux italic, extra spacing, OpenType features — [Using fonts](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_fonts.html)
- Fallbacks cover other character sets, emoji and icon fonts; icon-font ligatures do not work through fallbacks — [Using fonts](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_fonts.html)
- SystemFont is listed for Windows, macOS, Linux, Android, iOS; web is not listed — [Using fonts](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_fonts.html)
- MSDF: crisp at any size, less stutter at large sizes; but higher base GPU cost (low-end mobile), less clear small text (no hinting), self-intersecting outlines break; set MSDF pixel range at least 2x outline size — [Using fonts](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_fonts.html)
- Import defaults: grayscale antialiasing (recommended for games), Light hinting, subpixel positioning Auto, mipmaps off — [Using fonts](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_fonts.html)
- Emoji: CBDT/CBLC and SVG fonts supported, COLR/CPAL not; emoji fonts are large — [Using fonts](https://docs.godotengine.org/en/stable/tutorials/ui/gui_using_fonts.html)

### Inferences
```gdscript
var base: FontFile = preload("res://assets/fonts/BeVietnamPro-Regular.ttf") # example choice
var bold := FontVariation.new()
bold.base_font = base               # or load a real Bold file (better than embolden)
bold.variation_embolden = 0.8
base.fallbacks = [preload("res://assets/fonts/fallback.ttf")]
theme.default_font = base
theme.default_font_size = 22
theme.set_font(&"font", &"TitleLabel", bold)
# variable font weight:
# fv.variation_opentype = { TextServerManager.get_primary_interface().name_to_tag("wght"): 700 }
```
- Emoji used in UI strings will likely show as tofu on web unless an emoji font is bundled; replace them with SVG icons.
- Test stacked diacritics (e.g. "Ệ", "ễ") for clipping; use FontVariation top/bottom spacing if needed.
- With canvas_items stretch, dynamic fonts are oversampled to the window scale, so MSDF is mainly useful for large titles that are scale-animated.

### Gaps
- Vietnamese coverage and licence of specific fonts (e.g. Be Vietnam Pro) were not verified here.
- No web-specific font caveats page found.

## 4. SVG icons, touch, safe areas

### Takeaway
Import SVGs as DPITexture so they stay sharp under canvas_items scaling; safe areas on web are not provided by Godot and need CSS/JavaScript or generous margins.

### Cited Findings
- SVGs are rasterised at import by default (ThorVG, limited feature support); text must be converted to paths; SVG can alternatively be imported as DPITexture which re-rasterises at runtime scales; `SVG > Scale` sets size — [Importing images](https://docs.godotengine.org/en/stable/tutorials/assets_pipeline/importing_images.html)
- DPITexture is marked experimental; has `create_from_string(source, scale, saturation, color_map)`, `base_scale`, `color_map`, `saturation`; works with canvas_items — [DPITexture](https://docs.godotengine.org/en/stable/classes/class_dpitexture.html)
- Defaults: `emulate_mouse_from_touch` true, `emulate_touch_from_mouse` false, `gui/common/default_scroll_deadzone` 0, stretch aspect "keep" — [ProjectSettings](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html)
- Touchscreen and virtual keyboard features are listed as supported on Web — [DisplayServer](https://docs.godotengine.org/en/stable/classes/class_displayserver.html)
- `get_display_safe_area()` is implemented only on Android, iOS, macOS (others return usable screen rect); `get_display_cutouts()` only Android and macOS — [DisplayServer.xml](https://raw.githubusercontent.com/godotengine/godot/master/doc/classes/DisplayServer.xml) (master branch)
- On iOS browsers, `env(safe-area-inset-*)` are 0 unless the viewport meta has `viewport-fit=cover` — [Flutter note](https://docs.flutter.dev/release/breaking-changes/viewport-fit-cover-safe-area)
- Web: Compatibility renderer only (WebGL 2); single-threaded is default and needs no cross-origin isolation headers; Safari has more WebGL 2 issues; audio and fullscreen need a user gesture (call from `_input`/`_unhandled_input`); default Sample audio playback lacks effects — [Exporting for Web](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_web.html)

### Inferences
```gdscript
# white source SVG, tint at runtime
button.icon = preload("res://assets/icons/star.svg")
button.expand_icon = true
button.add_theme_constant_override(&"icon_max_width", 32)
button.add_theme_color_override(&"icon_normal_color", Color("#e9c46a"))
```
- Tinting by modulate multiplies colours, so source icons should be white. Lucide/Tabler use `stroke="currentColor"`; edit that to `#fff` before import. game-icons URL with `ffffff/000000` gives white glyph on black background: choose a transparent background on the site, or delete the background path.
- Without DPITexture, set `SVG > Scale` about 2x the display size and enable mipmaps if icons shimmer.
- Touch targets: at 1280x720 base on a phone in landscape (about 360-400 CSS px tall) the UI is scaled to roughly 0.5-0.55, so make primary buttons at least 80-96 base px tall.
- Handle Button signals (works for mouse and emulated touch). Do not handle both InputEventScreenTouch and InputEventMouseButton for the same action. Emulated mouse is single-pointer, so multi-touch gestures need ScreenTouch/ScreenDrag.
- For ScrollContainer lists with buttons, set a deadzone (about 12-24) and use MOUSE_FILTER_PASS on children so drag scrolls.
- Consider `stretch/aspect = "expand"` with anchored layouts to fill tall/wide phones instead of letterboxing.
- Web safe area option: add `viewport-fit=cover` in a custom HTML shell and read CSS variables with `JavaScriptBridge.eval(...)`, converting CSS px to viewport units; simpler option: omit viewport-fit=cover (browser keeps content out of the notch) and keep a 24-32 px margin.

### Gaps
- No Godot-specific source on web safe areas; the JavaScriptBridge approach is unverified.
- ProjectSettings description texts were not retrieved (defaults only).
- Virtual keyboard behaviour for LineEdit on mobile web was not researched in depth.

## 5. Icon sets (CC0 / MIT / ISC / CC BY)

### Takeaway
game-icons.net (CC BY 3.0) best fits a Vietnamese history game (solid glyphs, includes spears); Lucide (ISC) or Tabler (MIT) suit plain UI controls but have no spear. All URLs listed below returned HTTP 200 on 2026-12-08 (header check only, nothing downloaded).

### Cited Findings
- game-icons: "Icons provided under the Creative Commons 3.0 BY or CC0 if mentioned below"; credit "Icons made by {author}"; CC0 contributors are Viscious Speed and Zeromancer — [license.txt](https://raw.githubusercontent.com/game-icons/icons/master/license.txt)
- For video games, credit can go in a menu — [game-icons FAQ](https://game-icons.net/faq.html)
- Lucide: ISC (keep copyright and permission notice in copies); Feather-derived icons are MIT (c) Cole Bemis — [Lucide licence](https://lucide.dev/license)
- Tabler: MIT, "Copyright (c) 2020-2026 Paweł Kuna", notice must be included in copies — [Tabler LICENSE](https://raw.githubusercontent.com/tabler/tabler-icons/main/LICENSE)
- Kenney Game Icons: CC0, 105 assets; the page does not state file formats — [Kenney](https://kenney.nl/assets/game-icons)

#### game-icons.net (CC BY 3.0; white-on-black variant shown)
| Use | Author | URL |
|---|---|---|
| star | Delapouite | https://game-icons.net/icons/ffffff/000000/1x1/delapouite/round-star.svg |
| shield | sbed | https://game-icons.net/icons/ffffff/000000/1x1/sbed/shield.svg |
| shield (alt) | Lorc | https://game-icons.net/icons/ffffff/000000/1x1/lorc/checked-shield.svg |
| sword | Lorc | https://game-icons.net/icons/ffffff/000000/1x1/lorc/broadsword.svg |
| spear | Lorc | https://game-icons.net/icons/ffffff/000000/1x1/lorc/spears.svg |
| spear (alt) | Lorc | https://game-icons.net/icons/ffffff/000000/1x1/lorc/barbed-spear.svg |
| heart | Skoll | https://game-icons.net/icons/ffffff/000000/1x1/skoll/hearts.svg |
| scroll | Lorc | https://game-icons.net/icons/ffffff/000000/1x1/lorc/scroll-unfurled.svg |
| gear | Lorc | https://game-icons.net/icons/ffffff/000000/1x1/lorc/cog.svg |
| book | Lorc | https://game-icons.net/icons/ffffff/000000/1x1/lorc/open-book.svg |
| lock | Lorc | https://game-icons.net/icons/ffffff/000000/1x1/lorc/padlock.svg |
| play | Guard13007 | https://game-icons.net/icons/ffffff/000000/1x1/guard13007/play-button.svg |
| back | Lorc | https://game-icons.net/icons/ffffff/000000/1x1/lorc/return-arrow.svg |

Raw repo mirror (checked for most of the above): `https://raw.githubusercontent.com/game-icons/icons/master/{author}/{name}.svg`

Suggested credit line: "Icons made by Lorc, Delapouite, Sbed, Skoll, Guard13007 — game-icons.net — CC BY 3.0 (https://creativecommons.org/licenses/by/3.0/). Colours modified."

#### Lucide (ISC/MIT)
Base: `https://raw.githubusercontent.com/lucide-icons/lucide/main/icons/`
Files: `star.svg`, `shield.svg`, `sword.svg`, `swords.svg`, `heart.svg`, `scroll.svg`, `scroll-text.svg`, `settings.svg`, `book-open.svg`, `lock.svg`, `play.svg`, `arrow-left.svg` (no `spear.svg`).
Example: https://raw.githubusercontent.com/lucide-icons/lucide/main/icons/star.svg

#### Tabler (MIT)
Base outline: `https://raw.githubusercontent.com/tabler/tabler-icons/main/icons/outline/`
Files: `star.svg`, `shield.svg`, `sword.svg`, `heart.svg`, `script.svg` (scroll), `settings.svg`, `book.svg`, `lock.svg`, `player-play.svg`, `arrow-left.svg` (no `spear.svg`).
Filled: `https://raw.githubusercontent.com/tabler/tabler-icons/main/icons/filled/` with `star`, `shield`, `heart`, `settings`, `book`, `lock`, `player-play` (.svg).
Example: https://raw.githubusercontent.com/tabler/tabler-icons/main/icons/filled/star.svg

### Inferences
- Pick one family for visual consistency: game-icons for everything, or Tabler filled for UI controls plus game-icons for weapons.
- Ship an in-game credits screen and a licence file listing the MIT/ISC notices if those sets are used.
- game-icons glyphs depict generic or European-style weapons; check they are acceptable for Vietnamese historical content.

### Gaps
- Kenney: no direct per-icon SVG URL; download is a zip from the asset page and SVG availability is unconfirmed.
- Icon appearance was not visually inspected; only existence of the URLs was checked.
