## 🖌️ **The one sheet that decides the look.** Everything a theme cannot reach — the spots the code draws itself — is gathered here.
##
## ## Why a theme alone is not enough
## `Theme` only changes the look of **what the engine draws for you**. But gohud has spots the
## code draws on its own: the joystick circles, the quick-slot panel, the coach-mark ring and
## arrow, chips, skeletons, alert boxes. These are built as a `StyleBoxFlat` in code or painted
## in `_draw()`, so no matter which `.tres` you swap in, **round corners never turn angular.**
## Pulling every one of those decisions out into this resource is what the skin is.
##
## ```gdscript
## # To make your own look, extend this and override only what you need.
## class_name MySkin extends GoSkin
## func slot_box(accent: Color, lit: bool) -> StyleBox:
##     var box := GoStyleBoxCut.new()
##     box.bg_color = accent
##     return box
##
## # How to plug it in — one of three
## GoUi.config.skin = preload("res://ui/my_skin.tres")   # ① directly
## GoUi.use_preset(GoThemePresets.SCIFI_DARK)            # ② bundled with a theme
## # ③ do nothing — this default skin draws gohud's original look.
## ```
##
## ## 🛑 The body of this class **is gohud's original look itself**
## The code here was scattered across `GoStyle`·`GoSlot`·`GoJoystick`·`GoCoachMark`·`GoNotice` and
## was moved over **without changing a single line**. So with no skin plugged in, the screen is
## identical to what it was, down to the pixel. The same holds for methods a child skin does not
## override — partial replacement is safe.
##
## ## 🛑 This file never references a widget
## It uses only `GoUi`'s token lookups (`color`·`metric`·`box`). Referencing a widget would close
## the cycle `GoUi → GoConfig → GoSkin → widget → GoStyle → GoUi`.
@tool
class_name GoSkin
extends Resource

## The name shown on screen (used by the pickers in the editor and the gallery). Empty means the resource name.
@export var skin_name := ""

# ── Dials — change nothing but the numbers, from a skin **resource (.tres)** ─
#
# 🔑 Numbers that used to be hard-coded were pulled out (2026-09-13 — a request for more freedom
#    per theme). Without extending `GoSkin` you can change the slot border width or the joystick
#    ring opacity through `skin.dials` in `themes/palettes/<id>.json`. 🛑 If you change a default,
#    change `tools/skin_dials.json` with it — a check compares the two (the scaffolding spells out
#    "what you can change" from that table).
@export_group("Dials")
# 🔑 One `##` line per dial — the site generator (`tools/make_site.py`) reads these lines to fill the
#    dial table and the glossary. Grouped into one line, the table can only tell `_lit` from `_idle` by their order (I-72).
## Opacity of the chip panel fill.
@export var chip_fill_alpha := 0.16
## Opacity of the chip panel border.
@export var chip_edge_alpha := 0.45
## How far the alert box panel is tinted toward the state color.
@export var alert_tint := 0.10
## How far a cooling-down quick-slot panel is tinted toward the accent color.
@export var slot_tint_lit := 0.24
## How far an idle quick-slot panel is tinted toward the accent color.
@export var slot_tint_idle := 0.08
## Border width of a cooling-down quick slot (dp).
@export var slot_border_lit := 2
## Border width of an idle quick slot (dp).
@export var slot_border_idle := 1
## Horizontal inner padding of the badge (quantity·remaining time) panel (dp).
@export var badge_pad_x := 5
## Vertical inner padding of the badge panel (dp).
@export var badge_pad_y := 1
## Opacity of the badge panel border.
@export var badge_edge_alpha := 0.6
## Opacity of the shadow under a floating card (coach mark·prompt card).
## 🛑 Too shallow (8dp·0.35) and "it floats" does not read once it sits on an info panel (2026-09-13 demo measurement, I-69).
@export var float_shadow_alpha := 0.45
## Blur of the floating card shadow (dp).
@export var float_shadow_size := 14
## How far the floating card shadow is pushed downward (dp).
@export var float_shadow_lift := 4
## Glow distance (dp) when a panel that uses a **glow** instead of a shadow — the cut panels (sci-fi) — is floating.
@export var float_glow_size := 10.0
## Opacity of the joystick base circle.
@export var joystick_base_alpha := 0.42
## Opacity of the joystick ring.
@export var joystick_ring_alpha := 0.45
## Width of the joystick ring (dp).
@export var joystick_ring_width := 2.0
## 🕹️ The aim wedge's width (degrees) and the steps of its arc (`draw_aim_wedge`).
const AIM_WEDGE_DEGREES := 64.0
const AIM_WEDGE_STEPS := 16

## Opacity of a painted joystick (`joystick_art`) while no finger is on it.
@export var joystick_idle_alpha := 0.55
## Opacity of a painted joystick (`joystick_art`) while a finger drives it.
@export var joystick_active_alpha := 0.9
@export_group("")


# ── Making it readable ─────────────────────────────────────────────────
#
# 🛑 **Same-color text on a same-color tint** looks pretty and does not read. Chips (`accent` text on
#    an `accent` 16% panel) and the remaining time on a cooling-down slot are exactly that — the panel
#    brightens toward the text and the luminance gap disappears. On the theme side the generator
#    precomputes it, but **the colors a skin makes at runtime** get pushed here.

## WCAG relative luminance. 🛑 Do not use `Color.get_luminance()` — it does not undo gamma, so it
## differs from the WCAG value, and it is off by a lot on dark colors in particular.
static func luminance(color: Color) -> float:
	var parts := [color.r, color.g, color.b]
	var linear := []
	for value in parts:
		linear.append(value / 12.92 if value <= 0.04045 else pow((value + 0.055) / 1.055, 2.4))
	return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]


## Contrast ratio between two colors (1~21).
static func contrast_ratio(front: Color, back: Color) -> float:
	var a := luminance(front)
	var b := luminance(back)
	return (maxf(a, b) + 0.05) / (minf(a, b) + 0.05)


## Lay a translucent color over what is beneath it to get **the color actually seen**.
static func blend(top: Color, bottom: Color) -> Color:
	if top.a >= 1.0: return top
	return Color(
		top.r * top.a + bottom.r * (1.0 - top.a),
		top.g * top.a + bottom.g * (1.0 - top.a),
		top.b * top.a + bottom.b * (1.0 - top.a), 1.0)


## 🔑 Push `ink` until it reads on `back` — **keep the hue, move only the brightness**.
##
## It goes darker on a bright background and brighter on a dark one. A color whose brightness is
## already at the end of the road (pure cyan and the like) is brightened further by dropping
## saturation. If 60 pushes still do not clear the bar it stops there — bolting to black or white
## wipes out the character of the palette wholesale, and that is a failure regardless of readability.
static func readable_on(ink: Color, back: Color, need := 4.5) -> Color:
	var flat := blend(ink, back)
	if contrast_ratio(flat, back) >= need: return ink
	var darker := luminance(back) > 0.22
	var out := Color(flat.r, flat.g, flat.b, 1.0)
	for _step in 60:
		if darker:
			out = Color.from_hsv(out.h, out.s, maxf(0.0, out.v - 0.02), 1.0)
		elif out.v >= 0.999:
			out = Color.from_hsv(out.h, maxf(0.0, out.s - 0.035), 1.0, 1.0)
		else:
			out = Color.from_hsv(out.h, out.s, minf(1.0, out.v + 0.02), 1.0)
		if contrast_ratio(out, back) >= need: return out
	return out


## A graphic (a spinner, a loading shape) pushed until it stands off **every face of the page** — `BACKGROUND` and the
## three `SURFACE`s, each with [param under] (a disc the graphic sits on) laid over it. 3:1 is the WCAG floor for a graphic.
## 🔑 Every face, not just one — a card is see-through (80% by default), so what is really behind is somewhere between
##    (measured 2026-10-06: the default and sci-fi light loading shapes sat on a card at 2.9:1).
static func readable_on_faces(ink: Color, under := Color.TRANSPARENT, need := 3.0) -> Color:
	for token in [GoTheme.BACKGROUND, GoTheme.SURFACE, GoTheme.SURFACE_SOFT, GoTheme.SURFACE_HIGH]:
		ink = readable_on(ink, blend(under, GoUi.color(token)), need)
	return ink


## 🪟 Lower **only the panel background's opacity** — borders, shadows, glow and texture are untouched.
##
## ## Why only the background
## A translucent panel reads like glass only when **its outline stays crisp**. If the border thins
## out with it you cannot tell where the panel ends, and you get a "blurry screen" that looks broken
## rather than transparent. Text and icons are untouched for the same reason — those are `modulate`'s
## job, and being readable comes first.
##
## ## 🛑 It **multiplies**, it does not overwrite
## Some panels the theme already decided to make translucent (the HUD panel of the default theme is
## 0.92). Overwriting would erase that decision, so it multiplies as a ratio — 0.92 × 0.80 = 0.736.
## Which means **calling it twice thins it twice**: apply alpha to a panel in **exactly one place**
## (`surface_box` is that place).
##
## A negative [param alpha] does nothing — it is the value that passes "not decided" straight through.
static func fade_box(box: StyleBox, alpha: float) -> StyleBox:
	if box == null or alpha < 0.0 or alpha >= 1.0: return box
	if not (&"bg_color" in box): return box
	var fill: Color = box.get(&"bg_color")
	# An already transparent panel (one that draws only an outline) is left alone — multiplying by 0 is still 0, but this says so plainly.
	if fill.a <= 0.0: return box
	box.set(&"bg_color", Color(fill, fill.a * alpha))
	return box


## The StyleBox background color (transparent if it has none). Custom StyleBoxes use the `bg_color` field too; a painted
## sprite (`GoStyleBoxSprite`) answers with its `face_color`.
static func box_background(box: StyleBox) -> Color:
	if box == null: return Color.TRANSPARENT
	# A painted sprite face (`GoStyleBoxSprite`) has no `bg_color`: its `face_color` names the colour of its art.
	if &"face_color" in box and not (&"bg_color" in box):
		var face = box.get(&"face_color")
		return face if face is Color else Color.TRANSPARENT
	if not (&"bg_color" in box): return Color.TRANSPARENT
	var value = box.get(&"bg_color")
	return value if value is Color else Color.TRANSPARENT


## How far in from [param side] the StyleBox draws its **frame** (dp) — the outline, a lip, an inner line. What scrolls
## inside a window is clipped there, so rows pass **under** the frame instead of over it (`GoScroll.set_panel_frame`).
## Custom StyleBoxes answer with their own `frame_margin(side)`; otherwise a `StyleBoxFlat`'s border, a
## `StyleBoxTexture`'s nine-slice margin, or a `border_width` field.
## 🛑 Written for the kids window (2026-10-07): its outline, inner line and lip are drawn inside a card with no
##    content margin, and the scroll that borrows the card padding for glows reached the card's very edge — the
##    menu rows slid **over** the frame while scrolling.
static func frame_margin(box: StyleBox, side: Side) -> float:
	if box == null: return 0.0
	if box.has_method(&"frame_margin"): return maxf(0.0, float(box.call(&"frame_margin", side)))
	if box is StyleBoxFlat:
		var flat := box as StyleBoxFlat
		return maxf(0.0, flat.get_border_width(side) - flat.get_expand_margin(side))
	if box is StyleBoxTexture:
		var nine := box as StyleBoxTexture
		return maxf(0.0, nine.get_texture_margin(side) - nine.get_expand_margin(side))
	if &"border_width" in box:
		var width = box.get(&"border_width")
		if width is float or width is int: return maxf(0.0, float(width))
	return 0.0


# ── Surfaces ───────────────────────────────────────────────────────────

