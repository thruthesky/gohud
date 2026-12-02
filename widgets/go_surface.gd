## 🪟 **The shell of a floating window.** Popups, sheets and dropdowns all use this one node.
##
## Safe area, virtual keyboard, pinned header/footer, scrolling body, topmost-window test, focus restore,
## back-navigation ownership and drag-to-resize are all handled in one place.
##
## ```gdscript
## var surface := GoSurface.new()
## surface.set_title("Settings")
## surface.body.add_child(GoStyle.label("Content"))
## surface.close_requested.connect(surface.queue_free)
## canvas_layer.add_child(surface)
## ```
##
## ## Three placements
## | `placement` | Looks like | Used for |
## |---|---|---|
## | `CENTER` | A card in the middle of the screen | Confirmations, settings |
## | `BOTTOM` | A sheet that rises from the bottom | Lists, management pages |
## | `ANCHOR` | A card attached beside a given control | Dropdowns, context menus |
##
## ## 🛑 This node never dismisses itself
## Taking `close_requested` and hiding or freeing the node is up to the **screen that owns it**. The shell
## cannot know why the window is closing (save and close vs. discard and close).
@tool
class_name GoSurface
extends Control

signal close_requested
signal back_requested
## The resize handle was dragged — once per frame, after the card has the height [param ratio] describes.
signal height_changed(ratio: float)

enum Placement { CENTER, BOTTOM, ANCHOR }
## What the head's corner holds: what the look says (`GoSkin.window_corner()` — the close button, or under arcade_light
## the game's magnet), the close button, a picture (`corner_art`, or the look's), or nothing. Without a close button
## Escape and Back still close the window.
enum HeadCorner { LOOK, CLOSE, ART, NONE }
## Which edge of its anchor an `ANCHOR` card lines up with (`anchor_align`).
enum AnchorAlign { AUTO, START, END }
## How a card too big for the screen stays on it (`fit_mode`): its body scrolls, or the whole card shrinks.
enum FitMode { SCROLL, SCALE }

## Preferred plain-title line budget while fitting its font. At the floor, all remaining lines stay visible.
const TITLE_FIT_LINES := 2

## How many surfaces are open right now. Used to decide whether to pause game input.
static var _open_count := 0
## Is nobody steering the menus by keyboard or gamepad right now (last input a pointer, or a game key — `_track_device`)?
## 🛑 A window opened then gets **no focus ring** — when a menu was merely opened by touch and only the close button
##    glows, it reads as "press here".
static var _pointer_navigation := true

## Windows that are not surfaces but take the screen the same way while they are open — a `GoDrawer` and its scrim —
## counted apart (`hold_open`), so `is_any_open()` sees them too.
static var _held_count := 0

## Is any window open at all — a surface or a held window (a drawer)? The question "pause the game's input, let a coach
## mark wait" asks this.
## 🛑 Until 2026-10-16 only surfaces counted: with a drawer open, a game's WASD still walked the hero behind it, a coach
##    mark kept pointing over it, and its Escape ended the tour instead of closing the drawer.
static func is_any_open() -> bool:
	return _open_count > 0 or _held_count > 0


## Is a SURFACE open (drawers left out)? A drawer asks this before it takes Escape / back — a surface over it goes first.
static func is_any_surface_open() -> bool:
	return _open_count > 0


## How many surfaces are open now (drawers left out). A drawer that hands the screen to a window opened over it
## (`GoDrawer.close_when_surface_opens`) compares it with the count when it opened.
static func open_surface_count() -> int:
	return _open_count


## How many held windows are open (drawers — `hold_open`). A window that stepped aside for another (`GoPage.hand_over`)
## gives up its way back when this rises: the player opened a launcher, so the path it came by is gone.
static func held_count() -> int:
	return _held_count


## Is a held window open (a `GoDrawer` — `hold_open`)? Unlike a surface, a held window has no "lets play go on" variant:
## a game asking "does a window take the screen away" counts it as blocking whatever surfaces are up.
static func is_any_held_open() -> bool:
	return _held_count > 0


## A window that is not a surface takes (`on`) or gives back (`not on`) its place in `is_any_open()` — call it once on open
## and once on close, from `_exit_tree` too (the back-gesture rule, `GoBackPolicy`).
static func hold_open(on: bool) -> void:
	_held_count = maxi(0, _held_count + (1 if on else -1))


## Surfaces that stepped aside for a window they opened and come back when it closes (`GoPage.hand_over`) — hidden, so
## not in `open_surface_count()`, but still on the player's path back.
static var _aside_count := 0


## A surface steps aside (`on`) or comes back / gives up (`not on`) — once each, like `hold_open`.
static func set_aside(on: bool) -> void:
	_aside_count = maxi(0, _aside_count + (1 if on else -1))


## How many windows are on the player's path right now: the open surfaces plus those that stepped aside for a window
## they opened. 🔑 A launcher handing the screen to a window (`GoPage.hand_over`, `GoDrawer.hand_over`) waits for this to
## drop back to its value before the hand-over — a window that itself handed over to a third one still counts, so the
## first launcher never comes back while the chain it started is still up.
static func path_count() -> int:
	return _open_count + _aside_count


## How many closes the player has asked for — the close button, the close key, Escape and the back gesture when they
## close, a scrim tap, a voice "close" (`request_close` counts each one it lets through). 🔑 A launcher standing aside
## (`hand_over`) comes back only when the windows it stood aside for were closed **by the player**: a window that closed
## itself — its job done (a teleport made, a form sent) — leaves the player where that job put them, never with the
## launcher popping back over it.
static func close_requests() -> int:
	return _close_requests


static var _close_requests := 0


## Bumped by every surface the moment it opens (it becomes visible in the tree — the window's own open, not a frame
## count). 🔑 A launcher handing the screen over (`GoPage.hand_over`, `GoDrawer.hand_over`) waits for it to move — for as
## long as its wait allows — so a window that opens a few frames late (after a deferred call or a cached load) still
## takes the screen in one transition.
static func open_serial() -> int:
	return _open_serial


## The surface that opened last (`open_serial`), or null once it is gone — the window a launcher handed the screen to.
static func last_opened() -> GoSurface:
	return _last_opened.get_ref() as GoSurface if _last_opened != null else null


static var _open_serial := 0
static var _last_opened: WeakRef = null

## How long a launcher's hand-over (`GoPage.hand_over`, `GoDrawer.hand_over`) waits, at most, for the window its action
## opens (`open_serial` — caught in the frame that window opens). Half a second covers a window that opens after a
## deferred call or a cached load; a window that waits on the network should open first and show its loading state —
## past the wait a page simply stays and a drawer closes.
const HAND_OVER_SECONDS := 0.5


# ── Placement ──────────────────────────────────────────────────────────

## 🔑 Every layout input below is a setter that marks the layout dirty **only when the value really changes** — a
##    `fit_content` surface re-measures on the next frame instead of every frame (see `_process`). Assigning a field
##    directly (`surface.height_ratio = 0.9`) therefore still takes effect without calling `relayout()` by hand.
var placement := Placement.CENTER:
	set(value):
		if placement == value: return
		placement = value
		_layout_dirty = true
var max_width := 0.0:            ## 0 means `GoConfig.surface_max_width`
	set(value):
		if max_width == value: return
		max_width = value
		_layout_dirty = true
var max_height := 0.0:           ## 0 means `GoConfig.surface_max_height`
	set(value):
		if max_height == value: return
		max_height = value
		_layout_dirty = true
var height_ratio := 0.0:         ## 0 means `GoConfig.surface_height_ratio`
	set(value):
		if height_ratio == value: return
		height_ratio = value
		_layout_dirty = true
## 🔑 **This surface's ceiling on `height_ratio`.** 0 means `GoConfig.surface_max_height_ratio` (0.72).
## 🛑 Without it a `height_ratio` above the global ceiling is cut back to it — ask for 0.86 and get 0.72. That ceiling
##    exists so a window still reads as floating over the game; raise it here for the one surface that needs the room
##    (an inventory grid, a long list) instead of for every surface in `GoConfig`. A debug build warns once when a
##    requested ratio is cut.
var max_height_ratio := 0.0:
	set(value):
		if max_height_ratio == value: return
		max_height_ratio = value
		_layout_dirty = true
## Short content makes a short card. Turn it off to always take up `height_ratio`.
var fit_content := true:
	set(value):
		if fit_content == value: return
		fit_content = value
		_layout_dirty = true
## Drops padding and text one step on narrow screens.
var compact := false:
	set(value):
		if compact == value: return
		compact = value
		_layout_dirty = true
## Can pressing the backdrop close it? Defaults to the config value.
var dismiss_on_scrim := false
## Make the scrim transparent — for a dropdown over the game screen, where what is behind must stay visible.
var scrim_transparent := false
## 🎨 Paints the plate behind the title its own colour — the red ribbon of a GAME OVER window, the gold one of a win.
## Transparent: the look's plate as it is. Only a code-drawn plate takes a paint — arcade and arcade_dark's
## `GoStyleBoxArcade`, moved until the white, ink-outlined title reads on it (`GoStyleBoxArcade.fit`). 🛑 arcade_light's
## ribbon is a painted sprite and ignores it, as does a look without a plate: there, pick the plate with
## `title_variation`.
##
## ```gdscript
## surface.title_paint = GoUi.color(GoTheme.DANGER_FILL)   # a red ribbon: you were knocked out (arcade, arcade_dark)
## ```
var title_paint := Color.TRANSPARENT:
	set(value):
		title_paint = value
		if is_instance_valid(title_label) and is_instance_valid(close_button): _dress_chrome()
## 🎀 The theme variation the title plate wears instead of the look's (`GoSkin.title_plate_box()`) — arcade_light's
## `&"GoRibbonRed"`, the game's red GAME OVER ribbon (`RibbonRed`), with the gold one's height, rise, bleed and
## corner art. Empty, or a variation the theme does not define: the look's plate.
##
## ```gdscript
## surface.title_variation = &"GoRibbonRed"                 # arcade_light: the game's red ribbon…
## surface.title_glyph = GoUi.icons().texture(GoIconSet.SKULL)   # …with the skull on it
## ```
var title_variation: StringName = &"":
	set(value):
		if title_variation == value: return
		title_variation = value
		if is_instance_valid(title_label) and is_instance_valid(close_button): _dress_chrome()
## A centred title plate of this natural width (dp). 0 fills the header, as usual. A long translation can widen it.
var title_width := 0.0:
	set(value):
		title_width = maxf(0.0, value)
		if not is_instance_valid(title_label): return
		title_label.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER if title_width > 0.0 else Control.SIZE_EXPAND_FILL
		_fit_title.call_deferred()
## True while the plain title tries its sizes (`_fit_title_size`) — the `resized` they raise must not start it over.
var _sizing_title := false
## The title's starting font size; 0 uses the look's. It still shrinks to the configured fit floor.
var title_font_size := 0:
	set(value):
		title_font_size = maxi(0, value)
		if is_instance_valid(title_label) and is_instance_valid(close_button): _dress_chrome()
## The natural title plate height (dp); 0 uses the look's height.
var title_height := 0.0:
	set(value):
		title_height = maxf(0.0, value)
		if is_instance_valid(title_label) and is_instance_valid(close_button): _dress_chrome()
## 🏷 A glyph left of the title (a trophy, the pause bars) — glyph and title stand centred together on the plate.
## Drawn in the title's colour (white glyphs read as drawn on the arcade ribbon). Null: the title alone.
var title_glyph: Texture2D:
	set(value):
		title_glyph = value
		if is_instance_valid(title_label) and is_instance_valid(close_button): _dress_chrome()
## The glyph's side (dp). 0: in step with the title — 26/34 of its font size, as on the game's ribbon.
var corner := HeadCorner.LOOK:
	set(value):
		corner = value
		if is_inside_tree(): _dress_corner()
## The picture an `ART` corner shows — null: the look's (`GoSkin.window_corner_art()`).
var corner_art: Texture2D:
	set(value):
		corner_art = value
		if is_inside_tree(): _dress_corner()
## Which end of the head the corner art sits on — mirrored on the right, like the game's `RibbonHeader`.
var corner_on_left := true:
	set(value):
		corner_on_left = value
		if is_inside_tree(): _place_corner()
## ✖ **A close key beside the corner art** (off by default: a window is what it always was). On, a round close key
## stands in the head's **other** corner while the art stays — on the right while `corner_on_left` (the default), on
## the left when the art is on the right; like the art, it does not mirror for a right-to-left language. It hangs past
## the card's corner the way the art does (`GoSkin.window_close_key_rect()`), drawn with the plate, so the title and
## the layout do not move for it, and it scales with the card under a `SCALE` fit (`fit_overhang()` keeps it on the
## screen). A press calls `request_close()` (`close_requested`); `close_enabled` off disables it. It shows only while
## the corner holds art (`corner_now()` is `ART`) — a `CLOSE` corner has its close button already, `NONE` nothing.
## The look dresses it as it dresses `close_button` (`GoSkin.dress_close_button`: a red key in arcade_light).
## ```gdscript
## dialog.show_close_key = true   # the magnet on the left, a close key on the right
## ```
var show_close_key := false:
	set(value):
		if show_close_key == value: return
		show_close_key = value
		if is_inside_tree(): _dress_corner()
## ✖ **A big close key on the card's own corner** (off by default: a window is what it always was). On, `corner_close`
## — the same key the close button and `show_close_key` show, dressed by the look (`GoSkin.dress_close_button`: the
## painted red disc in arcade_light), `corner_close_size` dp across — is centred on the card's top-right corner,
## nudged `CORNER_CLOSE_NUDGE` inward, so about half of it hangs past the card. It lives on the card outside its clip
## and its layout: it moves and scales with the card (a `SCALE` fit reserves its reach, `fit_overhang()`), and the
## card, title and body do not move for it. A press calls `request_close()` (`close_requested`), as the close button
## does; `close_enabled` off disables it. While it shows, the head's close button and the ribbon-end key
## (`show_close_key`) stay hidden — one close key per window. It stays on the right in a right-to-left language, as
## the ribbon-end key does.
## ```gdscript
## board.show_corner_close = true     # a 72 dp red key on the card's top-right corner
## board.corner_close_size = 64.0     # a little smaller
## ```
@export var show_corner_close := false:
	set(value):
		if show_corner_close == value: return
		show_corner_close = value
		if is_inside_tree():
			_dress_corner()
			relayout()
## The corner close key's side (dp, at scale 1). Its glyph follows the look's ratio for the size.
@export var corner_close_size := 72.0:
	set(value):
		value = maxf(8.0, value)
		if is_equal_approx(corner_close_size, value): return
		corner_close_size = value
		_dress_corner_close()
		if is_inside_tree() and show_corner_close: relayout()
## How far the corner close key's centre sits inside the card's top-right corner (dp, at scale 1).
const CORNER_CLOSE_NUDGE := Vector2(-6.0, 6.0)
var title_glyph_size := 0:
	set(value):
		title_glyph_size = value
		if is_instance_valid(title_label) and is_instance_valid(close_button): _dress_chrome()
## The space between the glyph and the title (dp).
const TITLE_GLYPH_GAP := 10.0
## 🌤 An **opaque** window: a solid colour (`GoSkin.opaque_backdrop_color` — the game's sky in arcade_light) under it
## instead of the see-through veil — for a window opened where the world behind is not drawn (a menu at boot).
var opaque := false:
	set(value):
		opaque = value
		_dress_scrim()
## 🪟 **Opacity of the card background** (0.0~1.0) — for this one window only. Negative means the value the theme
## and config decide (`GoUi.surface_alpha(GoTheme.BOX_PANEL)` · 80% in the default theme).
##
## ```gdscript
## surface.alpha = 0.6    # 60% for this window only — a confirmation where the fight behind must show
## surface.alpha = 1.0    # fully opaque for this window only — a window for reading long text
## ```
##
## 🛑 **Only the card background** thins out. Title, body, buttons and icons stay crisp — if the content faded too,
##    the window would be unreadable, and that is not a transparent window but a broken one (use `modulate` for that).
## 🛑 The scrim (the veil behind) is separate — it is decided by the theme's `scrim` color and `scrim_transparent`.
var alpha := -1.0:
	set(value):
		alpha = value
		_restyle()
