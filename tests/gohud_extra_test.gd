## 🧪 **Checks for the widgets that arrived later.** Runs alongside `gohud_test.gd`.
##
##   godot --headless --path <project> -s res://addons/gohud/tests/gohud_extra_test.gd
##
## ## 🔑 Why the file was split
## `gohud_test.gd` is over 2000 lines. If that one file grew with every widget added,
## ① several people would edit the same spot and clash often and ② finding where to look would get hard.
## **A different group gets its own file** — this one holds the later arrivals: snackbar, spinner, badge, table.
##
## ## 🛑 Widgets that move are measured with `reduce_motion`
## Measuring a position mid-animation gives an **in-between value** (measured 2026-09-16: the snackbar looked
## like it was 7dp off screen, when it was really still rising). To see the final position, turn motion off.
extends SceneTree

const ADDON := "res://addons/gohud"

var passed := 0
var failed: Array[String] = []


func _initialize() -> void:
	# 🛑 The default `--headless` window is 64×64, and `content_scale_size` only moves the screen while stretch is on.
	#    laryen3d turns stretch on in its project.godot; an empty host project (CI) leaves it off, so every size these
	#    checks asked for stayed 64×64 and the layout verdicts failed there only (CI, 2026-10-03). Turn it on here with
	#    the phone portrait `gohud_test.gd` starts from — a host that already stretches keeps its own setting.
	if root.content_scale_mode == Window.CONTENT_SCALE_MODE_DISABLED:
		root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
		root.content_scale_size = Vector2i(390, 844)
		await frames(2)
	# 🛑 On a custom skin (cut panels), verdicts that assume corners and StyleBoxFlat lose their meaning. Measure on the default.
	GoUi.reset()
	GoUi.use_preset(GoThemePresets.DEFAULT_DARK)
	GoUi.config.reduce_motion = true

	await _snackbar()
	await _dialogs_queue()
	await _spinner()
	await _badge()
	await _field()
	await _input_group()
	await _kbd()
	await _context_menu()
	await _popover()
	await _table()
	await _pagination()
	await _drawer()
	await _menu_tile()
	await _combobox()
	await _reward_calendar()
	await _cell_contract()
	await _charts()
	await _code_input()
	await _console()
	await _carousel()
	await _slot_grid()
	await _segmented_icons()
	await _slot_grid_followups()
	await _theme_color_lookup()
	await _segmented_theme_chain()
	await _surface_height_cap()
	await _surface_event_relayout()
	await _hud_focus()
	await _tooltip_translation()
	await _item_card()
	await _list_row_selection()
	await _game_icons()
	await _icon_library()
	await _icon_lookup()
	await _icon_buttons_example()
	await _theme_follow()
	await _bar_column_width()
	await _list_lab()
	await _edge_bars()
	await _grid_contract()
	await _side_bars()
	_safe_area_units()
	await _safe_area_viewport()
	await _widget_feedback()
	_hud_style_factories()
	await _fold_tab()

	print("gohud extra tests: %d/%d passed" % [passed, passed + failed.size()])
	for line in failed: print("FAIL %s" % line)
	quit(0 if failed.is_empty() else 1)


func check(condition: bool, label: String) -> void:
	if condition: passed += 1
	else: failed.append(label)


func section(name: String) -> void:
	print("  %s %s" % ["ok  " if failed.is_empty() else "....", name])


func frames(count: int) -> void:
	for _i in count: await process_frame


# ── Widget feedback (GoFeedback from the widgets themselves) ───────────

## Each widget with a `feedback` says it through GoFeedback when the player acts — and never for a value set from code.
func _widget_feedback() -> void:
	section("widget feedback")
	var cues: Array[String] = []
	var buzz: Array[int] = []
	GoFeedback.sound_handler = func(cue: String) -> void: cues.append(cue)
	GoFeedback.haptic_handler = func(ms: int, _amplitude: float) -> void: buzz.append(ms)
	var holder := Control.new()
	holder.size = Vector2(390, 844)
	root.add_child(holder)
	await frames(1)

	var glyph := GoGlyphButton.make("Play", GoIconSet.PLAY)
	holder.add_child(glyph)
	glyph.pressed.emit()
	check(cues == ["ui_click"], "a GoGlyphButton press says tapped (%s)" % [cues])
	glyph.feedback = GoFeedback.CONFIRMED
	glyph.pressed.emit()
	check(cues.back() == "ui_confirm", "GoGlyphButton.feedback picks the event")
	glyph.feedback = &""
	glyph.pressed.emit()
	check(cues.size() == 2, "an empty feedback is silent")

	cues.clear()
	var icon := GoIconButton.new()
	holder.add_child(icon)
	icon.pressed.emit()
	check(cues.is_empty(), "a GoIconButton is silent unless asked")
	icon.feedback = GoFeedback.TAPPED
	icon.pressed.emit()
	check(cues == ["ui_click"], "GoIconButton.feedback = TAPPED says tapped")

	cues.clear()
	var card := GoLevelCard.new()
	holder.add_child(card)
	card.pressed.emit()
	check(cues == ["ui_click"], "a GoLevelCard press says tapped")

	cues.clear()
	var flip := GoSwitch.make(false)
	holder.add_child(flip)
	flip.button_pressed = true
	flip.set_pressed_no_signal(false)
	check(cues.is_empty(), "a switch flipped from code is silent (%s)" % [cues])
	flip.pressed.emit()
	check(cues == ["ui_click"], "the player's flip says tapped")

	cues.clear()
	buzz.clear()
	var slider := GoSlider.make(0.0, 100.0, 1.0)
	holder.add_child(slider)
	slider.value = 30.0
	check(cues.is_empty(), "a slider value set from code is silent")
	slider._gui_input(InputEventMouseMotion.new())
	slider.value = 31.0
	check(cues == ["slider_tick"], "a step under the player's hand says stepped (%s)" % [cues])
	check(buzz.is_empty(), "a slider step does not buzz")
	await frames(1)
	slider.value = 40.0
	check(cues.size() == 1, "a later value from code is silent again")

	cues.clear()
	var feed := GoNoticeFeed.new()
	holder.add_child(feed)
	feed.push("RED knocked out BLUE")
	check(cues == ["notice_pop"], "a notice says noticed (%s)" % [cues])
	check(buzz.is_empty(), "a notice does not buzz")
	feed.feedback = &""
	feed.push("quiet")
	check(cues.size() == 1, "a feed with no feedback is silent")

	cues.clear()
	var window := GoSurface.new()
	window.visible = false
	holder.add_child(window)
	await frames(1)
	window.visible = true
	check(cues.is_empty(), "a window shows silently by default")
	window.visible = false
	window.open_feedback = true
	window.visible = true
	check(cues == ["ui_open"], "open_feedback says opened when it shows (%s)" % [cues])
	holder.visible = false
	holder.visible = true
	check(cues == ["ui_open", "ui_open"], "a parent turning visible shows it too")
	window.request_close()
	check(cues.back() == "ui_close", "request_close says closed")
	window.close_feedback = false
	window.request_close()
	check(cues.size() == 3, "close_feedback off is silent")

	holder.free()
	GoFeedback.sound_handler = Callable()
	GoFeedback.haptic_handler = Callable()


# ── Snackbar ──────────────────────────────────────────────────────────

func _snackbar() -> void:
	var snack := GoSnackbar.new()
	root.add_child(snack)
	await frames(2)
	var card: PanelContainer = snack.get_node(^"SnackbarLayer/SnackbarRoot/Snackbar")
	var area := GoSafeArea.usable_rect(root)
	var edge := float(GoUi.metric(GoTheme.SCREEN_MARGIN))

	snack.show_text("저장했습니다", GoTheme.SUCCESS)
	await frames(4)
	check(card.visible, "snackbar: it appears")
	# 🛑 It **never goes off screen** — inside the safe area, lifted by the margin.
	check(card.position.y + card.size.y <= area.end.y - edge + 1.0,
		"snackbar: stays on screen (%.0f + %.0f ≤ %.0f)" % [card.position.y, card.size.y, area.end.y - edge])
	check(card.position.y > area.size.y * 0.5, "snackbar: appears at the bottom")
	# 🛑 Its height **equals the minimum** — freeze a value measured before the width is known and the card grows fourfold.
	check(is_equal_approx(card.size.y, card.get_combined_minimum_size().y),
		"snackbar: height = minimum height (%.0f · %.0f)" % [card.size.y, card.get_combined_minimum_size().y])
	check(card.size.x <= snack.max_width + 1.0, "snackbar: keeps to the maximum width")
	check(card.mouse_filter != Control.MOUSE_FILTER_IGNORE or not snack.tap_to_dismiss,
		"snackbar: takes input while tap-to-dismiss is on")

	# Placed at the top
	snack.dismiss()
	await frames(3)
	snack.placement = GoSnackbar.Placement.TOP
	snack.show_text("위")
	await frames(4)
	check(is_equal_approx(card.position.y, area.position.y + edge), "snackbar: TOP placement (%.0f)" % card.position.y)
	snack.placement = GoSnackbar.Placement.BOTTOM

	# Buttons — undo
	snack.clear()
	await frames(3)
	var log: Array[String] = []
	var picked := [-99]
	_ask_snack(snack, log, picked)
	await frames(4)
	var buttons: Array[String] = []
	for node in _all(card):
		if node is Button and not (node is GoIconButton): buttons.append((node as Button).text)
	check(buttons == ["되돌리기"], "snackbar: a button attaches (%s)" % str(buttons))
	check(card.mouse_filter == Control.MOUSE_FILTER_STOP, "snackbar: with a button it takes input")
	for node in _all(card):
		if node is Button and (node as Button).text == "되돌리기": (node as Button).pressed.emit()
	await frames(3)
	check(picked[0] == 0, "snackbar: the index of the pressed button comes back (%d)" % picked[0])
	check(log.has("되돌림"), "snackbar: the button's callback is called")
	# 🛑 Undo is the button this widget exists for — even as `Tone.BARE` it must keep the touch minimum.
	for node in _all(card):
		var action := node as Button
		if action != null and action.text == "되돌리기":
			check(action.custom_minimum_size.y >= float(GoUi.metric(GoTheme.TOUCH)) - 0.5,
				"snackbar: the button keeps the touch minimum (%.0f)" % action.custom_minimum_size.y)

	# Queue — post three in a row and one shows while two wait
	snack.clear()
	await frames(3)
	snack.show_text("첫째"); snack.show_text("둘째"); snack.show_text("셋째")
	await frames(2)
	check(snack.is_showing() and snack.pending() == 2, "snackbar: they queue up (waiting %d)" % snack.pending())

	# Identical text counts once — for when a dropped server pours out the same error
	snack.clear()
	await frames(3)
	snack.show_text("연결 실패"); snack.show_text("연결 실패"); snack.show_text("연결 실패")
	await frames(2)
	check(snack.pending() == 0, "snackbar: identical text counts as one (waiting %d)" % snack.pending())

	# A notice with no buttons lets input through — the game must not stall
	snack.clear()
	await frames(3)
	snack.tap_to_dismiss = false
	snack.show_text("통과")
	await frames(4)
	check(card.mouse_filter == Control.MOUSE_FILTER_IGNORE, "snackbar: a plain notice lets input through")
	check(card.accessibility_name == "통과", "snackbar: screen-reader name (%s)" % card.accessibility_name)
	# 🪟 Changing container alpha **must not lose the tone-coloured border.**
	# 🛑 Drop the colour where the panel is re-applied and a raised danger notice loses its border — on screen that
	#    only looks like "a little paler", which is hard to notice (2026-09-16: the `alpha` setter really did this).
	snack.show_text("Danger", GoTheme.DANGER)
	await frames(2)
	var toned := snack._card.get_theme_stylebox(&"panel")
	var tone_edge: Color = toned.get(&"border_color") if &"border_color" in toned else Color.TRANSPARENT
	snack.alpha = 0.5
	await frames(1)
	var after := snack._card.get_theme_stylebox(&"panel")
	var after_edge: Color = after.get(&"border_color") if &"border_color" in after else Color.TRANSPARENT
	check(absf(GoSkin.box_background(after).a - 0.5) < 0.02,
		"snackbar: alpha reaches the panel (%.2f)" % GoSkin.box_background(after).a)
	check(tone_edge.a <= 0.0 or absf(after_edge.r - tone_edge.r) < 0.02,
		"snackbar: changing alpha leaves the tone border alone")
	snack.alpha = -1.0

	snack.queue_free()
	await frames(1)
	section("snackbar")

func _ask_snack(snack: GoSnackbar, log: Array[String], out: Array) -> void:
	out[0] = await snack.post({"text": "아이템을 버렸습니다", "tone": GoTheme.WARNING, "seconds": 0.0,
		"actions": [{"text": "되돌리기", "action": func() -> void: log.append("되돌림")}]})


# ── Dialog queue ──────────────────────────────────────────────────────

## 🛑 **Notices are never dropped; questions are.** Swap those two and it goes wrong either way —
##    drop a notice and an error message vanishes silently; queue a question and the user presses
##    "yes" without knowing what they are answering.
func _dialogs_queue() -> void:
	var dialogs := GoDialogs.new()
	root.add_child(dialogs)
	await frames(2)

	# An overlapping question returns false at once — the caller learns it "could not ask".
	dialogs._open = true
	var refused: bool = await dialogs.confirm("A", "B")
	check(not refused, "dialog: while one is up, a second confirm returns false at once")
	check(dialogs.pending() == 0, "dialog: a refused question does not queue")
	dialogs._open = false

	# Three notices in a row are all shown.
	var seen: Array[String] = []
	_say(dialogs, "첫", seen); _say(dialogs, "둘", seen); _say(dialogs, "셋", seen)
	await frames(2)
	check(dialogs.is_open() and dialogs.pending() == 2, "dialog: notices queue up (waiting %d)" % dialogs.pending())
	for _i in 3:
		dialogs._finish(true)
		await frames(2)
	check(seen.size() == 3 and seen[0] == "첫" and seen[2] == "셋",
		"dialog: all three notices are shown in turn (%s)" % str(seen))

	# 🛑 Release the code that is waiting when the screen goes away — otherwise it never comes back.
	var stranded: Array[String] = []
	_say(dialogs, "버려짐", stranded)
	await frames(2)
	check(dialogs.is_open(), "dialog: it is up")
	dialogs.queue_free()
	await frames(3)
	check(stranded.size() == 1, "dialog: leaving the tree releases the waiting await")
	section("dialogs queue")


func _say(dialogs: GoDialogs, words: String, log: Array[String]) -> void:
	await dialogs.alert(words, "body")
	log.append(words)


# ── Spinner ───────────────────────────────────────────────────────────

func _spinner() -> void:
	# Check that it only turns while motion is on.
	GoUi.config.reduce_motion = false
	var spinner := GoSpinner.new()
	root.add_child(spinner)
	await frames(2)
	check(spinner.is_processing(), "spinner: it turns")
	spinner.visible = false
	await frames(1)
	# 🛑 It does not turn while out of sight — a hidden spinner redrawing every frame throws that work away.
	check(not spinner.is_processing(), "spinner: hidden, it stops")
	spinner.visible = true
	await frames(1)
	GoUi.config.reduce_motion = true
	GoUi.refresh()
	await frames(1)
	# ♿ For someone who turned rotation off it **does not turn, but does not freeze either** — three dots flow in brightness.
	#    Stopping outright would be indistinguishable from a "dead screen".
	check(spinner.is_processing(), "spinner: the dots still flow under reduce_motion")

	var button := GoStyle.button("구매")
	root.add_child(button)
	await frames(2)
	var before := button.size
	GoSpinner.busy(button, true)
	await frames(2)
	check(GoSpinner.is_busy(button) and button.disabled, "spinner: busy locks the button")
	var busy_spinner := button.get_node_or_null(^"BusySpinner") as Control
	check(busy_spinner != null, "spinner: it turns inside the button")
	# 🛑 **Is it really inside the button.** The anchor is centred, so adding the parent size on top of that flings it
	#    outside and leaves an empty button with the label gone (found in the 2026-09-16 shots).
	if busy_spinner != null:
		var spin_rect := Rect2(busy_spinner.global_position, busy_spinner.size)
		var host_rect2 := Rect2(button.global_position, button.size)
		check(host_rect2.encloses(spin_rect),
			"spinner: it sits inside the button (spinner %s · button %s)" % [str(spin_rect), str(host_rect2)])
	check(button.get_theme_color(&"font_disabled_color").a <= 0.01, "spinner: it hides the label")
	GoSpinner.busy(button, true)   # called twice, still only one
	await frames(1)
	var spinners := 0
	for node in button.get_children():
		if node is GoSpinner: spinners += 1
	check(spinners == 1, "spinner: applied twice, still one (%d)" % spinners)
	GoSpinner.busy(button, false)
	await frames(2)
	check(not GoSpinner.is_busy(button) and not button.disabled, "spinner: clearing busy brings the button back")
	# 🛑 **Erase** the hidden font colour — leave it and a genuinely disabled button later looks like an empty panel.
	check(not button.has_theme_color_override(&"font_disabled_color"), "spinner: it restores the hidden font colour")
	check(not button.has_theme_stylebox_override(&"disabled"), "spinner: it hands back the disabled face")
	var own_face := StyleBoxFlat.new()
	button.add_theme_stylebox_override(&"disabled", own_face)
	GoSpinner.busy(button, true)
	await frames(1)
	GoSpinner.busy(button, false)
	check(button.get_theme_stylebox(&"disabled") == own_face, "spinner: a disabled face of the caller's own comes back")
	button.remove_theme_stylebox_override(&"disabled")

	# 🛑 **A busy button keeps its own face, and the spinner draws in that face's text colour.** A disabled face is pale
	#    on purpose — a filled button's white spinner vanished into it in every look (2026-10-06: 1.06–1.69:1, the kids
	#    theme's Play button 1.14:1). Made busy **before** it joins the tree too, as a screen built busy does — then the
	#    button only knows the engine's grey.
	for look in GoThemePresets.ids():
		GoUi.use_preset(look)
		for tone in [GoStyle.Tone.PRIMARY, GoStyle.Tone.DANGER_SOLID, GoStyle.Tone.NORMAL]:
			var pay := GoStyle.button("Pay", Callable(), tone)
			GoSpinner.busy(pay, true)
			root.add_child(pay)
			await frames(1)
			var turning := pay.get_node_or_null(^"BusySpinner") as GoSpinner
			check(pay.get_theme_stylebox(&"disabled") == pay.get_theme_stylebox(&"normal"),
				"spinner: %s tone %d busy keeps its normal face" % [look, tone])
			if turning != null:
				var ink: Color = turning.call(&"_ink")
				check(ink == pay.get_theme_color(&"font_color"), "spinner: %s tone %d draws in the button's text colour" % [look, tone])
				var flat := pay.get_theme_stylebox(&"normal") as StyleBoxFlat
				if flat != null:
					var face := GoSkin.blend(flat.bg_color, GoUi.color(GoTheme.SURFACE))
					var ratio := GoSkin.contrast_ratio(ink, face)
					check(ratio >= 3.0, "spinner: %s tone %d stands off its face (%.2f:1)" % [look, tone, ratio])
			pay.queue_free()
		# The loading shape clears every face of the page, on its disc or not (default·sci-fi light sat at 2.9:1 on a card).
		for boxed in [false, true]:
			var shape := GoLoadingIndicator.new()
			shape.contained = boxed
			var colors: Array[Color] = shape.call(&"_colors")
			var worst := 99.0
			for token in [GoTheme.BACKGROUND, GoTheme.SURFACE, GoTheme.SURFACE_SOFT, GoTheme.SURFACE_HIGH]:
				var back := GoSkin.blend(colors[1], GoUi.color(token)) if boxed else GoUi.color(token)
				worst = minf(worst, GoSkin.contrast_ratio(GoSkin.blend(colors[0], back), back))
			check(worst >= 2.99, "loading: %s %s stands off every face (%.2f:1)" % [look, "contained" if boxed else "bare", worst])
			shape.free()
	GoUi.use_preset(GoThemePresets.DEFAULT_DARK)

	# 🛑 **A button that lays its own disabled face.** `GoFab` lays every face when it joins the tree — after its
	#    children's `_ready` — and again when it folds. The spinner takes that face as the button's (for `busy(false)`)
	#    and puts the normal face back; under another look it is the new look's face that comes back.
	var fab := GoFab.make(GoIconSet.PLUS, "Add to cart")
	GoSpinner.busy(fab, true)
	root.add_child(fab)
	await frames(2)
	check(fab.get_theme_stylebox(&"disabled") == fab.get_theme_stylebox(&"normal"), "spinner: a busy FAB keeps its normal face as it joins")
	fab.expanded = false
	await frames(2)
	check(fab.get_theme_stylebox(&"disabled") == fab.get_theme_stylebox(&"normal"), "spinner: a busy FAB keeps its normal face as it folds")
	GoUi.use_preset(GoThemePresets.SCIFI_LIGHT)
	await frames(2)
	check(fab.get_theme_stylebox(&"disabled") == fab.get_theme_stylebox(&"normal"), "spinner: a busy FAB keeps its normal face under a new look")
	GoSpinner.busy(fab, false)
	await frames(1)
	var fab_face := fab.get_theme_stylebox(&"disabled")
	check(fab.has_theme_stylebox_override(&"disabled") and fab_face != fab.get_theme_stylebox(&"normal"),
		"spinner: the FAB gets its own disabled face back")
	fab.disabled = true
	fab.expanded = true   # the FAB lays its faces for the look it wears now
	check(fab.get_theme_stylebox(&"disabled") != fab.get_theme_stylebox(&"normal"), "spinner: a FAB disabled later is pale again")
	fab.queue_free()
	# A free-standing spinner taken out of the tree and put back still follows the look.
	var loose := GoSpinner.new()
	root.add_child(loose)
	await frames(1)
	root.remove_child(loose)
	GoUi.use_preset(GoThemePresets.DEFAULT_LIGHT)
	root.add_child(loose)
	await frames(1)
	var loose_ink: Color = loose.call(&"_ink")
	check(loose_ink == GoSkin.readable_on_faces(GoUi.color(GoTheme.ACCENT)), "spinner: put back in the tree, it draws in the new look's accent")
	loose.queue_free()
	GoUi.use_preset(GoThemePresets.DEFAULT_DARK)
	spinner.queue_free(); button.queue_free()
	await frames(1)
	section("spinner")


# ── Badge ─────────────────────────────────────────────────────────────