## StyleBox for cards and panels. If `accent` is set, the border takes that color.
##
## 🔑 If the theme handed over a **custom StyleBox** (a cut panel and the like) it comes back as is — that is the road to a different shape.
## 🛑 `0.5` — this value is the norm of the game gohud grew out of. It was written as 0.55 once, and the delegation comparison check caught it (2026-09-12).
## [param alpha] is the **panel background's opacity** (0.0~1.0). Negative uses the value the theme and
## config decided (`GoUi.surface_alpha(variant)`) — per-variant tokens, project settings and individual overrides are merged there.
## 🛑 **This is the one place opacity is applied.** The panels that call it (`floating_box`·`notice_box` …)
##    do not apply alpha themselves but pass it in through this argument — applied twice, it thins twice (see `fade_box`).
func surface_box(variant := GoTheme.BOX_CARD, accent := Color.TRANSPARENT, alpha := -1.0) -> StyleBox:
	var style := GoUi.box(variant)
	var opacity := alpha if alpha >= 0.0 else GoUi.surface_alpha(variant)
	var flat := style as StyleBoxFlat
	if flat == null:
			# The theme handed over something that is not a StyleBoxFlat. If it is an empty box, build a
			# fresh flat one as before; if it is a custom box that actually draws, keep it.
		if style != null and not (style is StyleBoxEmpty):
			if accent.a > 0 and &"border_color" in style: style.set(&"border_color", Color(accent, 0.5))
			return fade_box(style, opacity)
		flat = StyleBoxFlat.new()
		flat.bg_color = GoUi.color(GoTheme.SURFACE)
	if accent.a > 0: flat.border_color = Color(accent, 0.5)
	return fade_box(flat, opacity)


## A surface **floating** over the game screen — the same card with a shallow shadow added.
## [param alpha] works as in `surface_box` (negative uses the theme·config value).
func floating_box(variant := GoTheme.BOX_HUD, accent := Color.TRANSPARENT, alpha := -1.0) -> StyleBox:
	var style := surface_box(variant, accent, alpha)
	var flat := style as StyleBoxFlat
	if flat == null:
			# 🛑 A cut panel cannot draw a shadow — it says "floating" by **growing the glow** instead. A panel with no glow (color 0) is left as is.
		if &"glow_size" in style and &"glow_color" in style and (style.get(&"glow_color") as Color).a > 0.0:
			style.set(&"glow_size", maxf(float(style.get(&"glow_size")), float_glow_size))
		return style
	flat.shadow_color = Color(GoUi.color(GoTheme.SHADOW), float_shadow_alpha)
	flat.shadow_size = float_shadow_size
	flat.shadow_offset = Vector2(0, float_shadow_lift)
	return flat


## A **pill panel laid over** the game screen (map·world) — filled dark with the background color and thinly bordered so the text reads over whatever picture is behind it.
## `h_margin`·`v_margin` are the panel's inner padding (dp) — negative uses the compact button padding token. `fill_alpha` is the background opacity.
## 🔑 **Never put a panel inside a panel** — keep the buttons in this pill as `GoBareButton` or `segmented()` cells
##    so the borders do not stack into a double outline.
func overlay_box(h_margin := -1, v_margin := -1, fill_alpha := -1.0) -> StyleBox:
	# 🛑 The background is **overwritten below**, so alpha is not left to `surface_box` (left there, it gets multiplied twice).
	var style := surface_box(GoTheme.BOX_HUD, Color.TRANSPARENT, 1.0)
	var opacity := fill_alpha if fill_alpha >= 0.0 else GoUi.surface_alpha(GoTheme.BOX_HUD)
	var flat := style as StyleBoxFlat
	if flat != null:
		flat.bg_color = Color(GoUi.color(GoTheme.BACKGROUND), opacity)
		flat.border_color = Color(GoUi.color(GoTheme.BORDER), 0.9)
		flat.set_border_width_all(1)
		flat.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS))
		flat.shadow_size = 0
	else:
		# Custom panels (cut·medieval) do not take the branch above — apply the same opacity to their background.
		fade_box(style, opacity)
	var h := float(GoUi.metric(GoTheme.COMPACT_PADDING_X) if h_margin < 0 else h_margin)
	var v := float(GoUi.metric(GoTheme.COMPACT_PADDING_Y) if v_margin < 0 else v_margin)
	style.content_margin_left = h
	style.content_margin_right = h
	style.content_margin_top = v
	style.content_margin_bottom = v
	return style


## Round badge·avatar border — faintly filled with accent and ringed in the same color.
## 🛑 It does not follow the panel opacity (`GoTheme.HUD_ALPHA`) — a disc is a **marker** and already carries its own `fill_alpha`.
func disc_box(diameter: float, accent: Color, fill_alpha := 0.14, edge_alpha := 0.38) -> StyleBox:
	var style := surface_box(GoTheme.BOX_HUD, accent, 1.0)
	var flat := style as StyleBoxFlat
	if flat == null: return style
	flat.bg_color = Color(accent, fill_alpha)
	flat.border_color = Color(accent, edge_alpha)
	flat.set_border_width_all(1)
	# 🛑 With a radius exactly half the side (31+31=62) a seam shows where the top and bottom corners meet.
	#    Drop it by just 1 and raise the corner detail and it is gone — to the eye it is still a circle.
	flat.set_corner_radius_all(maxi(1, int(diameter * 0.5) - 1))
	flat.corner_detail = 16
	flat.set_content_margin_all(0)
	flat.shadow_size = 0
	return flat


## Panel for a small pill marker (state·tag·quantity).
func chip_box(color: Color) -> StyleBox:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color, chip_fill_alpha)
	style.border_color = Color(color, chip_edge_alpha)
	style.set_border_width_all(1)
	style.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS_SMALL))
	style.corner_detail = 8
	style.content_margin_left = GoUi.metric(GoTheme.GAP_SMALL)
	style.content_margin_right = GoUi.metric(GoTheme.GAP_SMALL)
	style.content_margin_top = GoUi.metric(GoTheme.GAP_TINY)
	style.content_margin_bottom = GoUi.metric(GoTheme.GAP_TINY)
	return style


## Chip **text color** — the value pushed until it reads on the chip panel. 🛑 A chip is the textbook
## spot for same-color text on a same-color tint (it fell to 3.5:1 on the light theme — measured 2026-09-13).
func chip_ink(color: Color) -> Color:
	var back := blend(box_background(chip_box(color)), GoUi.color(GoTheme.SURFACE_SOFT))
	return readable_on(color, back)


## A key cap of `GoKbd` — the key a hint names ("Esc", "Shift"). The default is the chip in the border colour, as
## before; a look with a key of its own (the arcade keycap) overrides it. 🛑 Keep the padding (`keep_margins`) — the cap
## is measured to fit its word.
func kbd_box() -> StyleBox:
	return chip_box(GoUi.color(GoTheme.BORDER))


## The word engraved on a `GoKbd` cap. The default is the secondary text colour, as before.
func kbd_ink() -> Color:
	return GoUi.color(GoTheme.SECONDARY)


## Text color laid over the quick-slot panel (remaining time and the like).
func slot_ink(accent: Color, lit: bool) -> Color:
	var back := blend(box_background(slot_box(accent, lit)), GoUi.color(GoTheme.SURFACE_SOFT))
	return readable_on(accent, back)


## Panel for a section heading (`GoStyle.section()`). 🛑 By default it **draws nothing** — the original
## look is a single dim line of text, and drawing anything here would be changing that default look.
## A skin that wants a marker overrides it — and keeps the rhythm with `section_rhythm()`.
##
## 🔑 **It does push the heading away from what came before.** A heading belongs to what follows it: in a column it sat
##    12dp from the group above and 12dp from its own, so the eye could not tell where one group ended (2026-09-23 audit).
func section_box() -> StyleBox:
	return section_rhythm(StyleBoxEmpty.new())


## 🔑 Gives a heading face **more room above than below**: the column's gap on top of whatever the face keeps under its
## text. A heading then sits `gap + bottom` further from the group above than from its own. Returns the face.
## The room above is space, not heading — a face that draws (a rule, a side bar) still starts at the text.
func section_rhythm(face: StyleBox) -> StyleBox:
	var above := float(GoUi.metric(GoTheme.GAP)) + maxf(0.0, face.content_margin_bottom)
	var added := above - maxf(0.0, face.content_margin_top)
	face.content_margin_top = above
	var flat := face as StyleBoxFlat
	if flat != null: flat.expand_margin_top = -added
	return face


## Color of a single divider line. This is where the rhythm of the screen comes from.
func divider_color() -> Color:
	return GoUi.color(GoTheme.BORDER)


## Thickness of the divider (dp).
func divider_thickness() -> float:
	return 1.0


## A faint panel holding the place of content that has not arrived yet.
func skeleton_box() -> StyleBox:
	var face := StyleBoxFlat.new()
	face.bg_color = GoUi.color(GoTheme.SURFACE_HIGH)
	face.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS_SMALL))
	return face


## Panel for an alert box fixed inside the screen. `ink` is the tone color.
## [param alpha] is the panel background opacity (negative uses the card value) — an alert box is **a container placed inside a card**.
func alert_box(ink: Color, alpha := -1.0) -> StyleBox:
	# 🛑 The background is **overwritten** by tinting toward the tone color, so alpha goes on after that (applied first, it gets erased).
	var style := surface_box(GoTheme.BOX_CARD, ink, 1.0)
	var opacity := alpha if alpha >= 0.0 else GoUi.surface_alpha(GoTheme.BOX_CARD)
	var flat := style as StyleBoxFlat
	if flat == null: return fade_box(style, opacity)
	flat.bg_color = GoUi.color(GoTheme.SURFACE).lerp(ink, alert_tint)
	flat.set_border_width_all(1)
	return fade_box(flat, opacity)


## One cell of a segmented control. Round at the two ends and square in the middle — it reads as a single block.
## `state` is `&"normal"`·`&"hover"`·`&"pressed"`·`&"hover_pressed"`·`&"focus"`.
func segment_box(index: int, count: int, state: StringName) -> StyleBox:
	# 🛑 It does not follow the panel opacity — a segmented control is **something you press**, and a thinned-out button stops showing its state.
	var style := surface_box(GoTheme.BOX_CARD, Color.TRANSPARENT, 1.0)
	var face := style as StyleBoxFlat
	if face == null: return style
	if state == &"pressed" or state == &"hover_pressed":
		face.bg_color = GoUi.color(GoTheme.ACCENT)
	elif state == &"hover":
		face.bg_color = GoUi.color(GoTheme.SURFACE_HIGH)
	var radius := GoUi.metric(GoTheme.RADIUS_SMALL)
	face.corner_radius_top_left = radius if index == 0 else 0
	face.corner_radius_bottom_left = radius if index == 0 else 0
	face.corner_radius_top_right = radius if index == count - 1 else 0
	face.corner_radius_bottom_right = radius if index == count - 1 else 0
	face.border_width_left = 0 if index > 0 else face.border_width_left
	return face


## Panel for one cell of a choice grid (`GoStyle.choice_grid`). `state` is `&"normal"`·`&"hover"`·`&"pressed"`·
## `&"hover_pressed"`·`&"focus"`·`&"disabled"`.
## 🛑 The chosen cell is **not filled** with the accent — the accent mixes into the swatch and it looks like a different color. Give it a thicker border instead.
## 🛑 The inner padding has to be the same in every state or the cell shifts when you press it.
func choice_box(state: StringName) -> StyleBox:
	if state == &"focus":
		var ring := GoUi.box(GoTheme.BOX_FOCUS_SOFT)
		_choice_insets(ring)
		return ring
	# 🛑 It does not follow the panel opacity — a choice cell is a button (same reason as `segment_box`).
	var style := surface_box(GoTheme.BOX_CARD, Color.TRANSPARENT, 1.0)
	_choice_insets(style)
	var face := style as StyleBoxFlat
	if face == null:
		if (state == &"pressed" or state == &"hover_pressed") and &"border_color" in style:
			style.set(&"border_color", GoUi.color(GoTheme.ACCENT))
		return style
	face.shadow_size = 0
	face.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS_SMALL))
	match state:
		&"pressed", &"hover_pressed":
			face.border_color = GoUi.color(GoTheme.ACCENT)
			face.set_border_width_all(CHOICE_RING)
		&"hover":
			face.bg_color = GoUi.color(GoTheme.SURFACE_HIGH)
		&"disabled":
			face.bg_color = Color(face.bg_color, face.bg_color.a * 0.5)
	return face


## Border width of the chosen cell in a choice grid (dp). It has to be clearly thicker than the default panel border (1) to be seen at a glance.
const CHOICE_RING := 3


func _choice_insets(box: StyleBox) -> void:
	if box == null: return
	var inset := float(GoUi.metric(GoTheme.GAP_SMALL))
	box.content_margin_left = inset
	box.content_margin_right = inset
	box.content_margin_top = inset
	box.content_margin_bottom = inset