## 🫥 **A card with no face** — no fill, no border, no shadow: the content stands straight on whatever is behind the
## window (a full-screen page over a painted backdrop the host draws itself). Kept through every restyle (a look or
## language change, an `alpha` assignment), so the face never comes back by itself. The veil behind follows
## `scrim_transparent` / `opaque` as usual. Off: the look's card as before.
var bare_card := false:
	set(value):
		bare_card = value
		_restyle()
## Fade the card in when it opens.
var fade_in := false
## Can the height be changed by dragging (sheets)?
var resizable := false
var show_header := true
var scroll_body := true
var close_enabled := true
## ⬅️ **Escape and back go back before they close.** While the back button shows (`set_back`), Escape, the Android back
## gesture and `request_back()` press it instead of closing the window — a window with screens inside it (`GoPage`'s
## sub-pages) steps back one level, and closes only from its first screen. The close button still closes. Off by default:
## a sheet with a back button closes on Escape as before.
var back_before_close := false
## 🔔 Say `GoFeedback.opened()` each time the window shows (enters the tree visible, or it or a parent turns visible).
## Off by default: `GoSheet`, `GoPopover` and `GoDialogs` say their own; turn it on for a window the game shows itself.
var open_feedback := false
## 🔔 Say `GoFeedback.closed()` when the player asks to close it (`request_close()`: the close button, the close key,
## a tap on the scrim, Escape / Back). Off for a host that says its own (`GoSheet.close()`, `GoCombobox`'s pick).
var close_feedback := true
## Control to focus when opened. Without one, pointer input leaves focus nowhere.
var initial_focus: Control

## ANCHOR placement — attaches right below this control (above it when there is no room).
var anchor_control: Control:
	set(value):
		if anchor_control == value: return
		anchor_control = value
		_layout_dirty = true
var anchor_width := 320.0:
	set(value):
		if anchor_width == value: return
		anchor_width = value
		_layout_dirty = true
var anchor_min_width := 210.0:
	set(value):
		if anchor_min_width == value: return
		anchor_min_width = value
		_layout_dirty = true
var anchor_max_height := 520.0:
	set(value):
		if anchor_max_height == value: return
		anchor_max_height = value
		_layout_dirty = true
## Which edge of the anchor the card lines up with: `AUTO` (today's: its start edge when the card fits beside it,
## else the roomier side), `START` (start edges together) or `END` (end edges together — the game's top-bar cards,
## their right edge on the key's). Mirrored in a right-to-left layout. Under `SCALE`, `AUTO` takes the end on the side
## of the screen the anchor is on.
var anchor_align := AnchorAlign.AUTO:
	set(value):
		if anchor_align == value: return
		anchor_align = value
		_layout_dirty = true
## Between the anchor and the card (dp) — the game's top-bar cards hang 10 under their key (`Cfg.Menu.GAP`).
var anchor_gap := 7.0:
	set(value):
		if anchor_gap == value: return
		anchor_gap = value
		_layout_dirty = true
## How far an anchored card keeps off the safe area's edge (dp) — the game's cards keep none.
var anchor_edge := 8.0:
	set(value):
		if anchor_edge == value: return
		anchor_edge = value
		_layout_dirty = true
## 👆 Taps on the anchor go **through** the outside-tap layer to the anchor, so the key that opened the card closes it
## when pressed again (the game's top bar: its card's layer sits under the bar). Off: the layer covers the anchor too,
## and a tap there closes the card as any outside tap does.
var pass_anchor_taps := false
## More controls whose taps go through the outside-tap layer (the rest of a top bar: the next key opens its own card).
var tap_through: Array[Control] = []

## How a card too big for the screen is kept on it. `SCROLL` (the default): the card is cut to the screen and its body
## scrolls. `SCALE`: Magnet Mayhem's `FitBox` — the whole card shrinks by `scale` (never above 1) until it and what it
## draws past its edges (the ribbon, the corner art: `GoRibbonHeader.card_overhang()`) fit the safe area less
## `GoSkin.window_fit_pad()`; below the fit floor (`GoConfig.fit_min_scale`) the body's scroll (or `fit_flex`) gives up
## height first, down to `GoSkin.window_flex_min_height()`. A centred window keeps the look's width (`max_width`)
## whatever the screen. An `ANCHOR` card under `SCALE` is the game's top-bar card: its natural size, shrunk to the
## safe area but no lower than the fit floor, never opening upward — moved up when it would run past the bottom.
## 🛑 A `BOTTOM` sheet ignores it.
var fit_mode := FitMode.SCROLL:
	set(value):
		if fit_mode == value: return
		fit_mode = value
		_layout_dirty = true
		if title_label != null: _fit_title.call_deferred()
## `SCALE`: the list that scrolls rather than shrink the card below the fit floor — a ScrollContainer in the body
## (`GoFitBox.new_flex()`), its one child the content. Null: the body's own scroll, so the whole body scrolls.
var fit_flex: ScrollContainer:
	set(value):
		if fit_flex == value: return
		_watch_flex(false)
		fit_flex = value
		_watch_flex(true)
		_layout_dirty = true
## `SCALE`: the most height (dp before scaling) requested by [member fit_flex], even when its content is longer.
## 0 leaves it unlimited. A leaderboard can show a balanced window while its growing list scrolls inside it.
var fit_flex_max_height := 0.0:
	set(value):
		value = maxf(0.0, value)
		if is_equal_approx(fit_flex_max_height, value): return
		fit_flex_max_height = value
		_layout_dirty = true
## 📏 `SCALE`, centred: the least share of the safe area (0–1) the window covers. Smaller, the whole card grows past its
## own size (a scale above 1) until it and its overhang reach the share across or down, whichever comes first, as far
## as the screen holds it. 0: it never grows (the game's `FitBox`).
## ```gdscript
## lobby.fit_screen_share = 0.7   # the room window takes at least 70% of the screen
## ```
var fit_screen_share := 0.0:
	set(value):
		if is_equal_approx(fit_screen_share, value): return
		fit_screen_share = value
		_layout_dirty = true
## 📏 `SCALE`, centred: the least card height (dp) the fit measures. A taller card shrinks as it always does; a shorter
## one keeps its own height but takes the scale a card this tall gets, so a family of windows given the same value
## (their tallest's height) shows at one scale — one width on screen — on any screen that has to shrink the tallest.
## 0: each card is measured at its own height.
## ```gdscript
## for w in [confirm, bought, notice]: w.fit_min_height = 420.0   # the tallest of them
## ```
var fit_min_height := 0.0:
	set(value):
		value = maxf(0.0, value)
		if is_equal_approx(fit_min_height, value): return
		fit_min_height = value
		_layout_dirty = true
## The scale the card got from a `SCALE` fit (1: its own size).
var fit_scale := 1.0
## 🎬 **The card's entrance pose under a `SCALE` fit** — a reveal's spring-in or a jolt (`GoReveal.enter`,
## `GoRevealFx.shake`) moves the placed card by this, about its centre, on top of the fit: `pose_scale` times the fit's
## scale, `pose_turn` radians, `pose_offset` dp (at scale 1). A relayout while it plays keeps it (the new place with
## the same pose); all three at rest (1, 0, zero) leave the card exactly where the fit put it. A caller that places the card
## itself (`GoFitBox.place(card, …)`) calls `repose()` after.
var pose_scale := 1.0:
	set(value):
		pose_scale = value
		_apply_pose()
var pose_turn := 0.0:
	set(value):
		pose_turn = value
		_apply_pose()
var pose_offset := Vector2.ZERO:
	set(value):
		pose_offset = value
		_apply_pose()
var _pose_base_position := Vector2.ZERO
var _pose_base_scale := Vector2.ONE
var _pose_placed := false
## 📏 Canvas units kept clear at the bottom of the safe area — a host's docked strip the window must not cover (an
## anchored ad banner, a bar it draws itself). A centred or anchored window lays out above it; under `SCALE` its list
## gives up height first, so read `fit_scale` after a `relayout()` to know whether the card still reads well. 0: the
## whole safe area. 🛑 A `BOTTOM` sheet ignores it.
## ```gdscript
## board.bottom_reserve = banner_height + gap
## board.relayout()
## if board.fit_scale < GoUi.config.fit_min_scale: board.bottom_reserve = 0.0   # no room: give it back
## ```
var bottom_reserve := 0.0:
	set(value):
		value = maxf(0.0, value)
		if is_equal_approx(bottom_reserve, value): return
		bottom_reserve = value
		_layout_dirty = true

# ── Children ───────────────────────────────────────────────────────────

var card: PanelContainer
var header: HBoxContainer
var title_label: Label
var close_button: GoIconButton
## The close key `show_close_key` shows — null until it is first shown. Built by `_make_close_button()` too.
var close_key: GoIconButton
## The big close key `show_corner_close` hangs on the card's top-right corner — null until it is first shown. Built by
## `_make_close_button()` too; an internal child of `card`, so the card's layout never sees it.
var corner_close: GoIconButton
## The bare control the corner close key hangs on (`_show_corner_close`).
var _corner_close_mount: Control
var back_button: Button
var scroll: GoScroll
## The scrolling body. Most content goes in here.
var body: VBoxContainer
## A **pinned row** below the header and above the body (a search field, say). Hidden by default.
## 🛑 Put here what must not scroll away — inside the body it gets pushed out of sight when the sheet shrinks.
var toolbar: VBoxContainer
## A **pinned footer row** (confirm, cancel). Hidden by default. Inside the body it scrolls off screen on long lists.
var footer: VBoxContainer
## A **pinned status row** between the body and the footer — the **one line that must not be missed**, like "Passwords do not match".
## Hidden by default; turn it on with `set_status_*()`.
## 🛑 Do not put this row in the body — when an error in a long form lands outside the scroll, the screen looks as if
##    **nothing happened at all**, and the user waits, wondering "why is it not working" (measured 2026-09-16, Laryen account linking).
var status: VBoxContainer
## The label of the pinned status row. 🛑 **Created on first use** — screens that never use it grow no extra node.
var status_label: Label

var _scrim: ColorRect
## A `SCALE` fit put a scale on the card — taken off again when the fit stops.
var _scaled := false
## The `fit_flex` content whose minimum size asks for a new fit.
var _flex_watched: Control
var _title_glyph_rect: TextureRect
var _corner_rect: TextureRect
## How far the title plate rises above the card now (0: it sits inside the card) — `GoSkin.title_plate_overhang`.
var _overhang := Vector2.ZERO
var _column: VBoxContainer
var _margin: MarginContainer
var _content_padding := 0
## Are we at dense density right now (a narrow screen, or content that overflows).
var _dense := false
var _active := false
var _previous_focus: WeakRef
var _dragging := false
var _touch_index := -1
var _keyboard_px := 0
## The control that had focus at the last relayout with the keyboard up (its instance id; 0 none).
var _keyboard_focus_id := 0
var _scrim_pressed := false
var _scrim_origin := Vector2.ZERO
var _holds_back := false
## A cut `height_ratio` has been reported (debug builds) — once per surface, since `relayout` runs again whenever content changes.
var _warned_height_cap := false
## Said once: the content was wider than the card could be (`_warn_too_wide`).
var _warned_width := false
## `free_width` per control (instance id), as last read at the normal padding.
var _free_widths := {}
## 🔑 Something the layout reads has changed since the last `relayout()` — a section's minimum size or visibility, or a
##    layout field above. A `fit_content` surface re-measures on the next frame **only then**.
## 🛑 It used to re-measure **every frame** while open: 50–220 µs a frame on a desktop CPU for the 23-row Laryen Guide
##    sheet, paid for as long as the sheet stayed open even when nobody touched it (fix/guide-sheet-lag, 2026-10-01).
var _layout_dirty := true
## A handle drag moved `height_ratio` this frame. Applied once in `_process` — a fast finger can deliver several drag
## events in one frame, and each used to run a full `relayout()`.
var _resize_pending := false
## `height_changed` owes a report — sent once per frame **after** the card took the new height, so a listener that reads
## `card.size` sees what is drawn (it used to be sent per drag event, before the resize was applied).
var _height_unreported := false
var _fade: Tween
var _runtime: Node


func _init() -> void:
	# The name is set in `_init` — setting it in `_ready` would overwrite a name the caller changed right after `new()`.
	name = "Surface"
	# 🛑 Config defaults are taken **here** — merging them in `_ready` as `dismiss_on_scrim or config` would let the
	#    config's `true` override an explicit `false` given right after `new()` (a trade sheet that must not close on a mistap).
	dismiss_on_scrim = GoUi.config.dismiss_on_scrim
	fade_in = GoUi.config.surface_fade_in
	_build()


## 🛑 Children are built **in `_init`** — calling `set_title()` or `body.add_child()` *before* the node is added to
##    the tree is perfectly natural usage, and building them in `_ready` leaves `title_label` still `null` at that
##    point, which dies with "Invalid assignment … on a base object of type 'Nil'" (measured 2026-09-12).
func _build() -> void:
	theme = GoUi.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Children scroll first. Unused wheel turns and trackpad gestures stop at this window's edge — they never leak through
	# to what is behind: not at the end of a list, not over the chrome, not when content is too short to scroll at all.
	GoScroll.contain(self)
	add_to_group(&"go_surfaces")

	var veil := Scrim.new()
	veil.surface = self
	_scrim = veil
	_scrim.name = "Scrim"
	_scrim.color = GoUi.color(GoTheme.SCRIM)
	_scrim.set_meta(&"go_scrim", true)   # a scrim says it is one (`GoStyle.style_scrim`)
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.gui_input.connect(_scrim_input)
	add_child(_scrim)

	card = PanelContainer.new()
	card.name = "Card"
	card.theme_type_variation = GoTheme.VAR_PANEL
	add_child(card)

	# 🛑 The content is clipped **one level in**, not on the card. A clip applies to the clipping item's own drawing
	#    too, so `card.clip_contents` cut the card's shadow off at its rectangle: no shadow outside the card, and a
	#    square dark patch in the four corners the rounded face leaves open (seen in the website shots, 2026-10-04).
	#    The padding fills the card, so the content is clipped where it always was.
	_margin = GoStyle.padding()
	_margin.clip_contents = true
	card.add_child(_margin)
	_column = GoStyle.column()
	_margin.add_child(_column)

	header = GoStyle.row()
	header.name = "Header"
	header.sort_children.connect(_seat_head_buttons)
	_column.add_child(header)

	back_button = GoStyle.button_key(GoUi.text_key(&"back"), func() -> void: back_requested.emit(), GoStyle.Tone.COMPACT)
	back_button.name = "BackButton"
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	# 🛑 Wrapping is turned off — wrapping drops the minimum **width** to nearly 0, and under `SHRINK_BEGIN` that
	#    minimum width becomes the real width. All that is left is the capsule, with the label clipped away entirely.
	back_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	back_button.set_meta(&"go_no_wrap", true)
	back_button.visible = false
	header.add_child(back_button)

	title_label = GoStyle.label("", GoTheme.ROLE_SUBTITLE)
	title_label.name = "Title"
	title_label.max_lines_visible = -1
	# Unlimited wrapped text needs its full natural height; an ellipsis setting would collapse that minimum.
	title_label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.resized.connect(func() -> void: _fit_title())
	header.add_child(title_label)

	close_button = _make_close_button()
	close_button.name = "CloseButton"
	close_button.visual_size = GoUi.config.close_button_visual
	close_button.icon_name = GoIconSet.CLOSE
	close_button.tooltip_text_name = &"close"
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.pressed.connect(request_close)
	header.add_child(close_button)

	toolbar = GoStyle.column()
	toolbar.name = "Toolbar"
	toolbar.visible = false
	_column.add_child(toolbar)

	body = GoStyle.column()
	body.name = "Body"
	_column.add_child(body)

	status = GoStyle.column(GoUi.metric(GoTheme.GAP_SMALL))
	# 🛑 Not a common name (`Status`) — when a host screen looks its own status row up by name, this one is found
	#    **first** and the wrong node comes back (that is how the Laryen profile screen test broke, 2026-09-16).
	status.name = "StatusLine"
	status.visible = false
	_column.add_child(status)

	footer = GoStyle.column()
	footer.name = "Footer"
	footer.visible = false
	_column.add_child(footer)

	# 🔑 What `_desired_height()` reads. The engine emits `minimum_size_changed` (deferred, and only when the value really
	#    changed) all the way up from a re-wrapped label, a row added or freed, or the scrollbar appearing — so these
	#    two signals per section are the whole list of "the content asks for a different height".
	for section: Control in [header, toolbar, body, status, footer]:
		section.minimum_size_changed.connect(_mark_layout_dirty)
		section.visibility_changed.connect(_mark_layout_dirty)


