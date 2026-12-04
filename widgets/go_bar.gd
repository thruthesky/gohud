## 📊 **Value bar** — one row that shows "how much is left": HP, MP, XP.
##
## ```gdscript
## var hp := GoBar.new()
## hp.label_text = "HP"
## hp.ink = GoUi.color(GoTheme.DANGER)
## hp.set_values(320, 500)      # "320 / 500"
## hp.segments = 6              # six chunks — the segmented gauge of an arcade HUD (-1, the default, asks the look)
## hp.ink_end = GoUi.color(GoTheme.WARNING_FILL)   # under the arcade looks the fill warms across to this paint
## ```
##
## ## 🔑 Choose how the number reads
## | `readout` | What you see |
## |---|---|
## | `NONE` | bar only |
## | `VALUE` | `320` |
## | `FRACTION` | `320 / 500` |
## | `PERCENT` | `64%` |
##
## ## 🎮 A match HUD's bar
## Under a look with a bar frame (`GoSkin.bar_frame_box()` — arcade_light's is the painted HUD's groove) the bar is a
## rounded frame whose `ink` → `ink_end` gradient is clipped inside its rim. Name it like a HUD does:
## ```gdscript
## var power := GoBar.new()
## power.label_text = "POWER"
## power.readout = GoBar.Readout.NONE
## power.icon = GoUi.skin().widget_art(&"bolt")   # a 16 dp icon before the name
## power.thickness = 14
## power.label_size = 11
## power.label_gap = 0
## power.lead = 2
## ```
##
## ## 🖼 A painted bar
## `set_faces(track, fill)` draws the bar from two 9-slice pictures instead of the look's: the track at full width and the
## fill over it at the same top-left and height, as wide as the value. A value above 0 keeps the fill at least as wide
## as the bar is thick, so its round ends never pinch; 0 shows the bare track. `set_faces(null, null)` goes back.
## ```gdscript
## var quest := GoBar.new()
## quest.readout = GoBar.Readout.NONE
## quest.segments = 0
## quest.thickness = 26
## quest.set_faces(track_box, fill_box)
## ```
##
## ## 💥 A hit and a warning
## `hit(strength)` flashes and shakes the bar — harder for a bigger loss; `alert = true` pulses the fill toward the
## look's alert ink while the value is low. Neither changes the value.
## ```gdscript
## stability.hit(lost / maximum)        # knocked: flash + shake
## stability.alert = ratio <= 0.25      # low: the fill pulses red
## ```
##
## ## 🛑 Values move smoothly — but it has to be switchable off
## When HP jumps in steps you cannot read how hard you were hit, so it interpolates over 0.18s by default.
## Under `GoConfig.reduce_motion` it changes instantly.
@tool
class_name GoBar
extends Control

enum Readout { NONE, VALUE, FRACTION, PERCENT }

## The name to the left of the bar. Empty hides it.
@export var label_text := "":
	set(value):
		label_text = value
		if is_instance_valid(_name_label):
			_name_label.text = value
			_name_label.visible = not value.is_empty()
			_place_icon()

## The bar color. Transparent means the theme's `accent`.
##
## 🔑 For status colors pass a **fill-only token** (`GoTheme.DANGER_FILL`, …) — `DANGER` is meant for text, so it is
##    set dark in light themes and painting it straight onto a bar looks muddy. Themes without a fill token fall
##    back to the base color of the same name automatically, so it is safe to use either way.
@export var ink := Color.TRANSPARENT:
	set(value):
		if ink == value: return
		ink = value
		_paint()

## 🌈 A second paint the fill runs **across** to, left to right — a power gauge going from orange to yellow. Under the
## looks that paint their fills (the arcade looks: `GoStyleBoxArcade.end_color`) the tube changes colour along its
## length; the other looks keep the single `ink`. Transparent: one paint.
@export var ink_end := Color.TRANSPARENT:
	set(value):
		if ink_end == value: return
		ink_end = value
		_paint()

## How the number is displayed.
@export var readout := Readout.FRACTION:
	set(value):
		readout = value
		_refresh_text()
		_place_icon()

## Thickness of the bar (dp).
@export_range(2, 48) var thickness := 8:
	set(value):
		thickness = value
		if is_instance_valid(_bar): _bar.custom_minimum_size.y = value
		if is_instance_valid(_frame): _frame.custom_minimum_size.y = value
		_fit_art_fill()