## Panel for a color swatch disc. Filled with **the exact color from the game data**, and bordered so the disc's edge shows against any background.
func swatch_box(diameter: float, color: Color) -> StyleBox:
	var flat := StyleBoxFlat.new()
	flat.bg_color = color
	flat.border_color = GoUi.color(GoTheme.BORDER)
	flat.set_border_width_all(1)
	# 🛑 A radius of exactly half the side shows a seam (same reason as `disc_box`).
	flat.set_corner_radius_all(maxi(1, int(diameter * 0.5) - 1))
	flat.corner_detail = 16
	flat.set_content_margin_all(0)
	return flat


## The **fill** of a value bar. 🛑 Duplicate the theme's `ProgressBar/fill` and edit that — borrowing
##    the card style drags its inner padding (12dp) along and turns a thin bar into a fat block.
func progress_fill_box(ink: Color) -> StyleBox:
	var source: StyleBox = null
	# gohud's default theme is read only when the current one lacks it (it is loaded on first use).
	for step in 2:
		var candidate: Theme = GoUi.theme() if step == 0 else GoUi.DEFAULT_THEME
		if candidate != null and candidate.has_stylebox(&"fill", &"ProgressBar"):
			source = candidate.get_stylebox(&"fill", &"ProgressBar")
			break
	var copied := source.duplicate() as StyleBox if source != null else null
	var flat := copied as StyleBoxFlat
	if flat == null:
		if copied != null and not (copied is StyleBoxEmpty):
			if &"bg_color" in copied: copied.set(&"bg_color", ink)
				# 🛑 If there is a glow, **its color follows the fill too** — pinned, a red health bar glows cyan.
			if &"glow_color" in copied:
				var glow: Color = copied.get(&"glow_color")
				if glow.a > 0.0: copied.set(&"glow_color", Color(ink, glow.a))
			_edge_fill(copied, ink)
			return copied
		flat = StyleBoxFlat.new()
		flat.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS_SMALL))
	flat.bg_color = ink
	_edge_fill(flat, ink)
	return flat


## 🛑 **A fill that melts into the track tells you nothing about how full it is.** The light theme's
##    yellow is exactly that — its luminance is high to begin with, so it never reaches 3:1 over any
##    gray track, and pushing it darker to meet the bar turns the experience bar **brown**
##    (measured 2026-09-13: `#A05000`). Instead of killing the color, **draw the boundary with an
##    outline** — the fill stays vivid and the border carries the contrast.
func _edge_fill(box: StyleBox, ink: Color) -> void:
	if box == null: return
	var track := blend(GoUi.color(GoTheme.TRACK), GoUi.color(GoTheme.SURFACE))
	if contrast_ratio(blend(ink, track), track) >= 3.0: return
	# Push toward whichever of darker·lighter **opens the bigger gap** from the track, until it clears the bar.
	var pick := ink
	for step in range(1, 11):
		var amount := 0.1 * float(step)
		var dark := ink.darkened(amount)
		var light := ink.lightened(amount)
		pick = dark if contrast_ratio(dark, track) >= contrast_ratio(light, track) else light
		if contrast_ratio(pick, track) >= 3.0: break
	if &"border_color" in box: box.set(&"border_color", pick)
	# 🛑 A custom StyleBox has **one** border-width field, while `StyleBoxFlat` has four separate sides.
	#    The sci-fi fill is custom, and leaving this branch out left the outline undrawn entirely (measured).
	if box is StyleBoxFlat:
		var flat := box as StyleBoxFlat
		flat.set_border_width_all(1)
		flat.draw_center = true
	elif box is GoStyleBoxComic:
		# A comic fill already carries the ink outline the setting asks for — pinning a width here froze it.
		pass
	elif &"border_width" in box:
		box.set(&"border_width", maxf(1.0, float(box.get(&"border_width"))))


# ── Parts of existing widgets ──────────────────────────────────────────
#
# 🔑 Each default below is the code the widget ran before the hook existed, moved here unchanged — a skin that does not
#    override one draws exactly what it drew before.

## The panel of a drawer (`GoDrawer`) that slides in from one side and runs the full height of the screen.
## [param _at_left] is the side it is docked to, [param alpha] the panel opacity (negative uses the card value).
## Default: the card panel, the same on either side.
func drawer_box(_at_left: bool, alpha := -1.0) -> StyleBox:
	return surface_box(GoTheme.BOX_CARD, Color.TRANSPARENT, alpha)


## One cell of a **small** segmented control (`GoStyle.segmented(..., compact = true)`), which sits inside an
## `overlay_box` pill. [param face] is this skin's `segment_box` for the same cell and state.
## Default: an unchosen cell draws nothing (no border doubles up with the pill around it), focus is the soft ring, and a
## chosen or hovered cell keeps the face with no border, small corners and no shadow.
func compact_segment_box(face: StyleBox, state: StringName) -> StyleBox:
	if state == &"focus": return GoUi.box(GoTheme.BOX_FOCUS_SOFT)
	if state == &"normal": return GoUi.box(GoTheme.BOX_EMPTY)
	var flat := face as StyleBoxFlat
	if flat != null:
		flat.set_border_width_all(0)
		flat.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS_SMALL))
		flat.shadow_size = 0
	return face


## Size (dp) of the glyph on an icon-only button (`GoIconButton`) whose visible square is [param visual_size].
## Default: 58% of the square — the size of a font glyph on a 36dp button.
func icon_button_glyph(visual_size: float) -> int:
	return maxi(8, roundi(visual_size * 0.58))


## Size (dp) of the icon in front of a chip's text (`GoStyle.chip`, filter and input chips). Default: the list glyph token.
func chip_glyph_size() -> int:
	return GoUi.metric(GoTheme.LIST_GLYPH)


## Text role of a chip's label (`GoStyle.chip`). Default: the compact role.
func chip_text_role() -> StringName:
	return GoTheme.ROLE_COMPACT


## Height of a chip (dp) — `0` lets the content decide (the default: padding plus the line or the icon).
func chip_height() -> float:
	return 0.0


## A chip button's face for [param _state] (`GoStyle.style_chip_button`) — [param face] is the chip face it starts from.
## Default: the same face in every state, as it always was.
func chip_state_box(face: StyleBox, _state: StringName) -> StyleBox:
	return face


# ── App components ─────────────────────────────────────────────────────
#
# 🔑 The navigation bar, top app bar, FAB, search bar, filter chips, toolbar and split button. Every default draws with
#    gohud's own tokens and the theme's own boxes, so the default, sci-fi and medieval looks get these parts in their
#    own shapes; `GoSkinMaterial` redraws them to the M3 component tokens.

## One face of a **filter chip** (`GoStyle.filter_chip`) — a chip that toggles. [param selected] is whether it is on,
## [param state] `&"normal"`·`&"hover"`·`&"pressed"`·`&"disabled"`·`&"focus"`.
## Default: the chip face in the secondary colour while off, in the accent colour while on — filled further and edged
## in the full accent, so "on" reads without colour alone. Hover and press deepen the fill.
## 🛑 The same padding in every state, or the chip changes width as it is pressed.
func filter_chip_box(selected: bool, state: StringName) -> StyleBox:
	var accent := GoUi.color(GoTheme.ACCENT)
	var face := chip_box(accent if selected else GoUi.color(GoTheme.SECONDARY))
	if state == &"focus":
		var ring := GoUi.box(GoTheme.BOX_FOCUS_SOFT)
		ring.content_margin_left = face.content_margin_left
		ring.content_margin_right = face.content_margin_right
		ring.content_margin_top = face.content_margin_top
		ring.content_margin_bottom = face.content_margin_bottom
		return ring
	if &"bg_color" in face:
		var fill: Color = face.get(&"bg_color")
		var amount := fill.a * (2.0 if selected else 1.0)
		if state == &"hover": amount += 0.08
		elif state == &"pressed": amount += 0.14
		elif state == &"disabled": amount *= 0.5
		face.set(&"bg_color", Color(fill, clampf(amount, 0.0, 1.0)))
	if selected and &"border_color" in face: face.set(&"border_color", accent)
	return face


## Text and icon colour of a filter chip — pushed until it reads on [method filter_chip_box].
func filter_chip_ink(selected: bool) -> Color:
	var ink := GoUi.color(GoTheme.ACCENT) if selected else GoUi.color(GoTheme.TEXT)
	var back := blend(box_background(filter_chip_box(selected, &"normal")), GoUi.color(GoTheme.SURFACE_SOFT))
	return readable_on(ink, back)


## The panel of a navigation bar (`GoNavBar`) docked to the bottom of the screen, or of a navigation rail
## ([param vertical]) docked to its side. Default: the card colour with square corners and a hairline on the side
## that faces the page — it runs into the screen's edge, so rounded corners would leave gaps there.
func nav_bar_box(vertical: bool) -> StyleBox:
	var face := surface_box(GoTheme.BOX_CARD, Color.TRANSPARENT, 1.0)
	var flat := face as StyleBoxFlat
	if flat != null:
		flat.set_corner_radius_all(0)
		flat.shadow_size = 0
		flat.set_border_width_all(0)
		if not vertical: flat.border_width_top = 1
		flat.border_color = GoUi.color(GoTheme.BORDER)
	face.set_content_margin_all(0)
	return face


## The pill behind a navigation destination's icon — shown on the chosen one, and as the state layer of the others.
## [param state] is `&"normal"`·`&"hover"`·`&"pressed"`·`&"focus"`. Default: an accent tint, deeper when chosen.
func nav_indicator_box(selected: bool, state: StringName) -> StyleBox:
	var face := StyleBoxFlat.new()
	face.set_corner_radius_all(FULL_ROUND)
	face.corner_detail = 16
	var accent := GoUi.color(GoTheme.ACCENT)
	if state == &"focus":
		face.draw_center = false
		face.border_color = accent
		face.set_border_width_all(2)
		return face
	var fill := chip_fill_alpha * 1.5 if selected else 0.0
	if state == &"hover": fill += 0.08
	elif state == &"pressed": fill += 0.14
	face.bg_color = Color(accent, fill)
	return face


## Colour of a navigation destination's icon ([param label] false) or label ([param label] true).
## Default: the accent while chosen, the muted text colour otherwise — each pushed until it reads where it sits.
func nav_ink(selected: bool, label: bool) -> Color:
	var back := blend(box_background(nav_bar_box(false)), GoUi.color(GoTheme.BACKGROUND))
	if not selected: return readable_on(GoUi.color(GoTheme.MUTED), back)
	if not label: back = blend(box_background(nav_indicator_box(true, &"normal")), back)
	return readable_on(GoUi.color(GoTheme.ACCENT), back)


## The panel of a top app bar (`GoAppBar`). [param scrolled] is true once the content under it has scrolled — the bar
## then has to stand apart from the content passing beneath it. Default: the card colour with square corners, plus a
## hairline and the floating shadow below it while scrolled.
func app_bar_box(scrolled: bool) -> StyleBox:
	var face := surface_box(GoTheme.BOX_CARD, Color.TRANSPARENT, 1.0)
	var flat := face as StyleBoxFlat
	if flat != null:
		flat.set_corner_radius_all(0)
		flat.set_border_width_all(0)
		flat.shadow_size = 0
		if scrolled:
			flat.border_width_bottom = 1
			flat.border_color = GoUi.color(GoTheme.BORDER)
			flat.shadow_color = Color(GoUi.color(GoTheme.SHADOW), float_shadow_alpha * 0.5)
			flat.shadow_size = maxi(2, roundi(float_shadow_size * 0.5))
			flat.shadow_offset = Vector2(0, 2)
	face.set_content_margin_all(0)
	return face


## A floating action button's face (`GoFab`) — [param extent] is its height in dp (40, 56, 80 or 96; an extended FAB
## is 56 tall), [param state] `&"normal"`·`&"hover"`·`&"pressed"`·`&"disabled"`·`&"focus"`.
## Default: the theme's own primary button face (so it is cut on sci-fi and framed on medieval), with the corner grown
## to the button and the floating shadow under it — a FAB floats over the content.
func fab_box(extent: float, state: StringName) -> StyleBox:
	var key := &"normal" if state == &"disabled" else state
	var face := variation_box(GoTheme.VAR_PRIMARY_BUTTON, key)
	var flat := face as StyleBoxFlat
	if flat != null:
		if state != &"focus":
			flat.expand_margin_left = 0.0
			flat.expand_margin_top = 0.0
			flat.expand_margin_right = 0.0
			flat.expand_margin_bottom = 0.0
			flat.shadow_color = Color(GoUi.color(GoTheme.SHADOW), float_shadow_alpha)
			flat.shadow_size = float_shadow_size
			flat.shadow_offset = Vector2(0, float_shadow_lift)
		flat.set_corner_radius_all(roundi(extent * 0.28))
		flat.corner_detail = 12
		if state == &"disabled": flat.bg_color = Color(flat.bg_color, flat.bg_color.a * 0.45)
	elif state == &"disabled":
		fade_box(face, 0.45)
	return face