func _mark_layout_dirty() -> void:
	_layout_dirty = true


## Builds the close button. 🔑 A host that wants a `GoIconButton` subclass (its own art and size) overrides this in a
## subclass — the surface only uses the `GoIconButton` API.
func _make_close_button() -> GoIconButton:
	return GoIconButton.new()


## Builds the body scroll. 🔑 A host project that wants a `GoScroll` subclass (old type-hint compatibility, say) overrides
## this in a subclass — the surface only uses the `GoScroll` API.
func _make_scroll() -> GoScroll:
	return GoScroll.new()


## Clips the body's scroll only while its content overflows it (a scrollbar shows, or would with the bars hidden).
func _sync_body_clip() -> void:
	if scroll == null: return
	var need := body.get_combined_minimum_size()
	var clip := need.y > scroll.size.y + 0.5 or need.x > scroll.size.x + 0.5 \
			or scroll.get_v_scroll_bar().visible or scroll.get_h_scroll_bar().visible
	if scroll.clip_contents != clip: scroll.clip_contents = clip


func _ready() -> void:
	# Options that may have changed **between** `new()` and `add_child()` are applied here.
	_dress_scrim()
	header.visible = show_header
	if resizable: attach_resize_handle(title_label)
	if scroll_body and scroll == null:
		# 🛑 The scroll is inserted here — `use_panel_edge()` can only push the scrollbar out into the card padding once
		#    the parent is known. Children already placed in the body come along unchanged.
		var slot := body.get_index()
		scroll = _make_scroll()
		_column.add_child(scroll)
		_column.move_child(scroll, slot)
		body.reparent(scroll)
		scroll.use_panel_edge(GoUi.metric(GoTheme.PADDING))
		# 🔑 The scroll's edge is the section the column now holds: its scrollbar coming and going changes the card's
		#    width without the body's minimum changing (a row of fit keys narrowing under it left the card 18 dp wide).
		var edge := _column.get_child(slot) as Control
		if edge != null and edge != body and not edge.minimum_size_changed.is_connected(_mark_layout_dirty):
			edge.minimum_size_changed.connect(_mark_layout_dirty)
		# 🔑 The body clips only while it scrolls. A body that fits has nothing to clip, and the clip would cut a
		#    part's antialiased rim on a half pixel (the painted inset's top edge at 1.5x) the game's column never cuts.
		scroll.sort_children.connect(_sync_body_clip)
		_sync_body_clip()
	elif not scroll_body:
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL

	_runtime = GoUi.runtime()
	if _runtime != null:
		if _runtime.has_signal(&"keyboard_changed"): _runtime.keyboard_changed.connect(_on_keyboard)
		if _runtime.has_signal(&"breakpoint_changed"): _runtime.breakpoint_changed.connect(func(_bp) -> void: relayout())
		# A 180° turn moves the safe area with no resize; the window re-centres in what is usable now.
		if _runtime.has_signal(&"safe_area_changed"): _runtime.safe_area_changed.connect(func(_m) -> void: relayout())
	# 🛑 Window resizes only while this surface is in the tree: a surface held out of it (an outgoing scene between
	#    `change_scene_to_*` and its deletion, a page put aside) has a null viewport, and a typed call on it is a native crash
	#    in a release build. Re-entering catches up with any resize missed while out.
	get_viewport().size_changed.connect(relayout)
	tree_entered.connect(func() -> void:
		if not get_viewport().size_changed.is_connected(relayout): get_viewport().size_changed.connect(relayout)
		relayout())
	tree_exiting.connect(func() -> void:
		if get_viewport().size_changed.is_connected(relayout): get_viewport().size_changed.disconnect(relayout))
	get_viewport().gui_focus_changed.connect(_focus_changed)
	visibility_changed.connect(_sync_active)
	_restyle()
	relayout()
	_sync_active()


## Reapplies the card panel — this is where opacity is decided.
## 🛑 **Not called from `relayout`** (which re-runs whenever a fit-content window's content changes). It duplicates the stylebox, so it
##    costs more than a layout pass, and only needs doing on change — a config change, an `alpha` assignment, opening.
func _restyle() -> void:
	if card == null or not is_inside_tree(): return
	# The card the look frames a window with (`GoSkin.window_card_variation`: the painted card under arcade_light).
	var wear := GoUi.skin().window_card_variation()
	# How the look's sprites are sampled across the whole window (mipmapped under arcade_light, like the game's dialog).
	texture_filter = GoUi.skin().window_texture_filter()
	if card.theme_type_variation != wear:
		GoStyle.forget_face(card)
		card.theme_type_variation = wear
	if bare_card:
		GoStyle.bare_panel(card)
	else:
		GoStyle.fade_panel(card, alpha, &"panel", GoTheme.BOX_PANEL)
	_fit_scroll_frame()
	_dress_chrome()


## Tells the body scroll how far the card's frame reaches into the padding, so scrolled rows pass **under** the frame.
## The panel's own content margin already keeps the padding off the frame by that much.
func _fit_scroll_frame() -> void:
	if scroll == null or card == null: return
	var box := card.get_theme_stylebox(&"panel")
	var frame := Vector4.ZERO
	# 🔑 A look that pads the window with its card face (`GoSkin.window_padding` ≥ 0, the painted card) puts the content
	#    where the face's padding ends, as the game does — a painted 9-slice's edge is the slice, not the drawn rim, and
	#    clipping there pushed the body 14 dp down off the game's row.
	if box != null and GoUi.skin().window_padding() < 0:
		for side: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			frame[side] = maxf(0.0, GoSkin.frame_margin(box, side) - box.get_margin(side))
	scroll.set_panel_frame(frame)


## 🎀 The window's head in the look in force — a plate behind the title and the close button as the look dresses them
## (`GoSkin.title_plate_box`, `dress_close_button`). What an earlier look put on is lifted off first, so a look that
## has neither gets the plain head back. Only what this surface put on is taken off: a host's own title alignment stays.
func _dress_chrome() -> void:
	var skin := GoUi.skin()
	var plate := _variation_plate()
	if plate == null: plate = skin.title_plate_box()
	if plate is GoStyleBoxArcade and title_paint.a > 0.0:
		var painted := plate as GoStyleBoxArcade
		painted.paint(GoStyleBoxArcade.fit(Color(title_paint, 1.0), painted.edge()))
	if plate != null:
		title_label.add_theme_stylebox_override(&"normal", plate)
		if not title_label.has_meta(&"go_plate_align"):
			title_label.set_meta(&"go_plate_align", title_label.horizontal_alignment)
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var ink := skin.title_plate_ink()
		if ink.a > 0.0: title_label.add_theme_color_override(&"font_color", ink)
		else: title_label.remove_theme_color_override(&"font_color")
	elif title_label.has_meta(&"go_plate_align"):
		title_label.remove_theme_stylebox_override(&"normal")
		title_label.remove_theme_color_override(&"font_color")
		title_label.horizontal_alignment = title_label.get_meta(&"go_plate_align")
		title_label.remove_meta(&"go_plate_align")
	title_label.remove_theme_color_override(&"font_outline_color")
	title_label.remove_theme_constant_override(&"outline_size")
	skin.dress_title(title_label)
	_dress_title_extras(plate)
	_dress_corner()
	_fit_title()
	GoSkin.undress_close_button(close_button)
	skin.dress_close_button(close_button)
	_dress_close_key()
	_dress_corner_close()


## The plate `title_variation` names, a copy of the theme's (a paint may go on it) — null when unset or undefined.
func _variation_plate() -> StyleBox:
	if title_variation.is_empty() or not has_theme_stylebox(&"panel", title_variation): return null
	var face := get_theme_stylebox(&"panel", title_variation)
	return face.duplicate() as StyleBox if face != null else null


## On a title plate the title stays on one line: past the plate's room it shrinks, down to
## `GoSkin.title_plate_min_size()`, and only then folds — or, under a `SCALE` fit, widens the card instead (the game's
## ribbon title never wraps: the card grows and the fit shrinks the whole window). Without a plate it fits toward
## TITLE_FIT_LINES at the configured font floor, then grows the header to show every remaining line.
func _fit_title() -> void:
	if title_label == null or _sizing_title: return
	_fit_title_size()
	_place_title_glyph()
	_centre_title_ink()
	_place_corner()


func _fit_title_size() -> void:
	var plate := title_label.get_theme_stylebox(&"normal") if title_label.has_meta(&"go_plate_align") else null
	var role_size := GoUi.font_size(title_label.get_meta(&"go_text_role", GoTheme.ROLE_SUBTITLE))
	if plate == null or title_label.size.x <= 0.0 or title_label.text.is_empty():
		# 🔑 A plain title (no plate) still takes an asked `title_font_size` — "the title's starting size" — instead of
		#    its role's (14 dp body type on a phone under a 22 dp heading look). A plain title wraps.
		var fitted := title_font_size if title_font_size > 0 else role_size
		# Fit toward a preferred line budget, never below the configured font floor. The default label keeps every
		# line: if its complete title still needs more room at the floor, the header grows instead of cutting words
		# after two lines (a detail title beside Back on a narrow phone). A caller's explicit line cap remains its own.
		# 🛑 Measured with the font, never by trying sizes on the label: each size set resizes the label, and `resized`
		#    calls this again — trying sizes there recursed until the stack ran out.
		var lines := title_label.max_lines_visible if title_label.max_lines_visible > 0 else TITLE_FIT_LINES
		var width := title_label.size.x - title_label.get_theme_stylebox(&"normal").get_minimum_size().x
		if width > 0.0 and lines > 0 and not title_label.text.is_empty():
			var font := title_label.get_theme_font(&"font")
			var words := title_label.atr(title_label.text)
			var floor_size := GoStyle.fit_floor(fitted)
			var breaks := TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
			while fitted > floor_size and font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, width, fitted,
					-1, breaks).y > font.get_height(fitted) * (lines + 0.5):
				fitted -= 1
		# The label has the last word: its own wrap can break a line the font measure kept (rounding, its frame).
		# 🔑 `_sizing_title` stops the `resized` each size raises from starting this over in the middle.
		_sizing_title = true
		_size_title(fitted, role_size)
		if width > 0.0 and lines > 0:
			while fitted > GoStyle.fit_floor(title_font_size if title_font_size > 0 else role_size) \
					and title_label.get_line_count() > lines:
				fitted -= 1
				_size_title(fitted, role_size)
		_sizing_title = false
		_widen_title(0.0)
		return
	# 🔑 Under SCALE, the width the label has without its own widening: a title that widened the card while the label
	#    was still narrow (its first layout) otherwise measured the room it made itself, grew back into it and held the
	#    card wide (Italian EQUIPAGGIARE QUESTO LOOK? kept a 492 dp card at 26 dp when 24 dp fit the 476 dp one).
	var label_width := _title_free_width()
	var room := label_width - plate.get_margin(SIDE_LEFT) - plate.get_margin(SIDE_RIGHT) - 2.0
	var over := plate as OverhangPlate
	if over != null and over.base != null:
		# Its left margin follows the words (see `_place_title_glyph`); the room is the plate's as drawn — past the
		# card's sides by its bleed — less its ends and the glyph's room, the game's ribbon row.
		room = label_width - _plate_end(over, SIDE_LEFT) - _plate_end(over, SIDE_RIGHT) - over.glyph_room
	if fit_mode == FitMode.SCALE:
		# 🔑 The label wraps inside its own margins (the plate's base margins), which can be narrower than the drawn
		#    ribbon's room: measured against the narrower, the words never fold (Russian КУПИТЬ ПРЕДМЕТ).
		room = minf(room, _title_wrap_room(label_width) - 1.0)
	# The look's clear pad on each side: the words never meet the plate's rounded ends.
	room -= 2.0 * GoUi.skin().title_plate_pad()
	var font := title_label.get_theme_font(&"font")
	var natural := _title_natural_size()
	var words := title_label.atr(title_label.text)
	var fitted := natural
	var floor_size := GoStyle.fit_floor(title_font_size) if title_font_size > 0 else GoUi.skin().title_plate_min_size()
	while fitted > floor_size \
			and font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x > room:
		fitted -= 1
	if fitted == role_size:
		if title_label.has_meta(&"go_title_fit"):
			title_label.remove_meta(&"go_title_fit")
			title_label.remove_theme_font_size_override(&"font_size")
	elif not title_label.has_meta(&"go_title_fit") or title_label.get_theme_font_size(&"font_size") != fitted:
		title_label.set_meta(&"go_title_fit", true)
		title_label.add_theme_font_size_override(&"font_size", fitted)
	if over != null:
		_sink_plate(over, font, fitted)
		_drop_plate_title(over, _title_gloss_drop(over, font, fitted))
	var wide := title_width
	if fit_mode == FitMode.SCALE:
		wide = maxf(wide, ceilf(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x + label_width - room))
	_widen_title(wide)


## The plate title's width before its own widening (`_widen_title`): its width now, unless a `SCALE` fit has the label
## held at a least width the title set — then the width the card's other content and the look's width give it.
## 🛑 Never "only while the label sits at its held width": a fit that shrank the words lowers the hold, the label keeps
##    its old width until the card lays out again, and the room read from it grew the words back — which raised the
##    hold, which shrank them again, each step resizing the label inside the last (a stack overflow: Spanish
##    ¡JUEGO COMPLETADO! flipped between 25 and 26 dp). The free width depends on the card, never on the hold's size.
func _title_free_width() -> float:
	var width := title_label.size.x
	var held := title_label.custom_minimum_size.x
	if fit_mode != FitMode.SCALE or card == null or held <= title_width + 0.5: return width
	if title_width > 0.0: return title_width
	var base := standard_width()
	var others := 0.0
	for section in _column.get_children():
		if section != header and section is Control and (section as Control).visible:
			others = maxf(others, (section as Control).get_combined_minimum_size().x)
	base = maxf(base, others + card.size.x - _column.size.x)
	return clampf(width - maxf(0.0, card.size.x - base), 0.0, width)


## The card's standard width (dp): [member max_width], else the look's window width (`GoSkin.window_width()`), else
## `GoConfig.surface_max_width` — never under the card's own least width. What its content widens it past is excess.
func standard_width() -> float:
	var look_width := GoUi.skin().window_width()
	var base := max_width if max_width > 0.0 else (look_width if look_width > 0.0 else GoUi.config.surface_max_width)
	return maxf(base, card.custom_minimum_size.x if card != null else 0.0)


## The width [param control] (inside the card) has with the card no wider than its [method standard_width] or its other
## content needs: its width now, less what the card is wider than that. A row of fit keys holds no more
## (`GoGlyphButton.fit_with_row`), so a long translation shrinks its labels instead of widening the window — and a card
## its content widened still gives its keys that width. 0 or less: the card is not laid out yet.
func free_width(control: Control) -> float:
	if card == null or card.size.x <= 0.0 or control == null or not card.is_ancestor_of(control): return 0.0
	var base := standard_width()
	# What the content beside it needs: each stacked sibling on the way up to the card, with the frame around it.
	var node: Control = control
	while node != card and node.get_parent() is Control:
		var parent := node.get_parent() as Control
		var stacked := not (parent is BoxContainer and not (parent as BoxContainer).vertical) and not parent is GridContainer
		if stacked:
			for sibling in parent.get_children():
				var other := sibling as Control
				if other == null or other == node or not other.visible or other.top_level: continue
				base = maxf(base, other.get_combined_minimum_size().x + card.size.x - parent.size.x)
		node = parent
	var free := control.size.x - maxf(0.0, card.size.x - base)
	# 🔑 Read at the normal padding. The dense step (`_update_density`) narrows the padding when the content is too
	#    wide, which widened the row, which raised the keys' hold, which made the content too wide again: default_dark's
	#    Japanese key row climbed 178 → 189 dp and fell back every frame. While the card is dense only for its width,
	#    the width last read at the normal padding stands. A window always dense (compact, a short screen) never toggles.
	var id := control.get_instance_id()
	if _dense and not _always_dense() and _free_widths.has(id): return _free_widths[id]
	if not _dense: _free_widths[id] = free
	return free