func _badge() -> void:
	var badge := GoBadge.make(5)
	root.add_child(badge)
	await frames(2)
	check(badge.visible and _first_label(badge) == "5", "badge: it writes the number")
	badge.set_count(0)
	await frames(1)
	check(not badge.visible, "badge: at 0 it hides")
	badge.set_count(500)
	await frames(1)
	# 🛑 Without folding, "1284" grows wider than the icon and pushes the HUD row over.
	check(_first_label(badge) == "99+", "badge: it folds large numbers (%s)" % _first_label(badge))
	badge.set_count(4)
	await frames(1)
	check(badge.size.x >= badge.size.y - 0.5, "badge: one digit is never narrower than it is tall (%s)" % badge.size)
	check(badge.scale == Vector2.ONE, "badge: no pop under reduce_motion")
	GoUi.config.reduce_motion = false
	badge.set_count(6)
	check(badge.scale.x > 1.0, "badge: a new count pops (%s)" % badge.scale)
	badge.set_count(6)
	check(badge.scale.x > 1.0, "badge: the same count does not restart it")
	await create_timer(badge.pop_seconds + 0.1).timeout
	check(badge.scale.is_equal_approx(Vector2.ONE), "badge: it settles back (%s)" % badge.scale)
	GoUi.config.reduce_motion = true
	badge.dot = true
	await frames(1)
	check(badge.custom_minimum_size.x > 0 and _first_label(badge) == "", "badge: dot mode")
	# 🛑 A dot means "the count is hidden", not "there is none" — read as `empty` it says the opposite.
	check(not badge.accessibility_name.contains(GoUi.text(&"empty")),
		"badge: the dot does not read as 'empty' ('%s')" % badge.accessibility_name)

	var host := GoStyle.button("우편함")
	root.add_child(host)
	await frames(2)
	var one := GoBadge.attach(host, 3)
	await frames(1)
	check(one != null and one.get_parent() == host, "badge: it attaches")
	check(GoBadge.attach(host, 4) == one, "badge: attaching twice still gives one")
	# 🛑 It **straddles** the top-right corner — fully inside it covers the icon, fully outside it looks detached.
	#    The anchor is already top-right, so adding the parent width on top of that flings it a whole width away (found in the 2026-09-16 shots).
	var badge_rect := Rect2(one.global_position, one.size)
	var host_rect := Rect2(host.global_position, host.size)
	check(host_rect.intersects(badge_rect),
		"badge: it straddles the parent's corner (badge %s · parent %s)" % [str(badge_rect), str(host_rect)])
	check(badge_rect.get_center().x > host_rect.get_center().x and badge_rect.get_center().y < host_rect.get_center().y,
		"badge: it is the top-right corner")
	var on_corner := badge_rect.get_center()
	one.corner_inset = Vector2(6, 4)
	await frames(1)
	var pulled := Rect2(one.global_position, one.size).get_center()
	check(pulled.is_equal_approx(on_corner + Vector2(-6, 4)), "badge: corner_inset pulls it in (%s → %s)" % [on_corner, pulled])
	GoBadge.detach(host)
	await frames(1)
	check(not host.has_meta(&"gohud_badge"), "badge: it detaches")
	badge.queue_free(); host.queue_free()
	await frames(1)
	section("badge")


# ── Form row ──────────────────────────────────────────────────────────

func _field() -> void:
	var edit := GoStyle.line_edit("2~12자")
	var field := GoField.make("캐릭터 이름", edit, "나중에 바꿀 수 없습니다")
	root.add_child(field)
	await frames(2)
	check(field.label.text == "캐릭터 이름" and field.hint_label.visible, "form row: label and hint")
	check(not field.error_label.visible, "form row: no error at first")
	check(edit.accessibility_name.contains("캐릭터 이름"), "form row: the label reaches the screen reader")

	field.set_error("이미 쓰는 이름입니다")
	await frames(1)
	check(field.has_error() and field.error_label.visible, "form row: the error appears")
	# 🔑 Hint and error never fight for the same space — stacked, every field below gets pushed down.
	check(not field.hint_label.visible, "form row: the hint hides once the error appears")
	# ♿ Colour alone is not readable — the error text goes into the screen-reader name as well.
	check(edit.accessibility_name.contains("이미 쓰는"), "form row: the error reaches the screen reader")
	check(edit.has_theme_stylebox_override(&"normal"), "form row: the field border takes the tone too")

	field.clear_error()
	await frames(1)
	check(not field.has_error() and field.hint_label.visible, "form row: clearing the error brings the hint back")
	check(not edit.has_theme_stylebox_override(&"normal"), "form row: the border comes back too")
	field.queue_free()
	await frames(1)
	section("field")


# ── Joined input group ────────────────────────────────────────────────

func _input_group() -> void:
	var input := GoStyle.line_edit("메시지")
	var send := GoStyle.button("보내기")
	var group := GoInputGroup.make(input, {"suffix": send})
	root.add_child(group)
	await frames(3)
	check(group.get_theme_constant(&"separation") == 0, "input group: zero separation")
	var left: StyleBox = input.get_theme_stylebox(&"normal")
	var right: StyleBox = send.get_theme_stylebox(&"normal")
	# 🛑 Only the touching inner corners go square — two pairs of round corners meeting look pinched.
	if &"corner_radius_top_left" in left:
		check(float(left.get(&"corner_radius_top_left")) > 0.0 and float(left.get(&"corner_radius_top_right")) == 0.0,
			"input group: the leading part is round on the outside only")
		check(float(right.get(&"corner_radius_top_right")) > 0.0 and float(right.get(&"corner_radius_top_left")) == 0.0,
			"input group: the trailing part is round on the outside only")
	else:
		# A cut skin has no corner fields — leaving them alone is the correct behaviour.
		check(true, "input group: on a cut skin the corners are left alone")
	var marked := GoInputGroup.make(GoStyle.line_edit("이름"), {"prefix_icon": &"search"})
	root.add_child(marked)
	await frames(2)
	check(marked.prefix != null, "input group: an icon mark attaches")
	group.queue_free(); marked.queue_free()
	await frames(1)
	section("input group")


# ── Key caps ──────────────────────────────────────────────────────────

func _kbd() -> void:
	var keys := GoKbd.make("Ctrl", "S")
	root.add_child(keys)
	await frames(2)
	check(keys.keys().size() == 2, "kbd: two keys in the combo")
	check(keys.get_child_count() == 3, "kbd: cap + joiner + cap")
	check(keys.accessibility_name == "Ctrl + S", "kbd: it reads as one phrase (%s)" % keys.accessibility_name)
	# 🛑 A key name is not a word but the **symbol engraved on the key** — `Ctrl` must not split into `Ctr`/`l`.
	var cap_label := (keys.get_child(0) as Control).get_child(0) as Label
	check(cap_label != null and cap_label.get_line_count() == 1,
		"kbd: the key name stays on one line (%d lines)" % (cap_label.get_line_count() if cap_label else -1))
	# 🛑 A phone has no keyboard — on a handheld it hides itself.
	check(keys.visible != GoUi.is_handheld_platform(), "kbd: it hides on a handheld")
	keys.set_keys([])
	await frames(1)
	check(not keys.visible, "kbd: an empty key hides")
	# An unbound action gives an empty cap — it does not print a word like "none".
	var absent := GoKbd.for_action(&"gohud_probe_missing_action")
	root.add_child(absent)
	await frames(1)
	check(not absent.visible, "kbd: an unbound action hides")
	keys.queue_free(); absent.queue_free()
	await frames(1)
	section("kbd")


# ── Long-press menu ───────────────────────────────────────────────────

func _context_menu() -> void:
	var slot := GoSlot.new()
	root.add_child(slot)
	await frames(2)
	GoContextMenu.attach(slot, [{"text": "사용"}, {"separator": true}, {"text": "버리기", "danger": true}])
	check(slot.has_meta(&"gohud_context_menu"), "context menu: it attaches")
	var popup := GoContextMenu.open_at(slot, [{"text": "귓속말"}, {"text": "차단", "disabled": true}])
	await frames(2)
	check(popup != null and popup.item_count == 2, "context menu: two items")
	check(popup.is_item_disabled(1), "context menu: a disabled item")
	# 🔑 For a list that differs with the situation — it is built as the menu opens.
	var live := GoContextMenu.open_at(slot, func() -> Array: return [{"text": "1"}, {"text": "2"}, {"text": "3"}])
	await frames(2)
	check(live != null and live.item_count == 3, "context menu: the list is built on every open")
	GoContextMenu.detach(slot)
	check(not slot.has_meta(&"gohud_context_menu"), "context menu: it detaches")
	slot.queue_free()
	await frames(1)
	section("context menu")


# ── Card that opens attached ──────────────────────────────────────────

func _popover() -> void:
	var anchor := GoStyle.button("슬롯")
	root.add_child(anchor)
	await frames(2)
	var body := GoStyle.label("불꽃의 검 — 공격력 +12")
	var first := GoPopover.open(anchor, body, {"title": "아이템"})
	await frames(3)
	check(first != null and GoPopover.is_open(), "popover: it opens")
	check(first.placement == GoSurface.Placement.ANCHOR and first.anchor_control == anchor, "popover: it attaches to the anchor")
	check(body.get_parent() == first.body, "popover: the content goes in")
	# 🔑 The scrim is transparent — the game screen being compared must not go dark.
	check(first.scrim_transparent, "popover: the scrim is transparent")
	# 🛑 One at a time — stacked, you cannot tell which slot each belongs to.
	var second := GoPopover.open(anchor, GoStyle.label("둘째"))
	await frames(3)
	check(second != null and not is_instance_valid(first), "popover: only one at a time")
	# 🛑 **All three ways of closing emit `close_requested`.** The docs recommend `await …close_requested`, so if
	#    `close()` or a re-open merely erased the layer without the signal, that `await` would never return (measured 2026-09-16).
	var signalled := [false]
	var watched := GoPopover.open(anchor, GoStyle.label("신호"))
	if watched != null: watched.close_requested.connect(func() -> void: signalled[0] = true)
	await frames(3)
	GoPopover.close()
	await frames(3)
	check(signalled[0], "popover: close() emits close_requested too")
	check(not GoPopover.is_open(), "popover: it closes")
	anchor.queue_free()
	await frames(1)
	section("popover")


# ── Table ─────────────────────────────────────────────────────────────

func _table() -> void:
	var rows := [[3, "다다", 9124], [1, "가가", 91240], [2, "나나", 500]]
	var table := GoTable.make([{"text": "순위", "width": 56}, {"text": "이름"}, {"text": "점수", "numeric": true}], rows)
	root.add_child(table)
	await frames(3)
	check(table.rows_box.get_child_count() == 3, "table: three rows")
	table.sort_by(2, false)
	await frames(2)
	var top := table.rows_box.get_child(0) as Button
	# 🛑 Compared as text, "9124" > "91240" — the score ranking flips entirely.
	check(top != null and top.accessibility_name.contains("91240"), "table: a numeric column sorts as numbers")
	var got := [-1]
	table.row_selected.connect(func(i: int) -> void: got[0] = i)
	top.pressed.emit()
	await frames(2)
	# The index of a picked row is its index in the **original data** (not its sorted position).
	check(got[0] == 1, "table: a picked row comes back with its original index (%d)" % got[0])
	table.sort_by(2, true)
	await frames(2)
	var first_asc := table.rows_box.get_child(0) as Button
	check(first_asc != null and first_asc.accessibility_name.contains("500"), "table: the direction flips")
	# 🛑 **Does the text really have a visible height.** Laid out first at width 0 with wrapping on, the minimum
	#    height freezes at 1dp: the screen keeps the panel while the text disappears entirely — with every value check passing.
	var cell_heights: Array[float] = []
	for node in _all(first_asc):
		if node is Label: cell_heights.append((node as Label).size.y)
	check(not cell_heights.is_empty() and cell_heights.min() > 4.0,
		"table: cell text has a visible height (shortest cell %.0f)" % (cell_heights.min() if not cell_heights.is_empty() else -1.0))
	# 🛑 **Never kill a `Control` cell handed in by the host** — rows are rebuilt on every sort and theme swap, and
	#    freeing the borrowed nodes there makes the next rebuild attach a dead node (measured 2026-09-16).
	var borrowed := GoStyle.label("빌려온 칸")
	var lend := GoTable.make([{"text": "A"}, {"text": "B"}], [[1, borrowed], [2, "글자"]])
	root.add_child(lend)
	await frames(3)
	lend.sort_by(0, false)
	await frames(3)
	check(is_instance_valid(borrowed), "table: a handed-in cell survives a sort")
	lend.set_rows([[3, borrowed]])
	await frames(3)
	check(is_instance_valid(borrowed), "table: a handed-in cell survives a row rebuild")
	# 🛑 The header row is pressed, so it must keep the touch minimum (`Tone.BARE` applies none).
	var header := lend.head.get_child(0) as Button
	check(header != null and header.custom_minimum_size.y >= float(GoUi.metric(GoTheme.TOUCH)) - 0.5,
		"table: the header button keeps the touch minimum (%.0f)" % (header.custom_minimum_size.y if header else -1.0))
	lend.queue_free(); borrowed.queue_free()
	table.queue_free()
	await frames(1)
	section("table")


# ── Pagination ────────────────────────────────────────────────────────

func _pagination() -> void:
	var moved := [-1]
	var pager := GoPagination.make(1, 12, func(p: int) -> void: moved[0] = p)
	# A wide row — five numbers fit. How it narrows is `gohud_layout_test.gd`.
	var wide := Control.new()
	wide.size = Vector2(700, 80)
	root.add_child(wide)
	wide.add_child(pager)
	pager.size = Vector2(700, 56)
	await frames(3)
	pager.set_page(5)
	await frames(2)
	check(pager.page() == 5 and moved[0] == 5, "pagination: it moves page")
	var numbers := pager._numbers()
	# 🔑 The current page sits in the middle and both ends remain — so you never lose where you were.
	check(numbers.has(1) and numbers.has(5) and numbers.has(12), "pagination: it folds to 1 … 5 … 12 (%s)" % str(numbers))
	pager.set_page(99)
	await frames(1)
	check(pager.page() == 12, "pagination: it does not run past the end")
	# 🛑 With an unknown page count it makes no numbers — it does not pretend to know what it does not.
	var endless := GoPagination.make(1, 0)
	root.add_child(endless)
	await frames(2)
	check(endless._numbers().is_empty(), "pagination: no numbers when the total is unknown")
	var more := GoPagination.more()
	root.add_child(more)
	await frames(2)
	check(more.get_child_count() == 1, "pagination: load-more is a single row")
	wide.queue_free(); endless.queue_free(); more.queue_free()
	await frames(1)
	section("pagination")


# ── Drawer ────────────────────────────────────────────────────────────

func _drawer() -> void:
	var drawer := GoDrawer.new()
	drawer.motion_seconds = 0.0
	root.add_child(drawer)
	await frames(2)
	drawer.open("가방")
	await frames(3)
	check(drawer.is_open() and drawer.visible, "drawer: it opens")
	check(drawer.panel.size.x <= drawer.max_width + 1.0, "drawer: width cap (%.0f)" % drawer.panel.size.x)
	check(is_equal_approx(drawer.panel.position.x, 0.0), "drawer: it sticks to the left")
	drawer.side = GoDrawer.Side.RIGHT
	drawer._relayout()
	await frames(2)
	var full := root.get_visible_rect()
	check(absf(drawer.panel.position.x + drawer.panel.size.x - full.size.x) < 2.0,
		"drawer: it sticks to the right (%.0f)" % (drawer.panel.position.x + drawer.panel.size.x))
	# 🛑 The background runs edge to edge while the content stays inside the safe area — nothing clipped at a corner.
	check(is_equal_approx(drawer.panel.size.y, full.size.y), "drawer: the panel runs to the screen edge")
	# 🛑 First open of a drawer built hidden, with a title that wraps: the unsorted header asked for one character per line
	#    and the panel stayed taller than the screen (2026-10-16).
	var tall := GoDrawer.new()
	tall.motion_seconds = 0.0
	tall.set_title("A drawer title long enough to wrap onto many lines when it is measured at zero width")
	for i in 30: tall.body.add_child(GoStyle.label("Row %d" % i))
	root.add_child(tall)
	await frames(2)
	tall.open()
	await frames(4)
	check(is_equal_approx(tall.panel.size.y, full.size.y),
		"drawer: a wrapping title on first open keeps the panel the screen's height (%.0f vs %.0f)" % [tall.panel.size.y, full.size.y])
	tall.close()
	tall.queue_free()
	await frames(2)
	# 🔤 Right to left: the header follows the language (title at the right, ✕ at the left); the panel stays where it is.
	var was_locale := TranslationServer.get_locale()
	TranslationServer.set_locale("ar")
	var rtl_drawer := GoDrawer.new()
	rtl_drawer.motion_seconds = 0.0
	root.add_child(rtl_drawer)
	await frames(2)
	rtl_drawer.open("قائمة")
	await frames(3)
	var close_rect := (rtl_drawer.header.get_child(1) as Control).get_global_rect()
	var title_rect := rtl_drawer.title_label.get_global_rect()
	check(rtl_drawer.header.is_layout_rtl() and close_rect.end.x <= title_rect.position.x + 0.5,
		"drawer: right to left, ✕ stands left of the title (✕ %s · title %s)" % [close_rect, title_rect])
	check(is_equal_approx(rtl_drawer.panel.position.x, 0.0), "drawer: right to left, a left drawer stays on the left")
	rtl_drawer.close()
	rtl_drawer.queue_free()
	TranslationServer.set_locale(was_locale)
	await frames(2)
	# 🪟 Container alpha — an `@export`, so it is a **percent**, and it reaches the panel as a **ratio**.
	# 🛑 There is no `near()` in this file — its only helper is `check`, so the difference is measured directly.
	var drawer_themed := GoSkin.box_background(drawer.panel.get_theme_stylebox(&"panel")).a
	check(absf(drawer_themed - GoUi.surface_alpha(GoTheme.BOX_CARD)) < 0.02,
		"drawer: by default it takes the card value theme and config set (%.2f)" % drawer_themed)
	drawer.alpha = 0.40
	await frames(1)
	check(absf(GoSkin.box_background(drawer.panel.get_theme_stylebox(&"panel")).a - 0.40) < 0.02,
		"drawer: ratio 0.40 → panel background 0.40")
	drawer.alpha = -1.0
	await frames(1)
	check(absf(GoSkin.box_background(drawer.panel.get_theme_stylebox(&"panel")).a - drawer_themed) < 0.02,
		"drawer: back to -1 returns the theme value")
	drawer.close()
	await frames(2)
	check(not drawer.is_open(), "drawer: it closes")
	# ⌨️ Escape closes it as back does, and the game behind never sees that Escape; an open drawer is a window (the game's
	#    input pauses, a coach mark waits) but not a surface (a surface over it would take Escape first).
	drawer.open("Esc")
	await frames(2)
	check(GoSurface.is_any_open() and not GoSurface.is_any_surface_open(), "drawer: open, it counts as a window, not a surface")
	check(GoSurface.is_any_held_open(), "drawer: open, it is a held window (is_any_held_open)")
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	root.push_input(esc)
	await frames(2)
	check(not drawer.is_open(), "drawer: Escape (ui_cancel) closes it")
	check(not GoSurface.is_any_open(), "drawer: closed, it gives the window count back")
	check(not GoSurface.is_any_held_open(), "drawer: closed, no held window is left")
	# 🚪 A launcher drawer (`close_when_surface_opens`) hands the screen to a surface that opens while it is up — never left
	#    over it, where the first Escape would close the surface unseen. One already open when it opened does not count;
	#    off (the default), a surface opening leaves the drawer open.
	var before := GoSurface.new()
	before.visible = false
	root.add_child(before)
	var after := GoSurface.new()
	after.visible = false
	root.add_child(after)
	await frames(1)
	before.visible = true
	await frames(1)
	drawer.close_when_surface_opens = true
	drawer.open("Launcher")
	await frames(3)
	check(drawer.is_open(), "drawer: a launcher stays open over a surface that was open before it")
	after.visible = true
	await frames(2)
	check(not drawer.is_open(), "drawer: a launcher closes when a surface opens while it is up")
	after.visible = false
	before.visible = false
	await frames(1)
	drawer.close_when_surface_opens = false
	drawer.open("Plain")
	await frames(2)
	after.visible = true
	await frames(2)
	check(drawer.is_open(), "drawer: off (the default), a surface opening leaves it open")
	after.visible = false
	drawer.close()
	before.free()
	after.free()
	await frames(2)
	# 🛑 Leaving the tree **puts the state down too** — otherwise re-adding and closing releases the back-button
	#    claim one more time and eats another window's claim with it.
	drawer.open("다시")
	await frames(2)
	var owners_open := GoBackPolicy.owners()
	root.remove_child(drawer)
	await frames(2)
	check(not drawer.is_open(), "drawer: leaving the tree puts the open state down too")
	check(GoBackPolicy.owners() == owners_open - 1, "drawer: it releases the back-button claim exactly once")
	root.add_child(drawer)
	await frames(2)
	drawer.queue_free()
	await frames(1)
	# ↔️ A one-sided heading mark mirrors for RTL (`GoStyle.section(…, rtl)` → `mirror_box`) — on a copy.
	var mark := StyleBoxFlat.new()
	mark.border_width_left = 3
	mark.content_margin_left = 6.0
	mark.expand_margin_left = 1.0
	mark.corner_radius_top_left = 2
	mark.corner_radius_bottom_left = 4
	var flipped := GoStyle.mirror_box(mark) as StyleBoxFlat
	check(flipped != null and flipped.border_width_right == 3 and flipped.border_width_left == 0
			and is_equal_approx(flipped.content_margin_right, 6.0) and is_equal_approx(flipped.expand_margin_right, 1.0)
			and flipped.corner_radius_top_right == 2 and flipped.corner_radius_bottom_right == 4 and flipped.corner_radius_top_left == 0,
		"mirror_box: borders, padding, overhang and corners swap sides")
	check(mark.border_width_left == 3 and mark.border_width_right == 0, "mirror_box: the face itself is untouched")
	var ltr_heading := GoStyle.section("Sound", false)
	var rtl_heading := GoStyle.section("Sound", false, true)
	var ltr_face := ltr_heading.get_theme_stylebox(&"normal")
	var rtl_face := rtl_heading.get_theme_stylebox(&"normal")
	check(is_equal_approx(rtl_face.content_margin_right, ltr_face.content_margin_left)
			and is_equal_approx(rtl_face.content_margin_left, ltr_face.content_margin_right),
		"section(rtl): the skin's heading face is mirrored")
	ltr_heading.free()
	rtl_heading.free()
	await _drawer_scroll_owner()
	section("drawer")
	await _scroll_contain()
	section("scroll contain")


class _DrawerWorld extends Node:
	var events := 0

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseButton or event is InputEventGesture: events += 1