## Icon and label colour on a FAB. Default: the primary button's label colour.
func fab_ink() -> Color:
	var theme := GoUi.theme()
	# gohud's default theme is read only when the current one lacks it (it is loaded on first use).
	for step in 2:
		var candidate: Theme = theme if step == 0 else GoUi.DEFAULT_THEME
		if candidate != null and candidate.has_color(&"font_color", GoTheme.VAR_PRIMARY_BUTTON):
			return candidate.get_color(&"font_color", GoTheme.VAR_PRIMARY_BUTTON)
	return GoUi.color(GoTheme.ON_ACCENT)


## The container of a search bar (`GoSearchBar`). [param state] is `&"normal"`·`&"hover"`·`&"focus"`.
## Default: the theme's own text-field face (`LineEdit`), rounded into a pill when it is a plain flat box.
func search_bar_box(state: StringName) -> StyleBox:
	var face := variation_box(&"LineEdit", &"focus" if state == &"focus" else &"normal")
	var flat := face as StyleBoxFlat
	if flat != null:
		flat.set_corner_radius_all(FULL_ROUND)
		flat.corner_detail = 16
		if state == &"hover": flat.bg_color = flat.bg_color.lerp(GoUi.color(GoTheme.TEXT), 0.04)
	face.set_content_margin_all(0)
	return face


## The panel of a toolbar (`GoStyle.toolbar`) — a row (or, [param _vertical], a column) of actions floating over the
## content. Default: the pill laid over the screen (`overlay_box`) with the toolbar's 8dp inner space.
func toolbar_box(_vertical: bool) -> StyleBox:
	var space := GoUi.metric(GoTheme.GAP_SMALL)
	return overlay_box(space, space)


## One half of a split button (`GoSplitButton`). [param face] is the theme's button face for [param state]; the leading
## half carries the label, the trailing half the menu arrow. [param open] is true while the trailing half's menu is open.
## Default: the outer side keeps the button's corner, the inner side (where the halves meet) is squared to a quarter
## of it, so the two halves read as one control with a seam.
func split_button_box(face: StyleBox, leading: bool, state: StringName, open: bool) -> StyleBox:
	var flat := face as StyleBoxFlat
	if flat == null or state == &"focus": return face
	var outer := flat.corner_radius_top_left
	var inner := maxi(2, roundi(outer * 0.25))
	if not leading and open: inner = outer
	if leading:
		flat.corner_radius_top_right = inner
		flat.corner_radius_bottom_right = inner
	else:
		flat.corner_radius_top_left = inner
		flat.corner_radius_bottom_left = inner
	return flat


## Colours of a loading indicator (`GoLoadingIndicator`): `[shape, container]`. [param contained] puts the shape on a
## round container. Default: the accent on a faint accent disc.
func loading_colors(contained: bool) -> Array[Color]:
	var accent := GoUi.color(GoTheme.ACCENT)
	if not contained: return [accent, Color.TRANSPARENT]
	return [accent, Color(accent, chip_fill_alpha)]


## One day of a date picker (`GoDatePicker`). [param kind] is `&"day"`·`&"today"`·`&"selected"`·`&"in_range"` (a day
## between the two ends of a range), [param state] `&"normal"`·`&"hover"`·`&"pressed"`·`&"focus"`. Default: a round
## cell — filled with the accent when picked, ringed when it is today; days inside a range sit on a faint accent band.
func date_cell_box(kind: StringName, state: StringName) -> StyleBox:
	var face := StyleBoxFlat.new()
	face.set_corner_radius_all(FULL_ROUND)
	face.corner_detail = 16
	var accent := GoUi.color(GoTheme.ACCENT)
	if state == &"focus":
		face.draw_center = false
		face.border_color = accent
		face.set_border_width_all(2)
		return face
	if kind == &"in_range":
		face.set_corner_radius_all(0)
		var band := GoUi.color(GoTheme.SURFACE).lerp(accent, RANGE_BAND)
		face.bg_color = band
		if state == &"hover": face.bg_color = band.lerp(GoUi.color(GoTheme.TEXT), 0.08)
		elif state == &"pressed": face.bg_color = band.lerp(GoUi.color(GoTheme.TEXT), 0.14)
		return face
	face.bg_color = accent if kind == &"selected" else Color(GoUi.color(GoTheme.TEXT), 0.0)
	if kind != &"selected":
		if state == &"hover": face.bg_color = Color(GoUi.color(GoTheme.TEXT), 0.08)
		elif state == &"pressed": face.bg_color = Color(GoUi.color(GoTheme.TEXT), 0.14)
	if kind == &"today":
		face.border_color = accent
		face.set_border_width_all(1)
	return face


## Text colour of a date picker day ([param kind] as in [method date_cell_box]).
func date_ink(kind: StringName) -> Color:
	if kind == &"selected": return readable_on(GoUi.color(GoTheme.ON_ACCENT), GoUi.color(GoTheme.ACCENT))
	var back := GoUi.color(GoTheme.SURFACE)
	if kind == &"in_range": back = back.lerp(GoUi.color(GoTheme.ACCENT), RANGE_BAND)
	return readable_on(GoUi.color(GoTheme.ACCENT) if kind == &"today" else GoUi.color(GoTheme.TEXT), back)


## How much accent the band under a date range carries.
const RANGE_BAND := 0.18


## The round marker of one step (`GoStepper`). [param state] is `&"done"`·`&"active"`·`&"todo"`·`&"error"`. Default:
## an accent disc for a step done or open, a ring for one still ahead, the danger colour for one that went wrong.
func step_marker_box(state: StringName) -> StyleBox:
	var face := StyleBoxFlat.new()
	# Half the 24dp marker, not `FULL_ROUND` — the layout audit reads the radius to know how far text must keep from
	# the edge, and 999 asked a one-digit disc for 300dp.
	face.set_corner_radius_all(12)
	face.corner_detail = 12
	face.set_content_margin_all(0)
	match state:
		&"error": face.bg_color = GoUi.color(GoTheme.DANGER)
		&"todo":
			face.bg_color = Color(GoUi.color(GoTheme.SURFACE), 0.0)
			face.border_color = GoUi.color(GoTheme.MUTED)
			face.set_border_width_all(2)
		_: face.bg_color = GoUi.color(GoTheme.ACCENT)
	return face


## The number or mark inside a step marker ([param state] as in [method step_marker_box]).
func step_marker_ink(state: StringName) -> Color:
	match state:
		&"error": return readable_on(GoUi.color(GoTheme.ON_ACCENT), GoUi.color(GoTheme.DANGER))
		&"todo": return readable_on(GoUi.color(GoTheme.MUTED), GoUi.color(GoTheme.SURFACE))
	return readable_on(GoUi.color(GoTheme.ON_ACCENT), GoUi.color(GoTheme.ACCENT))


## One box at the top of a time picker (`GoTimePicker`) — the hour, the minute, or (with [param period]) AM or PM.
## [param state] is a Button state. Default: a soft box, tinted with the accent when it is the part being set; the
## AM/PM boxes carry an edge.
func time_selector_box(selected: bool, state: StringName, period := false) -> StyleBox:
	var face := StyleBoxFlat.new()
	face.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS_SMALL))
	face.corner_detail = 8
	face.set_content_margin_all(0)
	var accent := GoUi.color(GoTheme.ACCENT)
	if state == &"focus":
		face.draw_center = false
		face.border_color = accent
		face.set_border_width_all(2)
		face.set_expand_margin_all(2)
		return face
	var base := _time_fill(selected, period)
	face.bg_color = base
	if state == &"hover": face.bg_color = _wash(base, 0.08)
	elif state == &"pressed" or state == &"hover_pressed": face.bg_color = _wash(base, 0.14)
	if period:
		face.border_color = GoUi.color(GoTheme.BORDER)
		face.set_border_width_all(1)
	return face


## The digits (or AM/PM) on a time picker box.
## 🛑 Reads the default fill, not `time_selector_box()` — a skin's box may ask for this ink (its state layer), and
##    the two hooks would call each other forever (the Material skin did, 2026-10-02).
func time_ink(selected: bool, period := false) -> Color:
	var under := GoUi.color(GoTheme.SURFACE).blend(_time_fill(selected, period))
	var ink := GoUi.color(GoTheme.ACCENT) if selected else GoUi.color(GoTheme.TEXT)
	return readable_on(ink, under)


## The default fill of a time picker box.
static func _time_fill(selected: bool, period: bool) -> Color:
	if selected: return GoUi.color(GoTheme.SURFACE).lerp(GoUi.color(GoTheme.ACCENT), 0.22)
	return Color(GoUi.color(GoTheme.SURFACE), 0.0) if period else GoUi.color(GoTheme.SURFACE_SOFT)


## The colours a chart cycles through for slices and series given none (`GoDonut`). Default: the theme's accent and
## status colours — a look made for children cycles brighter crayons (`GoSkinKids`).
func chart_colors() -> Array[Color]:
	var out: Array[Color] = []
	for token in [GoTheme.ACCENT, GoTheme.SUCCESS, GoTheme.WARNING, GoTheme.INFO, GoTheme.DANGER]:
		out.append(GoUi.color(token))
	return out


## The clock dial of a time picker: `[face, hand, numbers, number under the hand]`. Default: a soft disc, the accent
## hand, body text, and the accent's readable ink where the hand sits.
func dial_colors() -> Array[Color]:
	var accent := GoUi.color(GoTheme.ACCENT)
	var face := GoUi.color(GoTheme.SURFACE_SOFT)
	return [face, accent, readable_on(GoUi.color(GoTheme.TEXT), GoUi.color(GoTheme.SURFACE).blend(face)),
		readable_on(GoUi.color(GoTheme.ON_ACCENT), accent)]


## The face a row lifts onto while it is dragged in a reorder list (`GoReorderList`). Default: the floating card,
## with no padding of its own — the row keeps its own.
func reorder_lift_box() -> StyleBox:
	var face := floating_box(GoTheme.BOX_CARD, Color.TRANSPARENT, 1.0)
	face.set_content_margin_all(0)
	return face


## The dots of a reorder grip.
func reorder_grip_ink() -> Color:
	return readable_on(GoUi.color(GoTheme.MUTED), GoUi.color(GoTheme.SURFACE), 3.0)


## The band behind the item a wheel picker (`GoWheelPicker`) has settled on. Default: a soft rounded band.
func wheel_band_box() -> StyleBox:
	var face := StyleBoxFlat.new()
	face.bg_color = GoUi.color(GoTheme.SURFACE_SOFT)
	face.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS_SMALL))
	face.corner_detail = 8
	return face


## The text of a wheel picker item — [param chosen] for the one on the band, the others fade by distance on top.
func wheel_ink(chosen: bool) -> Color:
	var under := GoUi.color(GoTheme.SURFACE)
	if chosen: under = under.blend(GoUi.color(GoTheme.SURFACE_SOFT))
	return readable_on(GoUi.color(GoTheme.TEXT) if chosen else GoUi.color(GoTheme.SECONDARY), under)


## [param base] with a state layer of the text colour over it ([param amount] 0–1), keeping the result opaque when
## [param base] is see-through.
static func _wash(base: Color, amount: float) -> Color:
	var ink := GoUi.color(GoTheme.TEXT)
	if base.a <= 0.0: return Color(ink, amount)
	return Color(base.lerp(ink, amount), maxf(base.a, amount))


## The raised disc a pull-to-refresh indicator rides on (`GoRefresh`). Default: the card colour in a circle with the
## floating shadow.
func refresh_disc_box() -> StyleBox:
	var face := StyleBoxFlat.new()
	face.bg_color = GoUi.color(GoTheme.SURFACE)
	face.set_corner_radius_all(FULL_ROUND)
	face.corner_detail = 16
	face.border_color = GoUi.color(GoTheme.BORDER)
	face.set_border_width_all(1)
	face.shadow_color = Color(GoUi.color(GoTheme.SHADOW), float_shadow_alpha * 0.6)
	face.shadow_size = maxi(2, roundi(float_shadow_size * 0.5))
	face.shadow_offset = Vector2(0, 2)
	face.set_content_margin_all(6)
	return face