## The widest line the title label wraps at, [param width] wide, with no centring slack in its margins.
## 🛑 Never read from the live plate's margins: `_place_title_glyph` sets them from the words' width, so a room taken
##    from them changed with every fit, and the margins it set resized the label, which fitted it again — forever
##    (a stack overflow in every SCALE window with a title glyph).
func _title_wrap_room(width: float) -> float:
	var plate := title_label.get_theme_stylebox(&"normal")
	var over := plate as OverhangPlate
	if over == null or over.base == null: return width - (plate.get_minimum_size().x if plate != null else 0.0)
	if is_instance_valid(_title_glyph_rect) and title_label.has_meta(&"go_plate_align"):
		# The glyph row (`_place_title_glyph`): the words start after the plate's end, the glyph and its gap.
		return width - _plate_end(over, SIDE_LEFT) - _plate_end(over, SIDE_RIGHT) - title_glyph_side() - TITLE_GLYPH_GAP
	return width - over.base.get_margin(SIDE_LEFT) - over.base.get_margin(SIDE_RIGHT) - over.glyph_room


## The title's least width under a `SCALE` fit: its words at the size they shrank to, plus the plate's ends — the card
## grows to it (0: no floor). 🔑 At or under the label's width while the words fit, so it only ever widens a card whose
##    title is still too long at the smallest size.
func _widen_title(wide: float) -> void:
	if is_equal_approx(title_label.custom_minimum_size.x, wide): return
	title_label.custom_minimum_size.x = wide
	_mark_layout_dirty()


## The plain title's font size: no override at its role's own size (unless one was asked), one marked `go_title_fit` else.
func _size_title(font_size: int, role_size: int) -> void:
	if font_size == role_size and title_font_size <= 0:
		if title_label.has_meta(&"go_title_fit"):
			title_label.remove_meta(&"go_title_fit")
			title_label.remove_theme_font_size_override(&"font_size")
	elif not title_label.has_meta(&"go_title_fit") or title_label.get_theme_font_size(&"font_size") != font_size:
		title_label.set_meta(&"go_title_fit", true)
		title_label.add_theme_font_size_override(&"font_size", font_size)


## The title's size before it shrinks: the look's plate size (`GoSkin.title_plate_font_size`) on a plate, else its role's.
func _title_natural_size() -> int:
	if title_font_size > 0: return title_font_size
	var on_plate := title_label.has_meta(&"go_plate_align")
	var look := GoUi.skin().title_plate_font_size() if on_plate else 0
	return look if look > 0 else GoUi.font_size(title_label.get_meta(&"go_text_role", GoTheme.ROLE_SUBTITLE))


## How far in from the label's [param side] the plate's end ends: its base margin, less the bleed drawn on that side.
func _plate_end(plate: OverhangPlate, side: Side) -> float:
	var margin := plate.base.get_margin(side) if plate.base != null else 0.0
	var bleed := plate.bleed_left if side == SIDE_LEFT else plate.bleed_right
	return maxf(0.0, margin - bleed)


## A plate of a fixed height (`GoSkin.title_plate_height`) holds a taller title by growing down over the gap below:
## the words keep the plate's top margin and the plate is drawn down to fit them, while the head keeps its height.
func _sink_plate(plate: OverhangPlate, font: Font, size: int) -> void:
	var tall := title_height if title_height > 0.0 else GoUi.skin().title_plate_height()
	var sink := 0.0
	if tall > 0.0 and plate.base != null and font != null:
		sink = maxf(0.0, plate.base.get_margin(SIDE_TOP) + plate.base.get_margin(SIDE_BOTTOM) + font.get_height(size) - tall)
	if not is_equal_approx(plate.sink, sink):
		plate.sink = sink
		plate.place_words()
		title_label.update_minimum_size()
		title_label.queue_redraw()


## 🔤 How far the title at [param size] moves down so its ink — accents and outline included — stays under the plate's
## painted top gloss (`GoSkin.title_plate_gloss_bottom`): 0 for a title already under it (an unaccented one keeps its
## place), and never further than its lowest ink has room above the plate's bottom padding. Russian ТЕПЕРЬ ТВОЁ!'s Ё
## crossed the gold ribbon's light top edge (1 dp). 🔑 The title keeps its size: a key steps its label down when the
## drop has no room, but a title with an accent and a descender (French ÉQUIPER ?) would fall from 34 to 28 dp for
## 2 dp of band — it goes as far as its room allows instead.
## 🛑 Read at the plate's own margins, never the dropped ones — a drop read from itself would undo itself.
func _title_gloss_drop(plate: OverhangPlate, font: Font, size: int) -> float:
	var tall := title_label.size.y
	if plate.base == null or font == null or tall <= 0.0 or title_label.text.is_empty(): return 0.0
	var gloss := GoUi.skin().title_plate_gloss_bottom(plate.base, tall + plate.sink)
	if gloss <= 0.0: return 0.0
	var top := plate.base.get_margin(SIDE_TOP)
	var bottom := plate.base.get_margin(SIDE_BOTTOM) - plate.sink
	var baseline := top + (tall - top - bottom - font.get_height(size)) * 0.5 + font.get_ascent(size)
	var ink := GoStyle.ink_box(title_label.atr(title_label.text), font, size)
	var reach := float(title_label.get_theme_constant(&"outline_size")) * GoGlyphButton.OUTLINE_REACH
	var need := ceilf(gloss - (baseline + ink.position.y - reach))
	if need <= 0.0: return 0.0
	var room := floorf((tall - bottom) - (baseline + ink.end.y + reach))
	return clampf(need, 0.0, maxf(room, 0.0))


## Moves the plate title's words [param drop] dp down: that much of its bottom padding goes to the top.
func _drop_plate_title(plate: OverhangPlate, drop: float) -> void:
	if is_equal_approx(plate.drop, drop): return
	plate.drop = drop
	# 🛑 Each margin set resizes the label, and `resized` fits the title again — between the two sets, at a height the
	#    drop does not hold: guarded as `_fit_title_size` guards its own size steps.
	_sizing_title = true
	plate.place_words()
	_sizing_title = false
	title_label.queue_redraw()
	_place_title_glyph()


## Config or theme changed. 🛑 **Forget** the remembered "original panel" and take it again — swapping the look
##    changes the panel itself, so putting the new opacity on the old panel leaves a card from the old theme.
func _on_ui_changed() -> void:
	GoStyle.forget_face(card)
	_restyle()
	_dress_scrim()
	relayout()


## The veil behind: the scrim colour (clear for `scrim_transparent`) and whatever the look lays over it — a frosted
## blur under the arcade looks with `arcade_scrim_blur` on (`GoSkin.scrim_material`). A clear scrim stays plain.
func _dress_scrim() -> void:
	if not is_instance_valid(_scrim): return
	if opaque:
		# 🛑 Opaque wins over a blur: there is nothing behind worth frosting.
		_scrim.color = GoUi.skin().opaque_backdrop_color()
		_scrim.material = null
		return
	_scrim.color = Color(0, 0, 0, 0) if scrim_transparent else GoUi.color(GoTheme.SCRIM)
	_scrim.material = null if scrim_transparent else GoUi.skin().scrim_material_now()


# ── The parts a window is built of (Magnet Mayhem's PaintedDialog) ─────

## A pale inset with a column inside, its rows 4 dp apart; returns the column. It goes in the body, or in [param parent].
## The look picks its face (`GoSkin.window_inset_variation()`: the game's `GoInsetPanel` in `arcade_light`).
func add_inset(parent: Control = null) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = GoUi.skin().window_inset_variation()
	(parent if parent != null else body).add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override(&"separation", 4)
	panel.add_child(column)
	return column


## A centred line of [param text] at [param font_size] (0: the theme's). [param wrap] is for sentences (SMART, so
## ja/zh wrap in an export too), their lines balanced (`GoStyle.balance_lines`: no lone last word); a short one-line
## stat must not wrap — a wrapping label keeps the tall minimum of its
## first, narrow layout.
func add_line(text := "", font_size := 0, parent: Control = null, wrap := true) -> Label:
	var line := Label.new()
	line.text = text
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if wrap: line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font_size > 0: line.add_theme_font_size_override(&"font_size", font_size)
	(parent if parent != null else body).add_child(line)
	if wrap: GoStyle.balance_lines(line)
	return line


## A row for buttons side by side, their gap the look's (`GoSkin.window_button_gap()`: 10 in `arcade_light`).
func add_row(parent: Control = null) -> HBoxContainer:
	var row := HBoxContainer.new()
	var gap := GoUi.skin().window_button_gap()
	row.add_theme_constant_override(&"separation", gap if gap >= 0 else GoUi.metric(GoTheme.GAP))
	(parent if parent != null else body).add_child(row)
	return row


## A glyph button — [param variation], the icon set's [param icon], [param text] — at the look's window button height
## (`GoSkin.window_button_height()`: 46 in `arcade_light`). In a row it shares the row's width, and with `fit_label` the
## row's keys share one label size and one width (`GoGlyphButton.fit_with_row`).
func add_gloss(variation: StringName, icon: StringName, text := "", parent: Control = null,
		texture: Texture2D = null) -> GoGlyphButton:
	var button := GoGlyphButton.make(text, icon, variation, texture)
	var high := GoUi.skin().window_button_height()
	if high > 0.0: button.custom_minimum_size.y = high
	var to := parent if parent != null else body
	if to is HBoxContainer:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.fit_with_row = true
	to.add_child(button)
	return button


# ── Title glyph and the overhanging plate ─────────────────────────────

## A plate that draws its base grown sideways by `bleed` — the ribbon reaching past the card's sides.
class OverhangPlate:
	extends StyleBox

	var base: StyleBox
	var bleed := 0.0
	## The bleed drawn on each side now — 0 where a back or close button sits beside the plate.
	var bleed_left := 0.0
	var bleed_right := 0.0
	## The room kept for the title glyph and its gap (dp).
	var glyph_room := 0.0
	## How far the plate is drawn below the label (dp) — a title taller than a fixed-height plate.
	var sink := 0.0
	## How far the words sit lower than the plate's own padding puts them (dp): accents kept under its gloss.
	var drop := 0.0

	func _init(from: StyleBox = null, side := 0.0, extra_left := 0.0) -> void:
		base = from
		bleed = side
		bleed_left = side
		bleed_right = side
		glyph_room = extra_left
		if from == null: return
		content_margin_left = from.get_margin(SIDE_LEFT) + extra_left
		content_margin_right = from.get_margin(SIDE_RIGHT)
		content_margin_top = from.get_margin(SIDE_TOP)
		content_margin_bottom = from.get_margin(SIDE_BOTTOM)

	func _draw(to_canvas_item: RID, rect: Rect2) -> void:
		if base != null: base.draw(to_canvas_item, rect.grow_individual(bleed_left, 0.0, bleed_right, sink))

	## The top and bottom padding from the base's, the sink and the drop (their sum unchanged by the drop).
	func place_words() -> void:
		if base == null: return
		content_margin_top = base.get_margin(SIDE_TOP) + drop
		content_margin_bottom = base.get_margin(SIDE_BOTTOM) - sink - drop


## The side of the title glyph (dp): `title_glyph_size`, or the game's 26 dp beside a 34 dp title scaled to the title's
## role size. 🛑 Taken from the role size, never the size now — a long title shrinks to fit (`_fit_title_size`) after
##    the room for the glyph was reserved, and a glyph read from the shrunk size left too wide a gap beside it.
func title_glyph_side() -> float:
	if title_glyph_size > 0: return float(title_glyph_size)
	return roundf(float(_title_natural_size()) * 26.0 / 34.0)


## Room for the glyph on the title's face, and the plate hanging over the card's top edge when the look says so.
## 🔑 Only what this surface put on is taken off again — a look without either gets the plain head back.
func _dress_title_extras(plate: StyleBox) -> void:
	var on_plate := plate != null and title_label.has_meta(&"go_plate_align")
	_overhang = GoUi.skin().title_plate_overhang() if on_plate and show_header else Vector2.ZERO
	var extra := title_glyph_side() + TITLE_GLYPH_GAP if title_glyph != null else 0.0
	# The plate's height the look fixes (`GoSkin.title_plate_height`, the game's 57 dp ribbon) — the head's height.
	var tall := (title_height if title_height > 0.0 else GoUi.skin().title_plate_height()) if on_plate else 0.0
	if tall > 0.0:
		title_label.custom_minimum_size.y = tall
		title_label.set_meta(&"go_plate_height", true)
	elif title_label.has_meta(&"go_plate_height"):
		title_label.remove_meta(&"go_plate_height")
		title_label.custom_minimum_size.y = 0.0
	if on_plate and (extra > 0.0 or _overhang.x > 0.0 or tall > 0.0):
		title_label.add_theme_stylebox_override(&"normal", OverhangPlate.new(plate, _overhang.x, extra))
	elif not on_plate:
		if extra > 0.0:
			var room := StyleBoxEmpty.new()
			room.content_margin_left = extra
			title_label.add_theme_stylebox_override(&"normal", room)
			title_label.set_meta(&"go_glyph_room", true)
		elif title_label.has_meta(&"go_glyph_room"):
			title_label.remove_theme_stylebox_override(&"normal")
			title_label.remove_meta(&"go_glyph_room")
	if title_glyph == null:
		if is_instance_valid(_title_glyph_rect): _title_glyph_rect.queue_free()
		_title_glyph_rect = null
	else:
		if not is_instance_valid(_title_glyph_rect):
			_title_glyph_rect = TextureRect.new()
			_title_glyph_rect.name = "TitleGlyph"
			_title_glyph_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_title_glyph_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_title_glyph_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			title_label.add_child(_title_glyph_rect, false, Node.INTERNAL_MODE_FRONT)
		_title_glyph_rect.texture = title_glyph
	# A new plate bleeds on both sides; the row's next pass trims it beside the buttons (`_seat_head_buttons`).
	header.queue_sort()
	_apply_overhang()


## Lifts the head so the plate rises `_overhang.y` above the card's top edge (the padding's top margin goes negative)
## and lets it show past the padding's clip. 🛑 The body keeps its own clip (`GoScroll`); only the head reaches out.
func _apply_overhang() -> void:
	if _margin == null: return
	if _overhang.y > 0.0:
		_margin.clip_contents = false
		_margin.add_theme_constant_override(&"margin_top", -roundi(_card_top() + _overhang.y))
		_margin.set_meta(&"go_overhang", true)
	elif _margin.has_meta(&"go_overhang"):
		_margin.remove_meta(&"go_overhang")
		_margin.clip_contents = true
		_margin.add_theme_constant_override(&"margin_top", _content_padding)
	else:
		return
	_mark_layout_dirty()


## Under an overhanging plate only the plate rises (the game's ribbon): the head row is lifted, so after it lays its
## children out the back and close buttons are put back where the card's padding starts, and the plate bleeds sideways
## only where no button sits beside it. 🔑 `sort_children` is emitted after the row placed its children.
func _seat_head_buttons() -> void:
	var lift := float(_content_padding) + _card_top() + _overhang.y if _overhang.y > 0.0 else 0.0
	var need := 0.0
	var beside_left := false
	var beside_right := false
	for button: Control in [back_button, close_button]:
		if not button.visible: continue
		if button.position.x + button.size.x * 0.5 < title_label.position.x + title_label.size.x * 0.5:
			beside_left = true
		else:
			beside_right = true
		if lift <= 0.0: continue
		var tall := button.get_combined_minimum_size().y
		button.position.y = lift
		button.size.y = tall
		need = maxf(need, lift + tall)
	if not is_equal_approx(header.custom_minimum_size.y, need): header.custom_minimum_size.y = need
	# A button taller than the plate below the lift makes the row taller: the plate stays at its top, rising as far.
	if lift > 0.0: title_label.position.y = 0.0
	var plate := title_label.get_theme_stylebox(&"normal") as OverhangPlate
	if plate == null: return
	_place_corner.call_deferred()
	var left := 0.0 if beside_left else plate.bleed
	var right := 0.0 if beside_right else plate.bleed
	if not is_equal_approx(plate.bleed_left, left) or not is_equal_approx(plate.bleed_right, right):
		plate.bleed_left = left
		plate.bleed_right = right
		title_label.queue_redraw()
		# The plate's ends moved: the words' room and their centre with them.
		_fit_title.call_deferred()