## Seconds to glide over when the value changes. 0 means instant.
@export_range(0.0, 1.0, 0.01) var ease_seconds := 0.18

## 🧱 Ticks that split the bar into this many chunks — the segmented gauge of an arcade HUD. Decoration only: the fill
## still moves smoothly. -1 leaves it to the look (`GoSkin.bar_ticks()` — one smooth bar by default, six chunks in the
## arcade looks); 0 is always one smooth bar.
@export_range(-1, 24) var segments := -1:
	set(value):
		segments = value
		if is_instance_valid(_ticks): _ticks.queue_redraw()
		if is_instance_valid(_frame_ticks): _frame_ticks.queue_redraw()

## 🖼 An icon before the name (a HUD's bolt). null hides it.
@export var icon: Texture2D:
	set(value):
		icon = value
		if is_instance_valid(_icon):
			_icon.texture = value
			_icon.visible = value != null

## The icon's square size (dp).
@export_range(4.0, 64.0, 1.0) var icon_size := 16.0:
	set(value):
		icon_size = value
		if is_instance_valid(_icon): _icon.custom_minimum_size = Vector2(value, value)

## The room between the icon and the name — or the bar, when `icon_beside` (dp).
@export_range(0, 32) var icon_gap := 3:
	set(value):
		icon_gap = value
		if is_instance_valid(_title): _title.add_theme_constant_override(&"separation", value)
		if is_instance_valid(_track): _track.add_theme_constant_override(&"separation", value)

## true: the icon sits left of the bar, centred on it, and the bar takes the rest of the width (a HUD's shield before
## its stability bar); the name row above hides while it has nothing to show (no name, no readout). false: the icon
## sits before the name, above the bar.
@export var icon_beside := false:
	set(value):
		if icon_beside == value: return
		icon_beside = value
		_place_icon()

## The name's and the readout's font size. -1: the compact text role's.
@export_range(-1, 64) var label_size := -1:
	set(value):
		label_size = value
		_apply_label_style()

## The name's and the readout's colour. Transparent: the theme's `secondary`.
@export var label_ink := Color.TRANSPARENT:
	set(value):
		label_ink = value
		_apply_label_style()

## The name's and the readout's edge (dp), as on a touch button's caption: over the game world they read white over
## `GoSkin.touch_outline_ink()`. 0: no edge, `label_ink` words.
@export_range(0, 16) var label_outline := 0:
	set(value):
		label_outline = value
		_apply_label_style()

## The room between the name row and the bar (dp). -1: the theme's `gap_tiny`.
@export_range(-1, 32) var label_gap := -1:
	set(value):
		label_gap = value
		_apply_gap()

## Room left above the name (dp) — bars stacked under a banner keep apart with it. 0: none.
@export_range(0.0, 32.0, 1.0) var lead := 0.0:
	set(value):
		lead = value
		if is_instance_valid(_lead):
			_lead.custom_minimum_size.y = value
			_lead.visible = value > 0.0

## 🚨 The bar warns: its fill pulses toward the look's alert ink (`GoSkin.hud_alert_ink()`) — a stability bar running
## low. Under `GoConfig.reduce_motion` the fill is the alert ink, steady.
@export var alert := false:
	set(value):
		if alert == value: return
		alert = value
		if value: motion.loop(&"alert", ALERT_SECONDS)
		else: motion.stop(&"alert")
		_paint()
		_wake()

## The lengths of a hit's flash and shake (a light hit ~ a heavy one) and of one warning pulse (seconds).
const HIT_SECONDS_MIN := 0.18
const HIT_SECONDS_MAX := 0.42
const ALERT_SECONDS := 0.8
## How far a full-strength hit swings the bar (dp) and how bright it flashes.
const HIT_SWING := 7.0
const HIT_FLASH := 0.9

## The motion clock (`GoMotion`): `hit` and `alert`.
var motion := GoMotion.new()
var _hit_strength := 0.0

var _column: VBoxContainer
var _lead: Control
var _head: HBoxContainer
var _title: HBoxContainer
var _track: HBoxContainer
var _icon: TextureRect
var _frame: Panel
var _fill_clip: Panel
var _gradient: TextureRect
var _paint_gradient: Gradient
var _frame_ticks: Control
var _name_label: Label
var _value_label: Label
var _bar: ProgressBar
var _ticks: Control
var _value := 0.0
var _maximum := 1.0
var _tween: Tween
var _face_track: StyleBox
var _face_fill: StyleBox
## The painted fill: made by the first `set_faces()`, so a bar that never takes faces carries no extra node.
var _art_fill: Panel