## The panel of a banner (`GoBanner`) across the top of a page. Default: the card colour, square, with a hairline
## below it.
func banner_box() -> StyleBox:
	var face := surface_box(GoTheme.BOX_CARD, Color.TRANSPARENT, 1.0)
	var flat := face as StyleBoxFlat
	if flat != null:
		flat.set_corner_radius_all(0)
		flat.set_border_width_all(0)
		flat.border_width_bottom = 1
		flat.border_color = GoUi.color(GoTheme.BORDER)
		flat.shadow_size = 0
	face.content_margin_left = GoUi.metric(GoTheme.GAP)
	face.content_margin_right = GoUi.metric(GoTheme.GAP_SMALL)
	face.content_margin_top = GoUi.metric(GoTheme.GAP)
	face.content_margin_bottom = GoUi.metric(GoTheme.GAP_SMALL)
	return face


## One face of an outlined button (`GoStyle.Tone.OUTLINED`) — [param face] is the normal button's face for
## [param state]. Default: no fill, a 1dp edge in the border colour, a faint accent wash on hover and press.
func outlined_button_box(face: StyleBox, state: StringName) -> StyleBox:
	var flat := face as StyleBoxFlat
	if state == &"focus": return face
	var accent := GoUi.color(GoTheme.ACCENT)
	if flat == null:
		# 🛑 A skin's own face (cut, medieval) keeps its shape and edge; only its fill goes — left whole, the outlined
		#    button looked like the normal one on those presets (2026-10-03 review).
		if &"bg_color" in face:
			var wash := 0.0
			if state == &"hover": wash = 0.08
			elif state == &"pressed" or state == &"hover_pressed": wash = 0.14
			face.set(&"bg_color", Color(accent, wash))
		return face
	flat.bg_color = Color(accent, 0.0)
	if state == &"hover": flat.bg_color = Color(accent, 0.08)
	elif state == &"pressed" or state == &"hover_pressed": flat.bg_color = Color(accent, 0.14)
	flat.border_color = GoUi.color(GoTheme.BORDER) if state != &"disabled" else Color(GoUi.color(GoTheme.BORDER), 0.5)
	flat.set_border_width_all(1)
	flat.shadow_size = 0
	return flat


## The label colour of an outlined button. Default: the accent, pushed until it reads on the page.
func outlined_button_ink() -> Color:
	return readable_on(GoUi.color(GoTheme.ACCENT), GoUi.color(GoTheme.BACKGROUND))


## Taller than any part, so StyleBoxFlat rounds both ends into a pill. 🛑 Not for a box that mixes a pill end with small
## corners — StyleBoxFlat then shrinks every corner by the same ratio (see `GoSkinMaterial.segment_box`).
const FULL_ROUND := 999


## A copy of a theme box of a type variation (`GoPrimaryButton`, `LineEdit` …) — from the current theme, else gohud's
## default theme, else a plain flat box in the surface colour.
## 🔑 Follows the variation to its base: `GoButton` draws with `Button`'s boxes, and asked for itself alone it handed
##    back the plain square — the outlined button came out a bare box (2026-10-02 screenshots).
func variation_box(type: StringName, key: StringName) -> StyleBox:
	# gohud's default theme is read only when the current one lacks it (it is loaded on first use).
	for step in 2:
		var candidate: Theme = GoUi.theme() if step == 0 else GoUi.DEFAULT_THEME
		if candidate == null: continue
		var kind := type
		for depth in 8:
			if kind == &"": break
			if candidate.has_stylebox(key, kind): return candidate.get_stylebox(key, kind).duplicate()
			kind = candidate.get_type_variation_base(kind)
	var flat := StyleBoxFlat.new()
	flat.bg_color = GoUi.color(GoTheme.SURFACE)
	return flat


# ── HUD ────────────────────────────────────────────────────────────────

## 🔑 Face of an **indicator dot** — a carousel's page dots, a badge in dot mode, a chart legend's key. A solid round mark
## [param diameter] tall in [param ink] (a longer box draws a pill — the lit page dot).
## 🛑 Not `badge_box` — that is a text badge's faint face (surface colour, a thin outline, 5dp padding). On an 8dp dot it
##    drew a hollow speck, and a legend key showed its colour only in a hairline (user report 2026-09-23).
func dot_box(ink: Color, diameter := 8.0) -> StyleBox:
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(ink, 1.0)
	flat.set_corner_radius_all(maxi(1, ceili(diameter * 0.5)))
	flat.corner_detail = 8
	flat.set_content_margin_all(0)
	return flat


## Panel for the **small badge** (quantity·shortcut) laid on a slot corner. Hanging it over the corner
## instead of stacking icon and text vertically leaves the icon large and centered (2026-09-13 — stacked
## vertically it was cramped). The panel shape comes from `surface_box`, so on sci-fi it turns into an angular badge by itself.
func badge_box(ink: Color) -> StyleBox:
	# 🛑 It does not follow the panel opacity — a badge is a **marker** that has to keep two characters readable, and it lies on top of the panel below.
	var style := surface_box(GoTheme.BOX_HUD, ink, 1.0)
	style.content_margin_left = badge_pad_x
	style.content_margin_right = badge_pad_x
	style.content_margin_top = badge_pad_y
	style.content_margin_bottom = badge_pad_y
	if &"bg_color" in style: style.set(&"bg_color", GoUi.color(GoTheme.SURFACE_HIGH))
	if &"border_color" in style: style.set(&"border_color", Color(ink, badge_edge_alpha))
	var flat := style as StyleBoxFlat
	if flat != null:
		flat.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS_SMALL))
		flat.set_border_width_all(1)
		flat.shadow_size = 0
	elif &"glow_size" in style:
		style.set(&"glow_size", 0)
	return style


## Dresses a badge's count or words (`GoBadge`, not a sticker) on the [param face] `badge_box(ink)` painted: the badge's
## colour pushed until it reads **on the face the skin actually paints**, no outline. A look whose badge is painted
## solid may outline the words instead (`GoSkinArcadePainted`: white with an ink edge).
## 🛑 Measure against the painted face, not the badge colour. The text used to be picked against red while the skin
##    paints the face in the surface colour: `on_accent` on `surface_high` is 1.69:1 in the default dark theme — the
##    count could not be read (measured 2026-09-23). The slot's quantity badge already reads its face this way.
func dress_badge(label: Label, ink: Color, face: StyleBox) -> void:
	var back := blend(box_background(face), GoUi.color(GoTheme.SURFACE))
	label.add_theme_color_override(&"font_color", readable_on(ink, back))
	label.remove_theme_color_override(&"font_outline_color")
	label.remove_theme_constant_override(&"outline_size")


## Caption plate on a world-tour map node. Skins may provide a smaller pill suited to the map artwork.
func world_tour_caption_box() -> StyleBox:
	return surface_box(GoTheme.BOX_CARD)


## A skin's optional tour-stage picture; null when the skin has no stage artwork.
func world_tour_picture(_stage: int) -> Texture2D:
	return null


## A skin's optional picture for a locked stage on the map; null keeps the stage's own picture, dimmed.
func world_tour_locked_picture() -> Texture2D:
	return null


## Optional stage-specific portrait for the selected World Tour detail panel.
func world_tour_detail_picture(_stage: int) -> Texture2D:
	return null


## Backdrop beneath a full-screen tour map.
func world_tour_backdrop_color() -> Color:
	return opaque_backdrop_color()


## 🏷 Face of a **sticker** — a badge painted solid in [param ink] (`GoBadge.solid`): the "PLAY!" tag slapped on the
## stage you play next, the check on a cleared one. Unlike `badge_box` (a faint plate that whispers a count) it is the
## loudest thing on its card, so it is filled with its colour. Round enough that one glyph or icon reads as a disc.
func sticker_box(ink: Color) -> StyleBox:
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(ink, 1.0)
	flat.border_color = Color(GoUi.color(GoTheme.SURFACE), 0.9)
	flat.set_border_width_all(2)
	flat.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS_SMALL) + 4)
	flat.corner_detail = 8
	flat.content_margin_left = badge_pad_x + 3
	flat.content_margin_right = badge_pad_x + 3
	flat.content_margin_top = badge_pad_y + 2
	flat.content_margin_bottom = badge_pad_y + 2
	return flat


## Dresses the words (or tints the icon colour, read back from `font_color`) on a sticker painted [param ink] — the
## colour that reads on the fill, pushed until it clears the contrast bar. A look may outline it (`GoSkinArcade`).
func dress_sticker(label: Label, ink: Color) -> void:
	var on := GoUi.color(GoTheme.ON_ACCENT)
	label.add_theme_color_override(&"font_color", readable_on(on, Color(ink, 1.0)))
	label.remove_theme_color_override(&"font_outline_color")
	label.remove_theme_constant_override(&"outline_size")


## Panel for one quick slot. `lit` means a cooldown·remaining time is running.
func slot_box(accent: Color, lit: bool) -> StyleBox:
	# 🛑 It does not follow the panel opacity — a quick slot is **a cell you press** and speaks its state through the cooldown tint.
	var style := surface_box(GoTheme.BOX_HUD, accent, 1.0)
	var flat := style as StyleBoxFlat
	if flat == null: return style
	flat.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS_SMALL))
	flat.set_content_margin_all(0)
	flat.bg_color = GoUi.color(GoTheme.SURFACE).lerp(Color(accent, 0.8), slot_tint_lit if lit else slot_tint_idle)
	flat.border_color = Color(accent, 0.95 if lit else 0.45)
	flat.set_border_width_all(slot_border_lit if lit else slot_border_idle)
	# 🛑 Do not use `shadow_size` — a StyleBoxFlat shadow draws one more rectangle separate from the body.
	#    Slots are laid out several at a time on screen, so that drawing cost is multiplied by as many.
	flat.shadow_size = 0
	return flat


## Panel for a snackbar. `compact` gives it tighter padding.
## [param alpha] is the panel background opacity (negative uses `GoTheme.NOTICE_ALPHA`).
func notice_box(accent: Color, compact: bool, alpha := -1.0) -> StyleBox:
	var surface := surface_box(GoTheme.BOX_NOTICE, accent, alpha)
	if compact: surface.set_content_margin_all(GoUi.metric(GoTheme.PADDING_COMPACT))
	return surface


## 💬 The panel of a callout (`GoNotice.callout`): a short line laid over a fight — a coaching tip. Default: the snackbar's.
func callout_box() -> StyleBox:
	return notice_box(Color.TRANSPARENT, true)


## The ink of a callout's words and icon. Default: the text colour.
func callout_ink() -> Color:
	return GoUi.color(GoTheme.TEXT)


## The face of a callout's words; null keeps the theme's label font.
func callout_font() -> Font:
	return null


## Change **only the accent color** of a snackbar panel already in place — no new surface is built.
func tint_notice(box: StyleBox, accent: Color) -> void:
	if box == null or accent.a <= 0: return
	if &"border_color" in box: box.set(&"border_color", Color(accent, 0.55))


## The ring a coach mark draws around its target control.
func coach_ring_box(accent: Color) -> StyleBox:
	var ring := disc_box(48, accent, 0.0, 1.0)
	if &"border_width_left" in ring:
		ring.set(&"border_width_left", 2)
		ring.set(&"border_width_top", 2)
		ring.set(&"border_width_right", 2)
		ring.set(&"border_width_bottom", 2)
	return ring


# ── Window chrome and the feel of a press ──────────────────────────────
#
# 🔑 The hooks a look uses to change **how a window's head and a press look and feel**, not only its colours. The
#    defaults do nothing, so every look that does not override them stays exactly as it was. `GoSkinKids` uses them
#    for a ribbon behind a window title, a round candy close button and a jelly squish on press; `GoSkinArcade` for a
#    gold banner with an outlined white title (`dress_title`), a round red key and a pop.

## The plate behind a window's title (`GoSurface`). `null`: the title sits on the window face, as it always has.
## A look that returns one gets the title centred on it, shrunk (down to `title_plate_min_size`) to stay on one line.
func title_plate_box() -> StyleBox:
	return null


## The title's colour on `title_plate_box()` (transparent: the theme's title colour).
func title_plate_ink() -> Color:
	return Color.TRANSPARENT