## The card face's top padding (dp) — where the head would start without an overhang.
func _card_top() -> float:
	var face := card.get_theme_stylebox(&"panel") if card != null else null
	return face.get_margin(SIDE_TOP) if face != null else 0.0


## How far the title plate rises above the card's top edge now (0 when it sits inside).
func title_overhang() -> float:
	return _overhang.y


## The title's words at their size now (dp).
func _title_words_width() -> float:
	var font := title_label.get_theme_font(&"font")
	if font == null: return 0.0
	return font.get_string_size(title_label.atr(title_label.text), HORIZONTAL_ALIGNMENT_LEFT, -1,
			title_label.get_theme_font_size(&"font_size")).x


## Where the title's ink starts and ends from its pen's start at its size now (`GoStyle.ink_span`).
func _title_ink() -> Vector2:
	var font := title_label.get_theme_font(&"font")
	if font == null: return Vector2.ZERO
	return GoStyle.ink_span(title_label.atr(title_label.text), font, title_label.get_theme_font_size(&"font_size"))


## 🔤 A title on a plate, with no glyph, centres its **ink** on the label, not its advance box. The Simplified Chinese
## face draws a full-width ？ narrower than its advance, which left 装备这套造型？ several dp left of the ribbon's centre;
## a Latin title's bearings are near even and it moves under a pixel. 🛑 A centred Label centres its words over its
## whole width and ignores the face's side margins, so (as the glyph row in `_place_title_glyph` does) the words are
## laid from the start side with the start margin set where centred ink begins. A title that does not fit one line,
## or an empty one, goes back to the plate's own margins, centred.
func _centre_title_ink() -> void:
	if title_label == null or is_instance_valid(_title_glyph_rect) or not title_label.has_meta(&"go_plate_align"): return
	var plate := title_label.get_theme_stylebox(&"normal") as OverhangPlate
	if plate == null or plate.base == null: return
	var left := plate.base.get_margin(SIDE_LEFT) + plate.glyph_room
	var right := plate.base.get_margin(SIDE_RIGHT)
	var width := title_label.size.x
	var words := _title_words_width() if not title_label.text.is_empty() else 0.0
	var align := HORIZONTAL_ALIGNMENT_CENTER
	if words > 0.0 and words < width - left - right:
		var rtl := title_label.is_inside_tree() and title_label.is_layout_rtl()
		var ink := _title_ink()
		# How far right the ink's middle must move to sit where the advance box's middle sits now.
		var shift := (words - ink.x - ink.y) * 0.5
		var start := roundf((width - words) * 0.5 + (-shift if rtl else shift))
		if rtl: right = start
		else: left = start
		align = HORIZONTAL_ALIGNMENT_LEFT
	var changed := not is_equal_approx(plate.content_margin_left, left) \
			or not is_equal_approx(plate.content_margin_right, right) or title_label.horizontal_alignment != align
	if not changed: return
	plate.content_margin_left = left
	plate.content_margin_right = right
	title_label.horizontal_alignment = align
	title_label.queue_redraw()


## Puts the glyph just before the title's words, on the start side (the right in a right-to-left layout) — centred
## with them on a plate, at the start otherwise. 🔑 A Label's LEFT alignment lays the words from the right edge in RTL,
## and a stylebox's margins do not mirror, so the room for the glyph is moved to the start side here.
func _place_title_glyph() -> void:
	if not is_instance_valid(_title_glyph_rect) or title_label == null: return
	var side := title_glyph_side()
	var rtl := title_label.is_inside_tree() and title_label.is_layout_rtl()
	var face := title_label.get_theme_stylebox(&"normal")
	if title_label.has_meta(&"go_glyph_room") and face is StyleBoxEmpty:
		var room := face as StyleBoxEmpty
		var reserve := side + TITLE_GLYPH_GAP
		room.content_margin_left = 0.0 if rtl else reserve
		room.content_margin_right = reserve if rtl else 0.0
	var left := face.get_margin(SIDE_LEFT) if face != null else 0.0
	var right := face.get_margin(SIDE_RIGHT) if face != null else 0.0
	var top := face.get_margin(SIDE_TOP) if face != null else 0.0
	var bottom := face.get_margin(SIDE_BOTTOM) if face != null else 0.0
	var width := title_label.size.x
	var x := (width - right + TITLE_GLYPH_GAP) if rtl else (left - TITLE_GLYPH_GAP - side)
	if face is OverhangPlate and title_label.has_meta(&"go_plate_align"):
		# 🛑 A centred Label centres its words over its whole width and ignores the face's side margins, so the room
		#    made for the glyph would not move them and the glyph would sit on the first letter. On a plate the words
		#    are laid from the start side instead, where glyph + gap + words sit centred together (the game's ribbon row).
		var plate := face as OverhangPlate
		# The plate's ends as drawn — past the card's sides by the bleed — so the row centres on the plate one sees.
		var base_left := _plate_end(plate, SIDE_LEFT)
		var base_right := _plate_end(plate, SIDE_RIGHT)
		var words := _title_words_width()
		var group := side + TITLE_GLYPH_GAP + words
		# 🔑 Centred on the ink: the glyph keeps its gap to the words' pen, and the empty bearing after the last
		#    letter (a Simplified Chinese ？) is left out of the group, so the row reads centred on the ribbon.
		var ink := _title_ink()
		var trail := (words - ink.y) if not rtl else ink.x
		var start := floorf((base_right if rtl else base_left) \
				+ maxf(0.0, (width - base_left - base_right - group) * 0.5) + side + TITLE_GLYPH_GAP \
				+ (trail * 0.5 if group - trail < width - base_left - base_right else 0.0))
		var want_left := base_left if rtl else start
		var want_right := start if rtl else base_right
		if not is_equal_approx(plate.content_margin_left, want_left): plate.content_margin_left = want_left
		if not is_equal_approx(plate.content_margin_right, want_right): plate.content_margin_right = want_right
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		x = (width - start + TITLE_GLYPH_GAP) if rtl else (start - TITLE_GLYPH_GAP - side)
	elif title_label.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
		var wide := minf(_title_words_width(), maxf(0.0, width - left - right))
		var middle := (left + width - right) * 0.5
		x = (middle + wide * 0.5 + TITLE_GLYPH_GAP) if rtl else (middle - wide * 0.5 - TITLE_GLYPH_GAP - side)
	# On a plate the glyph's cell is `side` wide and as tall as the title's line, the art kept to its aspect — the
	# game's ribbon row, where a tall glyph (the lock) fills the line rather than a side x side square.
	var row := title_label.size.y - top - bottom
	var high := side
	if face is OverhangPlate:
		var font := title_label.get_theme_font(&"font")
		if font != null:
			high = maxf(side, minf(row, font.get_height(title_label.get_theme_font_size(&"font_size"))))
	var y := top + (row - high) * 0.5
	_title_glyph_rect.position = Vector2(roundf(x), roundf(y))
	_title_glyph_rect.size = Vector2(side, high)
	var ink := title_label.get_theme_color(&"font_color") if title_label.is_inside_tree() \
			else GoUi.skin().title_plate_ink()
	_title_glyph_rect.self_modulate = ink if ink.a > 0.0 else Color.WHITE


# ── The corner ─────────────────────────────────────────────────────────

## What the corner holds now — `corner`, or for `LOOK` the look's choice on a centred window (a sheet or a popover
## keeps its close button).
func corner_now() -> HeadCorner:
	if corner != HeadCorner.LOOK: return corner
	if placement != Placement.CENTER: return HeadCorner.CLOSE
	match GoUi.skin().window_corner():
		&"art": return HeadCorner.ART if _corner_texture() != null else HeadCorner.CLOSE
		&"none": return HeadCorner.NONE
	return HeadCorner.CLOSE


func _corner_texture() -> Texture2D:
	return corner_art if corner_art != null else GoUi.skin().window_corner_art()


## Shows the close button or the corner art. 🔑 Only a close button this surface hid is shown again — one the host
## hid itself stays hidden.
func _dress_corner() -> void:
	if close_button == null: return
	var now := corner_now()
	# The corner close key is the window's one close key: the head's close button stands aside for it.
	if now == HeadCorner.CLOSE and not show_corner_close:
		if close_button.has_meta(&"go_corner_hid"):
			close_button.remove_meta(&"go_corner_hid")
			close_button.visible = true
	elif close_button.visible:
		close_button.set_meta(&"go_corner_hid", true)
		close_button.visible = false
	_show_corner_close(show_corner_close)
	var art := _corner_texture() if now == HeadCorner.ART and show_header else null
	_show_close_key(show_close_key and art != null and not show_corner_close)
	if art == null:
		if is_instance_valid(_corner_rect): _corner_rect.visible = false
		return
	if not is_instance_valid(_corner_rect):
		_corner_rect = TextureRect.new()
		_corner_rect.name = "CornerArt"
		_corner_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_corner_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_corner_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_label.add_child(_corner_rect, false, Node.INTERNAL_MODE_BACK)
	_corner_rect.texture = art
	_corner_rect.visible = true
	_place_corner()


## Puts the corner art on the plate's corner as drawn (past its bleed), mirrored on the right.
func _place_corner() -> void:
	_place_close_key()
	if not is_instance_valid(_corner_rect) or not _corner_rect.visible: return
	var spot := GoUi.skin().window_corner_rect()
	if spot.size == Vector2.ZERO and _corner_rect.texture != null: spot.size = _corner_rect.texture.get_size()
	var plate := title_label.get_theme_stylebox(&"normal") as OverhangPlate
	var left := plate.bleed_left if plate != null else 0.0
	var right := plate.bleed_right if plate != null else 0.0
	var x := -left + spot.position.x if corner_on_left \
			else title_label.size.x + right - spot.position.x - spot.size.x
	_corner_rect.flip_h = not corner_on_left
	_corner_rect.position = Vector2(x, spot.position.y)
	_corner_rect.size = spot.size


## Shows or hides the close key — built (and dressed) the first time it shows.
func _show_close_key(on: bool) -> void:
	if not on:
		if is_instance_valid(close_key): close_key.visible = false
		return
	if not is_instance_valid(close_key):
		close_key = _make_close_button()
		close_key.name = "CloseKey"
		close_key.icon_name = GoIconSet.CLOSE
		close_key.tooltip_text_name = &"close"
		close_key.pressed.connect(request_close)
		# On the plate, as the art is: drawn and scaled with the head, outside the head row's layout.
		title_label.add_child(close_key, false, Node.INTERNAL_MODE_FRONT)
		_dress_close_key()
	close_key.disabled = not close_enabled
	close_key.visible = true
	_place_close_key()


## The look's dress on the close key — the close button's (`GoSkin.dress_close_button`), at the key's size.
func _dress_close_key() -> void:
	if not is_instance_valid(close_key): return
	GoSkin.undress_close_button(close_key)
	close_key.visual_size = roundi(_close_key_spot().size.x)
	GoUi.skin().dress_close_button(close_key)
	_place_close_key()


## The close key's spot from the plate's other end (`GoSkin.window_close_key_rect()`); an empty one is a
## `close_button_visual` key on the corner.
func _close_key_spot() -> Rect2:
	var spot := GoUi.skin().window_close_key_rect()
	if spot.size == Vector2.ZERO: spot.size = Vector2.ONE * GoUi.config.close_button_visual
	return spot


## Puts the close key on the plate's end opposite the art (past its bleed), as `_place_corner` puts the art.
func _place_close_key() -> void:
	if not is_instance_valid(close_key) or not close_key.visible: return
	var spot := _close_key_spot()
	var plate := title_label.get_theme_stylebox(&"normal") as OverhangPlate
	var left := plate.bleed_left if plate != null else 0.0
	var right := plate.bleed_right if plate != null else 0.0
	var x := title_label.size.x + right - spot.position.x - spot.size.x if corner_on_left \
			else -left + spot.position.x
	close_key.position = Vector2(x, spot.position.y)
	close_key.size = spot.size


## Shows or hides the corner close key — built (and dressed) the first time it shows.
## 🔑 On a bare mount — an internal child of the card, after its content — not on the card itself: the card is a
##    container and would lay the key out inside its padding. The mount draws and takes nothing, has no minimum size,
##    and the card fits it to its content rect like the padding; the key sits on the mount where it likes. So the card's
##    size and layout never see the key, while the key draws over the card (and takes a tap before it), moves with it
##    and takes its `SCALE` fit's scale. The clip is one level in (`_margin`), so the half past the card shows and is
##    pressable.
func _show_corner_close(on: bool) -> void:
	if not on:
		if is_instance_valid(corner_close): corner_close.visible = false
		return
	if not is_instance_valid(corner_close):
		_corner_close_mount = Control.new()
		_corner_close_mount.name = "CornerCloseMount"
		_corner_close_mount.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_corner_close_mount.focus_mode = Control.FOCUS_NONE
		card.add_child(_corner_close_mount, false, Node.INTERNAL_MODE_BACK)
		_corner_close_mount.item_rect_changed.connect(_place_corner_close)
		corner_close = _make_close_button()
		corner_close.name = "CornerClose"
		corner_close.icon_name = GoIconSet.CLOSE
		corner_close.tooltip_text_name = &"close"
		corner_close.pressed.connect(request_close)
		_corner_close_mount.add_child(corner_close)
		_dress_corner_close()
	corner_close.disabled = not close_enabled
	corner_close.visible = true
	_place_corner_close()


## The look's dress on the corner close key — the close button's (`GoSkin.dress_close_button`), `corner_close_size` across.
func _dress_corner_close() -> void:
	if not is_instance_valid(corner_close): return
	GoSkin.undress_close_button(corner_close)
	corner_close.visual_size = roundi(corner_close_size)
	GoUi.skin().dress_close_button(corner_close)
	_place_corner_close()


## Centres the corner close key on the card's top-right corner, `CORNER_CLOSE_NUDGE` inward (card units: it scales
## with the card).
func _place_corner_close() -> void:
	if not is_instance_valid(corner_close) or not corner_close.visible: return
	var side := Vector2.ONE * corner_close_size
	corner_close.size = side
	# In card units: the mount starts where the card's padding does.
	corner_close.position = Vector2(card.size.x, 0.0) - _corner_close_mount.position - side * 0.5 + CORNER_CLOSE_NUDGE


## How far the corner close key reaches past the card's top and right edges (dp, at scale 1; 0 while it is off).
func _corner_close_reach() -> float:
	if not show_corner_close: return 0.0
	var half := corner_close_size * 0.5
	return maxf(0.0, maxf(half - CORNER_CLOSE_NUDGE.y, half + CORNER_CLOSE_NUDGE.x))


# ── Title ──────────────────────────────────────────────────────────────

## A translation key as the title — the engine redraws it when the language changes.
func set_title_key(key: String) -> void:
	title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS
	title_label.text = key
	_fit_title.call_deferred()


## An already-translated phrase or a person's name as the title.
func set_title(value: String) -> void:
	title_label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	title_label.text = value
	_fit_title.call_deferred()


## The back button used by sub-screens inside the same surface. An empty `Callable` hides it.
func set_back(action: Callable) -> void:
	for existing in back_requested.get_connections():
		back_requested.disconnect(existing.callable)
	if action.is_valid(): back_requested.connect(action)
	back_button.visible = action.is_valid()


# ── Pinned status row ──────────────────────────────────────────────────

## Pins an already-translated line above the footer row. An empty string hides the row.
## `tone` is a color token (`GoTheme.DANGER`·`WARNING`·`SUCCESS`·`MUTED` …) — leave it out for the body color.
func set_status_text(text: String, tone := StringName()) -> void:
	_set_status(text, tone, false)


## By translation key — the engine redraws it when the language changes.
func set_status_key(key: String, tone := StringName()) -> void:
	_set_status(key, tone, true)