func _init() -> void:
	name = "Bar"
	set_process(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var column := GoStyle.column(GoUi.metric(GoTheme.GAP_TINY))
	column.name = "Column"
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	_column = column

	_lead = Control.new()
	_lead.name = "Lead"
	_lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lead.custom_minimum_size.y = lead
	_lead.visible = lead > 0.0
	column.add_child(_lead)

	var head := GoStyle.row(GoUi.metric(GoTheme.GAP_SMALL))
	head.name = "Head"
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(head)
	_head = head

	_title = HBoxContainer.new()
	_title.name = "Title"
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title.add_theme_constant_override(&"separation", icon_gap)
	head.add_child(_title)
	_icon = TextureRect.new()
	_icon.name = "Icon"
	_icon.texture = icon
	_icon.visible = icon != null
	_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_icon.custom_minimum_size = Vector2(icon_size, icon_size)
	_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_child(_icon)

	_name_label = GoStyle.label(label_text, GoTheme.ROLE_COMPACT, GoUi.color(GoTheme.SECONDARY))
	_name_label.name = "Name"
	GoStyle.one_line(_name_label)
	_name_label.visible = not label_text.is_empty()
	_title.add_child(_name_label)

	_value_label = GoStyle.label("", GoTheme.ROLE_COMPACT, GoUi.color(GoTheme.SECONDARY))
	_value_label.name = "Value"
	GoStyle.one_line(_value_label)
	_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# 🛑 Numbers always read **left to right** — even in Arabic the order of `320 / 500` stays as it is.
	_value_label.text_direction = Control.TEXT_DIRECTION_LTR
	head.add_child(_value_label)

	# `icon_beside`'s row: the icon, then the bar (or its painted frame). Empty and hidden until then.
	_track = HBoxContainer.new()
	_track.name = "Track"
	_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_track.add_theme_constant_override(&"separation", icon_gap)
	_track.visible = false
	column.add_child(_track)

	_bar = GoStyle.progress()
	_bar.name = "Fill"
	# A HUD bar shows, it takes nothing: left on STOP, it swallowed the touches meant for the stick under it.
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.custom_minimum_size.y = thickness
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.step = 0.0001
	column.add_child(_bar)
	_ticks = Control.new()
	_ticks.name = "Ticks"
	_ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ticks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ticks.draw.connect(_draw_ticks)
	_bar.add_child(_ticks)

	# The frame keeps its rim; a separate inner mask clips the gradient and chunk lines inside the skin's margins.
	_frame = Panel.new()
	_frame.name = "Frame"
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.custom_minimum_size.y = thickness
	_frame.visible = false
	column.add_child(_frame)
	_fill_clip = Panel.new()
	_fill_clip.name = "FillClip"
	_fill_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill_clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	_frame.add_child(_fill_clip)
	_fill_clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gradient = TextureRect.new()
	_gradient.name = "Gradient"
	_gradient.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_gradient.stretch_mode = TextureRect.STRETCH_SCALE
	_gradient.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill_clip.add_child(_gradient)
	_gradient.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gradient.anchor_right = 0.0
	_frame_ticks = Control.new()
	_frame_ticks.name = "Ticks"
	_frame_ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_ticks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame_ticks.draw.connect(_draw_frame_ticks)
	_fill_clip.add_child(_frame_ticks)
	# 🛑 A `Control` does **not inherit** the minimum height of its child container — left alone, one bar is measured
	#    as taking only its own thickness (8dp), so in a vertical stack the name row and the bar below draw on top
	#    of each other (measured on a 2026-09-12 screenshot: the HP/MP/XP rows overlapped).
	GoStyle.fit_content_height(self, column)
	_place_icon()


func _ready() -> void:
	_restyle()
	_refresh_text()


func _enter_tree() -> void:
	# 🔑 Watched on every entry, not once in `_ready` — a widget taken out and put back (`remove_child` + `add_child`)
	#    would otherwise stop following the look; on a re-entry it catches up with a look changed while it was out.
	GoUi.watch(_on_ui_changed)
	if is_node_ready(): _on_ui_changed()
	_wake()


func _exit_tree() -> void:
	GoUi.unwatch(_on_ui_changed)


## 🎨 The whole look changed — `GoUi.use_preset()` and `GoUi.refresh()` call this.
## 🛑 Without it **the widgets already on screen are the only ones left on the old theme.** They sit next to freshly
##    built ones and one screen ends up wearing two looks (measured 2026-09-16: after switching presets the HP bar
##    kept the old accent color and the quick-slot panel its old color — the values had changed, but nobody re-read them).
func _on_ui_changed() -> void:
	if GoUi.config.reduce_motion and motion.busy():
		motion.stop_all()
		advance(0.0)
	_restyle()
	_refresh_text()


## Sets the value and the maximum. A maximum of 0 or less counts as an empty bar.
func set_values(value: float, maximum: float, animate := true) -> void:
	_value = maxf(0.0, value)
	_maximum = maximum
	var ratio := clampf(_value / maximum, 0.0, 1.0) if maximum > 0.0 else 0.0
	_refresh_text()
	if is_instance_valid(_tween) and _tween.is_valid(): _tween.kill()
	if not animate or GoUi.config.reduce_motion or ease_seconds <= 0.0 or not is_inside_tree():
		_bar.value = ratio
		_gradient.anchor_right = ratio
		_place_art_fill(ratio)
		return
	_tween = create_tween().set_parallel()
	_tween.tween_property(_bar, "value", ratio, ease_seconds).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(_gradient, "anchor_right", ratio, ease_seconds).set_ease(Tween.EASE_OUT) \
		.set_trans(Tween.TRANS_QUAD)
	if is_instance_valid(_art_fill):
		_art_fill.visible = _art_fill.visible or ratio > 0.0
		_tween.tween_property(_art_fill, "anchor_right", ratio, ease_seconds).set_ease(Tween.EASE_OUT) \
			.set_trans(Tween.TRANS_QUAD)
		_tween.finished.connect(_place_art_fill.bind(ratio))


## 💥 The value was knocked down: the bar flashes and shakes, harder and longer the bigger [param strength] is (0~1 —
## the share of the bar that was lost, say). Under `GoConfig.reduce_motion` nothing moves.
func hit(strength := 1.0) -> void:
	_hit_strength = clampf(strength, 0.0, 1.0)
	if _hit_strength <= 0.0: return
	motion.play(&"hit", lerpf(HIT_SECONDS_MIN, HIT_SECONDS_MAX, _hit_strength))
	_wake()


## How far the bar is swung sideways now (dp) and how bright it is flashed (0~1) — what a hit looks like this frame.
func hit_offset() -> float:
	if not motion.playing(&"hit"): return 0.0
	return GoMotion.shake(motion.at(&"hit")) * HIT_SWING * lerpf(0.35, 1.0, _hit_strength)


func hit_flash() -> float:
	if not motion.playing(&"hit"): return 0.0
	return (1.0 - motion.at(&"hit")) * lerpf(0.4, 1.0, _hit_strength)


## How far the fill is mixed toward the alert ink now, 0~1.
func alert_amount() -> float:
	if not alert: return 0.0
	return 0.5 - 0.5 * cos(motion.at(&"alert") * TAU) if motion.playing(&"alert") else 1.0


## ⏱ Moves the hit and the warning on by [param delta] seconds. `_process` calls it; a test calls it by hand.
func advance(delta: float) -> void:
	motion.advance(delta)
	# Offsets, not position: a position written before the first layout keeps that width in offset_right for good.
	var swing := hit_offset()
	if _column.offset_left != swing: # an unchanged write still relayouts the column every frame
		_column.offset_left = swing
		_column.offset_right = swing
	var flash := hit_flash() * HIT_FLASH
	_column.modulate = Color(1.0 + flash, 1.0 + flash, 1.0 + flash)
	if alert: _paint()
	if not motion.busy(): set_process(false)


func _process(delta: float) -> void:
	advance(delta)


func _wake() -> void:
	if is_inside_tree() and motion.busy(): set_process(true)


## For setting just the 0~1 ratio (when the maximum is unknown).
func set_ratio(ratio: float, animate := true) -> void:
	set_values(clampf(ratio, 0.0, 1.0), 1.0, animate)


func value() -> float:
	return _value


func maximum() -> float:
	return _maximum


## 🖼 Draws the bar from [param track] and [param fill] (see "A painted bar" above). Either one null: the look's bar.
## Setting the faces it already wears costs nothing, so a row refreshed often can call this every time.
func set_faces(track: StyleBox, fill: StyleBox) -> void:
	var painted := track != null and fill != null
	var new_track: StyleBox = track if painted else null
	var new_fill: StyleBox = fill if painted else null
	if new_track == _face_track and new_fill == _face_fill: return
	_face_track = new_track
	_face_fill = new_fill
	if painted and not is_instance_valid(_art_fill):
		_art_fill = Panel.new()
		_art_fill.name = "ArtFill"
		_art_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_frame.add_child(_art_fill)
		_art_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_frame.resized.connect(_fit_art_fill)
	_restyle()


## Whether [method set_faces] has given the bar its own pictures.
func has_faces() -> bool:
	return _face_fill != null


## Whether the bar is drawn as a frame (`GoSkin.bar_frame_box()`, or [method set_faces]) rather than a `ProgressBar`.
func frame_mode() -> bool:
	return has_faces() or GoUi.skin().bar_frame_box() != null


## The painted fill's width for [param ratio]: gone at 0, else never thinner than the bar is thick.
func _place_art_fill(ratio: float) -> void:
	if not is_instance_valid(_art_fill): return
	_art_fill.anchor_right = ratio
	_fit_art_fill()
	_art_fill.visible = has_faces() and ratio > 0.0


## The fill's least width: the bar's thickness, and never past a track squeezed narrower than that.
func _fit_art_fill() -> void:
	if is_instance_valid(_art_fill): _art_fill.custom_minimum_size.x = minf(float(thickness), _frame.size.x)


func _restyle() -> void:
	if not is_instance_valid(_bar): return
	var painted := has_faces()
	var groove: StyleBox = _face_track if painted else GoUi.skin().bar_frame_box()
	_frame.visible = groove != null
	_bar.visible = groove == null
	_fill_clip.visible = not painted
	if painted:
		_frame.add_theme_stylebox_override(&"panel", _face_track)
		_art_fill.add_theme_stylebox_override(&"panel", _face_fill)
	elif groove != null:
		_frame.add_theme_stylebox_override(&"panel", groove)
		_fill_clip.add_theme_stylebox_override(&"panel", GoUi.skin().bar_fill_clip_box())
		_fill_clip.offset_left = groove.get_content_margin(SIDE_LEFT)
		_fill_clip.offset_top = groove.get_content_margin(SIDE_TOP)
		_fill_clip.offset_right = -groove.get_content_margin(SIDE_RIGHT)
		_fill_clip.offset_bottom = -groove.get_content_margin(SIDE_BOTTOM)
	_place_art_fill(_bar.value)
	_paint()
	_apply_label_style()
	_apply_gap()


## The fill's paint — the ink and `ink_end`. The gradient and its texture are built once and only get new colours, so a
## HUD tinting a bar every frame allocates nothing and leaves the labels and the gap alone.
func _paint() -> void:
	if not is_instance_valid(_bar): return
	var start := ink if ink.a > 0 else GoUi.color(GoTheme.ACCENT)
	var finish := ink_end if ink_end.a > 0.0 else start
	var warn := alert_amount()
	if warn > 0.0:
		var warn_ink := GoUi.skin().hud_alert_ink()
		start = start.lerp(warn_ink, warn)
		finish = finish.lerp(warn_ink, warn)
	var colors := PackedColorArray([start, finish])
	if _paint_gradient == null:
		_paint_gradient = Gradient.new()
		_paint_gradient.offsets = PackedFloat32Array([0.0, 1.0])
		var paint := GradientTexture2D.new()
		paint.gradient = _paint_gradient
		paint.fill_from = Vector2.ZERO
		paint.fill_to = Vector2(1.0, 0.0)
		paint.width = 128
		paint.height = 4
		_gradient.texture = paint
	if _paint_gradient.colors != colors: _paint_gradient.colors = colors
	if is_instance_valid(_frame_ticks): _frame_ticks.queue_redraw()
	GoStyle.tint_progress(_bar, start)
	if ink_end.a > 0.0:
		var tube := _bar.get_theme_stylebox(&"fill") as GoStyleBoxArcade
		if tube != null:
			# The arcade skins and their copy (`GoSkinRetro`) know the bright fill of a status colour.
			var skin := GoUi.skin()
			var bright: Color = skin.call(&"vivid", ink_end) if skin != null and skin.has_method(&"vivid") else ink_end
			tube.end_color = Color(bright, 1.0)
	if is_instance_valid(_ticks): _ticks.queue_redraw()


## How many chunks the bar shows now — `segments`, or the look's choice when that is -1.
func segment_count() -> int:
	return segments if segments >= 0 else GoUi.skin().bar_ticks()


func _draw_ticks() -> void:
	var count := segment_count()
	if count >= 2: GoUi.skin().draw_bar_ticks(_ticks, Rect2(Vector2.ZERO, _ticks.size), count)


func _draw_frame_ticks() -> void:
	var count := segment_count()
	if count >= 2: GoUi.skin().draw_bar_ticks(_frame_ticks, Rect2(Vector2.ZERO, _frame_ticks.size), count)


## Puts the icon in the name row or beside the bar (`icon_beside`), and hides an empty name row beside it.
func _place_icon() -> void:
	if not is_instance_valid(_track): return
	var icon_home: Container = _track if icon_beside else _title
	if _icon.get_parent() != icon_home:
		_icon.get_parent().remove_child(_icon)
		icon_home.add_child(_icon)
		icon_home.move_child(_icon, 0)
	var fill_home: Container = _track if icon_beside else _column
	for part: Control in [_bar, _frame]:
		if part.get_parent() != fill_home:
			part.get_parent().remove_child(part)
			fill_home.add_child(part)
		part.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		part.size_flags_vertical = Control.SIZE_SHRINK_CENTER if icon_beside else Control.SIZE_FILL
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER if icon_beside else Control.SIZE_FILL
	_track.visible = icon_beside
	_head.visible = not icon_beside or not label_text.is_empty() or readout != Readout.NONE


func _apply_label_style() -> void:
	if not is_instance_valid(_name_label): return
	var colour := label_ink if label_ink.a > 0.0 else GoUi.color(GoTheme.SECONDARY)
	if label_outline > 0: colour = Color.WHITE
	for label: Label in [_name_label, _value_label]:
		label.remove_theme_font_size_override(&"font_size")
		GoStyle.typography(label, GoTheme.ROLE_COMPACT, colour)
		label.add_theme_color_override(&"font_color", colour)
		if label_size > 0: label.add_theme_font_size_override(&"font_size", label_size)
		if label_outline > 0:
			GoStyle.text_outline(label, label_outline, GoUi.skin().touch_outline_ink())
		else:
			label.remove_theme_constant_override(&"outline_size")
			label.remove_theme_color_override(&"font_outline_color")


func _apply_gap() -> void:
	if is_instance_valid(_column):
		_column.add_theme_constant_override(&"separation",
			label_gap if label_gap >= 0 else GoUi.metric(GoTheme.GAP_TINY))


## 🛑 The readout now goes through a **translation key** — the format has to change with the language
##    (Turkish %50 · French "50 %"). It is a string assembled in code, which the engine's automatic
##    translation never touches, so this notification is taken here to rebuild it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED:
		_refresh_text()


func _refresh_text() -> void:
	if not is_instance_valid(_value_label): return
	match readout:
		Readout.NONE:
			_value_label.visible = false
		Readout.VALUE:
			_value_label.visible = true
			_value_label.text = format_amount(_value)
		Readout.FRACTION:
			_value_label.visible = true
			# 🛑 Don't hardcode the format — separator and order differ per language (GoConfig.text_keys).
			_value_label.text = GoUi.text(&"bar_fraction").format({
				"value": format_amount(_value), "max": format_amount(_maximum)})
		Readout.PERCENT:
			_value_label.visible = true
			var pct := (_value / _maximum * 100.0) if _maximum > 0.0 else 0.0
			# Turkish puts the percent sign in front (%50) — which is why this one is a translation key too.
			_value_label.text = GoUi.text(&"bar_percent").format({"percent": roundi(pct)})


## Writes big numbers short — if the host plugged in `GoConfig.number_formatter`, that is used instead.
## 🔑 Korean, Chinese and Japanese group by **man (10^4) and eok (10^8)**, not thousands and millions. Where the
##    grouping falls differs, so no format string can fix it — the arithmetic itself has to change. Hence the hook.
static func format_amount(amount: float) -> String:
	var hook: Callable = GoUi.config.number_formatter
	if hook.is_valid():
		return str(hook.call(amount))
	return abbreviate(amount)


## The built-in shortening rule — `12.3k`, `4.5m`. Keeps the bar width steady as digits pile up.
static func abbreviate(amount: float) -> String:
	var size := absf(amount)
	if size >= 1_000_000.0: return "%.1fm" % (amount / 1_000_000.0)
	if size >= 10_000.0: return "%.1fk" % (amount / 1000.0)
	return str(roundi(amount))


func _format(amount: float) -> String:
	return format_amount(amount)