## 🌫 What a window's scrim wears over its colour (`GoSurface`, `GoDrawer`, `GoStyle.scrim()`). `null`: a plain veil in
## the scrim colour, as it always was — the default. A look may frost the game behind (`GoSkinArcade.arcade_scrim_blur`,
## built with `blur_material()`). 🛑 A transparent scrim (a dropdown, a popover) never wears it: what is behind must
## stay sharp there.
func scrim_material() -> Material:
	return null


## The material a scrim wears now: `scrim_material()` while `GoConfig.scrim_blur` is on, else `null` (the flat dim).
## 🔑 Widgets call this, never `scrim_material()` directly, so the quality switch reaches every scrim.
func scrim_material_now() -> Material:
	return scrim_material() if GoUi.config.scrim_blur else null


## The blurred shader a frosted scrim uses: what is on screen behind it, blurred by [param strength] (1–4, the mip level
## read; the taps spread with it), then veiled with the scrim's own colour. The scrim's alpha also fades the blur in and
## out, so a drawer's scrim that animates its colour from clear to the veil frosts the game as it comes in.
## 🛑 It reads the screen (`hint_screen_texture`) — one copy of the screen per frame while a scrim is up. Off by default.
static func blur_material(strength: float) -> ShaderMaterial:
	if _blur_shader == null:
		_blur_shader = Shader.new()
		_blur_shader.code = BLUR_SHADER
	var material := ShaderMaterial.new()
	material.shader = _blur_shader
	var level := clampf(strength, 0.0, 4.0)
	material.set_shader_parameter(&"lod", level)
	material.set_shader_parameter(&"spread", 1.5 + level * 1.5)
	return material


static var _blur_shader: Shader = null
## The scrim blur: nine taps of the screen behind, at a mip level, veiled with the node colour. `cover` fades the whole
## layer in with the veil's alpha (×4, so a 25% veil already frosts fully).
const BLUR_SHADER := """shader_type canvas_item;
render_mode unshaded;
uniform sampler2D behind : hint_screen_texture, filter_linear_mipmap;
uniform float lod = 2.0;
uniform float spread = 4.5;
void fragment() {
	vec2 step = SCREEN_PIXEL_SIZE * spread;
	vec3 sum = vec3(0.0);
	float weight = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			float w = (x == 0 && y == 0) ? 4.0 : ((x == 0 || y == 0) ? 2.0 : 1.0);
			sum += textureLod(behind, SCREEN_UV + vec2(float(x), float(y)) * step, lod).rgb * w;
			weight += w;
		}
	}
	vec4 veil = COLOR;
	COLOR = vec4(mix(sum / weight, veil.rgb, veil.a), clamp(veil.a * 4.0, 0.0, 1.0));
}
"""


## The smallest a title on a plate shrinks to before it may fold to a second line (dp).
func title_plate_min_size() -> int:
	return 15


## The clear room a `GoGlyphButton` label fitted to its key (`fit_label`) keeps inside the face's padding on each side
## (dp): it shrinks before its letters reach the key's rounded ends.
func button_fit_pad() -> float:
	return 0.0


## How far down from a key's top edge the painted gloss across its top reaches (dp), on [param face] drawn
## [param height] tall — a `GoGlyphButton` label fitted to its key (`fit_label`) keeps its ink, accents included, under
## it (ÉQUIPER, ODRZUĆ, ZAŁÓŻ). 0: the face has no gloss to keep clear of.
func button_gloss_bottom(_face: StyleBox, _height: float) -> float:
	return 0.0


## How far down from a title plate's top edge its painted gloss reaches (dp), on [param face] drawn [param height]
## tall — a window's title on it keeps its ink, accents included, under it (Russian ТЕПЕРЬ ТВОЁ!). 0: no gloss.
func title_plate_gloss_bottom(_face: StyleBox, _height: float) -> float:
	return 0.0


## The clear room a title on a plate keeps from each of the plate's ends (dp): it shrinks (or the `SCALE` card widens)
## before its words reach the plate's rounded ends.
func title_plate_pad() -> float:
	return 0.0


## The size of a window's title on its plate before it shrinks to fit (dp). 0: the title's role size.
func title_plate_font_size() -> int:
	return 0


## How much of the head a window's title plate takes (dp). 0: as tall as its title. A taller title grows the plate
## down over the gap below (drawn, not laid out), as the game's ribbon does.
func title_plate_height() -> float:
	return 0.0


## Dresses a window's title label (`GoSurface`) — an outline round the letters, say. Called whenever the window takes
## the look, after the window has lifted the label's `font_outline_color` and `outline_size` overrides, so a look that
## leaves this empty gets the plain title back. `GoSkinArcade` outlines its white title in ink.
func dress_title(_label: Label) -> void:
	pass


## Dresses a window's close button (`GoSurface`) — called whenever the window takes the look. The window lifts its
## own overrides off the button first, so a look that leaves this empty gets the theme's plain icon button back.
func dress_close_button(_button: GoIconButton) -> void:
	pass


## Dresses a search bar's clear button (`GoSearchBar`) — called whenever the bar takes the look. The bar lifts its
## own overrides off the button first (`undress_close_button`), so a look that leaves this empty keeps the theme's
## plain icon button.
func dress_search_clear(_button: GoIconButton) -> void:
	pass