## Hides the status row.
func clear_status() -> void:
	_set_status("", StringName(), false)


func _set_status(text: String, tone: StringName, translate: bool) -> void:
	status_label = _fill_status_row(status, status_label, text, tone, translate)


## Fills a pinned status row ([param row]) with [param text] — its label made on first use and returned; an empty text
## hides the row. Shared by the surface's row and a `GoPage` sub-page's own row, so both read the same.
static func _fill_status_row(row: VBoxContainer, label: Label, text: String, tone: StringName, translate: bool) -> Label:
	if text.is_empty():
		if label != null: label.text = ""
		row.visible = false
		return label
	if label == null:
		label = GoStyle.label("", GoTheme.ROLE_CAPTION)
		label.name = "StatusLineText"
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(label)
	label.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_ALWAYS if translate else Node.AUTO_TRANSLATE_MODE_DISABLED
	label.text = text
	GoStyle.typography(label, GoTheme.ROLE_CAPTION, GoUi.color(tone) if tone != StringName() else Color.TRANSPARENT)
	row.visible = true
	return label


## Empties the body.
func clear() -> void:
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	if scroll != null: scroll.scroll_vertical = 0


func request_close() -> void:
	if close_enabled and is_top():
		if close_feedback: GoFeedback.closed()
		_close_requests += 1
		close_requested.emit()


## ⬅️ What Escape, the Android back gesture and a voice "close" ask for: one step back. With `back_before_close` on and
## the back button showing, that is the back button's action (`back_requested`); otherwise the window closes
## (`request_close`). 🔑 Going back is not gated by `close_enabled` — a window that may not close (a roster, a menu
## that is busy) can still leave a screen inside it.
func request_back() -> void:
	if not is_top(): return
	if back_before_close and is_instance_valid(back_button) and back_button.visible:
		back_requested.emit()
		return
	request_close()


# ── Topmost test ───────────────────────────────────────────────────────

## Is this surface the topmost one — decided by the real draw order, nested `CanvasLayer`s included.
## 🛑 Without this, one Escape closes both windows when two of them overlap.
func is_top() -> bool:
	if not is_inside_tree() or not is_visible_in_tree(): return false
	var winner: GoSurface = self
	for node in get_tree().get_nodes_in_group(&"go_surfaces"):
		# 🛑 Narrow `node` to `GoSurface` first — the `for` variable is a `Node`, and calling `_layer_order()` on it
		#    directly leaves the return type un-inferable, which kills the whole script **at parse time**
		#    (the symptom is "Nonexistent function 'new' in base 'GDScript'" on `GoSurface.new()`).
		var candidate := node as GoSurface
		if candidate == null or not candidate.is_visible_in_tree(): continue
		var mine := winner._layer_order()
		var theirs := candidate._layer_order()
		if theirs > mine or (theirs == mine and candidate.is_greater_than(winner)): winner = candidate
	return winner == self


func _layer_order() -> int:
	var ancestor := get_parent()
	while ancestor != null:
		if ancestor is CanvasLayer: return ancestor.layer
		ancestor = ancestor.get_parent()
	return 0


# ── Lifetime and focus ─────────────────────────────────────────────────

func _sync_active() -> void:
	var next := is_visible_in_tree()
	if next == _active: return
	_active = next
	_dragging = false
	_touch_index = -1
	_scrim_pressed = false
	if next:
		if not _holds_back:
			GoBackPolicy.acquire(get_tree())
			_open_count += 1
			_open_serial += 1
			_last_opened = weakref(self)
			_holds_back = true
		var focus := get_viewport().gui_get_focus_owner()
		_previous_focus = weakref(focus) if focus != null and not is_ancestor_of(focus) else null
		if scroll != null: scroll.scroll_vertical = 0
		relayout()
		if fade_in: _fade = GoStyle.fade(card, _fade, true)
		if open_feedback and not Engine.is_editor_hint(): GoFeedback.opened()
		_focus_default.call_deferred()
	else:
		# Closed in the frame of a drag — the last height still reaches a host that keeps it for the next open.
		_report_height()
		_release_back()
		_restore_focus()


func _release_back() -> void:
	if not _holds_back: return
	_holds_back = false
	_open_count = maxi(0, _open_count - 1)
	GoBackPolicy.release(get_tree())


func _focus_default() -> void:
	if not is_top(): return
	var quiet := GoUi.config.suppress_pointer_focus_ring and _pointer_navigation
	if is_instance_valid(initial_focus) and initial_focus.is_visible_in_tree() \
			and initial_focus.get_focus_mode_with_override() != Control.FOCUS_NONE \
			and not (initial_focus is BaseButton and (initial_focus as BaseButton).disabled):
		# 🔑 The default control still takes focus (Enter answers it, Tab moves on from it) — opened with a pointer it does
		#    so **without its ring**, the same rule as below. 🛑 Before, `initial_focus` skipped that rule, so every
		#    dialog (`GoDialogs` names its confirm button) opened by a click wore the ring on its confirm button.
		initial_focus.grab_focus(quiet)
		return
	if quiet:
		# Opened with a pointer — no ring. Focus arrives the moment Tab is pressed.
		# 🛑 Make the screen behind drop its focus — left alone, Enter presses a button back there while the
		#    window is up. `_restore_focus` puts it back where it was on close.
		var outside := get_viewport().gui_get_focus_owner()
		if outside != null and not is_ancestor_of(outside): outside.release_focus()
		return
	# 🔑 Under arcade_light the close button is out of the focus order (`GoSkin.control_focus_mode`): grabbing it would
	#    only fail with an engine warning and leave focus where it was.
	if close_button.is_visible_in_tree() and not close_button.disabled and close_button.focus_mode != Control.FOCUS_NONE:
		close_button.grab_focus()
		return
	if is_instance_valid(close_key) and close_key.is_visible_in_tree() and not close_key.disabled \
			and close_key.focus_mode != Control.FOCUS_NONE:
		close_key.grab_focus()
		return
	if is_instance_valid(corner_close) and corner_close.is_visible_in_tree() and not corner_close.disabled \
			and corner_close.focus_mode != Control.FOCUS_NONE:
		corner_close.grab_focus()
		return
	var target := find_next_valid_focus()
	var visited: Array[Control] = []
	while target != null and is_ancestor_of(target) and not visited.has(target):
		visited.append(target)
		# Focus traversal can include disabled buttons; they cannot answer Enter.
		if target.is_visible_in_tree() and not (target is BaseButton and (target as BaseButton).disabled):
			target.grab_focus()
			return
		target = target.find_next_valid_focus()
	# Nothing inside can answer: release the opener behind the window, or a body button that just became disabled.
	if get_viewport().gui_get_focus_owner() != null: get_viewport().gui_release_focus()


func _focus_changed(target: Control) -> void:
	if not (_active and is_top() and target != null and not is_ancestor_of(target)): return
	# 🛑 A control a tap goes through to keeps the focus that tap gave it — taken away mid-press, a Button drops the
	#    press and the key that opened the card never closes it.
	if _taps_through(target): return
	# Never leave focus outside the window — Enter must not press a button on the screen behind.
	if GoUi.config.suppress_pointer_focus_ring and _pointer_navigation and not is_instance_valid(initial_focus):
		target.release_focus.call_deferred()
	else:
		_focus_default.call_deferred()


func _restore_focus() -> void:
	if _previous_focus == null: return
	var previous := _previous_focus.get_ref() as Control
	_previous_focus = null
	# The opener can leave or hide with its parent before deferred layout finishes.
	GoUi.focus_later(previous)


func _enter_tree() -> void:
	# 🔑 Watched on every entry, not once in `_ready` — a widget taken out and put back (`remove_child` + `add_child`)
	#    would otherwise stop following the look; on a re-entry it catches up with a look changed while it was out.
	# 🛑 Register `_on_ui_changed`, not the layout pass — when the config changes, **the panel opacity** has to be
	#    reapplied too. Relaying out alone leaves a window whose theme was swapped still wearing the old panel.
	GoUi.watch(_on_ui_changed)
	if is_node_ready(): _on_ui_changed()


func _exit_tree() -> void:
	GoUi.unwatch(_on_ui_changed)
	_release_back()
	_restore_focus()


# ── Layout math ────────────────────────────────────────────────────────

## The ceiling on `height_ratio` in force for this surface — its own `max_height_ratio`, or the config's.
func height_ratio_cap() -> float:
	return max_height_ratio if max_height_ratio > 0.0 else GoUi.config.surface_max_height_ratio


## 🛑 A ratio that is silently cut costs an afternoon ("I asked for 0.86 and got 0.72") — say so once, in debug builds.
func _warn_height_cap(ratio: float, ratio_cap: float) -> void:
	if _warned_height_cap or not OS.is_debug_build() or Engine.is_editor_hint(): return
	_warned_height_cap = true
	push_warning("gohud: %s asks for height_ratio %.2f but is capped at %.2f — set max_height_ratio on this surface (or GoConfig.surface_max_height_ratio for all)."
		% [String(get_path()) if is_inside_tree() else String(name), ratio, ratio_cap])


func relayout() -> void:
	# Cleared first — a value set from here on (an override that sets `max_height` before `super()`, say) is already in.
	_layout_dirty = false
	_resize_pending = false
	if card == null or not is_inside_tree(): return
	var settings := GoUi.config
	var area := GoSafeArea.usable_rect_with_keyboard(get_viewport(), _keyboard_px)
	if bottom_reserve > 0.0 and placement != Placement.BOTTOM:
		# Measured from the safe area's bottom, so a keyboard already over the strip takes nothing more.
		var clear_end := GoSafeArea.usable_rect(get_viewport()).end.y - bottom_reserve
		area.size.y = maxf(0.0, minf(area.end.y, clear_end) - area.position.y)
	if placement == Placement.ANCHOR and is_instance_valid(anchor_control) and anchor_control.is_inside_tree():
		_update_density()
		_relayout_anchor(area)
		return
	if fit_mode == FitMode.SCALE and placement == Placement.CENTER:
		_relayout_scale(area)
		return
	_unscale()
	# Keeps at least this much off the screen edge — on very narrow screens it shrinks proportionally.
	var look_width := GoUi.skin().window_width() if placement == Placement.CENTER else 0.0
	var look_margin := GoUi.skin().window_screen_margin() if placement == Placement.CENTER else -1.0
	var edge := float(GoUi.metric(GoTheme.SCREEN_MARGIN)) if look_margin < 0.0 else look_margin
	area = area.grow(-minf(edge, minf(area.size.x, area.size.y) * 0.1))
	var landscape := area.size.x > area.size.y
	var width_ratio := settings.surface_width_ratio_landscape if landscape else settings.surface_width_ratio_portrait
	# A look's fixed width with no screen margin is the game's CenterContainer: the width, or the whole screen.
	if look_margin >= 0.0 and look_width > 0.0 and max_width <= 0.0: width_ratio = 1.0
	var cap_width := max_width if max_width > 0.0 else (look_width if look_width > 0.0 else settings.surface_max_width)
	var cap_height := max_height if max_height > 0.0 else settings.surface_max_height
	var ratio := height_ratio if height_ratio > 0.0 else settings.surface_height_ratio
	var ratio_cap := height_ratio_cap()
	if ratio > ratio_cap + 0.001: _warn_height_cap(ratio, ratio_cap)
	var width := maxf(1.0, minf(cap_width, area.size.x * width_ratio))
	var height := maxf(1.0, minf(cap_height, area.size.y * minf(ratio, ratio_cap)))
	_wrap_to_width(width)
	if fit_content:
		# 🔑 Short content shrinks it, and **long content grows it as far as the screen allows.** Scrolling while screen
		#    space is left over makes users who never noticed the scroll submit with unseen fields empty (`surface_fit_max_height_ratio`).
		#    🛑 Drag-resizable sheets and bottom sheets are not grown — their height is the user's own choice.
		var room := height
		if placement == Placement.CENTER and not resizable:
			room = maxf(room, minf(cap_height, area.size.y * settings.surface_fit_max_height_ratio))
		# If it looks like overflowing, try one step less padding and gap — then measure again.
		_update_density(room, width)
		_wrap_rows_to_width(width)
		height = clampf(_desired_height(), 1.0, room)
	else:
		_update_density(0.0, width)
		_wrap_rows_to_width(width)
	# 🛑 Size and position are given as integers — at a fractional position (centered · logical width 349.09) the size is
	#    stored as "position + size" and 184 becomes 183.99997, the card's inner padding (MarginContainer) floors child
	#    sizes to integers, and the body came out 1px short — a scrollbar appeared beside the one-line body of the first
	#    confirmation (measured 2026-09-15 on a Laryen phone in portrait · does not reproduce at headless logical sizes).
	card.size = Vector2(width, height).round()
	if card.size.x > roundf(width) + 0.5: _warn_too_wide(width)
	# Centred the way a `CenterContainer` centres (rounded down), so a window sits on the pixel the game's dialog does.
	var y := area.position.y + (area.size.y - card.size.y) * (1.0 if placement == Placement.BOTTOM else 0.5)
	# A plate hanging over the card's top edge must stay on screen too: the card comes down only when it would not.
	if _overhang.y > 0.0: y = maxf(y, area.position.y + _overhang.y)
	card.position = Vector2(area.position.x + (area.size.x - card.size.x) * 0.5, y).floor()


## 📏 **Content wider than the card wraps instead of widening it.** A card is given `width`, but a `Control` is never
## smaller than its minimum: a row whose one-line width runs past `width` makes the card that wide, and a centred card
## wider than its area hangs off **both** edges — the title's first letter and the first column cut by the screen (a
## 327 dp phone, 2026-11-02), a footer button flush with the glass.
## The usual cause is a button whose text arrived after it was styled: `GoStyle.fit_words` decides wrapping once, from the
## text it sees then — a button built empty ("") and filled in later stays on one line however long its label grows
## (`GoConfig.autowrap_text` promises the opposite: "turned off, a line stretches out and the minimum width can run past
## the screen"). So when the content asks for more than [param width], a one-line button in the toolbar, body, status or
## footer that is **by itself** wider than the card's inside is decided again from the text it shows now — `fit_words`'
## own rule (one word stays on one line; several wrap, never narrower than the longest word); a `go_no_wrap` mark keeps a
## control at its natural width, as everywhere.
## 🛑 Only such a button: a wrapping button in a row that does not stretch it stands at its minimum — its longest word —
##    so re-fitting every button folded short labels that had room ("Find / party" beside two cells, and in a tall script
##    a taller row that moved the whole card).
## 🔑 Only on overflow: a window that fits is never touched. The header is left out (its title trims, its buttons are
##    the window's own). A row that is too wide as a whole is the density step's (`_update_density`); content that still
##    does not fit says so once in debug builds (`_warn_too_wide`).
func _wrap_to_width(width: float) -> void:
	if not GoUi.config.autowrap_text or card.get_combined_minimum_size().x <= width + 0.5: return
	# The card's inside: its width less what the card adds round the column (face margins and padding).
	var inside := width - (card.get_combined_minimum_size().x - _column.get_combined_minimum_size().x)
	for section: Control in [toolbar, body, status, footer]:
		_wrap_buttons(section, inside)


static func _wrap_buttons(node: Node, inside: float) -> void:
	if node.has_meta(&"go_no_wrap"): return
	if node is Button:
		var button := node as Button
		if button.autowrap_mode == TextServer.AUTOWRAP_OFF and button.get_combined_minimum_size().x > inside + 0.5:
			GoStyle.fit_words(button)
	for child in node.get_children(): _wrap_buttons(child, inside)


## 📏 **The last step before a card hangs off the screen: a row that is too wide folds its own buttons.** After the
## one-line buttons wider than the card (`_wrap_to_width`) and the dense step (`_update_density`), content can still be
## wider than [param width] because of a *row* — no button in it is wider than the card, together they are: a chat line
## `[input] [mic] [Send · Run]` in Urdu on a 341 dp phone (2026-11-02: the card stood a few dp past both screen edges).
## Then every one-line button whose row leaves it less room than its one-line width is re-fitted from its words
## (`GoStyle.fit_words`: several words fold, never narrower than the longest; one word stays).
## 🔑 Last, not first: `_wrap_to_width` leaves such rows alone on purpose — a row that the dense step makes fit keeps its
##    labels on one line ("Find party" beside two cells). Only content still too wide gets here; a window that fits is
##    never touched.
func _wrap_rows_to_width(width: float) -> void:
	if not GoUi.config.autowrap_text or card.get_combined_minimum_size().x <= width + 0.5: return
	var inside := width - (card.get_combined_minimum_size().x - _column.get_combined_minimum_size().x)
	for section: Control in [toolbar, body, status, footer]:
		if section.visible: _wrap_rows(section, inside)