func _drawer_wheel(point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.global_position = point
		event.button_index = MOUSE_BUTTON_WHEEL_DOWN
		event.factor = 3.0
		event.pressed = down
		root.push_input(event, true)


func _drawer_gestures(point: Vector2) -> void:
	var pan := InputEventPanGesture.new()
	pan.position = point
	pan.delta = Vector2(0, 30)
	root.push_input(pan, true)
	var magnify := InputEventMagnifyGesture.new()
	magnify.position = point
	magnify.factor = 1.1
	root.push_input(magnify, true)


func _drawer_scroll_owner() -> void:
	var world := _DrawerWorld.new()
	root.add_child(world)
	var full := root.get_visible_rect()
	check(not GoSurface.is_any_open(), "drawer: negative control starts without another open window")
	_drawer_wheel(full.get_center())
	_drawer_gestures(full.get_center())
	check(world.events == 4, "drawer: negative control observes both wheel phases, pan and magnify")
	var drawer := GoDrawer.new()
	drawer.motion_seconds = 0.0
	var nested := GoScroll.new()
	nested.custom_minimum_size.y = 180.0
	nested.size_flags_vertical = Control.SIZE_FILL
	var rows := GoStyle.column()
	nested.add_child(rows)
	for index in 40: rows.add_child(GoStyle.label("Nested row %d" % index))
	drawer.body.add_child(nested)
	for index in 40: drawer.body.add_child(GoStyle.label("Drawer row %d" % index))
	root.add_child(drawer)
	drawer.open("Scroll owner")
	await frames(4)
	var outer := drawer._scroll
	var nested_point := nested.get_global_rect().get_center()
	check(outer.get_global_rect().encloses(nested.get_global_rect()), "drawer: nested scroll is inside its visible owner")
	var outer_before := outer.scroll_vertical
	_drawer_wheel(nested_point)
	await frames(1)
	check(nested.scroll_vertical > 0 and outer.scroll_vertical == outer_before,
		"drawer: descendant scroll receives the wheel before the owning boundary")
	var point := outer.get_global_rect().get_center()
	check(outer.get_global_rect().has_point(point) and not nested.get_global_rect().has_point(point),
		"drawer: body wheel point belongs to the outer scroll, outside its nested child")
	_drawer_wheel(point)
	await frames(1)
	check(outer.scroll_vertical > outer_before, "drawer: its body still scrolls before residual input is retained")
	outer.scroll_vertical = int(outer.get_v_scroll_bar().max_value)
	await frames(2)
	for at in [point, drawer.header.get_global_rect().get_center(), Vector2(full.end.x - 1.0, full.get_center().y)]:
		_drawer_wheel(at)
		_drawer_gestures(at)
	check(world.events == 4, "drawer: body end, header and scrim retain residual wheels, pan and magnify")
	drawer.dismissable = false
	var outside := Vector2(full.end.x - 1.0, full.get_center().y)
	_drawer_wheel(outside)
	_drawer_gestures(outside)
	for down in [true, false]:
		var tap := InputEventMouseButton.new()
		tap.position = outside
		tap.global_position = outside
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = down
		root.push_input(tap, true)
	check(drawer.is_open() and world.events == 4, "drawer: nondismissable scrim keeps ownership without closing")
	drawer.close()
	var before_closed := world.events
	_drawer_wheel(point)
	_drawer_gestures(point)
	check(world.events == before_closed + 4, "drawer: closing releases wheel and gesture ownership")
	drawer.queue_free()
	world.queue_free()
	await frames(1)


## `GoScroll.contain()` — a floating card that holds a list (a desktop chat box over a game) keeps every wheel turn and
## trackpad gesture: the list scrolls first, and what is left over at either end, over the card's header, or with a list
## too short to scroll never reaches `_unhandled_input` (where a game camera zooms). Inside another scroll it lets the
## leftover go on, so the list around it still scrolls.
func _scroll_contain() -> void:
	var world := _DrawerWorld.new()
	root.add_child(world)
	var card := PanelContainer.new()
	card.position = Vector2(40, 40)
	card.size = Vector2(300, 260)
	var column := GoStyle.column()
	card.add_child(column)
	var header := GoStyle.label("Chat")
	column.add_child(header)
	var list := GoScroll.new()
	list.custom_minimum_size.y = 200.0
	var rows := GoStyle.column()
	list.add_child(rows)
	for index in 40: rows.add_child(GoStyle.label("Row %d" % index))
	column.add_child(list)
	root.add_child(card)
	await frames(3)
	var centre := list.get_global_rect().get_center()
	var limit := int(list.get_v_scroll_bar().max_value - list.get_v_scroll_bar().page)
	check(limit > 0, "contain: fixture list overflows its card")
	# Negative control — the engine's own behaviour: a STOP card lets a wheel at the list end and every gesture through.
	list.scroll_vertical = limit
	await frames(1)
	_drawer_wheel(centre)
	_drawer_gestures(centre)
	check(world.events == 4, "contain: without it a STOP card leaks the wheel at the list end, pan and magnify (%d)" % world.events)
	check(GoScroll.contain(card) == card and GoScroll.contain(card) == card, "contain: returns the boundary; a second call is harmless")
	var before := world.events
	_drawer_wheel(centre)
	_drawer_gestures(centre)
	await frames(1)
	check(world.events == before and list.scroll_vertical == limit, "contain: the wheel and gestures at the list end stay in the card")
	list.scroll_vertical = 0
	await frames(1)
	var up := InputEventPanGesture.new()
	up.position = centre
	up.delta = Vector2(0, -3)
	root.push_input(up, true)
	for down in [true, false]:
		var wheel_up := InputEventMouseButton.new()
		wheel_up.position = centre
		wheel_up.global_position = centre
		wheel_up.button_index = MOUSE_BUTTON_WHEEL_UP
		wheel_up.pressed = down
		root.push_input(wheel_up, true)
	await frames(1)
	check(world.events == before and list.scroll_vertical == 0, "contain: the wheel and a swipe at the list top stay in the card")
	list.scroll_vertical = limit / 2
	await frames(1)
	var middle := list.scroll_vertical
	_drawer_wheel(centre)
	await frames(1)
	var pan := InputEventPanGesture.new()
	pan.position = centre
	pan.delta = Vector2(0, 3)
	root.push_input(pan, true)
	await frames(1)
	check(list.scroll_vertical > middle and world.events == before, "contain: the list inside still scrolls by wheel and swipe")
	_drawer_wheel(header.get_global_rect().get_center())
	_drawer_gestures(header.get_global_rect().get_center())
	check(world.events == before, "contain: the header keeps the wheel and gestures")
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	_drawer_wheel(header.get_global_rect().get_center())
	_drawer_gestures(header.get_global_rect().get_center())
	check(world.events == before, "contain: a PASS boundary keeps them too")
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	# Nested — a contained card inside a page list hands its leftover on, so the page still scrolls.
	var page := GoScroll.new()
	page.position = Vector2(400, 40)
	page.size = Vector2(320, 300)
	var page_rows := GoStyle.column()
	page.add_child(page_rows)
	var inner := PanelContainer.new()
	inner.custom_minimum_size = Vector2(280, 120)
	GoScroll.contain(inner)
	page_rows.add_child(inner)
	for index in 30: page_rows.add_child(GoStyle.label("Page row %d" % index))
	root.add_child(page)
	await frames(3)
	_drawer_wheel(inner.get_global_rect().get_center())
	await frames(1)
	check(page.scroll_vertical > 0, "contain: a card inside another scroll lets the page scroll on")
	var coach := GoCoachMark.new()
	check(coach.card.has_meta(&"go_scroll_contains"), "contain: a coach mark's card keeps its scrolls (GoCoachMark)")
	coach.free()
	page.queue_free()
	card.queue_free()
	world.queue_free()
	await frames(1)


# ── Menu tile ─────────────────────────────────────────────────────────

func _menu_tile() -> void:
	var grid := GoGrid.make(1, 72.0)
	grid.size = Vector2(320, 400)
	root.add_child(grid)
	var pressed := [0]
	var tile := GoStyle.menu_tile(GoIconSet.SETTINGS, "Settings", func() -> void: pressed[0] += 1, false)
	var long := GoStyle.menu_tile(GoIconSet.SETTINGS, "Show and hide the battle controls", Callable(), false)
	grid.add_child(tile)
	grid.add_child(long)
	await frames(3)
	var touch := float(GoUi.metric(GoTheme.TOUCH))
	check(tile.size.x >= touch and tile.size.y >= touch, "menu tile: never under the touch floor (%s)" % tile.size)
	check(tile.accessibility_name == "Settings" and tile.tooltip_text == "Settings", "menu tile: its name is its label")
	var words := long.get_meta(&"go_tile_label") as Label
	check(words.get_line_count() > 1 and words.get_visible_line_count() == words.get_line_count(), "menu tile: a long name wraps, nothing trimmed")
	check(long.size.y >= words.get_minimum_size().y, "menu tile: the tile grows with its name (%.0f)" % long.size.y)
	tile.pressed.emit()
	check(pressed[0] == 1, "menu tile: a press runs its action")
	var badge := GoStyle.set_tile_badge(tile, "3")
	check(badge != null and badge.get_parent() == tile.get_meta(&"go_tile_icon"), "menu tile: the badge hangs on the icon")
	check(GoStyle.set_tile_badge(tile, "") == null and not (tile.get_meta(&"go_tile_icon") as Control).has_meta(&"gohud_badge"), "menu tile: an empty badge goes away")
	var dot := GoStyle.set_tile_badge(tile, "", true)
	check(dot != null and dot.dot, "menu tile: a dot")
	var chip := GoStyle.set_tile_keys(tile, "Esc")
	check(chip != null and chip.keys() == PackedStringArray(["Esc"]) and chip.hide_on_handheld, "menu tile: key chip, hidden on handhelds")
	check(GoStyle.set_tile_keys(tile, "") == null and tile.get_node_or_null(^"Keys") == null, "menu tile: no keys, no chip")
	grid.queue_free()
	await frames(1)
	section("menu tile")


# ── Search-and-pick field ─────────────────────────────────────────────

func _combobox() -> void:
	var items: Array = []
	for i in 30: items.append({"text": "플레이어%d" % i})
	var combo := GoCombobox.make(items, -1, "친구 찾기")
	root.add_child(combo)
	await frames(2)
	check(combo.text == "친구 찾기", "combobox: placeholder text")
	combo.select(3)
	await frames(1)
	check(combo.selected() == 3 and combo.selected_text() == "플레이어3", "combobox: it picks")
	combo._open()
	await frames(3)
	# With many items a search row appears.
	check(combo._search != null, "combobox: with many items a search row appears")
	combo._search.text = "플레이어1"
	combo._fill()
	await frames(2)
	# "플레이어1", "플레이어10"~"플레이어19" = 11 of them
	check(combo._rows.get_child_count() == 11, "combobox: it matches inside the text too (%d)" % combo._rows.get_child_count())
	combo._search.text = "없는이름"
	combo._fill()
	await frames(2)
	# 🛑 An empty list is not left as it is — it reads as a fault.
	check(combo._empty.visible, "combobox: it says so when there are no results")
	combo._close()
	await frames(1)
	var few := GoCombobox.make(["A", "B", "C"])
	root.add_child(few)
	await frames(2)
	few._open()
	await frames(2)
	check(few._search == null, "combobox: with few items there is no search row")
	few._close()
	combo.queue_free(); few.queue_free()
	await frames(1)
	section("combobox")


# ── Daily reward calendar ─────────────────────────────────────────────

func _reward_calendar() -> void:
	var days: Array = []
	for i in 7: days.append({"icon": &"coin", "amount": (i + 1) * 100, "special": i == 6})
	var cal := GoRewardCalendar.make(days, 1)
	root.add_child(cal)
	await frames(3)
	check(cal._grid.get_child_count() == 7, "rewards: seven cells")
	check(cal.today() == 2, "rewards: today is the third cell (%d)" % cal.today())
	var cells := cal._grid.get_children()
	# 🛑 A button that does nothing when pressed reads as a fault — only today's cell is pressable.
	check(not (cells[2] as Button).disabled, "rewards: today's cell is pressable")
	check((cells[0] as Button).disabled and (cells[6] as Button).disabled, "rewards: claimed and upcoming cells are not pressable")
	# ♿ Dimming alone does not tell a claimed day from one still to come.
	check((cells[0] as Button).accessibility_name != (cells[6] as Button).accessibility_name,
		"rewards: claimed and upcoming are told apart in words")
	var got := [-1]
	cal.claimed.connect(func(d: int) -> void: got[0] = d)
	(cells[2] as Button).pressed.emit()
	await frames(2)
	check(got[0] == 2, "rewards: the claim signal")
	# 🛑 **A real click** — `pressed.emit()` never asks whether the number, picture and amount laid over the cell let the
	#    press through to it, so content that swallowed input would still pass the line above.
	got[0] = -1
	var point := (cells[2] as Control).get_global_rect().get_center()
	for held in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = held
		click.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
		click.position = point
		click.global_position = point
		Input.parse_input_event(click.xformed_by(root.get_final_transform()))
		await frames(2)
	check(got[0] == 2, "rewards: a real click on today's cell reaches it through its content (%d)" % got[0])
	# 📐 The content sits inside the cell with room to spare — the preview had the day number on the top edge and the amount below the cell.
	var today_cell := cells[2] as Control
	var number := today_cell.find_children("*", "Label", true, false)[0] as Label
	var amount := today_cell.find_children("*", "Label", true, false)[-1] as Label
	var room := float(GoUi.metric(GoTheme.GAP_TINY))
	check(number.global_position.y - today_cell.global_position.y >= room,
		"rewards: the day number clears the top edge (%.1f)" % (number.global_position.y - today_cell.global_position.y))
	var bottom := today_cell.global_position.y + today_cell.size.y - (amount.global_position.y + amount.size.y)
	check(bottom >= room, "rewards: the amount stays inside the cell (%.1f from the bottom)" % bottom)
	check(is_equal_approx(today_cell.size.x, today_cell.size.y), "rewards: cells stay square (%s)" % today_cell.size)
	# 🛑 Every state keeps its face — only `normal`·`disabled` were set, and pressing today's cell showed the theme's empty face.
	var lit := (cells[2] as Button).get_theme_stylebox(&"normal")
	check((cells[2] as Button).get_theme_stylebox(&"pressed") == lit and (cells[2] as Button).get_theme_stylebox(&"hover") == lit,
		"rewards: today's cell keeps its face while hovered and pressed")
	cal.set_claimed_until(6)
	await frames(2)
	check(cal.today() == -1, "rewards: with everything claimed there is no today")
	cal.queue_free()
	await frames(1)
	section("reward calendar")


# ── Cell contract — content inside boxes that are not containers ──────

## 🔑 **Every cell-shaped widget, in every look, inside a form and out, on a phone strip and in RTL** — checked by the
## same audit. The preview the user pointed at (2026-09-23) had day numbers glued to the top of each reward cell and
## the amounts drawn below it: the gallery wraps everything in `GoStyle.form()`, which rewrote the cell's spacing to 12,
## and nothing measured where the content really ended up. `GoStyle.audit_cell_layout` measures it.
func _cell_contract() -> void:
	# 🧪 Positive controls first — an audit that catches nothing proves nothing.
	var host := Control.new()
	host.size = Vector2(400, 400)
	root.add_child(host)
	var cell := Button.new()
	cell.theme = GoUi.theme()
	cell.theme_type_variation = GoTheme.VAR_BARE_BUTTON
	cell.add_theme_stylebox_override(&"normal", GoUi.skin().slot_box(GoUi.color(GoTheme.ACCENT), true))
	host.add_child(cell)
	var body := GoStyle.cell_body(cell)
	for words in ["1", "×100"]: body.add_child(GoStyle.label(words, GoTheme.ROLE_MICRO))
	await frames(3)
	check(GoStyle.audit_cell_layout(host).is_empty(), "cells: a cell_body cell passes the audit %s" % str(GoStyle.audit_cell_layout(host)))
	var need := (cell.get_meta(&"go_cell_inset") as Control).get_combined_minimum_size()
	check(cell.size.x + 0.5 >= need.x and cell.size.y + 0.5 >= need.y, "cells: the box grows to its content (%s ≥ %s)" % [cell.size, need])
	# ① content that outgrew its box — checked before the deferred fit catches up, the moment a hand-built cell lives in forever
	var tall := Control.new()
	tall.custom_minimum_size = Vector2(10, 400)
	body.add_child(tall)
	check(GoStyle.audit_cell_layout(host).size() >= 1, "cells: the audit catches content taller than its box")
	await frames(3)
	check(GoStyle.audit_cell_layout(host).is_empty(), "cells: the box grows to the taller content %s" % str(GoStyle.audit_cell_layout(host)))
	tall.queue_free()
	# ② padding thinner than the face needs
	var inset := cell.get_meta(&"go_cell_inset") as MarginContainer
	var top := inset.get_theme_constant(&"margin_top")
	inset.add_theme_constant_override(&"margin_top", 0)
	check(GoStyle.audit_cell_layout(host).size() >= 1, "cells: the audit catches padding thinner than the face")
	# ④ a one-line label folded, and a label cut short
	var folded := GoStyle.label("×100")
	folded.set_meta(&"go_no_wrap", true)
	folded.custom_minimum_size.x = 1
	folded.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	body.add_child(folded)
	await frames(2)
	var caught := GoStyle.audit_cell_layout(host)
	check(caught.any(func(line: String) -> bool: return line.contains("folds")), "cells: the audit catches a folded one-line label %s" % str(caught))
	folded.autowrap_mode = TextServer.AUTOWRAP_OFF
	folded.clip_text = true
	await frames(2)
	caught = GoStyle.audit_cell_layout(host)
	check(caught.any(func(line: String) -> bool: return line.contains("is cut")), "cells: the audit catches a label cut short %s" % str(caught))
	# ⑤ a badge hanging over the edge on purpose is not a problem
	folded.set_meta(&"go_overlay", true)
	inset.add_theme_constant_override(&"margin_top", top)
	await frames(2)
	check(GoStyle.audit_cell_layout(host).is_empty(), "cells: a go_overlay node is left out %s" % str(GoStyle.audit_cell_layout(host)))
	# ③ a mark centered by anchors alone — its top-left corner on the center
	var mark := ColorRect.new()
	mark.custom_minimum_size = Vector2(20, 20)
	var dot_host := Control.new()
	dot_host.size = Vector2(48, 48)
	host.add_child(dot_host)
	dot_host.add_child(mark)
	GoStyle.center_in(mark)
	await frames(2)
	var centered := GoStyle.audit_cell_layout(dot_host).is_empty()
	mark.set_anchors_preset(Control.PRESET_CENTER)
	mark.offset_left = 0; mark.offset_top = 0; mark.offset_right = 20; mark.offset_bottom = 20
	check(centered and GoStyle.audit_cell_layout(dot_host).size() == 1,
		"cells: center_in centers, and the audit catches the anchors-only mistake")
	host.queue_free()
	await frames(1)

	# The real widgets, in all eight looks.
	var looks: Array[StringName] = [GoThemePresets.DEFAULT_DARK, GoThemePresets.DEFAULT_LIGHT, GoThemePresets.SCIFI_DARK,
		GoThemePresets.SCIFI_LIGHT, GoThemePresets.MEDIEVAL_DARK, GoThemePresets.MEDIEVAL_LIGHT,
		GoThemePresets.MATERIAL_LIGHT, GoThemePresets.MATERIAL_DARK]
	for look in looks:
		GoUi.use_preset(look)
		for in_form in [false, true]:
			for rtl in [false, true]:
				await _cell_page(look, in_form, rtl)
	# 🔤 An icon-**font** set: its glyphs are `Label`s, and a form turned wrapping on for them — in the gallery the crown
	#    grew from 24 to 51dp and made day 7's whole column and row larger than the rest (2026-09-23).
	var glyphs := GoIconSet.new()
	var points: Dictionary[StringName, int] = {&"coin": 0x25CF, &"crown": 0x265B, &"check": 0x2713, &"star": 0x2605}
	glyphs.codepoints = points
	GoUi.config.icons = glyphs
	await _cell_page(GoThemePresets.SCIFI_DARK, true, false)
	GoUi.config.icons = null
	GoUi.use_preset(GoThemePresets.DEFAULT_DARK)
	await _cell_live_changes()
	section("cell contract")


## The same calendar through what happens to it on a live screen: the look swapped, the language swapped, a host's own cell size.
func _cell_live_changes() -> void:
	var days: Array = []
	for i in 7: days.append({"icon": &"coin", "amount": (i + 1) * 100})
	var calendar := GoRewardCalendar.make(days, 2)
	calendar.size = Vector2(700, 0)
	root.add_child(calendar)
	await frames(4)
	GoUi.use_preset(GoThemePresets.MEDIEVAL_LIGHT)
	await frames(4)
	check(GoStyle.audit_cell_layout(calendar).is_empty(), "cells: after a live look swap %s" % str(GoStyle.audit_cell_layout(calendar)))
	calendar.notification(NOTIFICATION_TRANSLATION_CHANGED)
	await frames(4)
	check(GoStyle.audit_cell_layout(calendar).is_empty(), "cells: after a language swap %s" % str(GoStyle.audit_cell_layout(calendar)))
	GoUi.use_preset(GoThemePresets.DEFAULT_DARK)
	for side in [30.0, 120.0]:
		calendar.cell_size = side
		await frames(4)
		var cell := calendar._grid.get_child(0) as Control
		check(GoStyle.audit_cell_layout(calendar).is_empty() and is_equal_approx(cell.size.x, cell.size.y)
			and cell.size.x >= maxf(side, GoUi.metric(GoTheme.TOUCH)) - 0.5,
			"cells: cell_size %d is a floor and the cell stays square (%s) %s" % [side, cell.size, str(GoStyle.audit_cell_layout(calendar))])
	calendar.queue_free()
	await frames(1)


func _cell_page(look: StringName, in_form: bool, rtl: bool) -> void:
	var tag := "%s%s%s" % [look, " · form" if in_form else "", " · rtl" if rtl else ""]
	var page := GoStyle.column()
	page.size = Vector2(700, 1400)
	page.layout_direction = Control.LAYOUT_DIRECTION_RTL if rtl else Control.LAYOUT_DIRECTION_LTR
	root.add_child(page)
	var days: Array = []
	for i in 7: days.append({"icon": &"crown" if i == 6 else &"coin", "amount": (i + 1) * 100, "special": i == 6})
	var calendar := GoRewardCalendar.make(days, 2)
	page.add_child(calendar)
	# 📱 A phone (390 wide, minus the page padding) and a width that holds six cells but not seven.
	var strips: Array[GoRewardCalendar] = []
	for width in [350, 560]:
		var strip := GoStyle.column(0)
		strip.custom_minimum_size.x = width
		strip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		var fitted := GoRewardCalendar.make(days, 2)
		strip.add_child(fitted)
		page.add_child(strip)
		strips.append(fitted)
	var narrow := strips[0]
	var month: Array = []
	for i in 28: month.append({"icon": &"coin", "amount": 100000 if i == 27 else 50})
	page.add_child(GoRewardCalendar.make(month, 10))
	var table := GoTable.make([{"text": "Rank", "width": 56}, {"text": "Name"}, {"text": "Score", "numeric": true}],
		[[1, "Aria", 91240], [2, "Brin", 48210]])
	page.add_child(table)
	page.add_child(GoStyle.choice_grid([{"color": "e5484d"}, {"icon": GoIconSet.STAR, "text": "Star"}, "Plain"], 1))
	var carousel := GoCarousel.new()
	carousel.custom_minimum_size = Vector2(200, 80)
	carousel.set_pages([ColorRect.new(), ColorRect.new(), ColorRect.new()])
	page.add_child(carousel)
	var card := GoPromptCard.new()
	card.fade_in = false
	card.set_title("Party invite")
	card.set_icon(GoIconSet.STAR, Color.TRANSPARENT, true)
	page.add_child(card)
	card.show()
	if in_form: GoStyle.form(page)
	await frames(4)

	var problems := GoStyle.audit_cell_layout(page)
	check(problems.is_empty(), "cells [%s]: every cell holds its content inside its padding %s" % [tag, str(problems.slice(0, 3))])
	var audited := page.find_children("*", "Control", true, false).filter(
		func(node: Node) -> bool: return node.has_meta(&"go_cell_inset")).size()
	# 7 + 7 + 7 + 28 reward cells and 2 table rows — the audit really looked at them.
	check(audited >= 51, "cells [%s]: the audit covered the cells (%d)" % [tag, audited])

	# 📱 Never wider than its strip: the row wraps sooner instead — and evenly, never one day left alone on a line.
	for fitted in strips:
		var width := (fitted.get_parent() as Control).custom_minimum_size.x
		var row_width := fitted._grid.get_combined_minimum_size().x
		var per_row := fitted._grid.columns
		var last := 7 - (ceili(7.0 / per_row) - 1) * per_row
		check(row_width <= width + 0.5 and last >= ceili(per_row / 2.0),
			"cells [%s]: the calendar fits %ddp in even rows (%.0fdp · %d a row · %d on the last)" % [tag, width, row_width, per_row, last])
	# Width **and** height — a tall glyph on day 7 once grew only its own row and column.
	var sides: Array[float] = []
	for child in narrow._grid.get_children():
		sides.append((child as Control).size.x)
		sides.append((child as Control).size.y)
	check(sides.min() >= GoUi.metric(GoTheme.TOUCH) - 0.5 and sides.max() - sides.min() <= 1.0,
		"cells [%s]: every reward cell is the same square and keeps the touch minimum (%.0f–%.0f)" % [tag, sides.min(), sides.max()])

	# Inside a form, the cell keeps its own spacing and one-line text.
	var first := calendar._grid.get_child(0)
	var cell_body := first.find_child("Body", true, false) as BoxContainer
	check(cell_body != null and cell_body.get_theme_constant(&"separation") == GoUi.metric(GoTheme.GAP_TINY),
		"cells [%s]: a cell keeps its own spacing" % tag)
	for node in first.find_children("*", "Label", true, false):
		var text := node as Label
		check(text.autowrap_mode == TextServer.AUTOWRAP_OFF and text.get_line_count() == 1,
			"cells [%s]: cell text stays on one line (%s)" % [tag, text.text])

	# ♿ Every number and amount reads on its face (4.5:1), in every state — no alpha dimming.
	for index in [0, 3, 5]:
		var day := calendar._grid.get_child(index) as Button
		check(is_equal_approx(day.modulate.a, 1.0), "cells [%s]: day %d is dimmed by color, not alpha" % [tag, index + 1])
		var face := day.get_theme_stylebox(&"disabled" if day.disabled else &"normal")
		var back := GoSkin.blend(GoSkin.box_background(face), GoUi.color(GoTheme.SURFACE_SOFT))
		# Text at 4.5:1. An icon-font glyph is a graphic (3:1) — and a claimed day's picture is dimmed on purpose under its
		# check mark, so there the check mark carries the 3:1.
		var marks: Array[float] = []
		for node in day.find_children("*", "Label", true, false):
			var ink := (node as Label).get_theme_color(&"font_color")
			var ratio := GoSkin.contrast_ratio(GoSkin.blend(ink, back), back)
			if node.has_meta(&"go_icon"):
				marks.append(ratio)
				continue
			check(ratio >= 4.5, "cells [%s]: day %d \"%s\" reads on its face (%.2f:1)" % [tag, index + 1, (node as Label).text, ratio])
		if not marks.is_empty():
			var needed: float = marks.max() if index <= 1 else marks.min()
			check(needed >= 3.0, "cells [%s]: day %d's glyphs stand out from the face (%.2f:1)" % [tag, index + 1, needed])
	page.queue_free()
	await frames(1)


# ── Radar · donut ─────────────────────────────────────────────────────

func _charts() -> void:
	var radar := GoRadar.make({"힘": 0.8, "민첩": 0.5, "지능": 0.3, "체력": 0.7, "행운": 0.4})
	root.add_child(radar)
	await frames(2)
	# ♿ A picture alone is not readable.
	check(radar.accessibility_name.contains("힘 80%"), "radar: the values go into words (%s)" % radar.accessibility_name)
	radar.set_values({"힘": 0.1})
	await frames(1)
	check(radar.accessibility_name.contains("10%"), "radar: changing a value follows through")

	var donut := GoDonut.make([{"label": "물리", "value": 620}, {"label": "마법", "value": 340}, {"label": "관통", "value": 90}])
	root.add_child(donut)
	await frames(2)
	check(is_equal_approx(donut.total(), 1050.0), "donut: total (%.0f)" % donut.total())
	check(donut.accessibility_name.contains("물리 59%"), "donut: the ratios go into words (%s)" % donut.accessibility_name)
	check(donut.legend().get_child_count() == 3, "donut: a three-row legend")
	# 🔑 Past five slices the rest are folded together — thread-thin slices cannot be read.
	var many: Array = []
	for i in 9: many.append({"label": "조각%d" % i, "value": 100 - i * 8})
	donut.set_slices(many)
	await frames(1)
	check(donut.visible_slices().size() == 5, "donut: it folds down to five (%d)" % donut.visible_slices().size())
	radar.queue_free(); donut.queue_free()
	await frames(1)
	section("radar · donut")


# ── Coupon code ───────────────────────────────────────────────────────

func _code_input() -> void:
	var coupon := GoCodeInput.make(12, 4)
	root.add_child(coupon)
	await frames(3)
	check(coupon._cells.size() == 12, "coupon: twelve cells")
	# 🛑 **The hidden input must cover the cells** so that tapping anywhere brings up the keyboard. Put straight
	#    into an `HBoxContainer` it is pushed out into its own column and tapping a cell never gives it focus (measured 2026-09-16).
	var cell_rect := Rect2(coupon._cells[0].global_position, coupon._cells[0].size)
	check(Rect2(coupon.edit.global_position, coupon.edit.size).encloses(cell_rect),
		"coupon: the hidden input covers the cells (edit %s · first cell %s)" % [str(coupon.edit.size), str(cell_rect)])
	# 🛑 Changing the digit count does not pile up the empty cells at the break positions.
	var children_before := coupon.cells_row.get_child_count()
	coupon.length = 8
	await frames(2)
	coupon.length = 12
	await frames(2)
	check(coupon.cells_row.get_child_count() == children_before,
		"coupon: changing the digit count does not pile up nodes (%d → %d)" % [children_before, coupon.cells_row.get_child_count()])
	# 🛑 **It fits a phone's width.** Holding 12 cells at a fixed width clipped them off a 720dp screen
	#    (2026-09-16 shots). When it is narrow, the cells have to narrow with it.
	var need := coupon.cells_row.get_combined_minimum_size().x + float(GoUi.metric(GoTheme.SCREEN_MARGIN)) * 2.0
	check(need <= 720.0, "coupon: it fits a 720dp phone width (%.0f)" % need)
	var done := [""]
	coupon.completed.connect(func(c: String) -> void: done[0] = c)
	# 🛑 A code is pasted, not typed by hand — hyphens and spaces fall away and it is upper-cased.
	coupon.edit.text = "abcd-efgh ijkl"
	coupon._on_text("abcd-efgh ijkl")
	await frames(2)
	check(coupon.code() == "ABCDEFGHIJKL", "coupon: it tidies up a paste (%s)" % coupon.code())
	check(done[0] == "ABCDEFGHIJKL", "coupon: it reports once full")
	check(coupon.is_complete(), "coupon: it is full")
	coupon.set_error("이미 쓴 코드입니다")
	await frames(2)
	check(coupon.has_error() and coupon.error_label.visible, "coupon: the error appears")
	coupon.clear()
	await frames(1)
	check(coupon.code().is_empty(), "coupon: it clears")
	# Characters it cannot take never get in.
	coupon._on_text("한글!@#AB")
	await frames(1)
	check(coupon.code() == "AB", "coupon: only acceptable characters are kept (%s)" % coupon.code())
	coupon.queue_free()
	await frames(1)
	section("code input")


# ── Developer console ─────────────────────────────────────────────────

func _console() -> void:
	var console := GoConsole.new()
	root.add_child(console)
	await frames(2)
	console.register("give", "아이템 지급", func(a: PackedStringArray) -> String: return "지급 %s" % " ".join(a))
	check(console.commands().has("give"), "console: a command registers")
	check(console.commands().has("help") and console.commands().has("clear"), "console: the built-in commands are there")
	check(console.run("give sword 3") == "지급 sword 3", "console: it runs a command")
	# 🔑 The built-in strings are English — the common tongue of dev tools, and the add-on code pins no single language.
	check(console.run("no_such_command").contains("unknown"), "console: it reports an unknown command")
	# 🛑 Blocking `open()` alone is useless — code can call `run()` directly.
	check(console.debug_only and OS.is_debug_build(), "console: this check runs in a debug build")
	console.unregister("give")
	check(not console.commands().has("give"), "console: a command unregisters")
	# 🛑 It does not open in a release build — cheats must not reach a player's hands.
	check(console.debug_only, "console: debug builds only by default")
	console.queue_free()
	await frames(1)
	section("console")


# ── Swipeable strip ───────────────────────────────────────────────────

func _carousel() -> void:
	var carousel := GoCarousel.new()
	carousel.custom_minimum_size = Vector2(300, 120)
	root.add_child(carousel)
	await frames(2)
	carousel.set_pages([GoStyle.card(), GoStyle.card(), GoStyle.card()])
	await frames(3)
	check(carousel.pages().size() == 3, "carousel: three pages")
	check(carousel.dot_rects().size() == 3, "carousel: three dots")
	# 🛑 The dot may look small, but the place you press is the touch minimum — the dot bar is a finger tall.
	check(carousel._dots.size.y >= float(GoUi.metric(GoTheme.TOUCH)) - 0.5, "carousel: the dot bar is a finger tall (%.0f)" % carousel._dots.size.y)
	carousel.next()
	await frames(2)
	check(carousel.index() == 1, "carousel: next")
	carousel.go_to(0)
	await frames(1)
	carousel.previous()
	await frames(2)
	check(carousel.index() == 2, "carousel: previous from the first wraps to the end (%d)" % carousel.index())
	# 🛑 Advancing by itself steals reading time — off by default.
	check(not carousel.is_processing(), "carousel: auto-advance is off by default")
	carousel.autoplay_seconds = 5.0
	await frames(1)
	# ♿ For someone who reduced motion it never moves on its own (reduce_motion is on right now).
	check(not carousel.is_processing(), "carousel: under reduce_motion it does not auto-advance")
	# 🛑 The press area stays at the touch minimum after a page change too — a dot that looks small is no reason to shave it.
	check(carousel._dots.custom_minimum_size.y >= float(GoUi.metric(GoTheme.TOUCH)) - 0.5,
		"carousel: the dot bar keeps the touch minimum (%.1f)" % carousel._dots.custom_minimum_size.y)
	# 🛑 Out of sight it does not turn — a covered banner must not burn battery.
	GoUi.config.reduce_motion = false
	carousel.autoplay_seconds = 5.0
	await frames(1)
	check(carousel.is_processing(), "carousel: visible with auto-advance on, it runs")
	carousel.visible = false
	await frames(1)
	check(not carousel.is_processing(), "carousel: hidden, auto-advance stops")
	carousel.visible = true
	GoUi.config.reduce_motion = true
	carousel.queue_free()
	await frames(1)

	# 🛑 A page is first laid out 1dp wide, where a wrapping title stacks one letter per line and the page's minimum
	#    height runs tall. When the real width arrives the page must be sized to the strip again — before, it kept the
	#    tall size and a centred title sat far below the visible strip (website shots, 2026-10-04).
	var banner := PanelContainer.new()
	banner.custom_minimum_size.y = 120
	var title := GoStyle.label("Summer event starts this weekend", GoTheme.ROLE_TITLE)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	banner.add_child(title)
	var strip := GoCarousel.new()
	strip.custom_minimum_size.x = 300
	strip.set_pages([banner])
	root.add_child(strip)
	await frames(4)
	var view := strip._viewport.get_global_rect()
	check(absf(banner.size.y - view.size.y) <= 0.5, "carousel: a page with a wrapping title fits the strip (%.0f / %.0f)" % [
		banner.size.y, view.size.y])
	check(title.get_global_rect().end.y <= view.end.y + 0.5, "carousel: that title stays in sight (%.0f ≤ %.0f)" % [
		title.get_global_rect().end.y, view.end.y])
	strip.queue_free()
	await frames(1)
	section("carousel")


# ── Inventory grid ────────────────────────────────────────────────────

func _slot_grid() -> void:
	var holder := Control.new()
	holder.size = Vector2(360, 600)
	root.add_child(holder)
	var grid := GoSlotGrid.new()
	grid.slot_count = 12
	grid.cell_size = 60
	grid.size = Vector2(360, 0)
	holder.add_child(grid)
	await frames(2)
	var cells: Array = grid.find_children("*", "GoSlot", true, false)
	check(cells.size() == 12, "slot grid: one GoSlot per cell (%d)" % cells.size())
	var first := grid.slot(0)
	check(first.custom_minimum_size.x >= 60.0, "slot grid: a cell larger than the touch minimum grows its box (%s)" % str(first.custom_minimum_size))
	check(first.get_node(^"Face").size.x >= 59.0, "slot grid: the face is the asked size, not clamped to touch (%s)" % str(first.get_node(^"Face").size))
	check(first.mouse_filter == Control.MOUSE_FILTER_PASS, "slot grid: cells hand the finger drag to the scroll")
	check(grid.slot(5).position.y > first.position.y, "slot grid: cells wrap to the width")

	var vacant_face := _face_color(first)
	grid.set_cell(0, {"icon": GoIconSet.POTION, "quantity": 7, "accent": Color("e5484d"), "tooltip": "Potion"})
	await frames(2)
	check(first.icon_name == GoIconSet.POTION and first.quantity == 7, "slot grid: set_cell draws icon and count")
	check(first.tooltip_text == "Potion", "slot grid: the tooltip is the cell's accessible name")
	check(_face_color(first) != vacant_face, "slot grid: a vacant cell is drawn fainter than a filled one")
	check(first.get_node(^"Face/QuantityBadge").visible, "slot grid: a counted cell shows its badge")
	grid.set_cell(1, {"icon": GoIconSet.SWORD})
	await frames(1)
	check(not grid.slot(1).get_node(^"Face/QuantityBadge").visible, "slot grid: a cell without `quantity` hides the badge (equipment)")
	check(grid.cell(0).get("quantity") == 7 and grid.cell(3).is_empty(), "slot grid: cell() reads back what was drawn")

	var pressed: Array[int] = []
	grid.slot_pressed.connect(func(index: int) -> void: pressed.append(index))
	grid.slot(0).pressed.emit()
	grid.slot(3).pressed.emit()
	check(pressed == [0, 3], "slot grid: vacant cells report presses too %s" % str(pressed))
	var idle_face := _face_color(first)
	grid.selected = 0
	await frames(1)
	check(first.selected and not grid.slot(1).selected, "slot grid: one cell picked at a time")
	check(_face_color(first) != idle_face, "slot grid: the picked cell is drawn lit")
	grid.selected = 99
	check(grid.selected == -1 and not first.selected, "slot grid: an out-of-range pick clears the selection")

	# Drag to move — the three forwarded callbacks, called the way the engine calls them.
	var moves: Array = []
	grid.slot_moved.connect(func(from: int, to: int) -> void: moves.append([from, to]))
	check(grid._drag_from(Vector2.ZERO, 0) == null, "slot grid: nothing drags while `draggable` is off")
	grid.draggable = true
	check(grid._drag_from(Vector2.ZERO, 3) == null, "slot grid: a vacant cell cannot be dragged")
	var carried: Variant = grid._drag_from(Vector2.ZERO, 0)
	check(carried is Dictionary and carried.get("index") == 0, "slot grid: a filled cell starts a drag")
	check(grid._can_drop_on(Vector2.ZERO, carried, 4) and not grid._can_drop_on(Vector2.ZERO, carried, 0),
		"slot grid: drops on another cell, never on itself")
	check(not grid._can_drop_on(Vector2.ZERO, {"go_slot_grid": 1, "index": 2}, 4), "slot grid: another grid's drag is refused")
	grid._drop_on(Vector2.ZERO, carried, 4)
	check(moves == [[0, 4]], "slot grid: a drop reports slot_moved and moves nothing itself %s" % str(moves))
	check(grid.cell(4).is_empty(), "slot grid: the game decides what a move means")

	# The icon's own color — kept in hue, corrected for contrast against the face.
	var plain_icon: Color = grid.slot(1).get_node(^"Face/IconSlot").modulate
	grid.set_cell(1, {"icon": GoIconSet.SWORD, "ink": Color("10204a")})
	await frames(1)
	var inked: Color = grid.slot(1).get_node(^"Face/IconSlot").modulate
	var face_back := GoSkin.blend(GoSkin.box_background(grid.slot(1).get_node(^"Face").get_theme_stylebox(&"panel")), GoUi.color(GoTheme.SURFACE_SOFT))
	check(inked != plain_icon and inked.b > inked.r, "slot grid: `ink` colors the icon and keeps its hue (%s)" % str(inked))
	check(GoSkin.contrast_ratio(inked, face_back) >= 4.5, "slot grid: a dark ink is lifted until it reads on the face (%.2f)" % GoSkin.contrast_ratio(inked, face_back))
	grid.set_cell(1, {"icon": GoIconSet.SWORD, "ink": Color("10204a"), "disabled": true})
	await frames(1)
	check(grid.slot(1).get_node(^"Face/IconSlot").modulate != inked, "slot grid: a disabled cell fades even an inked icon")
	grid.set_cell(1, {"icon": GoIconSet.SWORD})
	# A big cell gets a bigger count.
	var small := GoSlot.new()
	small.quantity = 3
	holder.add_child(small)
	await frames(2)
	var big_count: Label = first.get_node(^"Face/QuantityBadge/Quantity")
	var small_count: Label = small.get_node(^"Face/QuantityBadge/Quantity")
	check(big_count.get_theme_font_size(&"font_size") > small_count.get_theme_font_size(&"font_size"),
		"slot grid: a 60dp cell reads its count larger than a 44dp quick slot (%d > %d)"
			% [big_count.get_theme_font_size(&"font_size"), small_count.get_theme_font_size(&"font_size")])
	small.queue_free()

	grid.slot_count = 6
	await frames(2)
	check(grid.find_children("*", "GoSlot", true, false).size() == 6 and grid.cell(0).get("quantity") == 7,
		"slot grid: shrinking keeps what the kept cells drew")
	grid.set_cells([{"icon": GoIconSet.KEY, "quantity": 1}])
	check(grid.slot(0).icon_name == GoIconSet.KEY and grid.cell(1).is_empty(), "slot grid: set_cells vacates the rest")
	holder.queue_free()
	await frames(1)
	section("slot grid")


# ── Segmented with icons ──────────────────────────────────────────────

func _segmented_icons() -> void:
	var picked: Array[int] = []
	var line := GoStyle.segmented([{"text": "All", "icon": GoIconSet.GRID}, "Plain", {"icon": GoIconSet.STAR, "tooltip": "Starred"}],
		0, func(index: int) -> void: picked.append(index))
	root.add_child(line)
	await frames(2)
	var first := line.get_child(0) as Button
	var plain := line.get_child(1) as Button
	var bare := line.get_child(2) as Button
	check(first.text == "All" and first.icon == GoUi.icons().texture(GoIconSet.GRID), "segmented: a {text, icon} option shows both")
	check(plain.text == "Plain" and plain.icon == null, "segmented: a plain string option is unchanged")
	check(bare.text == "" and bare.icon != null and bare.tooltip_text == "Starred", "segmented: an icon-only option carries its name as the tooltip")
	check(first.get_theme_color(&"icon_pressed_color") == GoUi.color(GoTheme.ON_ACCENT)
		and first.get_theme_color(&"icon_normal_color") == first.get_theme_color(&"font_color"),
		"segmented: the icon takes the label's color in every state")
	bare.pressed.emit()
	check(picked == [2], "segmented: the action still gets the index %s" % str(picked))
	line.queue_free()
	await frames(1)
	section("segmented icons")


# ── Slot grid: before the tree, focus, resizing, disabled ─────────────

func _slot_grid_followups() -> void:
	# 🛑 Found 2026-09-17: a grid filled before it is added failed with "Invalid assignment of index" — the
	#    initial `slot_count` never ran its setter, so the data array was still empty.
	var early := GoSlotGrid.new()
	early.set_cell(2, {"icon": GoIconSet.POTION, "quantity": 4})
	early.selected = 2
	check(early.cell(2).get("quantity") == 4, "slot grid: set_cell works before the grid is in the tree")
	check(early.selected == 2, "slot grid: a pick made before the tree is kept (%d)" % early.selected)
	early.keyboard_focus = false
	var holder := Control.new()
	holder.size = Vector2(360, 600)
	root.add_child(holder)
	holder.add_child(early)
	await frames(2)
	check(early.slot(2).icon_name == GoIconSet.POTION and early.slot(2).selected,
		"slot grid: cells drawn on entry show what was set before")
	check(early.slot(0).focus_mode == Control.FOCUS_NONE, "slot grid: keyboard_focus = false keeps the cells out of focus (hotbar)")
	early.keyboard_focus = true
	check(early.slot(0).focus_mode == Control.FOCUS_ALL, "slot grid: keyboard_focus reaches the cells that exist")

	# The count's text size follows a size change made after entering the tree.
	var count: Label = early.slot(2).get_node(^"Face/QuantityBadge/Quantity")
	early.cell_size = 44
	await frames(1)
	var small_size := count.get_theme_font_size(&"font_size")
	early.cell_size = 64
	await frames(1)
	check(count.get_theme_font_size(&"font_size") > small_size,
		"slot grid: growing the cells after entry grows the count (%d > %d)" % [count.get_theme_font_size(&"font_size"), small_size])

	# `disabled` belongs to BaseButton — the slot must still notice it and fade.
	var slot := early.slot(2)
	var lit_face := _face_color(slot)
	slot.selected = false
	await frames(1)
	var resting_face := _face_color(slot)
	slot.disabled = true
	await frames(2)
	check(_face_color(slot) != resting_face, "slot: setting only `disabled` fades the slot (%s)" % _face_color(slot))
	slot.disabled = false
	await frames(2)
	check(_face_color(slot) == resting_face, "slot: clearing `disabled` brings the face back")
	check(lit_face != resting_face, "slot: the picked face differs from the resting one")

	# A disabled cell does not start a drag; a string colour from a data file still paints; null is ignored.
	early.draggable = true
	early.set_cell(3, {"icon": GoIconSet.SWORD, "disabled": true, "ink": "e5484d", "accent": null})
	await frames(1)
	check(early._drag_from(Vector2.ZERO, 3) == null, "slot grid: a disabled cell cannot be dragged")
	check(early.slot(3).icon_ink.is_equal_approx(Color("e5484d")), "slot grid: an `ink` colour string is read")
	check(early.slot(3).accent == Color.TRANSPARENT, "slot grid: a null accent is transparent, not a parse error")

	# A form forces wrapping onto labels below it — the count badge must stay one line.
	GoStyle.form(holder)
	await frames(2)
	var badge_text: Label = early.slot(2).get_node(^"Face/QuantityBadge/Quantity")
	check(badge_text.autowrap_mode == TextServer.AUTOWRAP_OFF and badge_text.get_line_count() == 1,
		"slot: inside a form the count stays on one line")

	# ♿ A cell says its name and its count.
	early.set_cell(2, {"icon": GoIconSet.POTION, "quantity": 4, "tooltip": "Potion"})
	await frames(1)
	check(early.slot(2).accessibility_name.contains("Potion") and early.slot(2).accessibility_name.contains("4"),
		"slot grid: the accessible name carries the tooltip and the count (%s)" % early.slot(2).accessibility_name)
	check(early.slot(2)._make_custom_tooltip("Potion") is Control, "slot: the tooltip is gohud's, not the engine's")

	# The gaps follow a preset change.
	GoUi.use_preset(GoThemePresets.SCIFI_DARK)
	await frames(1)
	check(early.theme == GoUi.theme(), "slot grid: a preset change reaches the grid itself")
	GoUi.use_preset(GoThemePresets.DEFAULT_DARK)
	GoUi.config.reduce_motion = true
	await frames(1)
	holder.queue_free()
	await frames(1)
	section("slot grid follow-ups")


# ── Theme colors read before the tree ─────────────────────────────────

func _theme_color_lookup() -> void:
	var look := GoUi.theme()
	var expected := look.get_color(&"font_color", &"Button")
	# 🛑 The engine's lookup before the tree: the default gray, even with the node's own theme set (measured 2026-09-17).
	var loose := Button.new()
	loose.theme = look
	loose.theme_type_variation = GoTheme.VAR_COMPACT_BUTTON
	check(not look.has_color(&"font_color", GoTheme.VAR_COMPACT_BUTTON),
		"theme color: the compact variation defines no font color of its own (the chain matters)")
	check(GoTheme.has_color_in_chain(look, &"font_color", GoTheme.VAR_COMPACT_BUTTON),
		"theme color: the chain finds the color on the variation's base")
	check(GoUi.theme_color(&"font_color", GoTheme.VAR_COMPACT_BUTTON) == expected,
		"theme color: GoUi.theme_color climbs to Button's color")
	check(GoUi.theme_color_of(loose, &"font_color") == expected,
		"theme color: theme_color_of reads the theme for a node not in the tree")
	check(GoUi.theme_color(&"no_such_color", GoTheme.VAR_COMPACT_BUTTON, Color.RED) == Color.RED,
		"theme color: a color nobody defines gives the passed fallback")
	loose.add_theme_color_override(&"font_color", Color.GREEN)
	check(GoUi.theme_color_of(loose, &"font_color") == Color.GREEN, "theme color: an override wins")
	loose.free()
	section("theme color lookup")


# ── Segmented icons under a host theme and a font icon set ────────────

func _segmented_theme_chain() -> void:
	# A host theme whose button text differs from the `text` token — the default themes hide the chain bug
	# because both colors are the same value there.
	var host: Theme = GoUi.theme().duplicate()
	var orange := Color("ff9a3c")
	host.set_color(&"font_color", &"Button", orange)
	GoUi.config.theme = host
	var line := GoStyle.segmented([{"text": "All", "icon": GoIconSet.GRID}, "Plain"], 1)
	root.add_child(line)
	await frames(2)
	var first := line.get_child(0) as Button
	check(first.get_theme_color(&"icon_normal_color") == orange and first.get_theme_color(&"font_color") == orange,
		"segmented: the icon follows a host theme's button text color (%s)" % str(first.get_theme_color(&"icon_normal_color")))
	line.queue_free()
	GoUi.config.theme = null

	# 🛑 A snug (compact) cell sized to its label squeezed an expanding icon to a dot (virtual-monitor shot 2026-09-18).
	# A label long enough to clear the touch-size floor, so the widths compare the content.
	var snug := GoStyle.segmented([{"text": "Potions", "icon": GoIconSet.POTION}, "Potions"], 0, Callable(), false, true)
	root.add_child(snug)
	await frames(2)
	var with_icon := (snug.get_child(0) as Button).get_combined_minimum_size().x
	var text_only := (snug.get_child(1) as Button).get_combined_minimum_size().x
	check(with_icon >= text_only + GoUi.metric(GoTheme.LIST_GLYPH) - 1.0,
		"segmented: a compact cell makes room for its icon beside the text (%.0f ≥ %.0f + %d)" % [with_icon, text_only, GoUi.metric(GoTheme.LIST_GLYPH)])
	snug.queue_free()

	# A font icon set: the glyph is a child label — it must not sit on the text and must repaint when chosen.
	var fonts := GoIconSet.new()
	fonts.font = ThemeDB.fallback_font
	fonts.codepoints = {&"star": 0x2605}
	fonts.fallback = GoUi.DEFAULT_ICONS
	GoUi.config.icons = fonts
	var picked: Array[int] = []
	var font_line := GoStyle.segmented([{"text": "Starred", "icon": &"star"}, "Other"], 1,
		func(index: int) -> void: picked.append(index))
	root.add_child(font_line)
	await frames(3)
	var starred := font_line.get_child(0) as Button
	var glyph := starred.get_node_or_null(^"IconGlyph") as Label
	check(glyph != null, "segmented: a font set puts the glyph on the cell")
	if glyph != null:
		var text_start := starred.get_theme_stylebox(&"normal").content_margin_left
		check(glyph.position.x + glyph.size.x <= text_start + 0.5,
			"segmented: the font glyph ends before the text starts (%.0f ≤ %.0f)" % [glyph.position.x + glyph.size.x, text_start])
		check(glyph.get_theme_color(&"font_color") != GoUi.color(GoTheme.ON_ACCENT), "segmented: an unchosen font glyph uses the label color")
		starred.pressed.emit()
		starred.button_pressed = true
		await frames(1)
		check(glyph.get_theme_color(&"font_color") == GoUi.color(GoTheme.ON_ACCENT),
			"segmented: the chosen cell repaints its font glyph")
	font_line.queue_free()
	GoUi.config.icons = null
	var bare := GoStyle.segmented([{"icon": GoIconSet.STAR, "tooltip": "Starred"}])
	check((bare.get_child(0) as Button).accessibility_name == "Starred", "segmented: an icon-only cell is named by its tooltip")
	bare.free()
	await frames(1)
	section("segmented theme chain")


# ── Per-surface height ceiling ────────────────────────────────────────

func _surface_height_cap() -> void:
	var area := GoSafeArea.usable_rect(root)
	var sheet := GoSheet.new()
	sheet.height_ratio = 0.86
	# The dp ceiling (`surface_max_height`, 700) would stop a tall test window first — lift it to measure the ratio.
	sheet.surface.max_height = 4000.0
	root.add_child(sheet)
	sheet.open("Tall")
	for index in 40: sheet.body.add_child(GoStyle.label("Row %d" % index))
	await frames(4)
	var capped := sheet.surface.card.size.y
	check(capped <= area.size.y * GoUi.config.surface_max_height_ratio + 1.0,
		"height cap: without max_height_ratio 0.86 is still cut to the global ceiling (%.0f)" % capped)
	check(sheet.surface._warned_height_cap == OS.is_debug_build(), "height cap: a debug build reports the cut once")
	sheet.max_height_ratio = 0.9
	sheet.surface.relayout()
	await frames(2)
	check(sheet.surface.card.size.y > capped + 10.0 and sheet.surface.card.size.y <= area.size.y * 0.86 + 1.0,
		"height cap: max_height_ratio lets this sheet reach 0.86 (%.0f > %.0f)" % [sheet.surface.card.size.y, capped])
	# Dragging stops at the ceiling that is drawn, and `height_changed` never reports more.
	sheet.max_height_ratio = 0.0
	var reported: Array[float] = []
	sheet.surface.height_changed.connect(func(ratio: float) -> void: reported.append(ratio))
	sheet.surface._dragging = true
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(0, -area.size.y)
	sheet.surface._input(drag)
	sheet.surface._dragging = false
	# Reported from the next `_process`, once the card has that height.
	await frames(1)
	check(not reported.is_empty() and reported.back() <= GoUi.config.surface_max_height_ratio + 0.001,
		"height cap: a drag past the ceiling reports the ceiling (%s)" % str(reported))
	sheet.queue_free()
	await frames(2)
	section("surface height cap")


## Counts `relayout()` calls — the surface itself is untouched.
class _CountingSurface extends GoSurface:
	var calls := 0

	func relayout() -> void:
		calls += 1
		super()


## Sizes its own card and never calls `super()` — the way a host replaces the layout outright.
class _ReplacingSurface extends GoSurface:
	var calls := 0

	func relayout() -> void:
		calls += 1
		if card == null or not is_inside_tree(): return
		var area := get_viewport_rect()
		card.size = Vector2(area.size.x * 0.9, area.size.y * height_ratio).round()
		card.position = Vector2(area.size.x * 0.05, area.size.y - card.size.y).round()


## 🔑 A `fit_content` surface re-measures **only when something it reads changed** — it used to run `relayout()` every
##    frame while open (50–220 µs a frame for a 23-row sheet on a desktop CPU), and once per drag event.
func _surface_event_relayout() -> void:
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var surface := _CountingSurface.new()
	surface.placement = GoSurface.Placement.BOTTOM
	surface.resizable = true
	surface.height_ratio = 0.6
	# The dp ceiling (`surface_max_height`, 700 in Laryen) would hold a tall test window still — lift it to see the drag.
	surface.max_height = 4000.0
	for index in 30:
		var line := GoStyle.label("Row %d — a sentence long enough to wrap on a narrow phone screen" % index)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		surface.body.add_child(line)
	layer.add_child(surface)
	await frames(8)
	var settled := surface.calls
	await frames(30)
	check(surface.calls == settled, "event relayout: an idle open surface does not relayout (%d calls over 30 frames)" % (surface.calls - settled))
	# Content shrinks → the card follows on the next frames (fit_content still fits).
	var tall := surface.card.size.y
	for child in surface.body.get_children():
		if child.get_index() >= 2:
			surface.body.remove_child(child)
			child.free()
	await frames(4)
	check(surface.card.size.y < tall - 20.0, "event relayout: removed content shrinks the card (%.0f → %.0f)" % [tall, surface.card.size.y])
	check(surface.calls > settled, "event relayout: a content change triggers a relayout")
	# A field assigned without `relayout()` still takes effect next frame (85 call sites in Laryen do exactly that).
	var calls := surface.calls
	surface.max_width = 300.0
	await frames(2)
	check(surface.calls > calls and surface.card.size.x <= 300.0 + 0.5,
		"event relayout: assigning max_width applies next frame (width %.0f)" % surface.card.size.x)
	surface.max_width = 300.0
	calls = surface.calls
	await frames(3)
	check(surface.calls == calls, "event relayout: assigning the same value does not relayout")
	# Refill so the card is tall enough to drag, then send four drag events inside one frame.
	for index in 30: surface.body.add_child(GoStyle.label("Row %d" % index))
	await frames(6)
	var before := surface.card.size.y
	# Each report notes the card height at that moment — it must already be the dragged one.
	var reports: Array[float] = []
	surface.height_changed.connect(func(_ratio: float) -> void: reports.append(surface.card.size.y))
	surface._dragging = true
	surface._touch_index = 0
	calls = surface.calls
	for index in 4:
		var drag := InputEventScreenDrag.new()
		drag.index = 0
		drag.relative = Vector2(0, 12)
		surface._input(drag)
	check(surface.calls == calls, "event relayout: drag events do not relayout one by one")
	await frames(1)
	check(surface.calls == calls + 1, "event relayout: four drag events in a frame → one relayout (%d)" % (surface.calls - calls))
	check(surface.card.size.y < before - 1.0, "event relayout: the dragged card still moves in that frame (%.0f → %.0f)" % [before, surface.card.size.y])
	check(reports.size() == 1, "event relayout: height_changed goes out once for the frame's four drag events (%d)" % reports.size())
	check(not reports.is_empty() and is_equal_approx(reports[0], surface.card.size.y),
		"event relayout: height_changed comes after the card took that height (%s · now %.0f)" % [str(reports), surface.card.size.y])
	surface._dragging = false
	surface._touch_index = -1
	layer.queue_free()
	await frames(2)

	# 🛑 A subclass that **replaces** `relayout()` without `super()` (Laryen's inventory surface sizes its own card) never
	#    clears the dirty flags itself. They are cleared before the call, or it lays out every frame — after one drag, forever.
	layer = CanvasLayer.new()
	root.add_child(layer)
	var own := _ReplacingSurface.new()
	own.placement = GoSurface.Placement.BOTTOM
	own.resizable = true
	own.height_ratio = 0.5
	for index in 6: own.body.add_child(GoStyle.label("Row %d" % index))
	layer.add_child(own)
	await frames(6)
	settled = own.calls
	await frames(20)
	check(own.calls == settled, "event relayout: a relayout() override without super() is not run every frame (%d calls over 20 frames)" % (own.calls - settled))
	own._dragging = true
	own._touch_index = 0
	var pull := InputEventScreenDrag.new()
	pull.index = 0
	pull.relative = Vector2(0, -20)
	own._input(pull)
	own._dragging = false
	own._touch_index = -1
	await frames(1)
	calls = own.calls
	check(calls > settled, "event relayout: the override still gets the drag (%d)" % (calls - settled))
	await frames(20)
	check(own.calls == calls, "event relayout: …and after the drag it goes quiet again (%d calls over 20 frames)" % (own.calls - calls))
	own.body.add_child(GoStyle.label("One more row"))
	await frames(2)
	check(own.calls > calls, "event relayout: …and a content change still reaches the override")
	layer.queue_free()
	await frames(2)
	section("surface event relayout")


# ── HUD buttons and keyboard focus ────────────────────────────────────

func _hud_focus() -> void:
	var mark := GoStyle.icon_button(GoIconSet.BAG)
	check(mark.focus_mode == Control.FOCUS_ALL, "hud focus: an icon button keeps focus by default (unchanged)")
	mark.keyboard_focus = false
	check(mark.focus_mode == Control.FOCUS_NONE, "hud focus: GoIconButton.keyboard_focus = false leaves the Tab order")
	mark.free()

	var corner := GoHudAnchor.new()
	root.add_child(corner)
	var row := GoStyle.row()
	corner.add_child(row)
	var menu := GoStyle.button("Menu", Callable(), GoStyle.Tone.COMPACT)
	row.add_child(menu)
	var chat := GoStyle.line_edit("Say something")
	row.add_child(chat)
	await frames(2)
	menu.grab_focus()
	check(menu.has_focus(), "hud focus: a button under an anchor takes focus by default")
	root.gui_release_focus()
	corner.keyboard_focus = false
	# A button added later is covered too — no button to forget.
	var later := GoStyle.button("Map", Callable(), GoStyle.Tone.COMPACT)
	row.add_child(later)
	await frames(1)
	check(later.get_focus_mode_with_override() == Control.FOCUS_NONE and menu.get_focus_mode_with_override() == Control.FOCUS_NONE,
		"hud focus: keyboard_focus = false on the anchor blocks focus for every button, later ones too")
	check(chat.get_focus_mode_with_override() == Control.FOCUS_NONE,
		"hud focus: it blocks text inputs too — documented, keep inputs in another anchor")
	corner.keyboard_focus = true
	check(menu.get_focus_mode_with_override() == Control.FOCUS_ALL, "hud focus: turning it back on restores focus")
	corner.queue_free()
	await frames(1)
	section("hud focus")


# ── Tooltip keys that are the host's own ──────────────────────────────

func _tooltip_translation() -> void:
	var table := Translation.new()
	table.locale = TranslationServer.get_locale()
	table.add_message(&"HUD_BAG_TOOLTIP", "Open the bag")
	TranslationServer.add_translation(table)
	var mark := GoStyle.icon_button(GoIconSet.BAG, Callable(), -1, &"HUD_BAG_TOOLTIP")
	root.add_child(mark)
	await frames(1)
	check(mark.tooltip_text == "Open the bag", "tooltip: a host translation key translates without text_keys (%s)" % mark.tooltip_text)
	check(GoUi.text(&"Zoom in") == "Zoom in", "tooltip: plain words with no translation come back as written")
	check(GoUi.text(&"close") == TranslationServer.translate(GoUi.config.text_keys[&"close"]),
		"tooltip: a built-in name still goes through text_keys")
	TranslationServer.remove_translation(table)
	mark.queue_free()
	await frames(1)
	section("tooltip translation")


# ── Item detail card ──────────────────────────────────────────────────

func _item_card() -> void:
	var used: Array[String] = []
	var card := GoStyle.item_card({
		"icon": GoIconSet.SWORD, "ink": Color("10204a"), "title": "Iron sword", "subtitle": "One-handed",
		"chips": [{"text": "Rare", "ink": GoUi.color(GoTheme.INFO)}, "Tradable"],
		"body": "A plain blade that holds its edge.",
		"stats": [["Attack", "+12"], ["Weight", "3.5"]],
		"actions": [{"text": "Equip", "action": func() -> void: used.append("equip"), "tone": GoStyle.Tone.PRIMARY},
			{"text": "Drop", "action": func() -> void: used.append("drop")}],
	})
	var holder := VBoxContainer.new()
	holder.size = Vector2(360, 0)
	root.add_child(holder)
	holder.add_child(card)
	await frames(2)
	check(card is PanelContainer and card.find_child("Title", true, false).text == "Iron sword",
		"item card: a framed card with its title")
	check((card.find_child("Chips", true, false) as Control).get_child_count() == 2, "item card: one chip per entry")
	check((card.find_child("Stats", true, false) as GridContainer).get_child_count() == 4, "item card: stat rows are label + value")
	var title_node := card.find_child("Icon", true, false) as Control
	check(title_node.get_global_rect().position.x - card.get_global_rect().position.x >= GoUi.metric(GoTheme.PADDING_COMPACT),
		"item card: a framed card keeps its content off the border")
	var action_row := card.find_child("Actions", true, false) as Control
	check(is_equal_approx((action_row.get_child(0) as Control).size.y, (action_row.get_child(1) as Control).size.y),
		"item card: a primary and a plain action stand the same height")
	var disc := card.find_child("Icon", true, false) as PanelContainer
	var glyph := disc.get_child(0) as Control
	var on_disc := GoSkin.blend(GoSkin.box_background(disc.get_theme_stylebox(&"panel")), GoUi.color(GoTheme.SURFACE))
	check(GoSkin.contrast_ratio(GoSkin.blend(glyph.modulate, on_disc), on_disc) >= 4.4,
		"item card: a dark item color is lifted to read on its disc (%.2f)" % GoSkin.contrast_ratio(glyph.modulate, on_disc))
	var actions := card.find_child("Actions", true, false) as Control
	(actions.get_child(0) as Button).pressed.emit()
	(actions.get_child(1) as Button).pressed.emit()
	check(used == ["equip", "drop"], "item card: actions call back %s" % str(used))
	var bare := GoStyle.item_card({"title": "Bare"}, false)
	check(bare is VBoxContainer and bare.find_child("Icon", true, false) == null and bare.find_child("Actions", true, false) == null,
		"item card: unframed and empty keys build nothing extra")
	bare.free()
	holder.queue_free()
	await frames(1)
	section("item card")


# ── Chosen list row ───────────────────────────────────────────────────

func _list_row_selection() -> void:
	var holder := VBoxContainer.new()
	holder.size = Vector2(320, 0)
	root.add_child(holder)
	var row_a := GoStyle.list_button(GoIconSet.GLOBE, "Asia", Callable(), Color.TRANSPARENT, "", false)
	var row_b := GoStyle.list_button(GoIconSet.GLOBE, "Europe", Callable(), Color.TRANSPARENT, "", false)
	holder.add_child(row_a)
	holder.add_child(row_b)
	await frames(2)
	var height := row_a.size.y
	var resting := row_a.get_theme_stylebox(&"normal")
	GoStyle.restyle_list_row(row_a, true)
	await frames(2)
	var chosen := row_a.get_theme_stylebox(&"normal")
	check(chosen != resting and row_a.has_theme_stylebox_override(&"hover"), "list row: the chosen row gets its own face")
	check(&"border_color" in chosen and (chosen.get(&"border_color") as Color).a > 0.5, "list row: the pick is a border, not a color alone")
	check(is_equal_approx(row_a.size.y, height), "list row: picking does not change the row height (%.0f → %.0f)" % [height, row_a.size.y])
	check(not row_b.has_theme_stylebox_override(&"normal"), "list row: other rows stay as they were")
	GoStyle.restyle_list_row(row_a, false)
	check(not row_a.has_theme_stylebox_override(&"normal") and row_a.get_child_count() == 1,
		"list row: clearing goes back to the theme face without rebuilding the row")
	holder.queue_free()
	await frames(1)
	section("list row selection")


# ── Game icon set ─────────────────────────────────────────────────────

func _game_icons() -> void:
	var game := GoGameIcons.icon_set()
	check(game != null and game.fallback == GoUi.DEFAULT_ICONS, "game icons: the set loads and falls back to the default set")
	var names := GoGameIcons.names()
	check(names.size() == game.paths.size(), "game icons: every drawing has a name constant (%d / %d)" % [names.size(), game.paths.size()])
	check(game.textures.is_empty(), "game icons: the set holds paths, not textures — asking for it reads no drawing")
	var blurry: Array = []
	var undrawn: Array = []
	for icon: StringName in names:
		if game.texture(icon) == null: undrawn.append(icon)
		elif not game.texture(icon) is DPITexture: blurry.append(icon)
	check(undrawn.is_empty(), "game icons: every name draws %s" % str(undrawn))
	check(blurry.is_empty(), "game icons: vector textures — sharp in a 64dp inventory cell %s" % str(blurry))
	var constants: Dictionary = (load(ADDON + "/core/go_game_icons.gd") as Script).get_script_constant_map()
	var orphans: Array = []
	for key: String in constants:
		if constants[key] is StringName and not names.has(constants[key]): orphans.append(key)
	check(orphans.is_empty(), "game icons: every constant belongs to a group %s" % str(orphans))
	var clash: Array = []
	for icon: StringName in names:
		if GoUi.DEFAULT_ICONS.paths.has(icon): clash.append(icon)
	check(clash.is_empty(), "game icons: no name redraws a default icon %s" % str(clash))
	check(game.texture(GoIconSet.CLOSE) == GoUi.DEFAULT_ICONS.texture(GoIconSet.CLOSE), "game icons: default names still resolve")
	check(game.attribution.contains("Tabler") and game.attribution.contains("MIT"), "game icons: the set carries its attribution")
	check(GoGameIcons.GROUP_TITLES.keys() == GoGameIcons.GROUPS.keys(), "game icons: every group has a title")

	GoUi.config.icons = game
	var slot := GoSlot.new()
	slot.icon_name = GoGameIcons.BACKPACK
	root.add_child(slot)
	await frames(2)
	var drawn := slot.get_node(^"Face/IconSlot/Icon") as TextureRect
	check(drawn != null and drawn.texture == game.texture(GoGameIcons.BACKPACK), "game icons: a slot draws a game icon once the set is plugged in")
	slot.queue_free()
	GoUi.config.icons = null
	await frames(1)
	section("game icons")


# ── Icon library ──────────────────────────────────────────────────────
# 🔑 Integrity of all 1,000 files is `tools/make_icon_library.py --check`'s job — here one drawing per group is
#    loaded, so this section stays fast and still proves that the table, the set and the files agree.

func _icon_library() -> void:
	var core := GoUi.DEFAULT_ICONS
	var grouped: Array = []
	for key: StringName in core.groups: grouped.append_array(Array(core.groups[key]))
	var names_84 := core.icon_names()
	check(grouped.size() == 84 and Array(names_84).all(func(icon: String) -> bool: return grouped.has(icon)) and core.group_names().size() == 9,
		"default icons: all 84 names sit in one of 9 groups (%d listed)" % grouped.size())
	check(core.search("gear", 1) == PackedStringArray(["settings"]) and core.search("mute").has("volume_off"),
		"default icons: search works on the default set alone (gear → settings, mute → volume_off)")
	var library := GoIconLibrary.icon_set()
	var game := GoGameIcons.icon_set()
	check(library != null and library.fallback == game, "icon library: the set loads and falls back to the game set")
	check(library._loaded.is_empty() and library.textures.is_empty(), "icon library: opening the set reads no drawing (%d read)" % library._loaded.size())
	var names := GoIconLibrary.names()
	check(names.size() == 1000 and library.paths.size() == 1000, "icon library: 1,000 names, 1,000 paths (%d / %d)" % [names.size(), library.paths.size()])
	check(library.icon_names().size() == 1271, "icon library: with its fallbacks it draws 1,271 names (%d)" % library.icon_names().size())
	var keys := GoIconLibrary.group_keys()
	check(keys.size() == 32 and keys.all(func(key: StringName) -> bool: return library.group_titles.has(key)), "icon library: 32 groups, each with a title")
	var constants: Dictionary = (load(ADDON + "/core/go_icon_library.gd") as Script).get_script_constant_map()
	var orphans: Array = []
	for key: String in constants:
		if constants[key] is StringName and not names.has(constants[key]): orphans.append(key)
	check(orphans.is_empty(), "icon library: every constant belongs to a group %s" % str(orphans))
	var clash: Array = []
	for icon: StringName in names:
		if GoUi.DEFAULT_ICONS.paths.has(icon) or game.paths.has(icon): clash.append(icon)
	check(clash.is_empty(), "icon library: no name repeats the default or game set %s" % str(clash))
	var blurry: Array = []
	for key: StringName in keys:
		var first := StringName(library.groups[key][0])
		if not library.texture(first) is DPITexture: blurry.append(first)
	check(blurry.is_empty(), "icon library: one drawing per group loads as a vector DPITexture %s" % str(blurry))
	check(library._loaded.size() == keys.size(), "icon library: only what was drawn got read (%d)" % library._loaded.size())
	check(library.attribution.contains("Tabler") and library.attribution.contains("MIT"), "icon library: the set carries its attribution")
	var broken: Array = []
	for alias: StringName in library.aliases:
		if library.icon_names().has(String(alias)) or library.canonical(alias) != library.aliases[alias]: broken.append(alias)
	check(broken.is_empty(), "icon library: every alias is a new name that leads to a drawn one %s" % str(broken))
	check(library.canonical(&"x") == GoIconSet.CLOSE and library.canonical(&"treasure_chest") == GoGameIcons.CHEST,
		"icon library: Tabler's names reach the default and game drawings (x → close, treasure_chest → chest)")
	check(library.search("arrow left", 1) == PackedStringArray(["back"]), "icon library: search puts the name an alias points at first %s" % str(library.search("arrow left", 3)))
	check(library.search("rain")[0] == "cloud_rain" and library.search("rain", 2).size() == 2, "icon library: search ranks the name before its tags, and limit holds")
	check(library.search("gear")[0] == "settings" and library.search("treasure").has("chest"), "icon library: search reads aliases and search words")
	check(library.search("  ").is_empty() and library.search("zzqx").is_empty(), "icon library: an empty or unknown query finds nothing")
	var food := library.names_in_group(&"food")
	check(food.has("apple") and food.has("avocado") and library.group_title(&"food") == "Food & drink",
		"icon library: a group key gathers every set's icons (game apple + library avocado)")
	check(library.group_of(GoIconLibrary.CLOUD_RAIN) == &"weather", "icon library: group_of finds a name's group")
	section("icon library")


# ── Icon lookup: layers, aliases, extra sets ──────────────────────────

func _icon_lookup() -> void:
	var library := GoIconLibrary.icon_set()
	var medieval: GoIconSet = GoThemePresets.find(GoThemePresets.MEDIEVAL_DARK).icons
	var star := GoUi.DEFAULT_ICONS.texture(GoIconSet.STAR)
	var mine := GoIconSet.new()
	mine.fallback = GoUi.DEFAULT_ICONS
	mine.textures = {&"mine_only": star, &"gear": star}
	var stack := GoIconSet.new()
	stack.layers = [mine, medieval, library] as Array[GoIconSet]
	# 🛑 This is the order that matters: `mine` falls back to the default set, which draws a plain sword. Only because
	#    every layer's own drawings come before any fallback does the medieval engraving win.
	check(stack.texture(GoIconSet.SWORD) == medieval.texture(GoIconSet.SWORD), "icon lookup: own drawings of every layer beat any fallback (engraved sword)")
	check(stack.texture(&"mine_only") == star and stack.texture(GoIconSet.CLOSE) == GoUi.DEFAULT_ICONS.texture(GoIconSet.CLOSE),
		"icon lookup: the first layer's own names and the default set's names both resolve")
	check(stack.texture(&"scroll") == medieval.texture(&"scroll") and stack.has_icon(GoGameIcons.BACKPACK),
		"icon lookup: the medieval scroll wins over the game scroll; game names still resolve")
	check(stack.texture(&"gear") == star, "icon lookup: a set that draws an alias name itself keeps it (gear stays yours)")
	var hops := GoIconSet.new()
	hops.fallback = GoUi.DEFAULT_ICONS
	hops.aliases = {&"first": &"second", &"second": GoIconSet.CLOSE}
	check(hops.has_icon(&"second") and not hops.has_icon(&"first"), "icon lookup: an alias is followed one hop only")
	var missing := GoIconSet.new()
	missing.paths = {&"gone": "res://addons/gohud/icons/no_such_file.svg"}
	check(missing.has_icon(&"gone") and missing.texture(&"gone") == null, "icon lookup: a path that does not load draws nothing")
	var folder := GoIconSet.from_folder(ADDON + "/icons/medieval", GoUi.DEFAULT_ICONS)
	check(folder.paths.size() == 16 and folder.texture(GoIconSet.SWORD) is DPITexture and folder.has_icon(GoIconSet.CLOSE),
		"icon lookup: from_folder names each picture by its file (%d) and keeps the fallback" % folder.paths.size())

	GoUi.use_preset(GoThemePresets.MEDIEVAL_DARK)
	GoUi.add_icons(library)
	GoUi.add_icons(library)
	var icons := GoUi.icons()
	check(GoUi.config.extra_icons.size() == 1 and icons == GoUi.icons(), "icon lookup: add_icons adds once; icons() hands back the same object")
	check(icons.texture(GoIconSet.SWORD) == medieval.texture(GoIconSet.SWORD) and icons.has_icon(GoIconLibrary.CLOUD_RAIN) and icons.has_icon(GoGameIcons.BACKPACK),
		"icon lookup: an extra set under the medieval preset keeps the engravings and adds 1,187 names")
	var slot := GoSlot.new()
	slot.icon_name = GoIconLibrary.DEVICE_GAMEPAD
	root.add_child(slot)
	await frames(2)
	var drawn := slot.get_node_or_null(^"Face/IconSlot/Icon") as TextureRect
	check(drawn != null and drawn.texture == library.texture(GoIconLibrary.DEVICE_GAMEPAD), "icon lookup: a slot draws a library icon once the set is added")
	slot.queue_free()
	GoUi.use_preset(GoThemePresets.DEFAULT_DARK)
	check(GoUi.config.extra_icons.has(library) and GoUi.icons().texture(GoIconSet.SWORD) == GoUi.DEFAULT_ICONS.texture(GoIconSet.SWORD),
		"icon lookup: use_preset keeps the extra sets and the new preset's drawings take over")
	GoUi.config.extra_icons = []
	check(GoUi.icons() == GoUi.DEFAULT_ICONS, "icon lookup: with no extra sets, icons() is the plain set again")
	await frames(1)
	section("icon lookup")


# ── Icon buttons example ──────────────────────────────────────────────
# 🔑 `examples/icon_buttons` is documentation people copy from — it must keep drawing what it claims, and must fit a phone.

func _icon_buttons_example() -> void:
	var library := GoIconLibrary.icon_set()
	var screen: Control = (load(ADDON + "/examples/icon_buttons/icon_buttons.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await frames(3)
	var tools := screen.find_child("Toolbar", true, false).get_children()
	check(tools.size() == 6 and (tools[1] as Button).icon == library.texture(GoIconLibrary.CAMERA),
		"icon buttons example: the toolbar draws library icons")
	(tools[0] as Button).pressed.emit()
	check((screen.find_child("Log", true, false) as Label).text == "Pressed: Controller", "icon buttons example: a press reaches the log")
	var text_buttons := screen.find_child("TextButtons", true, false).get_children()
	check(text_buttons.size() == 4 and text_buttons.all(func(node: Node) -> bool: return (node as Button).icon != null),
		"icon buttons example: every text button carries its icon")
	var sound := screen.find_child("SoundToggle", true, false) as GoIconButton
	var before := sound.icon
	sound.pressed.emit()
	await frames(1)
	check(sound.icon_name == GoIconLibrary.MUSIC_OFF and sound.icon == library.texture(GoIconLibrary.MUSIC_OFF) and sound.icon != before,
		"icon buttons example: the toggle swaps its drawing with the state")
	var weather := GoUi.icons().names_in_group(&"weather")
	check(screen.find_child("WeatherGroup", true, false).get_child_count() == weather.size() and weather.size() > 20,
		"icon buttons example: a whole group becomes buttons (%d)" % weather.size())
	var found := screen.find_child("Found", true, false)
	check(found.get_child_count() == GoUi.icons().search("arrow", 24).size() and found.get_child_count() > 0,
		"icon buttons example: a search fills the row with buttons")
	var field := screen.find_child("Search", true, false) as LineEdit
	field.text = "rain"
	field.text_changed.emit("rain")
	await frames(2)
	check(found.get_child_count() > 0 and (found.get_child(0) as GoIconButton).icon_name == &"cloud_rain",
		"icon buttons example: a new word rebuilds the buttons, best match first")
	# 🛑 Measured on a laid-out phone, not trusted: a row of buttons side by side is exactly what runs off a 320dp screen.
	var aspect := root.content_scale_aspect
	var stretch := root.content_scale_size
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
	for width in [320.0, 390.0]:
		var ask := Vector2(width, 844.0)
		for _attempt in 6:
			root.content_scale_size = Vector2i(ask.round())
			await frames(2)
			var got := root.get_visible_rect().size
			if absf(got.x - width) < 1.0: break
			ask *= Vector2(width, 844.0) / got
		await frames(2)
		var faults := GoStyle.audit_layout(screen)
		check(faults.is_empty(), "icon buttons example: nothing spills at %.0fdp %s" % [width, str(faults.slice(0, 3))])
	root.content_scale_aspect = aspect
	root.content_scale_size = stretch
	screen.queue_free()
	GoUi.config.extra_icons = []
	await frames(2)
	section("icon buttons example")


# ── Theme follow ──────────────────────────────────────────────────────

func _theme_follow() -> void:
	GoUi.use_preset(GoThemePresets.DEFAULT_DARK)
	await frames(2)
	var bar := GoBar.new()
	var slot := GoSlot.new()
	var badge := GoBadge.make(3)
	root.add_child(bar); root.add_child(slot); root.add_child(badge)
	await frames(3)

	var before := {
		"bar": _fill_color(bar), "slot": _face_color(slot), "badge": _panel_color(badge),
	}
	GoUi.use_preset(GoThemePresets.SCIFI_DARK)
	await frames(3)
	check(_fill_color(bar) != before["bar"], "look: an HP bar already on screen follows")
	check(_face_color(slot) != before["slot"], "look: a quick slot already on screen follows")
	check(_panel_color(badge) != before["badge"], "look: a badge already on screen follows")
	# 🛑 Nodes are not rebuilt — lose `Face` and every piece of code referring to that slot breaks.
	check(slot.get_node_or_null(^"Face") != null, "look: nodes are not rebuilt")

	GoUi.use_preset(GoThemePresets.DEFAULT_DARK)
	await frames(2)
	bar.queue_free(); slot.queue_free(); badge.queue_free()
	await frames(1)
	section("theme follows")


# ── Bar column width ──────────────────────────────────────────────────

## A hit swing written before the bar's first layout must not keep the column wider than the bar (2026-12-04: a named
## HUD bar drew 118dp past its own rect, under the button beside it).
func _bar_column_width() -> void:
	var box := VBoxContainer.new()
	root.add_child(box)
	var bar := GoBar.new()
	bar.label_text = "MAGNET POWER"
	bar.readout = GoBar.Readout.PERCENT
	bar.icon_beside = true
	box.add_child(bar)
	bar.advance(0.0) # the first _process, before any layout
	box.size = Vector2(240.0, 0.0)
	await frames(3)
	var column := bar.get_node(^"Column") as Control
	check(is_equal_approx(column.size.x, bar.size.x),
			"bar: the column is the bar's width (%s vs %s)" % [column.size.x, bar.size.x])
	box.queue_free()
	await frames(1)
	section("bar column width")


# ── Helpers ───────────────────────────────────────────────────────────

func _all(node: Node) -> Array:
	var out: Array = [node]
	for child in node.get_children(): out.append_array(_all(child))
	return out


func _first_label(node: Node) -> String:
	for child in _all(node):
		if child is Label: return (child as Label).text
	return ""


func _fill_color(bar: GoBar) -> String:
	for node in _all(bar):
		if node is ProgressBar:
			var face: StyleBox = (node as ProgressBar).get_theme_stylebox(&"fill")
			if face != null: return "%s %s" % [face.get_class(), str(face.get(&"bg_color"))]
	return ""


func _face_color(slot: GoSlot) -> String:
	var face := slot.get_node_or_null(^"Face") as Panel
	if face == null: return ""
	var box: StyleBox = face.get_theme_stylebox(&"panel")
	return "%s %s" % [box.get_class(), str(box.get(&"bg_color"))] if box != null else ""


func _panel_color(node: PanelContainer) -> String:
	var box: StyleBox = node.get_theme_stylebox(&"panel")
	return "%s %s" % [box.get_class(), str(box.get(&"bg_color"))] if box != null else ""


# ── Readable-list lab (examples/gallery/list_lab.gd) ──────────────────
## The lab's whole claim is a line of numbers read from its own nodes — so check those numbers say what the lab
## says: Before is the cramped screen (rows 4 apart, title the size of a row, a badge and a warning on every row),
## After follows skill rule 15. Then the gallery path: the button opens it **outside the page's `GoForm`**, where
## a form would have turned Before's 4 dp into 12 and made the comparison lie.
func _list_lab() -> void:
	section("list lab")
	var lab: Control = load(ADDON + "/examples/gallery/list_lab.gd").new()
	root.add_child(lab)
	await frames(4)
	lab.call("show_view", 2)
	await frames(4)
	var before: Dictionary = lab.call("measure", 0)
	var after: Dictionary = lab.call("measure", 1)
	var tiny := GoUi.metric(GoTheme.GAP_TINY)
	var small := GoUi.metric(GoTheme.GAP_SMALL)
	check(before.row_gap == tiny, "list lab: Before keeps the shipped 4 dp between rows (%d)" % before.row_gap)
	check(before.row_inset == tiny, "list lab: Before keeps the shipped 4 dp inside a row (%d)" % before.row_inset)
	check(after.row_gap >= small, "list lab: After's rows are at least GAP_SMALL apart (%d)" % after.row_gap)
	check(after.row_inset >= small, "list lab: After's rows keep GAP_SMALL inside (%d)" % after.row_inset)
	check(before.header == before.title, "list lab: Before's panel title is the size of a row title (%d / %d)" % [before.header, before.title])
	check(after.header > after.title and after.title > after.meta,
		"list lab: After steps down header > row title > second line (%d / %d / %d)" % [after.header, after.title, after.meta])
	check(before.badges == before.rows and after.badges == 0,
		"list lab: the repeated badge goes (%d of %d → %d)" % [before.badges, before.rows, after.badges])
	check(before.warnings >= 4 and after.warnings <= 1,
		"list lab: warnings only where something is wrong (%d → %d)" % [before.warnings, after.warnings])
	check(before.rows == 5 and after.rows == before.rows, "list lab: both sides show the same five quests (%d / %d)" % [before.rows, after.rows])
	check(before.height > 0 and after.height > 0, "list lab: both panels are laid out (%d / %d dp)" % [before.height, after.height])
	var asked := [false]
	lab.connect(&"closed", func() -> void: asked[0] = true)
	lab.call("close")
	check(asked[0], "list lab: close() asks the owner to remove it")
	lab.queue_free()
	await frames(2)

	var gallery: Node = (load(ADDON + "/examples/gallery/gallery.tscn") as PackedScene).instantiate()
	root.add_child(gallery)
	await frames(4)
	var button := gallery.find_child("ListLabButton", true, false) as Button
	check(button != null, "gallery: the List rows section has the list lab button")
	if button == null:
		gallery.queue_free()
		await frames(2)
		return
	button.pressed.emit()
	await frames(4)
	var opened := gallery.find_child("ListLab", true, false)
	var form := gallery.find_child("Form", true, false)
	check(opened != null and opened.get_parent() is CanvasLayer, "gallery: the button opens the lab on a layer of its own")
	check(opened != null and form != null and not form.is_ancestor_of(opened), "gallery: the lab is outside the page's GoForm")
	if opened != null:
		var inside: Dictionary = opened.call("measure", 0)
		check(inside.row_gap == tiny, "gallery: opened from the gallery, Before still measures 4 dp (%d)" % inside.row_gap)
		opened.call("close")
		await frames(3)
		check(gallery.find_child("ListLab", true, false) == null, "gallery: closing the lab removes it")
	gallery.queue_free()
	await frames(2)


# ── Layouts: GoTopBar · GoBottomBar (GoEdgeBar) · GoGrid ──────────────

## A plain box of a fixed minimum size — layout checks measure boxes, not text.
func _layout_box(width: float, height: float) -> Control:
	var box := Control.new()
	box.custom_minimum_size = Vector2(width, height)
	return box


func _close(a: float, b: float, tolerance := 1.0) -> bool:
	return absf(a - b) <= tolerance


## 🔑 The bar's contract: slots, the order inside a slot, direction, pinning, the safe-area intersection, and what it
##    must never touch on its items (filters, focus, the instances themselves).
func _edge_bars() -> void:
	var view := root.get_visible_rect().size
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(host)

	# Slots: the helpers file an item and hand it back; a plain add_child is a start item.
	var bar := GoTopBar.make(3)
	bar.edge_margin = 0
	bar.separation = 10
	var first := bar.add_start(_layout_box(40, 40))
	var second := bar.add_start(_layout_box(30, 40))
	var middle := bar.add_center(_layout_box(60, 40))
	var tail := bar.add_end(_layout_box(50, 40))
	var plain := _layout_box(20, 40)
	bar.add_child(plain)
	host.add_child(bar)
	await frames(3)
	check(bar.slot_of(middle) == GoEdgeBar.Slot.CENTER and bar.slot_of(plain) == GoEdgeBar.Slot.START,
		"edge bar: add_center files a centre item, a plain add_child is a start item")
	check(bar.items(GoEdgeBar.Slot.START) == ([first, second, plain] as Array[Control]),
		"edge bar: items() lists a slot in child order")
	check(_close(second.position.x, first.position.x + 50.0) and _close(plain.position.x, second.position.x + 40.0),
		"edge bar: several items in the start slot run from the start edge, a separation apart")
	bar.set_slot(plain, GoEdgeBar.Slot.END)
	await frames(2)
	check(_close(plain.get_rect().end.x, bar.size.x) and _close(tail.get_rect().end.x, plain.position.x - 10.0),
		"edge bar: set_slot moves an item, and the end slot's last item ends at the far edge")
	# Right to left: the start slot goes right and its items reverse; the bar's own LTR keeps a HUD physical.
	host.layout_direction = Control.LAYOUT_DIRECTION_RTL
	await frames(2)
	check(_close(first.get_rect().end.x, bar.size.x) and second.position.x < first.position.x,
		"edge bar: right-to-left puts the start slot on the right and reverses the order inside it")
	check(plain.position.x < tail.position.x and _close(plain.position.x, 0.0), "edge bar: right-to-left puts the end slot on the left")
	bar.layout_direction = Control.LAYOUT_DIRECTION_LTR
	await frames(2)
	check(_close(first.position.x, 0.0) and second.position.x > first.position.x,
		"edge bar: layout_direction = LTR keeps a HUD bar left to right in a right-to-left screen")
	var words := GoStyle.label("مرحبا")
	bar.add_center(words)
	await frames(2)
	check(words.text_direction != Control.TEXT_DIRECTION_INHERITED,
		"edge bar: an LTR bar leaves its labels' text direction to the text (Arabic still reads right to left)")
	bar.layout_direction = Control.LAYOUT_DIRECTION_INHERITED
	host.layout_direction = Control.LAYOUT_DIRECTION_INHERITED
	words.queue_free()
	# Two columns have no middle: the centre item follows the start ones.
	bar.set_slot(plain, GoEdgeBar.Slot.START)
	bar.columns = 2
	await frames(2)
	check(_close(middle.position.x, plain.get_rect().end.x + 10.0) and _close(tail.get_rect().end.x, bar.size.x),
		"edge bar: two columns put centre items after the start ones and the end slot at the far edge")
	bar.columns = 3

	# Three slots: the centre item on the bar's centre with unequal sides; crowded, it moves aside without overlapping.
	var trio := GoTopBar.make(3)
	trio.edge_margin = 0
	trio.separation = 10
	var lone := trio.add_start(_layout_box(24, 40))
	var mid := trio.add_center(_layout_box(80, 32))
	var long_end := trio.add_end(_layout_box(90, 40))
	host.add_child(trio)
	await frames(3)
	check(_close(mid.get_rect().get_center().x, trio.size.x * 0.5),
		"edge bar: the centre slot sits on the bar's centre with sides of 24 and 90 (%.1f of %.0f)" % [mid.get_rect().get_center().x, trio.size.x])
	check(_close(mid.get_rect().get_center().y, trio.size.y * 0.5), "edge bar: a shorter item sits on the bar's middle line")
	long_end.custom_minimum_size.x = trio.size.x * 0.5
	await frames(2)
	check(mid.get_rect().end.x <= long_end.position.x - 10.0 + 0.5 and mid.position.x >= lone.get_rect().end.x + 10.0 - 0.5,
		"edge bar: crowded, the centre slot moves aside without overlapping a side")
	trio.free()
	# One column, spread: the first and last items at the edges, the same gap between every pair.
	var spread := GoBottomBar.make(1, GoBottomBar.Justify.SPACE_BETWEEN)
	spread.edge_margin = 0
	spread.separation = 6
	var run: Array[Control] = []
	for width in [40.0, 60.0, 80.0, 50.0]: run.append(spread.add_start(_layout_box(width, 40)))
	host.add_child(spread)
	await frames(3)
	var gaps: Array[float] = []
	for index in range(1, run.size()): gaps.append(run[index].position.x - run[index - 1].get_rect().end.x)
	check(_close(run[0].position.x, 0.0) and _close(run[3].get_rect().end.x, spread.size.x) and gaps.max() - gaps.min() <= 1.0 and gaps.min() > 6.0,
		"edge bar: SPACE_BETWEEN puts the ends at the edges with equal gaps (%s)" % str(gaps))
	spread.justify = GoBottomBar.Justify.END
	await frames(2)
	check(_close(run[3].get_rect().end.x, spread.size.x) and _close(run[1].position.x - run[0].get_rect().end.x, 6.0),
		"edge bar: END packs the run against the far edge")
	spread.free()

	# The items are left as they are: filters, focus — and the same instances after every change.
	var press := GoStyle.button("Go")
	var press_filter := press.mouse_filter
	var press_focus := press.focus_mode
	bar.add_end(press)
	await frames(2)
	check(press.mouse_filter == press_filter and press.focus_mode == press_focus and bar.mouse_filter == Control.MOUSE_FILTER_IGNORE,
		"edge bar: only the bar ignores the mouse — its buttons keep their filter and focus")
	second.visible = false
	press.text = "Go further"
	GoUi.use_preset(GoThemePresets.SCIFI_DARK)
	await frames(3)
	check(bar.items(GoEdgeBar.Slot.START) == ([first, plain] as Array[Control]) and is_instance_valid(press) and press.get_parent() == bar,
		"edge bar: hiding an item, new text and a new preset re-place the same instances")
	bar.separation = -1
	await frames(2)
	check(_close(press.position.x - tail.get_rect().end.x, float(GoUi.metric(GoTheme.GAP))),
		"edge bar: separation -1 follows the current preset's gap token (%d)" % GoUi.metric(GoTheme.GAP))
	GoUi.use_preset(GoThemePresets.DEFAULT_DARK)
	check(GoUi._watchers.has(bar._on_ui_changed), "edge bar: it watches the theme while in the tree")
	host.remove_child(bar)
	check(not GoUi._watchers.has(bar._on_ui_changed), "edge bar: leaving the tree stops watching the theme")
	bar.free()

	# Height: never under the touch height, even empty or holding a small label.
	var empty := GoBottomBar.make(1)
	empty.edge_margin = 0
	host.add_child(empty)
	var tiny := GoTopBar.make(1)
	tiny.edge_margin = 0
	tiny.add_start(GoStyle.label("v1.2", GoTheme.ROLE_MICRO))
	host.add_child(tiny)
	await frames(3)
	var touch := float(GoUi.metric(GoTheme.TOUCH))
	check(empty.size.y >= touch - 0.5 and tiny.size.y >= touch - 0.5,
		"edge bar: an empty bar and a bar of one small label are still a touch row (%.0f · %.0f)" % [empty.size.y, tiny.size.y])
	empty.free()
	tiny.free()

	# A label item keeps one line inside a GoForm too — the form turns wrapping on for every label it holds.
	var form := GoForm.new()
	var column := VBoxContainer.new()
	form.add_child(column)
	root.add_child(form)
	var form_bar := GoBottomBar.make(1)
	form_bar.edge_margin = 0
	var caption := form_bar.add_start(GoStyle.label("Saved two minutes ago")) as Label
	column.add_child(form_bar)
	await frames(3)
	check(caption.autowrap_mode == TextServer.AUTOWRAP_OFF and caption.size.x > 40.0 and caption.get_line_count() == 1,
		"edge bar: a label item stays on one line inside a GoForm (%.0f wide)" % caption.size.x)
	form.free()

	# Side-by-side icon buttons know each other, so the nearer one takes a press in their widened touch areas.
	var tools := GoBottomBar.make(1)
	tools.separation = 0
	var left_icon := tools.add_start(GoStyle.icon_button(GoIconSet.EDIT, Callable(), 24)) as GoIconButton
	var right_icon := tools.add_start(GoStyle.icon_button(GoIconSet.SEARCH, Callable(), 24)) as GoIconButton
	host.add_child(tools)
	await frames(3)
	check(left_icon.touch_peers.has(right_icon) and right_icon.touch_peers.has(left_icon),
		"edge bar: side-by-side icon buttons are each other's touch peers")
	var between := (left_icon.get_global_rect().end + Vector2(2, -left_icon.size.y * 0.5)) - left_icon.global_position
	check(not left_icon._has_point(between), "edge bar: a press nearer the right icon does not press the left one")
	tools.free()

	# Pinning: AUTO under a plain control, NEVER leaves the anchors alone, ALWAYS lifts it out of a container.
	var bottom := GoBottomBar.make(1)
	bottom.add_start(_layout_box(40, 40))
	host.add_child(bottom)
	var free_bar := GoTopBar.make(1)
	free_bar.pin_to_edge = GoEdgeBar.Pin.NEVER
	free_bar.position = Vector2(30, 200)
	host.add_child(free_bar)
	await frames(3)
	check(_close(bottom.get_global_rect().end.y, view.y) and _close(bottom.size.x, view.x), "edge bar: AUTO under a plain control pins to its edge")
	check(_close(free_bar.position.x, 30.0) and _close(free_bar.position.y, 200.0) and is_zero_approx(free_bar.anchor_right),
		"edge bar: NEVER leaves its position and anchors alone")
	free_bar.free()
	var stack := VBoxContainer.new()
	stack.position = Vector2(0, 300)
	stack.size = Vector2(200, 300)
	host.add_child(stack)
	var lifted := GoTopBar.make(1)
	lifted.pin_to_edge = GoEdgeBar.Pin.ALWAYS
	lifted.add_start(_layout_box(40, 40))
	stack.add_child(lifted)
	await frames(3)
	check(lifted.top_level and _close(lifted.get_global_rect().position.y, 0.0) and _close(lifted.size.x, view.x),
		"edge bar: ALWAYS inside a container holds the screen's top edge")
	lifted.pin_to_edge = GoEdgeBar.Pin.AUTO
	await frames(3)
	check(not lifted.top_level and _close(lifted.get_global_rect().position.y, 300.0),
		"edge bar: back to AUTO it returns to the container's flow")
	# dock(): moved from a column to the plain host, pinned there.
	bottom.free()
	lifted.dock(host)
	await frames(3)
	check(lifted.get_parent() == host and _close(lifted.get_global_rect().position.y, 0.0), "edge bar: dock() moves it to the host and pins it")
	lifted.free()
	stack.free()
	# In the flow inside a scrolling page it scrolls away with the page — the documented limit.
	var pager := ScrollContainer.new()
	pager.size = Vector2(300, 200)
	host.add_child(pager)
	var page := VBoxContainer.new()
	pager.add_child(page)
	var riding := GoBottomBar.make(1)
	riding.add_start(_layout_box(40, 40))
	page.add_child(riding)
	for i in 6: page.add_child(_layout_box(10, 100))
	await frames(3)
	var before := riding.get_global_rect().position.y
	pager.scroll_vertical = 150
	await frames(2)
	check(not riding.top_level and riding.get_global_rect().position.y < before - 100.0,
		"edge bar: AUTO inside a scrolling page stays in its flow and scrolls with it")
	host.free()

	# The safe area: the intersection of the bar and the unsafe band — so nothing twice, and never past the screen.
	var usable := Rect2(30, 40, 360, 700)
	var screen := Rect2(0, 0, 400, 780)
	check(GoEdgeBar.edge_insets(Rect2(0, 0, 400, 64), usable, screen, GoEdgeBar.Edge.TOP) == Vector4(30, 40, 10, 0),
		"safe area: a top bar under the notch pads by the notch and by each side's own cut-out (30 · 10)")
	check(GoEdgeBar.edge_insets(Rect2(0, 60, 400, 64), usable, screen, GoEdgeBar.Edge.TOP) == Vector4(30, 0, 10, 0),
		"safe area: a top bar already below the notch adds no top inset")
	check(GoEdgeBar.edge_insets(Rect2(0, 20, 400, 64), usable, screen, GoEdgeBar.Edge.TOP) == Vector4(30, 20, 10, 0),
		"safe area: a bar half under the notch pads by the half it covers")
	check(GoEdgeBar.edge_insets(Rect2(0, 700, 400, 80), usable, screen, GoEdgeBar.Edge.BOTTOM) == Vector4(30, 0, 10, 40),
		"safe area: a bottom bar pads by the gesture bar it covers")
	check(GoEdgeBar.edge_insets(Rect2(30, 40, 360, 64), usable, screen, GoEdgeBar.Edge.TOP) == Vector4.ZERO,
		"safe area: a bar inside the safe area pads nothing — never twice")
	check(GoEdgeBar.edge_insets(Rect2(0, 0, 5000, 64), usable, screen, GoEdgeBar.Edge.TOP) == Vector4(30, 40, 10, 0),
		"safe area: a bar wider than the screen pads only by the band, so it cannot feed its own width")
	section("edge bars")


## 🔑 The grid's contract: equal cell rectangles whatever the children ask or flag, flags only inside a cell, a child
##    wider than the minimum cell takes columns away, and the grid itself takes no input.
func _grid_contract() -> void:
	var grid := GoGrid.make(3, -1.0, 10)
	grid.position = Vector2(10, 100)
	grid.size = Vector2(320, 0)
	var cells: Array[Control] = []
	for wanted in [Vector2(20, 30), Vector2(90, 50), Vector2(40, 20), Vector2(60, 40)]:
		cells.append(_layout_box(wanted.x, wanted.y))
		grid.add_child(cells.back())
	cells[2].size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	root.add_child(grid)
	await frames(3)
	var column := (grid.size.x - 20.0) / 3.0
	check(grid.columns_in_use() == 3 and grid.mouse_filter == Control.MOUSE_FILTER_IGNORE, "grid: three columns, and no input of its own")
	check(_close(cells[0].size.x, column) and _close(cells[1].size.x, column) and _close(cells[3].size.x, column),
		"grid: the cells are equal although they ask 20, 90 and 60 wide (%.1f · %.1f · %.1f)" % [cells[0].size.x, cells[1].size.x, cells[3].size.x])
	check(_close(cells[2].position.x, roundf((column + 10.0) * 2.0)) and _close(cells[2].size.x, 40.0),
		"grid: a SHRINK child stays small at its cell's start — the cell keeps its width")
	check(_close(cells[3].position.y, 60.0) and _close(cells[0].size.y, 50.0) and _close(grid.size.y, 100.0),
		"grid: a row is as tall as its tallest cell, rows a gap apart, the grid as tall as its rows")
	check(_close(cells[3].size.x, cells[0].size.x), "grid: a short last row keeps the column width")
	grid.layout_direction = Control.LAYOUT_DIRECTION_RTL
	await frames(2)
	check(_close(cells[0].get_global_rect().end.x, grid.get_global_rect().end.x), "grid: right to left starts at the right")
	grid.free()
	# A child wider than min_cell widens every cell, so fewer columns fit — a wide card is never squeezed.
	var fluid := GoGrid.make(1, 100.0, 10)
	for index in 4: fluid.add_child(_layout_box(30, 30))
	root.add_child(fluid)
	fluid.size = Vector2(330, 0)
	await frames(3)
	check(fluid.columns_in_use() == 3, "grid: 330 wide at a 100 minimum cell makes 3 columns (%d)" % fluid.columns_in_use())
	fluid.add_child(_layout_box(160, 30))
	await frames(3)
	check(fluid.columns_in_use() == 1 or fluid.columns_in_use() == 2 and fluid.get_child(4).size.x >= 160.0,
		"grid: a 160-wide child takes columns away (%d) and keeps its width (%.0f)" % [fluid.columns_in_use(), (fluid.get_child(4) as Control).size.x])
	fluid.free()
	section("grid")


## 🔑 Side bars and the fixes made with them: tiers down the left or right edge (the middle one on the bar's middle),
##    one tier placed at the top, middle or bottom, sides that stay physical in right-to-left screens, a thickness that
##    panels fill, room left for top and bottom bars (`clear_of`), and the lifecycle — the theme watch survives a move,
##    touch peers leave with their item, an item's own size flags are never overwritten.
func _side_bars() -> void:
	var view := root.get_visible_rect().size
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(host)

	# Three tiers on the left: top at the top, bottom at the bottom, the middle on the bar's middle.
	var left := GoLeftSideBar.make(3)
	left.edge_margin = 0
	left.separation = 10
	var top_item := left.add_start(_layout_box(40, 40))
	var top_second := left.add_start(_layout_box(40, 30))
	var middle := left.add_center(_layout_box(40, 60))
	var bottom_item := left.add_end(_layout_box(40, 40))
	host.add_child(left)
	await frames(3)
	var bar := left.get_global_rect()
	check(_close(bar.position.x, 0.0) and _close(bar.size.y, view.y) and _close(bar.position.y, 0.0),
		"side bar: a left bar pins itself to the left edge, full height (%s)" % str(bar))
	check(_close(bar.size.x, 48.0) or bar.size.x >= float(GoUi.metric(GoTheme.TOUCH)) - 0.5,
		"side bar: as wide as its items, never under the touch token (%.0f)" % bar.size.x)
	check(_close(top_item.position.y, 0.0) and _close(top_second.position.y, 50.0),
		"side bar: the top tier runs down from the top, a separation apart")
	check(_close(bottom_item.get_rect().end.y, bar.size.y), "side bar: the bottom tier ends at the bottom")
	check(_close(middle.get_rect().get_center().y, bar.size.y * 0.5),
		"side bar: the middle tier sits on the bar's middle (%.1f of %.0f)" % [middle.get_rect().get_center().y, bar.size.y])
	# Crowded: the top tier reaches past the middle — the middle tier moves down, never overlapping.
	top_second.custom_minimum_size.y = view.y * 0.5
	await frames(2)
	check(middle.position.y >= top_second.get_rect().end.y + 10.0 - 0.5 and middle.get_rect().end.y <= bottom_item.position.y - 10.0 + 0.5,
		"side bar: a crowded middle tier moves aside without overlapping")
	top_second.custom_minimum_size.y = 30
	# Right to left: the bar stays on the left and its tiers keep top-to-bottom order; follow_text_direction moves it.
	host.layout_direction = Control.LAYOUT_DIRECTION_RTL
	await frames(3)
	check(_close(left.get_global_rect().position.x, 0.0) and _close(top_item.position.y, 0.0) and top_second.position.y > top_item.position.y,
		"side bar: in a right-to-left screen it stays on the left, top tier still at the top")
	left.follow_text_direction = true
	await frames(3)
	check(_close(left.get_global_rect().end.x, view.x), "side bar: follow_text_direction moves a left bar to the right in right-to-left")
	left.follow_text_direction = false
	host.layout_direction = Control.LAYOUT_DIRECTION_INHERITED
	await frames(2)

	check(left.tiers == 3 and left.columns == 3, "side bar: tiers is the side bar's name for columns")

	# A top bar spreads one slot too, and centres it (decided 2026-10-02: the one-slot placings are not bottom-only).
	var top_row := GoTopBar.make(1)
	top_row.edge_margin = 0
	top_row.separation = 6
	top_row.justify = GoTopBar.Justify.SPACE_BETWEEN
	var spread_items: Array[Control] = []
	for width in [40.0, 70.0, 50.0]: spread_items.append(top_row.add_start(_layout_box(width, 40)))
	host.add_child(top_row)
	await frames(3)
	var row_gaps := [spread_items[1].position.x - spread_items[0].get_rect().end.x, spread_items[2].position.x - spread_items[1].get_rect().end.x]
	check(_close(spread_items[0].position.x, 0.0) and _close(spread_items[2].get_rect().end.x, top_row.size.x) and absf(row_gaps[0] - row_gaps[1]) <= 1.0,
		"top bar SPACE_BETWEEN: the ends at the edges with equal gaps (%s)" % str(row_gaps))
	top_row.justify = GoTopBar.Justify.CENTER
	await frames(2)
	check(_close((spread_items[0].position.x + spread_items[2].get_rect().end.x) * 0.5, top_row.size.x * 0.5), "top bar CENTER: the run is centred")
	top_row.free()

	# One tier: top, middle, bottom, spread.
	var right := GoRightSideBar.make(1, GoRightSideBar.Justify.CENTER)
	right.edge_margin = 0
	right.separation = 8
	var run: Array[Control] = []
	for height in [40.0, 60.0, 50.0]: run.append(right.add_start(_layout_box(40, height)))
	host.add_child(right)
	await frames(3)
	var r := right.get_global_rect()
	check(_close(r.end.x, view.x) and _close(r.size.y, view.y), "side bar: a right bar pins itself to the right edge, full height")
	var run_mid := (run[0].position.y + run[2].get_rect().end.y) * 0.5
	check(_close(run_mid, r.size.y * 0.5), "side bar CENTER: the run sits on the bar's middle (%.1f)" % run_mid)
	right.justify = GoRightSideBar.Justify.START
	await frames(2)
	check(_close(run[0].position.y, 0.0), "side bar START: the run starts at the top")
	right.justify = GoRightSideBar.Justify.END
	await frames(2)
	check(_close(run[2].get_rect().end.y, r.size.y), "side bar END: the run ends at the bottom")
	right.justify = GoRightSideBar.Justify.SPACE_BETWEEN
	await frames(2)
	var gaps := [run[1].position.y - run[0].get_rect().end.y, run[2].position.y - run[1].get_rect().end.y]
	check(_close(run[0].position.y, 0.0) and _close(run[2].get_rect().end.y, r.size.y) and absf(gaps[0] - gaps[1]) <= 1.0,
		"side bar SPACE_BETWEEN: the ends at top and bottom, equal gaps (%s)" % str(gaps))
	right.free()

	# Between a top and a bottom bar: clear_of keeps the corners for them and follows their height.
	var top := GoTopBar.make(1)
	top.add_start(_layout_box(40, 40))
	var bottom := GoBottomBar.make(1)
	bottom.add_start(_layout_box(40, 40))
	host.add_child(top)
	host.add_child(bottom)
	left.clear_of([top, bottom] as Array[GoEdgeBar])
	await frames(4)
	check(_close(top_item.get_global_rect().position.y, top.extent() + float(GoUi.metric(GoTheme.SCREEN_MARGIN)) * 0.0, 1.0)
		and top.extent() > 0.0 and bottom_item.get_global_rect().end.y <= view.y - bottom.extent() + 0.5,
		"side bar: clear_of keeps its tiers between the top bar (%.0f) and the bottom bar (%.0f)" % [top.extent(), bottom.extent()])
	(top.get_child(0) as Control).custom_minimum_size.y = 90
	await frames(4)
	check(top_item.get_global_rect().position.y >= top.extent() - 0.5, "side bar: clear_of follows a top bar that grew (%.0f)" % top.extent())
	left.clear_of([] as Array[GoEdgeBar])
	await frames(3)
	check(_close(top_item.get_global_rect().position.y, 0.0), "side bar: clear_of([]) runs it edge to edge again")
	check(is_zero_approx(GoTopBar.new().extent()), "extent(): 0 while a bar is not pinned")
	# One way only: a top bar asked to clear a side bar that already clears it is skipped — nothing loops.
	left.clear_of([top, bottom] as Array[GoEdgeBar])
	top.clear_of([left] as Array[GoEdgeBar])
	await frames(4)
	check(top._clear_of.is_empty() and left._clear_of.has(top), "clear_of: a bar that already clears this one is skipped (no two-way loop)")
	top.clear_of([top, bottom] as Array[GoEdgeBar])
	check(top._clear_of.is_empty(), "clear_of: itself and bars along the same edge direction are ignored")

	# A panel: thickness gives the width, SIZE_EXPAND_FILL takes it, KEEP_WRAP keeps its prose wrapping.
	var notes := GoRightSideBar.make(1)
	notes.thickness = 200
	notes.edge_margin = 0
	var card := GoStyle.card()
	card.set_meta(GoEdgeBar.KEEP_WRAP, true)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var prose := GoStyle.label("A quest note long enough to wrap inside its card in a side bar.")
	card.add_child(prose)
	notes.add_start(card)
	host.add_child(notes)
	await frames(4)
	check(_close(notes.size.x, 200.0) and _close(card.size.x, 200.0), "side bar: thickness sets the width and an EXPAND_FILL panel takes it (%.0f · %.0f)" % [notes.size.x, card.size.x])
	check(prose.autowrap_mode != TextServer.AUTOWRAP_OFF and prose.get_line_count() > 1 and card.size_flags_horizontal == Control.SIZE_EXPAND_FILL,
		"side bar: a KEEP_WRAP panel keeps its text wrapping and its own flags")
	# Narrower: the text re-wraps to the new width and the card grows to hold it.
	var tall := card.size.y
	notes.thickness = 140
	await frames(5)
	check(_close(card.size.x, 140.0) and card.size.y > tall and _close(card.size.y, card.get_combined_minimum_size().y),
		"side bar: a narrower thickness re-wraps the panel and its height follows (%.0f → %.0f)" % [tall, card.size.y])
	notes.thickness = 10
	await frames(3)
	check(notes.size.x >= float(GoUi.metric(GoTheme.TOUCH)) - 0.5, "side bar: a thickness under the touch token is raised to it")
	notes.free()
	left.free()
	top.free()
	bottom.free()

	# One-slot top bar: an item marked GROW takes the room left, by its share; its size flags stay its own.
	var search_bar := GoTopBar.make(1)
	search_bar.edge_margin = 0
	search_bar.separation = 10
	var back := search_bar.add_start(_layout_box(40, 40))
	var field := GoStyle.line_edit("Search")
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.set_meta(GoEdgeBar.GROW, true)
	search_bar.add_start(field)
	var tail := search_bar.add_start(_layout_box(40, 40))
	host.add_child(search_bar)
	await frames(3)
	check(field.size_flags_horizontal == Control.SIZE_EXPAND_FILL, "edge bar: an item keeps the size flags it came with")
	check(_close(field.position.x, back.get_rect().end.x + 10.0) and _close(field.get_rect().end.x, tail.position.x - 10.0) and _close(tail.get_rect().end.x, search_bar.size.x),
		"edge bar: one GROW item fills the room between the others (%.0f wide)" % field.size.x)
	var half := _layout_box(10, 40)
	half.set_meta(GoEdgeBar.GROW, 0.5)
	search_bar.add_start(half)
	await frames(2)
	check(absf((field.size.x - field.get_combined_minimum_size().x) - 2.0 * (half.size.x - 10.0)) <= 2.0,
		"edge bar: GROW shares of 1 and 0.5 split the room 2 : 1 (%.0f · %.0f)" % [field.size.x, half.size.x])
	search_bar.free()
	# 🛑 Size flags alone do not grow an item: GoStyle.label() and GoStyle.button() come with SIZE_EXPAND_FILL, and a
	#    draft that read that as "grow" filled a CENTER bar with them instead of centring them (2026-10-03).
	var plain_bar := GoBottomBar.make(1, GoBottomBar.Justify.CENTER)
	plain_bar.edge_margin = 0
	plain_bar.separation = 10
	var saved := plain_bar.add_start(GoStyle.label("Saved"))
	var retry := plain_bar.add_start(GoStyle.button("Retry"))
	host.add_child(plain_bar)
	await frames(3)
	check(saved.size_flags_horizontal & Control.SIZE_EXPAND and _close(saved.size.x, saved.get_combined_minimum_size().x)
		and _close(retry.size.x, retry.get_combined_minimum_size().x),
		"edge bar: a label and a button made by GoStyle keep their own length (%.0f · %.0f)" % [saved.size.x, retry.size.x])
	check(_close((saved.position.x + retry.get_rect().end.x) * 0.5, plain_bar.size.x * 0.5),
		"edge bar: CENTER still centres a label and a button made by GoStyle")
	plain_bar.free()

	# Lifecycle: a move keeps the theme watch; a moved icon button leaves its old neighbours' peers.
	var first_home := Control.new()
	var second_home := Control.new()
	host.add_child(first_home)
	host.add_child(second_home)
	var mover := GoBottomBar.make(1)
	first_home.add_child(mover)
	var grid := GoGrid.make(2)
	first_home.add_child(grid)
	await frames(1)
	mover.dock(second_home)
	grid.reparent(second_home)
	await frames(1)
	check(GoUi._watchers.has(mover._on_ui_changed) and GoUi._watchers.has(grid._on_ui_changed),
		"edge bar · grid: a moved bar and grid still follow the theme")
	var bar_a := GoBottomBar.make(1)
	var bar_b := GoTopBar.make(1)
	host.add_child(bar_a)
	host.add_child(bar_b)
	var one := bar_a.add_start(GoStyle.icon_button(GoIconSet.EDIT)) as GoIconButton
	var two := bar_a.add_start(GoStyle.icon_button(GoIconSet.SEARCH)) as GoIconButton
	var mine := Panel.new()
	two.touch_peers.append(mine)
	await frames(2)
	check(one.touch_peers.has(two) and two.touch_peers.has(one), "edge bar: side-by-side icon buttons are peers")
	bar_b.add_start(two)
	await frames(2)
	check(not one.touch_peers.has(two) and not two.touch_peers.has(one) and two.touch_peers.has(mine),
		"edge bar: a button moved to another bar leaves the old peers, and keeps the peer its caller set")
	mine.free()

	# The keyboard: a bottom bar that avoids it lifts its items by the keyboard's height.
	var dock_bar := GoBottomBar.make(1)
	dock_bar.edge_margin = 0
	dock_bar.avoid_keyboard = true
	var key_item := dock_bar.add_start(_layout_box(40, 40))
	host.add_child(dock_bar)
	await frames(3)
	var resting := key_item.get_global_rect().end.y
	dock_bar._on_keyboard(300)
	await frames(3)
	var shift := root.get_visible_rect().end.y - GoSafeArea.usable_rect_with_keyboard(root, 300).end.y
	check(shift > 10.0 and _close(resting - key_item.get_global_rect().end.y, shift),
		"edge bar: avoid_keyboard lifts a bottom bar's items above a 300px keyboard (%.0f → %.0f)" % [resting, key_item.get_global_rect().end.y])
	dock_bar._on_keyboard(0)
	await frames(3)
	check(_close(key_item.get_global_rect().end.y, resting), "edge bar: and back down when the keyboard goes")
	host.free()

	# The safe area of a side bar: its own side as clearance, top and bottom by the part of the band it covers.
	var usable := Rect2(44, 20, 750, 360)
	var screen := Rect2(0, 0, 844, 390)
	check(GoEdgeBar.edge_insets(Rect2(0, 0, 80, 390), usable, screen, GoEdgeBar.Edge.LEFT) == Vector4(44, 20, 0, 10),
		"safe area: a left bar pads by the side notch and by the top and bottom band it covers")
	check(GoEdgeBar.edge_insets(Rect2(764, 0, 80, 390), usable, screen, GoEdgeBar.Edge.RIGHT) == Vector4(0, 20, 50, 10),
		"safe area: a right bar pads by the right cut-out")
	check(GoEdgeBar.edge_insets(Rect2(50, 30, 80, 300), usable, screen, GoEdgeBar.Edge.LEFT) == Vector4.ZERO,
		"safe area: a side bar inside the safe area pads nothing")
	# Top and bottom bars: off the screen, the clearance is measured from the screen's edge; at the bottom edge it is the
	# same inset GoNavBar pads by (screen bottom − usable bottom).
	var tall_usable := Rect2(30, 40, 360, 700)
	var phone := Rect2(0, 0, 400, 780)
	check(GoEdgeBar.edge_insets(Rect2(0, -100, 400, 20), tall_usable, phone, GoEdgeBar.Edge.TOP).y == 40.0,
		"safe area: a top bar above the screen still clears the notch from the screen's edge (40)")
	check(GoEdgeBar.edge_insets(Rect2(0, 720, 400, 60), tall_usable, phone, GoEdgeBar.Edge.BOTTOM).w == phone.end.y - tall_usable.end.y,
		"safe area: a bottom bar on the screen's bottom pads what GoNavBar pads (%.0f)" % (phone.end.y - tall_usable.end.y))
	section("side bars")


## The safe area arrives in screen pixels and the UI lives in its own units. The figures are what a Galaxy A12 reported
## (720×1600, a 45px cutout at the top, 2026-10-03): under the project's own `canvas_items` stretch the old division by
## `content_scale_factor` (1 there) put the top bar 45 units down instead of 24, and lost the bottom and right insets.
func _safe_area_units() -> void:
	var portrait := Rect2(0, 0, 390, 866)
	var safe_px := Rect2(0, 45, 720, 1555)
	var stretch := Transform2D.IDENTITY.scaled(Vector2(1.846154, 1.847575))
	var clipped := GoSafeArea.clip_to_safe(portrait, safe_px, stretch)
	check(_close(clipped.position.y, 45.0 / 1.847575, 0.05),
		"safe area: a 45px cutout comes down by the stretch (%.2f units, not 45)" % clipped.position.y)
	check(_close(clipped.end.y, portrait.end.y, 0.05), "safe area: an immersive screen keeps its bottom")
	# GoScale on — base = window pixels, content_scale_factor 2.0625: the 21.8 the phone reported.
	var dp := GoSafeArea.clip_to_safe(Rect2(0, 0, 349.0909, 775.7576), safe_px, Transform2D.IDENTITY.scaled(Vector2(2.0625, 2.0625)))
	check(_close(dp.position.y, 21.818, 0.05), "safe area: with GoScale on it is the cutout over the dp scale (%.2f)" % dp.position.y)
	# The far edges: a 120px gesture bar, and the cutout turned to the right in reverse landscape. Their pixels run
	# past the UI's edge, so only a conversion into units cuts them.
	var gesture := GoSafeArea.clip_to_safe(portrait, Rect2(0, 45, 720, 1435), stretch)
	check(_close(gesture.end.y, 1480.0 / 1.847575, 0.05),
		"safe area: a gesture bar at the bottom is cut (%.1f units over it)" % (portrait.end.y - gesture.end.y))
	var landscape := Rect2(0, 0, 866, 390)
	var turned := GoSafeArea.clip_to_safe(landscape, Rect2(0, 0, 1555, 720), Transform2D.IDENTITY.scaled(Vector2(1.847575, 1.846154)))
	check(_close(landscape.end.x - turned.end.x, 45.0 / 1.847575, 0.05),
		"safe area: a cutout on the right in reverse landscape is cut (%.1f units)" % (landscape.end.x - turned.end.x))
	# A letterboxed window (aspect keep) is offset as well as scaled — the offset comes off first.
	var boxed := GoSafeArea.clip_to_safe(Rect2(0, 0, 360, 700), Rect2(0, 120, 720, 1400), Transform2D(0.0, Vector2(2, 2), 0.0, Vector2(0, 100)))
	check(_close(boxed.position.y, 10.0, 0.05) and _close(boxed.end.y, 700.0, 0.05),
		"safe area: a letterboxed window takes its offset off before the scale (%s)" % boxed)
	check(GoSafeArea.clip_to_safe(portrait, Rect2(), stretch) == portrait, "safe area: none reported → the whole screen")
	check(GoSafeArea.clip_to_safe(portrait, safe_px, Transform2D(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)) == portrait,
		"safe area: a collapsed transform (before the first layout) → the whole screen")
	check(GoSafeArea.px_to_units(null, 300) == 300.0, "keyboard: with no window the pixels stand")
	section("safe area units")


# ── In a SubViewport: the safe area is the viewport's ─────────────────

## The widgets that lay out in the safe area read the viewport they are drawn in, as `GoSurface` does: inside a
## SubViewport (a preview, a render-to-texture) they fit that viewport, not the main window round it.
const VIEWPORT_SCRIPTS := ["go_app_bar", "go_coach_mark", "go_console", "go_drawer", "go_edge_bar", "go_form", "go_fab",
	"go_hud_anchor", "go_nav_bar", "go_style"]

func _safe_area_viewport() -> void:
	for script_name: String in VIEWPORT_SCRIPTS:
		var source := FileAccess.get_file_as_string("res://addons/gohud/widgets/%s.gd" % script_name)
		check(not source.is_empty() and not source.contains("get_window()"),
			"safe area: %s reads get_viewport(), not get_window()" % script_name)
	var view := SubViewport.new()
	view.size = Vector2i(600, 400)
	root.add_child(view)
	var console := GoConsole.new()
	view.add_child(console)
	var drawer := GoDrawer.new()
	drawer.motion_seconds = 0.0
	drawer.side = GoDrawer.Side.RIGHT
	view.add_child(drawer)
	var corner := GoHudAnchor.new()
	corner.spot = GoHudAnchor.Spot.BOTTOM_RIGHT
	var block := Control.new()
	block.custom_minimum_size = Vector2(40, 30)
	corner.add_child(block)
	view.add_child(corner)
	await frames(2)
	console.open()
	drawer.open("Bag")
	await frames(3)
	var panel: Control = console._panel
	check(is_equal_approx(panel.size.x, 600.0), "safe area: a console in a SubViewport is the viewport's width (got %s)" % panel.size)
	check(is_equal_approx(drawer.panel.size.y, 400.0) and absf(drawer.panel.get_rect().end.x - 600.0) < 1.0,
		"safe area: a drawer in a SubViewport runs its height on its right edge (got %s)" % drawer.panel.get_rect())
	var spot := corner.get_rect()
	check(spot.end.x <= 600.0 and spot.end.y <= 400.0 and spot.end.x > 500.0 and spot.end.y > 300.0,
		"safe area: a bottom-right anchor in a SubViewport sits in its corner (got %s)" % spot)
	view.queue_free()
	await frames(1)


## Host HUD factories keep explicit geometry, alpha and typography when moving chrome into the shared style.
func _hud_style_factories() -> void:
	section("host HUD face factories")
	var fill := Color(0.1, 0.2, 0.3, 0.92)
	var edge := Color(0.2, 0.7, 0.8, 1.0)
	var pill := GoStyle.flat_face(fill, edge, 2, 14, -1, 4)
	check(pill.bg_color == fill and pill.border_color == edge and pill.border_width_left == 2
		and pill.corner_radius_top_left == 14 and pill.corner_detail == 4, "flat HUD face keeps fill, rim and rounded geometry")
	var key := GoStyle.flat_face(fill, edge, 1, 4, 2)
	check(key.border_width_bottom == 2 and key.border_width_top == 1 and key.corner_detail == 8,
		"keycap keeps its heavier lower rim and default curve detail")
	var face := GoStyle.cut_face(fill, edge, 2.0, 5.0) as GoStyleBoxCut
	check(face != null and face.bg_color == fill and face.border_color == edge
		and face.border_width == 2.0 and face.cut == 5.0 and face.cut_corners == 15
		and face.get_content_margin(SIDE_LEFT) == 0, "chamfered HUD face keeps all four cuts and no padding")
	var label := Label.new()
	root.add_child(label)
	var font := label.get_theme_font(&"font")
	GoStyle.text_font(label, font, 11)
	GoStyle.text_outline(label, 3, edge)
	check(label.get_theme_font(&"font") == font and label.get_theme_font_size(&"font_size") == 11
		and label.get_theme_constant(&"outline_size") == 3 and label.get_theme_color(&"font_outline_color") == edge,
		"HUD text keeps its font, size and art outline")
	GoStyle.text_outline(label, 0, edge)
	check(label.get_theme_constant(&"outline_size") == 0, "empty HUD glyph clears its outline")
	label.free()


# ── GoFoldTab (fold a HUD panel into a pill and back) ──────────────────

## The press folds and unfolds; code sets `folded` silently; a locked tab says so and stays folded; the chevron points
## the right way on every side; the pill keeps a glyph, a text and a gauge inside its box; touch, keyboard, tooltips
## and the fade follow the kit's rules.
func _fold_tab() -> void:
	var holder := Control.new()
	holder.size = Vector2(390, 844)
	root.add_child(holder)
	var tab := GoFoldTab.new()
	tab.position = Vector2(100, 200)
	holder.add_child(tab)
	tab.size = Vector2(48, 48)
	await frames(2)
	var changes: Array[bool] = []
	var refusals := [0]
	tab.fold_changed.connect(func(now: bool) -> void: changes.append(now))
	tab.locked_pressed.connect(func() -> void: refusals[0] += 1)

	# Unfolded: the handle hugs the side edge, the chevron points the way the panel folds.
	check(not tab.folded and tab.chevron_name() == GoIconSet.CHEVRON_LEFT, "fold tab: unfolded, the chevron points toward the side")
	var face := tab.face_rect()
	check(face == Rect2(0, 6, 16, 36), "fold tab: the handle is tab_face against the left edge, centred (%s)" % face)
	var chevron := tab.row.get_node_or_null(^"Chevron")
	check(chevron != null and tab.row.get_child_count() == 2 and not tab.label.visible,
		"fold tab: the unfolded handle shows only the chevron")
	check(tab.mouse_filter == Control.MOUSE_FILTER_STOP and tab.mouse_default_cursor_shape == Control.CURSOR_POINTING_HAND,
		"fold tab: a press stops at the tab; the pointer is a hand")
	check(tab.get_theme_stylebox(&"normal") is StyleBoxEmpty and not tab.get_theme_stylebox(&"focus") is StyleBoxEmpty,
		"fold tab: no frame on the touch box, the theme's focus ring kept")

	# A real click on the node toggles: fold_changed(true), the face becomes the pill with glyph and text.
	tab.icon_name = GoIconSet.USERS
	tab.pill_text = "3"
	await _fold_click(tab.get_global_rect().get_center())
	check(changes == [true] and tab.folded, "fold tab: a click folds and emits fold_changed(true) (%s)" % [changes])
	tab.size = Vector2(96, 48)
	await frames(1)
	check(tab.shows_pill() and tab.face_rect() == Rect2(0, 8, 96, 32), "fold tab: the pill fills the box's width, pill_height tall (%s)" % tab.face_rect())
	var names: Array[String] = []
	for child in tab.row.get_children(): names.append(String(child.name))
	check(names == ["Glyph", "Text", "Chevron"] and tab.label.visible and tab.label.text == "3",
		"fold tab: the pill reads glyph, text, chevron away from the left side (%s)" % [names])
	check(tab.chevron_name() == GoIconSet.CHEVRON_RIGHT, "fold tab: folded, the chevron points back out")
	check(tab.row.get_rect().position.x >= 0.0 and tab.row.get_rect().end.x <= tab.size.x, "fold tab: the row stays inside the pill")

	# ⚡ A new text is not a restyle (a folded HP share ticks several times a second in a fight): the label and the name
	#    follow while the face's style boxes and icon nodes stay the same objects (every restyle makes new ones).
	var calm := tab.get_theme_stylebox(&"normal")
	var glyph := tab.row.get_node_or_null(^"Glyph")
	tab.pill_text = "4"
	check(tab.label.text == "4" and tab.accessibility_name.ends_with("4") and tab.get_theme_stylebox(&"normal") == calm
		and tab.row.get_node_or_null(^"Glyph") == glyph, "fold tab: a new pill_text updates the label and the name, no restyle")
	tab.pill_text = ""
	check(tab.shows_pill() and not tab.label.visible and tab.get_theme_stylebox(&"normal") == calm,
		"fold tab: an emptied text hides the label (the glyph keeps the pill), no restyle")
	tab.pill_text = "3"
	check(tab.label.visible and tab.label.text == "3" and tab.get_theme_stylebox(&"normal") == calm, "fold tab: the text back, no restyle")
	tab.accent = Color.ORANGE
	check(tab.get_theme_stylebox(&"normal") != calm, "fold tab: a style input (accent) still restyles")
	tab.accent = Color.TRANSPARENT
	# With no glyph the text decides the face: filling it turns the folded handle into the pill — that one restyles.
	tab.icon_name = &""
	tab.pill_text = ""
	calm = tab.get_theme_stylebox(&"normal")
	check(not tab.shows_pill() and not tab.label.visible, "fold tab: folded with no glyph and no text is the handle")
	tab.pill_text = "3"
	check(tab.shows_pill() and tab.label.visible and tab.face_rect() == Rect2(0, 8, 96, 32) and tab.get_theme_stylebox(&"normal") != calm,
		"fold tab: with no glyph, a text that turns the handle into the pill restyles (%s)" % tab.face_rect())
	tab.icon_name = GoIconSet.USERS
	await frames(1)

	# Code sets `folded` silently; toggle() flips and tells.
	tab.folded = false
	tab.folded = true
	check(changes.size() == 1, "fold tab: setting folded from code emits nothing")
	tab.toggle()
	check(changes == [true, false] and not tab.folded, "fold tab: toggle() flips and emits fold_changed(false)")
	tab.folded = true

	# Locked: a press says so and stays folded.
	tab.locked = true
	tab.pressed.emit()
	check(refusals[0] == 1 and tab.folded and changes.size() == 2, "fold tab: a locked press emits locked_pressed and stays folded")
	tab.locked = false

	# The chevron per side, both states.
	var expected := {SIDE_LEFT: [GoIconSet.CHEVRON_LEFT, GoIconSet.CHEVRON_RIGHT],
		SIDE_RIGHT: [GoIconSet.CHEVRON_RIGHT, GoIconSet.CHEVRON_LEFT],
		SIDE_TOP: [GoIconSet.CHEVRON_UP, GoIconSet.CHEVRON_DOWN],
		SIDE_BOTTOM: [GoIconSet.CHEVRON_DOWN, GoIconSet.CHEVRON_UP]}
	for edge: int in expected:
		tab.side = edge
		for state in [false, true]:
			tab.folded = state
			check(tab.chevron_name() == expected[edge][int(state)],
				"fold tab: side %d, folded %s points %s (%s)" % [edge, state, expected[edge][int(state)], tab.chevron_name()])
	tab.side = SIDE_RIGHT
	tab.folded = true
	names.clear()
	for child in tab.row.get_children(): names.append(String(child.name))
	check(names == ["Chevron", "Text", "Glyph"], "fold tab: on the right side the order mirrors (%s)" % [names])
	tab.folded = false
	tab.size = Vector2(48, 48)
	await frames(1)
	check(tab.face_rect().position.x == 32.0, "fold tab: a right-side handle hugs the right edge (%s)" % tab.face_rect())
	tab.tab_align = SIDE_LEFT
	check(tab.face_rect().position == Vector2(0, 6), "fold tab: tab_align moves the handle to the chosen edge (%s)" % tab.face_rect())
	tab.side = SIDE_TOP
	tab.tab_align = SIDE_BOTTOM
	tab.tab_face = Vector2(36, 16)
	check(tab.face_rect() == Rect2(6, 32, 36, 16), "fold tab: tab_align BOTTOM hugs the bottom edge, centred across (%s)" % tab.face_rect())
	tab.tab_align = -1
	check(tab.face_rect().position.y == 0.0, "fold tab: tab_align -1 follows side (top)")
	tab.side = SIDE_LEFT
	tab.tab_face = Vector2(34, 34)
	tab.tab_centered = true
	check(tab.face_rect() == Rect2(7, 7, 34, 34), "fold tab: a standalone handle centres its small face in the full target")
	check(tab.touch_hit(Vector2(0.5, 0.5)) and tab.touch_hit(Vector2(47.5, 47.5))
		and not tab.touch_hit(Vector2(48.5, 24)), "fold tab: centring the face preserves the 48dp raw touch box")
	tab.folded = true
	check(tab.face_rect() == Rect2(0, 8, 48, 32), "fold tab: centring the handle leaves the folded pill unchanged")
	tab.folded = false
	tab.tab_centered = false
	tab.tab_face = Vector2(16, 36)
	check(tab.face_rect() == Rect2(0, 6, 16, 36), "fold tab: disabling centring restores its panel-edge handle")

	# Folded with neither glyph nor text: the handle with the chevron turned back.
	tab.icon_name = &""
	tab.pill_text = ""
	tab.folded = true
	check(not tab.shows_pill() and tab.face_rect() == Rect2(0, 6, 16, 36) and tab.chevron_name() == GoIconSet.CHEVRON_RIGHT,
		"fold tab: folded with nothing to keep shows the handle, chevron turned back")
	tab.icon_name = GoIconSet.HEART

	# The gauge: drawn only for meter >= 0, inside the pill's bottom.
	tab.size = Vector2(96, 48)
	await frames(1)
	check(tab.meter_rect() == Rect2(), "fold tab: meter < 0 draws no gauge")
	tab.meter = 0.5
	var track := tab.meter_rect()
	var pill := tab.face_rect()
	check(track.size.x > 0.0 and pill.encloses(track) and track.end.y < pill.end.y and track.position.y > pill.get_center().y,
		"fold tab: meter 0.5 draws a gauge along the inside bottom of the pill (%s in %s)" % [track, pill])
	tab.folded = false
	check(tab.meter_rect() == Rect2(), "fold tab: no gauge on the unfolded handle")
	tab.folded = true
	tab.meter = -1.0

	# Touch: a 30-wide node takes presses out to the 48 touch floor, not past it.
	tab.size = Vector2(30, 30)
	await frames(1)
	var reach := (GoUi.touch_size() - 30.0) * 0.5
	check(reach > 0.0 and tab._has_point(Vector2(-reach + 0.5, 15)) and tab._has_point(Vector2(30 + reach - 0.5, 15)),
		"fold tab: a 30dp node takes presses across a %sdp box" % GoUi.touch_size())
	check(not tab._has_point(Vector2(-reach - 1.0, 15)), "fold tab: nothing beyond the touch floor")
	var before := changes.size()
	await _fold_click(tab.get_global_rect().position + Vector2(-reach + 1.0, 15))
	check(changes.size() == before + 1, "fold tab: a real click in the widened slack presses it")

	# Ellipsis: a long text never makes the pill wider than its box.
	tab.size = Vector2(96, 48)
	tab.folded = true
	tab.pill_text = "A very long text that cannot fit"
	await frames(2)
	var full := tab.label.get_theme_font(&"font").get_string_size(tab.pill_text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		tab.label.get_theme_font_size(&"font_size")).x
	check(tab.size.x == 96.0 and tab.row.get_rect().end.x <= tab.size.x and tab.label.get_rect().end.x <= tab.row.size.x
		and tab.label.size.x < full and tab.label.text_overrun_behavior == TextServer.OVERRUN_TRIM_ELLIPSIS,
		"fold tab: a long pill_text is cut with an ellipsis inside the box (label %.0f of %.0f)" % [tab.label.size.x, full])
	check(tab.label.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED and tab.label.text_direction == Control.TEXT_DIRECTION_LTR,
		"fold tab: pill_text is drawn as is, left to right")
	tab.pill_text = "3"

	# Tooltips and the screen-reader name follow the state.
	tab.tooltip_fold_name = &"Hide the party"
	tab.tooltip_unfold_name = &"Show the party"
	tab.tooltip_locked_name = &"No room here"
	tab.folded = false
	check(tab.tooltip_text == "Hide the party" and tab.accessibility_name == "Hide the party",
		"fold tab: unfolded, the tooltip and name say fold (%s / %s)" % [tab.tooltip_text, tab.accessibility_name])
	tab.folded = true
	check(tab.tooltip_text == "Show the party" and tab.accessibility_name == "Show the party 3",
		"fold tab: folded, they say unfold and the pill's text (%s / %s)" % [tab.tooltip_text, tab.accessibility_name])
	tab.locked = true
	check(tab.tooltip_text == "No room here", "fold tab: locked, the locked tooltip")
	tab.locked = false
	tab.tooltip_unfold_name = &""
	check(tab.tooltip_text == "", "fold tab: an empty name is no tooltip")

	# Keyboard: Tab-reachable under the default look; ui_accept toggles the focused tab.
	check(tab.focus_mode == Control.FOCUS_ALL, "fold tab: focus_mode ALL under the default look")
	tab.grab_focus()
	await frames(1)
	before = changes.size()
	for down in [true, false]:
		var accept := InputEventAction.new()
		accept.action = &"ui_accept"
		accept.pressed = down
		root.push_input(accept)
	await frames(1)
	check(tab.has_focus() and changes.size() == before + 1 and changes.back() == tab.folded,
		"fold tab: ui_accept on the focused tab toggles it (%s)" % [changes])

	# The fade: instant under reduce_motion, a ≤150 ms tween otherwise.
	var panel := ColorRect.new()
	holder.add_child(panel)
	panel.modulate.a = 0.3
	check(GoFoldTab.fade_in(panel) == null and panel.modulate.a == 1.0, "fold tab: fade_in under reduce_motion is instant")
	GoUi.config.reduce_motion = false
	var tween := GoFoldTab.fade_in(panel)
	check(tween != null and panel.modulate.a == 0.0 and GoFoldTab.FADE_SECONDS <= 0.15, "fold tab: fade_in starts a short fade")
	var outside := ColorRect.new()
	check(GoFoldTab.fade_in(outside) == null and outside.modulate.a == 1.0, "fold tab: out of the tree, fade_in is instant")
	outside.free()
	await create_timer(GoFoldTab.FADE_SECONDS + 0.1).timeout
	check(panel.modulate.a == 1.0, "fold tab: the fade ends opaque")
	GoUi.config.reduce_motion = true

	holder.queue_free()
	await frames(1)
	await _fold_touch_peers()
	section("fold tab")


## Packed tabs keep the target floor while dividing overlapping touch by their visible faces.
func _fold_touch_peers() -> void:
	var holder := Control.new()
	holder.position = Vector2(10, 10)
	holder.scale = Vector2(1.25, 1.25)
	root.add_child(holder)
	var a := GoFoldTab.new()
	var b := GoFoldTab.new()
	for tab: GoFoldTab in [a, b]:
		tab.tab_face = Vector2(34, 34)
		tab.tab_align = SIDE_TOP
		holder.add_child(tab)
		tab.size = Vector2(48, 48)
	a.position = Vector2(20, 20)
	b.position = Vector2(60, 20)
	a.touch_peers = [b]
	b.touch_peers = [a]
	await frames(2)
	for x: float in [61.0, 63.0, 64.0, 65.0, 67.0]:
		var point := Vector2(x, 37)
		var hit_a := a._has_point(point - a.position)
		var hit_b := b._has_point(point - b.position)
		check(int(hit_a) + int(hit_b) == 1, "fold peers: one owner across the shared band at %.0f" % x)
		if x < 64.0: check(hit_a, "fold peers: left face owns the left half")
		if x > 64.0: check(hit_b, "fold peers: right face owns the right half")
	check(a.touch_hit(Vector2(47, 17)) and b.touch_hit(Vector2(1, 17)), "fold peers: raw shapes retain their whole target")
	check(not a._has_point(Vector2(49, 17)), "fold peers: arbitration never grows the raw target")
	b.visible = false
	check(a._has_point(Vector2(47, 17)), "fold peers: a hidden neighbour cannot take a touch")
	b.visible = true
	b.position.x = 100.0
	b.tab_face = Vector2(500, 500)
	check(a._has_point(Vector2(47, 17)), "fold peers: a peer that does not hold the point cannot take it")
	var calls := [0]
	a.touch_owner = func(control: Control, local: Vector2, peers: Array[Control]) -> bool:
		calls[0] += 1
		return control == a and local.x < 24.0 and peers.has(b)
	check(a._has_point(Vector2(8, 17)) and not a._has_point(Vector2(40, 17)) and calls[0] == 2,
		"fold peers: optional host arbitration receives control, local point and peers")
	a.touch_owner = Callable()
	a.touch_peers.clear()
	check(a._has_point(Vector2(47, 17)), "fold peers: clearing peers restores the full raw target")
	holder.queue_free()
	await frames(1)


## A left click (down and up) at [param point] in the screen's coordinates.
func _fold_click(point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = point
		event.global_position = point
		root.push_input(event, true)
		await frames(1)