## Lifts what a look's `dress_close_button` put on a button — its faces, and the glyph's inks a look marked as its own
## (`go_dressed_inks`), so a host's own inks stay.
static func undress_close_button(button: GoIconButton) -> void:
	for state in [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled"]:
		button.remove_theme_stylebox_override(state)
	for ink: StringName in button.get_meta(&"go_dressed_inks", []):
		button.remove_theme_color_override(ink)
	button.remove_meta(&"go_dressed_inks")
	button.icon_tint = Color.TRANSPARENT


## What a press feels like: called with the control the moment a finger or the mouse goes down on a button gohud
## made (`GoStyle.style_button`, `list_row`, `GoSlot`, `GoIconButton`). The default does nothing.
## 🛑 Change only `scale`/`pivot_offset` (or draw over it) — never its size or position, which the layout owns.
func press_feedback(_control: Control) -> void:
	pass


# ── Direct drawing ─────────────────────────────────────────────────────

## The virtual joystick. Coordinates and state are computed by the widget and passed in — this **only draws**.
## 🛑 Draw shapes of the same kind together — the canvas breaks the draw call every time the command type changes.
func draw_joystick(canvas: CanvasItem, center: Vector2, knob: Vector2, radius: float,
		knob_radius: float, ink: Color, base: Color, active: bool) -> void:
	if draw_joystick_art(canvas, center, knob, radius, knob_radius, active): return
	canvas.draw_circle(center, radius, Color(base, joystick_base_alpha))
	canvas.draw_circle(knob, knob_radius, Color(ink, 0.85 if active else 0.55))
	canvas.draw_arc(center, radius, 0, TAU, 48, Color(ink, joystick_ring_alpha), joystick_ring_width, true)


## 🕹️ Draws the joystick from `joystick_art()` when the skin has it (and says so) — the dish, then the knob over a soft
## drop shadow, see-through at rest so it does not hide the view. A skin that overrides `draw_joystick` calls it first.
## [param ink] tints it (a `GoTouchButton` `stick` in its `stick_ink`); white keeps the art's own colours.
func draw_joystick_art(canvas: CanvasItem, center: Vector2, knob: Vector2, radius: float, knob_radius: float,
		active: bool, ink := Color.WHITE) -> bool:
	var dish := joystick_art(false)
	var cap := joystick_art(true)
	if dish == null or cap == null: return false
	var tint := Color(ink, ink.a * (joystick_active_alpha if active else joystick_idle_alpha))
	draw_touch_sprite(canvas, dish, center, radius, tint, false)
	draw_touch_sprite(canvas, cap, knob, knob_radius, tint, true)
	return true


## 🕹️ The painted joystick — [param knob] true for the knob, false for the dish. null — the default — draws circles.
func joystick_art(_knob: bool) -> Texture2D:
	return null


## 🕹️ A round touch sprite [param picture] centred on [param center], [param radius] to its rim, tinted [param tint] —
## over a disc of `touch_shadow_ink()` dropped 4 dp when [param shadow]. `GoJoystick` and `GoTouchButton` draw with it.
func draw_touch_sprite(canvas: CanvasItem, picture: Texture2D, center: Vector2, radius: float, tint: Color,
		shadow: bool) -> void:
	if shadow:
		canvas.draw_circle(center + Vector2(0.0, 4.0), radius, Color(touch_shadow_ink(), 0.35 * tint.a))
	canvas.draw_texture_rect(picture, Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, tint)


## 🕹️ A `GoTouchButton` `stick`'s tint when it sets no `stick_ink`: `accent`, lightened so the glass still reads.
func touch_stick_ink() -> Color:
	return GoUi.color(GoTheme.ACCENT).lerp(Color.WHITE, 0.55)


## 🕹️ The colour of a `GoTouchButton` `stick`'s aim wedge. The default is `accent`, lightened.
func touch_aim_ink() -> Color:
	return GoUi.color(GoTheme.ACCENT).lerp(Color.WHITE, 0.35)


## 🕹️ A `GoTouchButton` `stick`'s aim wedge: a soft fan from the dish's [param center] toward [param pull] (length 0~1:
## the stronger, the brighter), out to just inside the rim. Only draws.
func draw_aim_wedge(canvas: CanvasItem, center: Vector2, radius: float, pull: Vector2) -> void:
	var strength := clampf(pull.length(), 0.0, 1.0)
	if strength <= 0.0: return
	var ink := touch_aim_ink()
	var heading := pull.angle()
	var spread := deg_to_rad(AIM_WEDGE_DEGREES) / 2.0
	var points := PackedVector2Array([center])
	var colors := PackedColorArray([Color(ink, 0.0)])
	for i in AIM_WEDGE_STEPS + 1:
		var a := heading - spread + spread * 2.0 * i / AIM_WEDGE_STEPS
		points.append(center + Vector2.from_angle(a) * radius * 0.94)
		colors.append(Color(ink, 0.35 + 0.4 * strength))
	canvas.draw_polygon(points, colors)
	canvas.draw_arc(center, radius * 0.94, heading - spread, heading + spread, AIM_WEDGE_STEPS,
		Color(ink.lerp(Color.WHITE, 0.5), 0.6 + 0.4 * strength), maxf(2.0, radius * 0.05), true)


## 🕹️ The soft shadow under a touch button or stick knob (drawn at 35% of the button's own opacity).
func touch_shadow_ink() -> Color:
	return Color.BLACK


## 🕹️ The edge round a touch button's label and caption (white text, 5 dp edge).
func touch_outline_ink() -> Color:
	return Color.BLACK


## 🕹️ The arc of a `GoTouchButton`'s cooldown ring: the share of the wait still to run. The default is `danger`.
func touch_cooldown_ink() -> Color:
	return GoUi.color(GoTheme.DANGER)


## 🎯 The dim a `GoSpotlight` lays round its hole. The default is black at 55 %.
func spotlight_dim() -> Color:
	return Color(0.0, 0.0, 0.0, 0.55)


## 🎯 The ring a `GoSpotlight` draws on the edge of its hole (it stays after the dim fades). The default is a 4 dp
## `accent` outline, 12 dp round.
func spotlight_ring_box() -> StyleBox:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.set_border_width_all(4)
	ring.border_color = GoUi.color(GoTheme.ACCENT)
	ring.set_corner_radius_all(12)
	return ring


## ✏️ The ink of a `GoEditFrame` in [param state] (`GoEditFrame.State`). The default: `accent` while idle or selected,
## `warning` for an overlap, `muted` for a ghost.
func edit_frame_ink(state: int) -> Color:
	match state:
		GoEditFrame.State.WARNING: return GoUi.color(GoTheme.WARNING)
		GoEditFrame.State.GHOST: return GoUi.color(GoTheme.MUTED)
	return GoUi.color(GoTheme.ACCENT)


## ✏️ A `GoEditFrame`: its outline on [param rect] (a ring when [param circle]) in [param state], with a handle on each
## of [param handles]. The default: IDLE a 2 dp dashed outline; SELECTED and WARNING a 3 dp solid one over a light wash
## of the ink, each handle a `surface` dot ringed in the ink; GHOST a dashed outline over a `scrim` veil with the icon
## set's `EYE_OFF` in the middle. Every line rides on a thin `shadow` edge so it reads on any scene.
func draw_edit_frame(canvas: CanvasItem, rect: Rect2, state: int, circle: bool, handles: PackedVector2Array) -> void:
	var ink := edit_frame_ink(state)
	var dark := Color(GoUi.color(GoTheme.SHADOW), 0.45)
	var solid := state == GoEditFrame.State.SELECTED or state == GoEditFrame.State.WARNING
	var width := 3.0 if solid else 2.0
	var center := rect.get_center()
	var radius := minf(rect.size.x, rect.size.y) / 2.0
	if state == GoEditFrame.State.GHOST:
		var veil := Color(GoUi.color(GoTheme.SCRIM), 0.5)
		if circle: canvas.draw_circle(center, radius, veil, true, -1.0, true)
		else: canvas.draw_rect(rect, veil)
		var eye := GoUi.icons().texture(GoIconSet.EYE_OFF)
		if eye != null:
			var side := clampf(radius * 0.8, 16.0, 40.0)
			canvas.draw_texture_rect(eye, Rect2(center - Vector2(side, side) / 2.0, Vector2(side, side)), false,
				GoUi.color(GoTheme.ON_ACCENT))
	elif solid:
		var wash := Color(ink, 0.16)
		if circle: canvas.draw_circle(center, radius, wash, true, -1.0, true)
		else: canvas.draw_rect(rect, wash)
	if circle:
		canvas.draw_arc(center, radius, 0.0, TAU, 64, dark, width + 2.0, true)
		if solid:
			canvas.draw_arc(center, radius, 0.0, TAU, 64, ink, width, true)
		else:
			var dashes := maxi(8, int(TAU * radius / 14.0))
			for i in dashes:
				var a := TAU * i / dashes
				canvas.draw_arc(center, radius, a, a + TAU / dashes * 0.55, 6, ink, width, true)
	else:
		var corners := [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
		for i in 4:
			var a: Vector2 = corners[i]
			var b: Vector2 = corners[(i + 1) % 4]
			canvas.draw_line(a, b, dark, width + 2.0, true)
			if solid: canvas.draw_line(a, b, ink, width, true)
			else: canvas.draw_dashed_line(a, b, ink, width, 8.0, true, true)
	var fill := GoUi.color(GoTheme.SURFACE)
	for at in handles:
		canvas.draw_circle(at, 7.0, dark, true, -1.0, true)
		canvas.draw_circle(at, 6.0, fill, true, -1.0, true)
		canvas.draw_arc(at, 6.0, 0.0, TAU, 24, ink, 2.5, true)


## 👆 One ghost fingertip of a `GoGestureHint` at [param at], [param radius] dp, [param ink] its rim, [param strength]
## (0..1) how much of it shows — a trail copy is drawn the same way, fainter and smaller. The default reads on a bright
## sky and a dark floor alike: a soft `shadow` rim dropped 3 dp, a `surface` disc at 0.62, a 3 dp [param ink] rim and a
## thin `shadow` line round the rim.
func draw_gesture_touch(canvas: CanvasItem, at: Vector2, radius: float, ink: Color, strength: float) -> void:
	if strength <= 0.0 or radius <= 0.0: return
	var fill := GoUi.color(GoTheme.SURFACE)
	var dark := GoUi.color(GoTheme.SHADOW)
	var rim := maxf(3.0, radius * 0.1)
	# A ring, not a disc: the fill stays as light on a dark floor as on the sky.
	canvas.draw_arc(at + Vector2(0.0, 3.0), radius + rim * 0.5, 0.0, TAU, 48, Color(dark, 0.35 * strength), rim + 3.0, true)
	canvas.draw_circle(at, radius, Color(fill, 0.62 * strength), true, -1.0, true)
	canvas.draw_arc(at, radius + rim * 0.5 + 0.75, 0.0, TAU, 48, Color(dark, 0.35 * strength), rim + 1.5, true)
	canvas.draw_arc(at, radius, 0.0, TAU, 48, Color(ink, ink.a * strength), rim, true)


## 👆 The fill of a `GoGestureHint`'s arrows: the lightest of the look's `surface`, `on_accent` and `text` tokens —
## white in a light look — so, with the dark outline round it, an arrow reads on a bright sky and a dark floor alike.
func gesture_arrow_fill() -> Color:
	var best := GoUi.color(GoTheme.SURFACE)
	for token in [GoTheme.ON_ACCENT, GoTheme.TEXT]:
		var c := GoUi.color(token)
		if c.get_luminance() > best.get_luminance(): best = c
	return Color(best, 1.0)


## 👆 A `GoGestureHint`'s arrow: a shaft and a big head, [param length] dp from tail to tip, starting at [param at] and
## pointing along [param direction] (unit), filled with [param ink] (the hint passes `gesture_arrow_fill()`) inside a
## 3 dp `shadow` outline at 0.8. [param strength] (0..1) is how much of it shows; [param thickness] is the shaft's
## width (≤ 0 takes 17 % of the length); [param both_ends] draws a head at each end (the still frame's "out and in").
func draw_gesture_arrow(canvas: CanvasItem, at: Vector2, direction: Vector2, length: float, ink: Color,
		strength: float, thickness := 0.0, both_ends := false) -> void:
	if strength <= 0.0 or length <= 0.0 or direction.is_zero_approx(): return
	var d := direction.normalized()
	var side := d.orthogonal()
	var half_shaft := (thickness if thickness > 0.0 else length * 0.17) * 0.5
	var head := length * (0.36 if both_ends else 0.45)
	var half_head := maxf(length * 0.3, half_shaft * 2.2)
	var tail := at
	var tip := at + d * length
	var neck := tip - d * head
	var points := PackedVector2Array()
	if both_ends:
		var back_neck := tail + d * head
		points = PackedVector2Array([tail, back_neck + side * half_head, back_neck + side * half_shaft,
			neck + side * half_shaft, neck + side * half_head, tip, neck - side * half_head, neck - side * half_shaft,
			back_neck - side * half_shaft, back_neck - side * half_head])
	else:
		points = PackedVector2Array([tail + side * half_shaft, neck + side * half_shaft, neck + side * half_head, tip,
			neck - side * half_head, neck - side * half_shaft, tail - side * half_shaft])
	var dark := Color(GoUi.color(GoTheme.SHADOW), 0.8 * strength)
	for outline in Geometry2D.offset_polygon(points, 3.0, Geometry2D.JOIN_ROUND):
		canvas.draw_colored_polygon(outline, dark)
		outline.append(outline[0])
		canvas.draw_polyline(outline, dark, 1.0, true)  # a soft outer edge
	canvas.draw_colored_polygon(points, Color(ink, ink.a * strength))


## 📋 A `GoTaskCard`'s title. The default is the `heading` token (the accent where a look names no heading).
func task_title_ink() -> Color:
	return GoUi.color(GoTheme.HEADING)


## 📋 A `GoTaskCard`'s hint line (what to try when stuck). The default is the `alert` token (the danger ink where a
## look names no alert).
func task_hint_ink() -> Color:
	return GoUi.color(GoTheme.ALERT)


## 📈 The band behind a `GoPerfReadout`: dark and see-through so the readout reads over any scene. The default is
## black at 55 %, 4 dp round, 6 dp padding.
func perf_box() -> StyleBox:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.0, 0.0, 0.0, 0.55)
	box.set_corner_radius_all(4)
	box.set_content_margin_all(6)
	return box


## 📈 A `GoPerfReadout`'s ink by how well the frame rate is doing — 0 good, 1 warning, 2 bad. The defaults are
## `success`, `warning` and `danger`.
func perf_ink(level: int) -> Color:
	return GoUi.color([GoTheme.SUCCESS, GoTheme.WARNING, GoTheme.DANGER][clampi(level, 0, 2)])


## 📈 A `GoPerfReadout`'s font. null (the default) keeps the theme's.
func perf_font() -> Font:
	return null


## The font a look draws marks such as a `GoTaskCard` chip's ✓ in when its text font lacks them; widgets add it
## as a fallback under the theme's font. null (the default) keeps the theme's font alone.
func symbol_font() -> Font:
	return null


## How many chunks a `GoBar` is split into when it leaves the choice to the look (`GoBar.segments = -1`). 0: one
## smooth bar — the default; the arcade looks split a bar into chunky segments.
func bar_ticks() -> int:
	return 0


## 📊 A frame a `GoBar` draws instead of its `ProgressBar`: a rounded groove whose fill is a gradient clipped to its
## inner shape (the painted HUD's power and stability bars). Its content margins reserve the rim; the fill is clipped
## with [method bar_fill_clip_box]. null — the default — keeps the theme's `ProgressBar`.
func bar_frame_box() -> StyleBox:
	return null


## The rounded mask for a framed bar's fill, inside [method bar_frame_box]'s content margins. It is used only for
## clipping, never drawn over the frame. The default keeps the frame's shape; a rimmed skin supplies its inner shape.
func bar_fill_clip_box() -> StyleBox:
	return bar_frame_box()


## 🎮 A `GoHudCard` gauge's board (a cooldown readout): [param lit] when the ability is ready. The default is the HUD
## board with a `danger`-rimmed accent when lit.
func hud_gauge_box(lit: bool) -> StyleBox:
	return floating_box(GoTheme.BOX_HUD, GoUi.color(GoTheme.DANGER) if lit else Color.TRANSPARENT)


## 🎮 The colour a HUD warns in — a `GoHudCard` clock running out. The default is the `alert` token (the danger ink
## where a look names no alert).
func hud_alert_ink() -> Color:
	return GoUi.color(GoTheme.ALERT)


## ⌨️ The cap a `GoHudButton` shows its key on ("Esc" beside the pause button). The default is `kbd_box()`.
func hud_key_hint_box() -> StyleBox:
	return kbd_box()


## ⌨️ The key's colour on a `GoHudButton` cap. The default is `kbd_ink()`.
func hud_key_hint_ink() -> Color:
	return kbd_ink()


## 🖼️ How a picture button (`GoIconButton.art`) darkens while pressed — a multiply over its own colours.
func picture_press_tint() -> Color:
	return Color(0.8, 0.8, 0.8)


## ⏱️ The disc a `GoCountdown` step sits on — [param final] for the last ("GO!"). null — the default — draws a round
## `accent` / `success` disc instead.
func countdown_disc(final: bool) -> Texture2D:
	return null


## ⏱️ The colour of a `GoCountdown` step. The default is the theme's `warning`.
func countdown_ink() -> Color:
	return GoUi.color(GoTheme.WARNING)


## 🏷️ A `GoNameplate`'s box in [param fill] (a character's colour, or `nameplate_own_fill()`). The default is a
## rounded tag with a thin dark rim, a little see-through, the name 4 px clear of the rim on each side.
func nameplate_box(fill: Color) -> StyleBox:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(fill, 0.92)
	box.set_corner_radius_all(8)
	box.set_border_width_all(2)
	box.border_color = GoUi.color(GoTheme.BACKGROUND)
	# 🛑 A content margin is measured from the box's outer edge, the rim included: 2 would put the letters on the rim.
	box.content_margin_left = 6.0
	box.content_margin_right = 6.0
	box.anti_aliasing = true
	return box


## 🏷️ The fill of the player's own `GoNameplate`. The default is the theme's `warning`.
func nameplate_own_fill() -> Color:
	return GoUi.color(GoTheme.WARNING)


## 🏷️ A `GoNameplate`'s name colour — [param own] on the player's own plate.
## The default is black on the player's own plate, white on the others.
func nameplate_ink(own: bool) -> Color:
	return Color.BLACK if own else Color.WHITE


## 🏷️ The edge round a `GoNameplate`'s name (px) — [param own] on the player's own plate. The default is 3, none on
## the own plate.
func nameplate_outline(own: bool) -> int:
	return 0 if own else 3


## 🏷️ The colour of the edge round a `GoNameplate`'s name. The default is black.
func nameplate_outline_ink() -> Color:
	return Color.BLACK


## 📋 A `GoMiniBoard`'s card — a small corner board (a mode's clock and a few standings rows) that must hide as little
## of the play as it can. The default is the `surface` colour with a thin `text` rim and a 2 px drop under it.
func mini_board_box() -> StyleBox:
	var box := StyleBoxFlat.new()
	box.bg_color = GoUi.color(GoTheme.SURFACE)
	box.set_corner_radius_all(12)
	box.set_border_width_all(2)
	box.border_color = GoUi.color(GoTheme.TEXT)
	box.shadow_color = Color(GoUi.color(GoTheme.TEXT), 0.35)
	box.shadow_offset = Vector2(0.0, 3.0)
	box.anti_aliasing = true
	box.content_margin_left = 6.0
	box.content_margin_right = 6.0
	box.content_margin_top = 4.0
	box.content_margin_bottom = 5.0
	return box


## 📋 One standings row on a `GoMiniBoard` — [param own] for the player's own row, [param hot] for the one the board
## points out (the crown's holder). The default is a `surface_soft` row with an `accent` rim, the own row in
## `warning`, the hot row ringed in a `warning` glow.
func mini_row_box(own: bool, hot: bool) -> StyleBox:
	var box := StyleBoxFlat.new()
	box.bg_color = GoUi.color(GoTheme.WARNING) if own else GoUi.color(GoTheme.SURFACE_SOFT)
	box.set_corner_radius_all(7)
	box.set_border_width_all(2)
	box.border_color = GoUi.color(GoTheme.WARNING).darkened(0.25) if own else GoUi.color(GoTheme.ACCENT)
	if hot:
		box.shadow_color = Color(GoUi.color(GoTheme.WARNING), 0.9)
		box.shadow_size = 4
	box.anti_aliasing = true
	box.content_margin_left = 3.0
	box.content_margin_right = 7.0
	return box


## The ticks that split a bar into [param count] chunks, over the whole of [param rect] (the groove and the fill) —
## decoration only, the fill still moves smoothly. The default cuts thin notches in the surface colour.
func draw_bar_ticks(canvas: CanvasItem, rect: Rect2, count: int) -> void:
	if count < 2 or rect.size.x < float(count) * 4.0: return
	var notch := Color(GoUi.color(GoTheme.SURFACE), 0.85)
	for index in range(1, count):
		var x := roundf(rect.position.x + rect.size.x * float(index) / float(count))
		canvas.draw_line(Vector2(x, rect.position.y), Vector2(x, rect.end.y), notch, 1.0)


## 📶 A `GoSignalBars` meter's bars, on [param canvas]: [param rects] left to right (the short one first), the first
## [param lit] of them in [param ink], the rest in [param dim]. The default draws plain rounded bars.
func draw_signal_bars(canvas: CanvasItem, rects: Array[Rect2], lit: int, ink: Color, dim: Color) -> void:
	var face := StyleBoxFlat.new()
	face.anti_aliasing = true
	for index in rects.size():
		var rect := rects[index]
		face.bg_color = ink if index < lit else dim
		face.set_corner_radius_all(roundi(minf(rect.size.x, rect.size.y) * 0.3))
		face.draw(canvas.get_canvas_item(), rect)


## The arrow reaching from the coach-mark card to its target.
func draw_coach_pointer(canvas: CanvasItem, start: Vector2, tip: Vector2,
		direction: Vector2, ink: Color) -> void:
	canvas.draw_line(start, tip, ink, 2.0, true)
	var wing := direction.orthogonal() * 4.0
	canvas.draw_colored_polygon(PackedVector2Array([
		tip, tip - direction * 8.0 + wing, tip - direction * 8.0 - wing]), ink)


# ── Painted widgets: level cards, key clusters, window extras ─────────
#
# 🔑 Hooks the level-select card (`GoLevelCard`), the key cluster (`GoKeyCluster`) and a window's extras (`GoSurface`'s
#    title glyph, overhanging ribbon and opaque backdrop) read. Every default keeps a plain look working with no art.

## The colour a finished keycap (`GoKbd.done`) is tinted — the game's training-chip green.
const KBD_DONE := Color("#8ff0a4")


## A picture a widget may wear, by [param name] (`check`, `lock`, `person`, `play_tag`, `pointer`; the HUD's `avatar_head`,
## `bolt`, `opponents_badge`, `stopwatch`, `pause_button`, `shield`, `powerup_banana`, `powerup_trap`, `powerup_reflect`,
## `powerup_bomb`, `powerup_flashbang`, `powerup_super_magnet`; the magnet dial's `dial_attract`, `dial_repulse`, `dial_off`,
## `dial_arrow`, `mouse_left`, `mouse_right`, `item_box`, `item_box_empty`; the touch keys' `btn_attract`, `btn_repulse`, `btn_jump`, `btn_banana`, `btn_trap`,
## `btn_flashbang`, `stick_base`,
## `stick_knob`…). `null`: the widget falls back to an icon from the icon set or a drawn
## plate. A look with painted art returns its own.
func widget_art(_name: StringName) -> Texture2D:
	return null


# ── 🏆 Leaderboard controls (GoCategoryButton, GoPageStepper, GoStatePanel, GoGlyphButton.glow) ──────────

## A category button's painted plate in [param state] (`normal`, `pressed`, `disabled`…), gold when [param selected],
## laid over the theme's `GoCategoryButton` / `GoCategoryButtonSelected` face (the widget keeps that face's padding).
## `null` (here): the theme's face is the plate.
func category_button_art(_selected: bool, _state: StringName) -> StyleBox:
	return null


## The page stepper's painted plate. `null` (here): the theme's `GoPagePlate` face.
func page_plate_art() -> StyleBox:
	return null


## The page dots under a page stepper's name: the current page's dot, then every other dot.
func page_dot_colors() -> PackedColorArray:
	return PackedColorArray([GoUi.color(GoTheme.TEXT), Color(GoUi.color(GoTheme.ACCENT), 0.55)])


## The head dash of a state panel's loading ring; the dashes behind it fade from it toward the panel.
func loading_ring_color() -> Color:
	return GoUi.color(GoTheme.ACCENT)


## The soft light round a button that glows (`GoGlyphButton.glow`): the picked difficulty, say.
func button_glow_color() -> Color:
	return Color(GoUi.color(GoTheme.SURFACE_HIGH), 0.75)


## The ring round a selected tile (`GoLevelCard.selected`) — drawn over the tile, its centre left open.
func selection_ring_box() -> StyleBox:
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = Color(GoUi.color(GoTheme.WARNING), 1.0)
	ring.set_border_width_all(3)
	ring.set_corner_radius_all(GoUi.metric(GoTheme.RADIUS_LARGE))
	ring.corner_detail = 8
	ring.anti_aliasing = true
	return ring


## One key of a `GoKeyCluster` (the WASD / arrow diagram). The default is the `GoKbd` cap; its padding is not used,
## the key is drawn at the cluster's own size.
func key_cluster_box() -> StyleBox:
	return kbd_box()


## A `GoKbd` cap once its key has been pressed (`done`) — the same cap tinted green. A painted cap takes the tint, a
## drawn one has its fill pulled to [constant KBD_DONE].
func kbd_done_box() -> StyleBox:
	var face := kbd_box()
	# A painted face (`tint` and `face_color`, no fill): tint the art, and name the tinted colour for the ink.
	if &"tint" in face and &"face_color" in face and not (&"bg_color" in face):
		face.set(&"tint", KBD_DONE)
		var named: Color = face.get(&"face_color")
		face.set(&"face_color", named * KBD_DONE if named.a > 0.0 else KBD_DONE)
		return face
	var filled := false
	for key in [&"bg_color", &"bottom_color", &"end_color"]:
		if key in face:
			var was: Color = face.get(key)
			if was.a > 0.0:
				face.set(key, Color(KBD_DONE, maxf(was.a, 0.9)))
				filled = true
	if &"draw_center" in face and not bool(face.get(&"draw_center")): filled = false
	# 🛑 A cap drawn as an outline alone (material_light: a clear fill) would recolour nothing — it gets a green fill.
	if not filled and &"bg_color" in face:
		face.set(&"bg_color", KBD_DONE)
		if &"draw_center" in face: face.set(&"draw_center", true)
	return face


## The word on a done cap — the cap's ink, pushed until it reads on the green as seen (the cap laid over the page).
func kbd_done_ink() -> Color:
	var seen := blend(box_background(kbd_done_box()), Color(GoUi.color(GoTheme.BACKGROUND), 1.0))
	return readable_on(kbd_ink(), seen)


## How far a window's title plate reaches past the card: x past each side, y above the top edge. `Vector2.ZERO`: the
## title sits inside the card, as it always has. A look with a ribbon that hangs over the edge returns its reach.
func title_plate_overhang() -> Vector2:
	return Vector2.ZERO


## The solid colour under an opaque window (`GoSurface.opaque`) — shown when the world behind is not drawn.
func opaque_backdrop_color() -> Color:
	return Color(GoUi.color(GoTheme.BACKGROUND), 1.0)


# ── The window frame ──────────────────────────────────────────────────
#
# 🔑 How a centred `GoSurface` is framed: which card it wears, the padding inside it, the gap between its rows and its
#    width. Every default keeps the window gohud always drew; arcade_light returns the game's `PaintedDialog`.

## The theme type variation a window's card wears. `GoTheme.VAR_PANEL`: the theme's panel.
func window_card_variation() -> StringName:
	return GoTheme.VAR_PANEL


## The padding inside a window's card on top of the card face's own (dp). -1: the theme's `padding` token
## (`padding_compact` on a small screen). A look whose card face carries its padding returns 0.
func window_padding() -> int:
	return -1


## The gap between a window's rows — its head, its body's rows, its footer (dp). -1: the theme's `gap` token
## (`gap_small` on a small screen) between the sections, the body's own gap inside it.
func window_gap() -> int:
	return -1


## What a centred window has in its head's corner: `&"close"` (the close button — the default), `&"art"` (a picture,
## `window_corner_art()`, with no close button: Escape and Back still close it) or `&"none"`.
func window_corner() -> StringName:
	return &"close"


## The picture in a window's corner when `window_corner()` is `&"art"`.
func window_corner_art() -> Texture2D:
	return null


## Where the corner art sits and how big it is (dp), from the top-left corner of the title plate as drawn (past its
## bleed); on the right it is mirrored. `Rect2()`: the art's own size, on the corner.
func window_corner_rect() -> Rect2:
	return Rect2()


## Where a window's close key sits (`GoSurface.show_close_key`) and how big it is (dp), measured like
## `window_corner_rect()` but from the plate's **other** end — so it mirrors the corner art: on the right while the art
## is on the left. `Rect2()`: a `GoConfig.close_button_visual` key on the corner.
func window_close_key_rect() -> Rect2:
	return Rect2()


## A centred window's width (dp). 0: `GoConfig.surface_max_width`. A surface's own `max_width` always wins, and a
## narrow screen still narrows it.
func window_width() -> float:
	return 0.0


## How far a centred window keeps off the screen's edge (dp). Negative: the theme's `SCREEN_MARGIN` (shrinking on very
## narrow screens). A look with a fixed `window_width()` and 0 here sizes its window the way a `CenterContainer` does:
## that width whenever the screen has it, the whole screen when it does not — no width ratio either.
func window_screen_margin() -> float:
	return -1.0


## How a window samples its textures (`CanvasItem.texture_filter`, set on the whole `GoSurface`).
## `TEXTURE_FILTER_PARENT_NODE`: whatever the scene around it uses.
func window_texture_filter() -> CanvasItem.TextureFilter:
	return CanvasItem.TEXTURE_FILTER_PARENT_NODE


## The variation of an inset a window's body holds (`GoSurface.add_inset`). `GoTheme.VAR_CARD`: the theme's card.
func window_inset_variation() -> StringName:
	return GoTheme.VAR_CARD


## The height of a window's glyph buttons (`GoSurface.add_gloss`, dp). 0: the button's own.
func window_button_height() -> float:
	return 0.0


## The gap between the buttons of a window's row (`GoSurface.add_row`, dp). -1: the theme's `gap` token.
func window_button_gap() -> int:
	return -1


## The free room a card fitted to the screen keeps off the safe area's edge, its overhang included (dp) —
## `GoFitBox` and a `GoSurface` with `fit_mode` `SCALE`. Negative: the theme's `SCREEN_MARGIN`.
func window_fit_pad() -> float:
	return -1.0


## How short a fitted card's scrolling list may get (dp) before the card shrinks instead — about two rows, so a
## list that has to scroll still shows that it holds more.
func window_flex_min_height() -> float:
	return 96.0


## The focus mode of the controls gohud builds (buttons, sliders, switches, level cards, pickers), given the one
## the control would take ([param default_mode]). Default: that one, so the keyboard and a gamepad reach them.
func control_focus_mode(default_mode := Control.FOCUS_ALL) -> Control.FocusMode:
	return default_mode