## [param room] is the width [param node] may take. It is handed down the tree: a container's own frame (margins, a
## panel's face, a scroll's edge — its minimum over its widest child) comes off it, and in a horizontal row a child gets
## what its siblings and the gaps leave. A plain `Control` places its children itself: they get its room.
static func _wrap_rows(node: Node, room: float) -> void:
	if node.has_meta(&"go_no_wrap"): return
	var control := node as Control
	if control is Button:
		var button := control as Button
		if button.autowrap_mode == TextServer.AUTOWRAP_OFF and button.get_combined_minimum_size().x > room + 0.5:
			GoStyle.fit_words(button)
	if not control is Container:
		for child in node.get_children(): _wrap_rows(child, room)
		return
	if control is ScrollContainer and (control as ScrollContainer).horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		return   # a sideways scroll is as wide as it likes inside
	var need := control.get_combined_minimum_size().x
	var row := control is BoxContainer and not (control as BoxContainer).vertical
	var widest := 0.0
	for child in control.get_children():
		if child is Control and (child as Control).visible: widest = maxf(widest, (child as Control).get_combined_minimum_size().x)
	for child in control.get_children():
		if not child is Control or not (child as Control).visible: continue
		var own := (child as Control).get_combined_minimum_size().x
		_wrap_rows(child, room - (need - own) if row else room - (need - widest))


## 🛑 A card wider than its width costs a screen ("why is my title cut on phones?") — say so once, in debug builds, with
##    the widest section, so the row that will not wrap is found at once.
func _warn_too_wide(width: float) -> void:
	if _warned_width or not OS.is_debug_build() or Engine.is_editor_hint(): return
	_warned_width = true
	var widest := ""
	var most := 0.0
	for section: Control in [header, toolbar, body, status, footer]:
		var need := section.get_combined_minimum_size().x
		if section.visible and need > most:
			most = need
			widest = String(section.name)
	push_warning("gohud: %s needs %.0f wide but its card gets %.0f — it hangs off the screen. The widest section is %s (%.0f): let its rows wrap or shrink (a button text set after styling is re-fitted by `_wrap_to_width`; a `go_no_wrap` control is not)."
		% [String(get_path()) if is_inside_tree() else String(name), card.size.x, width, widest, most])


## Drops padding and title size one step when space runs short — making room for content on small screens.
##
## Pass `room` (greater than 0) to drop a step **when the content overflows that height** as well — a form with the
## virtual keyboard covering half the screen, say: not much room, yet everything has to be visible.
## 📏 And a step **when the content is wider than `width`** (the card width this relayout applies): a centred card wider
##    than its area hangs off both edges, so 12 dp of padding a side is worth more than a roomy frame (a 327-dp phone,
##    2026-11-02 — a four-cell filter row was 256 wide in a 278 card padded 20). If the dense step is still too wide, the
##    segmented rows take their small cells (`_tighten_segments`) — what is still too wide after that says so (`_warn_too_wide`).
## Pass `width` (greater than 0) — the card width this relayout is about to apply — and the content is measured **at that
## width, after the layout has been sorted** (`_sort_now`).
## 🛑 Measuring before the sort reads the *previous* width and density: a wrapping row (`HFlowContainer` of reward cards)
##    that fits two per line in one step wraps to one per line in the other, so the card flipped between the two
##    every frame — title size, column count, scrollbar and height all jumping (Laryen supply crate, 2026-10-03).
## 🔑 Both steps are measured, each at its own settled layout, and the roomier one is kept **only if it fits** — a pure
##    function of (width, room, content). The old slack rule (return to normal density only below 0.85·room) could not stop this: dense
##    content ≤ 0.85·room while roomy content > room alternates forever.
func _update_density(room := 0.0, width := 0.0) -> void:
	var small := _always_dense()
	if not small and (room > 0.0 or width > 0.0):
		_apply_density(false, width)
		small = (room > 0.0 and _desired_height() > room) or _too_wide(width)
	_apply_density(small, width)
	# Still wider at the dense step: the segmented rows take their small cells (`GoStyle.tighten_segmented`), then measure again.
	if _too_wide(width) and _tighten_segments(): _apply_density(small, width)


## Dense whatever its content: [member compact], or a screen under 420 dp tall.
func _always_dense() -> bool:
	return compact or get_viewport_rect().size.y < 420


## 📏 Is the content wider than the card's [param width] (0: not asked)? A wrapping label's minimum is its longest word,
## so this reads the same at any width — it needs no sort.
func _too_wide(width: float) -> bool:
	return width > 0.0 and card.get_combined_minimum_size().x > width + 0.5


## Gives every segmented row in the toolbar, body, status and footer its small cells — the last step before a card is wider
## than its screen: a segmented cell is one word or an icon, so wrapping never narrows it (`_wrap_to_width`), but its padding
## and its 1.5 × touch floor can give way (`GoStyle.tighten_segmented`). True when a row changed.
func _tighten_segments() -> bool:
	var changed := false
	for section: Control in [toolbar, body, status, footer]:
		changed = _tighten_in(section) or changed
	return changed


static func _tighten_in(node: Node) -> bool:
	var changed := false
	if node is HBoxContainer and node.has_meta(&"go_segmented"): changed = GoStyle.tighten_segmented(node as HBoxContainer)
	for child in node.get_children(): changed = _tighten_in(child) or changed
	return changed


func _apply_density(small: bool, width: float) -> void:
	_dense = small
	# The look may frame the window itself (`GoSkin.window_padding` / `window_gap`): the game's card pads with its
	# own face and keeps its rows 8 apart on every screen.
	var skin := GoUi.skin()
	var next := skin.window_padding()
	if next < 0: next = GoUi.metric(GoTheme.PADDING_COMPACT if small else GoTheme.PADDING)
	var rows := skin.window_gap()
	var spacing := rows if rows >= 0 else GoUi.metric(GoTheme.GAP_SMALL if small else GoTheme.GAP)
	# 🛑 Compared with what is applied, not remembered — a look that pads 0 would match the first value and never dress.
	if _content_padding != next or _margin.get_theme_constant(&"margin_left") != next:
		_content_padding = next
		GoStyle.insets(_margin, next)
		if _overhang.y > 0.0: _apply_overhang()
		if scroll != null: scroll.set_panel_padding(next)
	if _column.get_theme_constant(&"separation") != spacing:
		_column.add_theme_constant_override(&"separation", spacing)
	# The body's rows take the look's gap too — and only what this surface set is put back: a host's own gap stays.
	if rows >= 0:
		if not body.has_meta(&"go_look_gap") or body.get_theme_constant(&"separation") != rows:
			body.set_meta(&"go_look_gap", true)
			body.add_theme_constant_override(&"separation", rows)
	elif body.has_meta(&"go_look_gap"):
		body.remove_meta(&"go_look_gap")
		body.add_theme_constant_override(&"separation", GoUi.metric(GoTheme.GAP))
	var role := GoTheme.ROLE_BODY if small else GoTheme.ROLE_SUBTITLE
	if title_label.get_meta(&"go_text_role", &"") != role:
		GoStyle.typography(title_label, role)
		# typography() lifts the size override — a title on a plate measures itself again at its new role.
		title_label.remove_meta(&"go_title_fit")
		_fit_title()
	if width > 0.0: _sort_now(width)


## Gives the card `width` and sorts its whole subtree right now, top-down, so that wrapping rows and labels report the
## minimum size they have **at that width** (the engine would only do it at the end of the frame).
func _sort_now(width: float) -> void:
	card.size = Vector2(width, maxf(card.size.y, 1.0)).round()
	_sort_subtree(card)


func _sort_subtree(node: Node) -> void:
	if node is Container: node.notification(Container.NOTIFICATION_SORT_CHILDREN)
	# 🛑 A direct sort emits no `sort_children`, so the head's buttons are seated here too.
	if node == header: _seat_head_buttons()
	for child in node.get_children():
		if child is Control and child.visible: _sort_subtree(child)


## The card's inner padding (dp) — one step smaller on narrow screens. 🔑 Decided after `relayout`.
func content_inset() -> int:
	return _content_padding


## The **actually applied** gap (dp) between header, pinned rows, body and footer — one step smaller on narrow screens.
func section_gap() -> int:
	return _column.get_theme_constant(&"separation")


## The card height the content asks for (padding + header + pinned rows + body + footer).
## 🛑 Leave `toolbar` out and a sheet with its search field on comes up exactly that much shorter, clipping the last row of the list.
## 🛑 Section gaps are counted from the **value actually applied** — hard-coding the `gap` token grew the card by that difference
##    at every section on narrow screens (where the gap is `gap_small`), opening a hole between body and buttons in short confirmations.
func _desired_height() -> float:
	# The card face's own padding (a painted card pads with its face) and the padding inside it.
	var face := card.get_theme_stylebox(&"panel")
	var desired := float(_content_padding * 2)
	if face != null: desired += face.get_margin(SIDE_TOP) + face.get_margin(SIDE_BOTTOM)
	# The head starts above the card's top edge: the padding's top margin is negative by the card's top and the rise.
	if _overhang.y > 0.0: desired -= float(_content_padding) + _card_top() + _overhang.y
	var gap := float(section_gap())
	if header.visible: desired += header.get_combined_minimum_size().y + gap
	if toolbar.visible: desired += toolbar.get_combined_minimum_size().y + gap
	desired += body.get_combined_minimum_size().y
	if status.visible: desired += status.get_combined_minimum_size().y + gap
	if footer.visible: desired += footer.get_combined_minimum_size().y + gap
	return desired


## Attaches beside the given control — to the right if the minimum width fits there, otherwise to the wider side, and if
## neither fits, pulled inside the screen (`anchor_align` `AUTO`; `START` / `END` line an edge up with the anchor's).
## Opens upward when there is less room below than above.
func _relayout_anchor(area: Rect2) -> void:
	var anchor := anchor_control.get_global_rect()
	if fit_mode == FitMode.SCALE:
		_relayout_anchor_scale(area, anchor)
		return
	_unscale()
	var edge := anchor_edge
	var gap := anchor_gap
	var space_right := area.end.x - anchor.position.x - edge
	var space_left := anchor.end.x - area.position.x - edge
	var wide := anchor_width_now()
	var width := wide
	var x := anchor.position.x
	if anchor_align != AnchorAlign.AUTO:
		width = clampf(wide, 1.0, maxf(1.0, area.size.x - edge * 2.0))
		if _aligns_end(anchor, area): x = anchor.end.x - width
	elif space_right < anchor_min_width and space_left < anchor_min_width:
		width = clampf(area.size.x - edge * 2, 1, wide)
		x = area.position.x + edge
	elif space_right >= anchor_min_width or space_right >= space_left:
		width = clampf(space_right, anchor_min_width, wide)
	else:
		width = clampf(space_left, anchor_min_width, wide)
		x = anchor.end.x - width
	# Anchored cards need the same overflow recovery as centred cards. Otherwise a row can force the
	# assigned anchor width wider even though each of its labels can wrap within the requested card.
	_wrap_to_width(width)
	_wrap_rows_to_width(width)
	var below := area.end.y - anchor.end.y - gap - edge
	var above := anchor.position.y - area.position.y - gap - edge
	var opens_up := below < above
	var cap := minf(anchor_max_height, area.size.y * height_ratio_cap())
	var height := clampf(above if opens_up else below, 0, cap)
	if fit_content: height = minf(height, _desired_height())
	# A long anchored list still needs one usable touch row. If the preferred side is
	# too short, borrow room across the anchor and let the normal safe-area clamp place it.
	var body_height := body.get_combined_minimum_size().y
	var chrome := _desired_height() - body_height
	height = maxf(height, minf(cap, chrome + minf(body_height, GoUi.metric(GoTheme.TOUCH))))
	card.size = Vector2(maxf(1, width), maxf(1, height)).round()
	# When the pinned header and footer are bigger than the room left, the card grows to its minimum size — then it is pushed inside the screen.
	var y := anchor.position.y - gap - card.size.y if opens_up else anchor.end.y + gap
	y = clampf(y, area.position.y + edge, maxf(area.position.y + edge, area.end.y - edge - card.size.y))
	x = clampf(x, area.position.x + edge, maxf(area.position.x + edge, area.end.x - edge - card.size.x))
	# 🛑 Integers — a fractional position makes the size 183.99997 and the body loses 1px (see the `relayout` comment).
	card.position = Vector2(x, y).round()


## The width an anchored card asks for (dp): `anchor_width`, or at 0 its content's — the card's minimum width, no
## narrower than `anchor_min_width` (the game's top-bar cards).
func anchor_width_now() -> float:
	if anchor_width > 0.0: return anchor_width
	return maxf(anchor_min_width, card.get_combined_minimum_size().x)


## Does the card line up with the anchor's right edge? `END` (the left one in a right-to-left layout), `START` the
## other; `AUTO` (under `SCALE`) the end whose side of the screen the anchor is on.
func _aligns_end(anchor: Rect2, area: Rect2) -> bool:
	if anchor_align == AnchorAlign.AUTO: return anchor.get_center().x > area.get_center().x
	var rtl := is_inside_tree() and is_layout_rtl()
	return (anchor_align == AnchorAlign.END) != rtl


## 🔑 The game's top-bar card (`MainMenu._place_card`): its natural size — `anchor_width_now()` wide, its content tall —
## shrunk to the safe area less `anchor_edge` (never above 1, never below the fit floor), an edge lined up with the
## anchor's (`anchor_align`), `anchor_gap` under it, moved up when it would run past the bottom. It never opens upward
## and keeps no height cap: it shrinks instead.
func _relayout_anchor_scale(area: Rect2, anchor: Rect2) -> void:
	var safe := area.grow(-anchor_edge)
	var wide := anchor_width_now()
	_update_density(0.0, wide)
	var least := card.get_combined_minimum_size()
	var natural := Vector2(maxf(wide, least.x), maxf(_desired_height(), least.y))
	var factor := clampf(minf(safe.size.x / natural.x, safe.size.y / natural.y), GoUi.config.fit_min_scale, 1.0)
	var drawn := natural * factor
	var x := anchor.end.x - drawn.x if _aligns_end(anchor, safe) else anchor.position.x
	x = clampf(x, safe.position.x, safe.end.x - drawn.x)
	var y := maxf(safe.position.y, minf(anchor.end.y + anchor_gap, safe.end.y - drawn.y))
	# Scaled from the top-left, so `position` is where the scaled card starts.
	card.pivot_offset = Vector2.ZERO
	card.scale = Vector2(factor, factor)
	card.size = natural
	card.position = Vector2(x, y)
	fit_scale = factor
	_scaled = true


## 📐 Magnet Mayhem's `FitBox` for a centred window: the look's width, its content's height, the whole card shrunk
## with its overhang into the safe area less the look's pad (`GoFitBox.place`). A card that would go below the fit
## floor first lets its list (`fit_flex`, or the body's scroll) give up height.
func _relayout_scale(area: Rect2) -> void:
	var look_width := GoUi.skin().window_width()
	var width := max_width if max_width > 0.0 else (look_width if look_width > 0.0 else GoUi.config.surface_max_width)
	var margin := GoFitBox.look_pad()
	var room := area.size - Vector2(margin, margin) * 2.0
	if room.x <= 0.0 or room.y <= 0.0: return # not laid out yet
	_update_density(0.0, width)
	var reach := fit_overhang()
	var height := _fit_height(room.y / GoUi.config.fit_min_scale - (reach.y + reach.w))
	var least := card.get_combined_minimum_size()
	# 🔑 Not rounded: the game's card takes its list's fractional height as it is, and a fit is measured on it.
	var need := Vector2(maxf(width, least.x), maxf(height, least.y))
	fit_scale = GoFitBox.place(card, area, need, reach, margin, fit_screen_share, fit_min_height)
	if _keyboard_px > 0: _keep_focus_above_keyboard(area, need, reach, margin)
	# 🛑 On whole dp, as every card here: at a fractional place the padding's column came out a unit short and the
	#    body scrolled by one (see `relayout`).
	card.position = card.position.round()
	_scaled = true
	repose()


## The card was just placed (by this window's fit, or by a caller's `GoFitBox.place(card, …)`): that place becomes the
## rest the entrance pose (`pose_scale`, `pose_turn`, `pose_offset`) moves the card from.
func repose() -> void:
	if card == null: return
	_pose_base_position = card.position
	_pose_base_scale = card.scale
	_pose_placed = true
	_apply_pose()


func _apply_pose() -> void:
	if card == null or not _pose_placed: return
	var at_rest := is_equal_approx(pose_scale, 1.0) and is_zero_approx(pose_turn) and pose_offset.is_zero_approx()
	if at_rest:
		card.pivot_offset = Vector2.ZERO
		card.rotation = 0.0
		card.scale = _pose_base_scale
		card.position = _pose_base_position
		return
	# About the card's centre: the local centre `c` lands where the placed card's centre is, moved by the offset.
	var c := card.size * 0.5
	card.pivot_offset = c
	card.rotation = pose_turn
	card.scale = _pose_base_scale * pose_scale
	card.position = _pose_base_position + c * _pose_base_scale - c + pose_offset * _pose_base_scale


## With the virtual keyboard up, a `SCALE` window that would shrink below `fit_min_scale` of its resting size to fit
## above the keyboard keeps that readable size instead and slides up, so the field being typed in sits just above the
## keyboard (the top of the card may leave the screen; the rows under the field may sit behind the keyboard).
## 🛑 Squeezing the whole card above a landscape phone's keyboard (vivo V2507A, Gboard's password keyboard with its
##    number row, 2026-10-26) left a card so small the player could not see what they typed.
func _keep_focus_above_keyboard(area: Rect2, need: Vector2, reach: Vector4, margin: float) -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus == null or not card.is_ancestor_of(focus): return
	var squeezed := fit_scale
	var resting := GoFitBox.place(card, GoSafeArea.usable_rect(get_viewport()), need, reach, margin, fit_screen_share, fit_min_height)
	var factor := maxf(squeezed, resting * GoUi.config.fit_min_scale)
	if factor <= squeezed + 0.001:
		fit_scale = GoFitBox.place(card, area, need, reach, margin, fit_screen_share, fit_min_height)
		return
	# Where the field's bottom edge is on the card, at scale 1.
	var field_bottom := (card.get_global_transform().affine_inverse() * focus.get_global_rect().end).y
	var x := area.position.x + floorf((area.size.x - need.x * factor) / 2.0)
	var top := area.position.y + margin + reach.y * factor
	var y := minf(top, area.end.y - margin - field_bottom * factor)
	card.scale = Vector2(factor, factor)
	card.position = Vector2(x, y)
	fit_scale = factor


## The card's height under a `SCALE` fit: its content's, less what its list gives up so the card stays under
## [param most] (`GoFitBox.flex_height`).
func _fit_height(most: float) -> float:
	if is_instance_valid(fit_flex) and fit_flex.is_visible_in_tree() and fit_flex.get_child_count() > 0:
		var content := fit_flex.get_child(0) as Control
		if content != null:
			var others := _desired_height() - fit_flex.get_combined_minimum_size().y
			# 🔑 Whole dp: the card's padding (a MarginContainer) lays its column out on whole units, so a fractional list
			#    left the body a fraction short of its rows and it clipped. Within a unit of the game's.
			var request := content.get_combined_minimum_size().y
			if fit_flex_max_height > 0.0: request = minf(request, fit_flex_max_height)
			var tall := floorf(GoFitBox.flex_height(request, others, most))
			if not is_equal_approx(fit_flex.custom_minimum_size.y, tall): fit_flex.custom_minimum_size.y = tall
		return _desired_height()
	var desired := _desired_height()
	if scroll == null: return desired
	var full := body.get_combined_minimum_size().y
	return desired - full + GoFitBox.flex_height(full, desired - full, most)


## How far the window draws past its card under a `SCALE` fit (left, top, right, bottom, dp at scale 1): the title
## plate hanging over the card and the corner art on it (`GoRibbonHeader.card_overhang`), and the corner close key
## (`show_corner_close`); nothing when the title sits inside the card and the corner key is off.
func fit_overhang() -> Vector4:
	var reach := Vector4.ZERO
	if _overhang.y > 0.0 or _overhang.x > 0.0:
		var art := show_header and corner_now() == HeadCorner.ART
		reach = GoRibbonHeader.card_overhang(card, art, art and show_close_key and not show_corner_close)
	# The corner close key (`show_corner_close`) past the card's top-right corner — both sides, so the card stays centred.
	var key := _corner_close_reach()
	if key > 0.0: reach = Vector4(maxf(reach.x, key), maxf(reach.y, key), maxf(reach.z, key), reach.w)
	return reach


## Takes a `SCALE` fit's scale off the card (and the height it gave `fit_flex`) once the fit stops.
func _unscale() -> void:
	if not _scaled: return
	_scaled = false
	_pose_placed = false
	fit_scale = 1.0
	card.scale = Vector2.ONE
	card.rotation = 0.0
	card.pivot_offset = Vector2.ZERO
	if is_instance_valid(fit_flex): fit_flex.custom_minimum_size.y = 0.0


## 🛑 Under a `SCALE` fit the flex's height is fixed by the fit, so its content's own growth would go unseen: the
##    content's minimum size marks the layout dirty instead.
func _watch_flex(on: bool) -> void:
	if not on:
		if is_instance_valid(_flex_watched) and _flex_watched.minimum_size_changed.is_connected(_mark_layout_dirty):
			_flex_watched.minimum_size_changed.disconnect(_mark_layout_dirty)
		_flex_watched = null
		return
	if fit_flex == null or fit_flex.get_child_count() == 0: return
	_flex_watched = fit_flex.get_child(0) as Control
	if _flex_watched != null: _flex_watched.minimum_size_changed.connect(_mark_layout_dirty)


# ── Taps through the outside-tap layer ───────────────────────────────

## The veil behind the card. 🔑 Where `pass_anchor_taps` / `tap_through` say, it is not there for a tap (`_has_point`),
## so the tap reaches what is under it — on a lower CanvasLayer too.
class Scrim:
	extends ColorRect

	var surface: GoSurface

	func _has_point(point: Vector2) -> bool:
		if surface != null and surface.passes_tap(get_global_transform() * point): return false
		return Rect2(Vector2.ZERO, size).has_point(point)


## Does a tap at [param at] (canvas coordinates) go through to the anchor or a `tap_through` control?
func passes_tap(at: Vector2) -> bool:
	if pass_anchor_taps and is_instance_valid(anchor_control) and anchor_control.is_visible_in_tree() \
			and anchor_control.get_global_rect().has_point(at):
		return true
	for control in tap_through:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(at):
			return true
	return false


## Is [param target] a control taps go through to (`pass_anchor_taps`' anchor, `tap_through`), or inside one?
func _taps_through(target: Control) -> bool:
	if pass_anchor_taps and is_instance_valid(anchor_control) \
			and (target == anchor_control or anchor_control.is_ancestor_of(target)):
		return true
	for control in tap_through:
		if is_instance_valid(control) and (target == control or control.is_ancestor_of(target)): return true
	return false


## The window takes no tap where its veil lets one through (it would stop it behind the veil otherwise).
func _has_point(point: Vector2) -> bool:
	if (pass_anchor_taps or not tap_through.is_empty()) and passes_tap(get_global_transform() * point): return false
	return Rect2(Vector2.ZERO, size).has_point(point)


func _process(_delta: float) -> void:
	if Engine.is_editor_hint(): return
	_sync_active()
	if not _active: return
	close_button.disabled = not close_enabled
	if is_instance_valid(close_key): close_key.disabled = not close_enabled
	if is_instance_valid(corner_close): corner_close.disabled = not close_enabled
	# Without the autoload the keyboard is polled here (with it, it arrives as a signal).
	if _runtime == null and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		_on_keyboard(DisplayServer.virtual_keyboard_get_height())
	# With the keyboard up, moving to another field places the card again (`_keep_focus_above_keyboard`).
	if _keyboard_px > 0 and _scaled:
		var focus := get_viewport().gui_get_focus_owner()
		var focus_id := focus.get_instance_id() if focus != null else 0
		if focus_id != _keyboard_focus_id:
			_keyboard_focus_id = focus_id
			relayout()
	# 🔑 Fit to content **only when something it reads changed** (`_layout_dirty`). An anchored popover still follows
	#    its anchor every frame — the anchor can move (a scrolled list) without telling anyone.
	if _resize_pending or (fit_content and (_layout_dirty or placement == Placement.ANCHOR)):
		# 🛑 Cleared here too, not only in `relayout()` — a subclass that replaces `relayout()` without calling `super()`
		#    never clears them, and the surface went back to laying out every frame (and after one drag, forever).
		_layout_dirty = false
		_resize_pending = false
		relayout()
	_report_height()


func _report_height() -> void:
	if not _height_unreported: return
	_height_unreported = false
	height_changed.emit(height_ratio)


func _on_keyboard(height_px: int) -> void:
	if height_px == _keyboard_px: return
	_keyboard_px = height_px
	relayout()
	# 🛑 Out of the tree (a scene change removes it before freeing it) `get_viewport()` is null — see `GoForm._on_keyboard`.
	if scroll == null or not is_inside_tree(): return
	var focus := get_viewport().gui_get_focus_owner()
	if focus != null and scroll.is_ancestor_of(focus): scroll.ensure_control_visible.call_deferred(focus)


# ── Input ──────────────────────────────────────────────────────────────

func _scrim_input(event: InputEvent) -> void:
	if not dismiss_on_scrim or not is_top(): return
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT): return
	if event.pressed:
		_scrim_pressed = true
		_scrim_origin = event.position
	else:
		# 🛑 Closes **only when the press did not drag** — a drag that started inside the card and ended outside
		#    must not close the window.
		if _scrim_pressed and _scrim_origin.distance_to(event.position) < GoUi.metric(GoTheme.SCROLL_DEADZONE):
			request_close()
		_scrim_pressed = false


## Drag to resize — grab the sheet's header and move it up or down.
func attach_resize_handle(handle: Control) -> void:
	resizable = true
	handle.mouse_filter = Control.MOUSE_FILTER_STOP
	if not handle.gui_input.is_connected(_resize_input): handle.gui_input.connect(_resize_input)
	handle.mouse_default_cursor_shape = Control.CURSOR_VSIZE


func _resize_input(event: InputEvent) -> void:
	if not resizable or not is_top(): return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventScreenTouch:
		_dragging = event.pressed
		_touch_index = event.index if event.pressed else -1


func _input(event: InputEvent) -> void:
	_track_device(event)
	if not is_top():
		_dragging = false
		return
	if GoUi.config.close_on_back and event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		# 🛑 Grab the viewport first: closing can take this surface out of the tree at once (get_viewport() → null),
		#    and an unhandled Escape would then fall through to the game (which may open its menu again).
		var viewport := get_viewport()
		request_back()
		viewport.set_input_as_handled()
		return
	# ⌨️ A window opened with no focus inside (by a pointer, or by a game key — `_track_device`) takes focus with the
	#    first key that moves it: that key is the player saying "I steer by keyboard" (`_track_device` has just said so).
	# 🛑 Left to the engine, nothing happens: with no focused control, `Viewport` looks for the key's starting control
	#    among its own top-level Controls only (gdref 4.7.2 viewport.cpp "Control *from = gui.key_focus"), never inside
	#    a CanvasLayer — so Tab and the arrows did nothing in a window on a layer until the mouse clicked into it.
	#    Only when nothing has focus: a focused control elsewhere (an anchor a tap went through) is the engine's start.
	# 🛑 The key is used up only when focus really landed. A window with nothing focusable inside (arcade_light's keys
	#    never take focus — `GoSkin.control_focus_mode` — so a host reads the arrows itself) must let the key through:
	#    eaten here, every arrow was lost, since the focus owner stays null and each next press was "the first" again.
	if _is_focus_key(event) and get_viewport().gui_get_focus_owner() == null:
		_focus_default()
		if get_viewport().gui_get_focus_owner() != null:
			get_viewport().set_input_as_handled()
			return
	if not _dragging: return
	var dy := 0.0
	if event is InputEventScreenDrag and event.index == _touch_index: dy = event.relative.y
	elif event is InputEventMouseMotion and _touch_index < 0: dy = event.relative.y
	elif (event is InputEventMouseButton and not event.pressed) or (event is InputEventScreenTouch and not event.pressed):
		_dragging = false
		_touch_index = -1
	if not is_zero_approx(dy):
		var area := GoSafeArea.usable_rect(get_viewport())
		var current := height_ratio if height_ratio > 0.0 else GoUi.config.surface_height_ratio
		# 🛑 The same ceiling the layout uses — clamped to 0.95 here while the layout stopped at 0.72, a drag past the
		#    ceiling moved nothing, `height_changed` reported a height that was never drawn, and dragging back down did
		#    nothing until the finger had undone the invisible part.
		height_ratio = clampf(current - dy / maxf(1.0, area.size.y), minf(0.3, height_ratio_cap()), height_ratio_cap())
		# 🔑 Applied once per frame in `_process` (input is flushed before it, so the card still moves in the same frame),
		#    and `height_changed` goes out there too, after the card has the height it reports.
		_resize_pending = true
		_height_unreported = true
	get_viewport().set_input_as_handled()


## Records which device is in use. Events arrive while the window is in the tree even when it is hidden, so
## **the input right before the window opened** (a button tap or the Tab key) is what counts.
## 🛑 Keys are sorted by what they say about the menu. A key that **moves focus** (`FOCUS_ACTIONS`: Tab, Shift+Tab,
##    the arrows) means "I steer by keyboard" — ring on. A key that **answers** the focused control (`ANSWER_ACTIONS`:
##    Enter, Space, Escape) says nothing new, so the mode stays. Any other key is the game's: in a game the keyboard is
##    also the controller, and walking with WASD says nothing about a menu — ring off, as after a click. Before, every
##    key counted as keyboard navigation, so a window opened right after play (a quit confirm from the window's close
##    button) wore the ring on its default button. A focused control without its ring still answers Enter, and the
##    first Tab or arrow shows the ring.
func _track_device(event: InputEvent) -> void:
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventScreenDrag:
		_pointer_navigation = true
	elif event is InputEventJoypadButton:
		_pointer_navigation = false
	elif event is InputEventKey and event.pressed and not event.is_echo():
		if _is_any(event, FOCUS_ACTIONS): _pointer_navigation = false
		elif not _is_any(event, ANSWER_ACTIONS): _pointer_navigation = true


## The actions that move focus between controls.
const FOCUS_ACTIONS: Array[StringName] = [&"ui_focus_next", &"ui_focus_prev", &"ui_up", &"ui_down", &"ui_left",
	&"ui_right"]
## The actions that answer the focused control without moving focus.
const ANSWER_ACTIONS: Array[StringName] = [&"ui_accept", &"ui_select", &"ui_cancel"]


## A fresh press (a key or a gamepad button, not an echo) of an action that moves focus (`FOCUS_ACTIONS`) — the inputs
## `_track_device` reads as steering by keyboard.
static func _is_focus_key(event: InputEvent) -> bool:
	if not (event is InputEventKey or event is InputEventJoypadButton): return false
	if not event.is_pressed() or event.is_echo(): return false
	return _is_any(event, FOCUS_ACTIONS)


static func _is_any(event: InputEvent, actions: Array[StringName]) -> bool:
	for action in actions:
		if InputMap.has_action(action) and event.is_action(action, true): return true
	return false


func _notification(what: int) -> void:
	if (what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_LAYOUT_DIRECTION_CHANGED) \
			and title_label != null:
		_fit_title.call_deferred()
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and GoUi.config.close_on_back and GoUi.config.close_on_os_back \
			and is_top():
		# Deferred so that one OS notification does not close several stacked windows.
		request_back.call_deferred()
