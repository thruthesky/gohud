<h1 align="center">gohud</h1>

<p align="center">
  <b>Game UI for Godot 4.7+ — HUDs, menus, dialogs, sheets, forms and app screens in fourteen looks.</b><br>
  Pure GDScript · MIT · touch, safe-area, keyboard and RTL aware · built for AI coding
</p>

<p align="center">
  <a href="https://thruthesky.github.io/gohud/">Homepage</a> ·
  <a href="https://thruthesky.github.io/gohud/widgets-catalog.html">All widgets</a> ·
  <a href="https://thruthesky.github.io/gohud/theming.html">Theming guide</a> ·
  <a href="https://thruthesky.github.io/gohud/ai.html">AI setup</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="README.ko.md">한국어</a> ·
  <a href="https://thruthesky.github.io/gohud/ko/">한국어 사이트</a>
</p>

<p align="center">
  <img src="https://thruthesky.github.io/gohud/img/showcase-medieval-quests.webp" alt="A character sheet, a satchel of quick slots and a quest journal in the medieval_dark preset" width="860">
</p>

> **Drop it in and it works.** Copy the folder to `res://addons/gohud/` — no autoload, no GDExtension, no project
> setup. Enabling the editor plugin only adds conveniences.

**Version 1.3.0.** Six new looks — arcade, comic and kids, each dark and light, for fourteen presets in all — the
Material 3 Expressive presets with app-screen widgets, the widgets a Flutter app reaches for (a scaffold, lazy lists,
pull to refresh, swipe rows, tab pages, reordering, pinch and zoom, date, time and wheel pickers), edge and side bars
with `GoGrid`, `GoChoiceColumn` for a HUD side bar, and a demo app whose 31-chapter tour plays itself.
Since then (*Unreleased* in the [changelog](CHANGELOG.md)): `arcade_light` now uses Magnet Mayhem’s painted
sprites and white glyphs, with cards, ribbons, keycaps and round badges. `arcade_dark` keeps its code-drawn look.
A scrolled list now stops at a window’s frame instead of sliding over it. Raise the version in `package.json` and
the next `tools/package.sh` run releases it.

## Contents

- [Why gohud](#why-gohud)
- [Fourteen looks, one line](#fourteen-looks-one-line)
- [Install](#install) — [with your AI agent](#let-your-ai-coding-agent-install-it) · [Asset Store or ZIP](#from-the-asset-store-or-a-release-zip) · [git submodule](#as-a-git-submodule)
- [Quick start](#quick-start)
- [A tour in pictures](#a-tour-in-pictures)
- Reference: [Presets](#presets--colours-and-shape) · [Configuration](#configuration) · [Icons](#icons) ·
  [Theming](#theming) · [Widgets](#widget-reference) · [Plugin](#plugin) · [Responsive](#responsive-behaviour) ·
  [Localization](#localization) · [Sound and haptics](#sound-and-haptics) · [Accessibility](#accessibility)
- [Verified](#verified) · [Examples](#examples) · [Website](#documentation-website) · [Development](#development) · [License](#license)

## Why gohud

- **Fourteen presets, one line.** `GoUi.use_preset(GoThemePresets.MEDIEVAL_DARK)` swaps theme, skin and icons
  together — rounded default panels, chamfered sci-fi panels with neon glow, forged medieval frames with engraved
  icons, Material 3 pills and surfaces for app screens, painted arcade keys, inked comic panels, or jelly-candy keys
  for children. Colours **and** shapes change.
- **86 classes of widgets and services.** Floating windows, bottom sheets, `await`-able dialogs, forms, snackbars, prompt cards, coach
  marks, HUD bars, quick slots, inventories, a virtual joystick, charts, pickers, app bars, navigation bars, lazy
  lists and more — see the [tour](#a-tour-in-pictures) or the [All widgets](https://thruthesky.github.io/gohud/widgets-catalog.html) page.
- **1,287 icons, called by name.** Widgets ask for icons by name (`GoIconSet.CLOSE`); 84 are always there, and
  `GoUi.add_icons(GoIconLibrary.icon_set())` adds the 187-icon game set and a 1,000-icon library under any preset.
  Search them in code (`GoUi.icons().search("rain")`) or on the [Icons page](https://thruthesky.github.io/gohud/icons.html).
  Point `GoConfig.icons` at your own SVG set, folder or icon font and every widget follows — or override just a few.
- **Themes are data.** `new_theme.py` writes one JSON file that inherits a built-in theme. The builder generates the
  theme, its control artwork and skin dials, and pushes text, borders and the accent until they pass WCAG contrast checks.
- **One settings resource.** Preset, theme, icons, sizes, breakpoints, surface behaviour, haptics, sound cues and
  strings live in a single `GoConfig` resource that survives add-on updates.
- **Mobile first, desktop ready.** 48 dp touch targets behind smaller visuals, safe-area and keyboard avoidance,
  portrait/landscape sizing, Android Back handling, focus rings only for keyboard users, strings in 21 languages
  and right-to-left layouts.
- **Uses current Godot features.** `DPITexture` icons stay sharp at any UI scale, `FoldableContainer` sections,
  `accessibility_name` for screen readers, `mouse_behavior_recursive` for input-transparent notices,
  `last_wrap_alignment` for flowing rows.
- **Built for AI coding.** The gohud skill teaches Claude Code, Codex and other agents the whole API, with templates
  and recipes — paste [one prompt](#let-your-ai-coding-agent-install-it) and the agent installs everything.
- **Pure GDScript, MIT.** No autoload required, no engine module, no GDExtension. Code, icons and artwork are MIT;
  1,171 icons use path data from Tabler Icons (MIT); the bundled Cinzel, Roboto, Nunito and Noto Sans CJK fonts are under the SIL OFL 1.1.

## Fourteen looks, one line

```gdscript
GoUi.use_preset(GoThemePresets.MEDIEVAL_DARK)   # before building UI — theme, skin and icons together
```

Every picture below is the same code — only the preset changes. Each look shows a different page of widgets.

<table>
  <tr>
    <th width="50%">Dark</th>
    <th width="50%">Light</th>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/default_dark.webp" alt="default_dark: settings, choices and alerts"><br><b>Default</b> — <code>default_dark</code></td>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/default_light.webp" alt="default_light: inventory, prompts and navigation"><br><b>Default</b> — <code>default_light</code></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/scifi_dark.webp" alt="scifi_dark: status bars, buttons and quick slots"><br><b>Sci-fi</b> — <code>scifi_dark</code></td>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/scifi_light.webp" alt="scifi_light: leaderboard, range slider, gift code and daily rewards"><br><b>Sci-fi</b> — <code>scifi_light</code></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/medieval_dark.webp" alt="medieval_dark: stat radar, text fields and chips"><br><b>Medieval</b> — <code>medieval_dark</code></td>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/medieval_light.webp" alt="medieval_light: donut chart, list rows and progress"><br><b>Medieval</b> — <code>medieval_light</code></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/material_dark.webp" alt="material_dark: joystick, wheel picker and split button"><br><b>Material 3</b> — <code>material_dark</code></td>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/material_light.webp" alt="material_light: app bar, stepper and tab view"><br><b>Material 3</b> — <code>material_light</code></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/arcade_dark.webp" alt="arcade_dark: chunked status bars, painted keys and quick slots"><br><b>Arcade</b> — <code>arcade_dark</code></td>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/arcade_light.webp" alt="arcade_light: inventory, prompts and navigation"><br><b>Arcade</b> — <code>arcade_light</code></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/comic_dark.webp" alt="comic_dark: settings, choices and alerts"><br><b>Comic</b> — <code>comic_dark</code></td>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/comic_light.webp" alt="comic_light: reorder list, swatches and date picker"><br><b>Comic</b> — <code>comic_light</code></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/kids_dark.webp" alt="kids_dark: status bars, jelly keys and quick slots"><br><b>Kids</b> — <code>kids_dark</code></td>
    <td><img src="https://thruthesky.github.io/gohud/img/themes/kids_light.webp" alt="kids_light: donut chart, list rows and progress"><br><b>Kids</b> — <code>kids_light</code></td>
  </tr>
</table>

### One dialog, fourteen looks

The same confirmation, opened over the same little game with its HUD, joystick and quick slots:

<p>
  <img src="https://thruthesky.github.io/gohud/img/popups/look-default_dark.webp" alt="default_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-scifi_dark.webp" alt="scifi_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-medieval_dark.webp" alt="medieval_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-material_dark.webp" alt="material_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-arcade_dark.png" alt="arcade_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-comic_dark.png" alt="comic_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-kids_dark.webp" alt="kids_dark" width="108">
</p>
<p>
  <img src="https://thruthesky.github.io/gohud/img/popups/look-default_light.webp" alt="default_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-scifi_light.webp" alt="scifi_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-medieval_light.webp" alt="medieval_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-material_light.webp" alt="material_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-arcade_light.png" alt="arcade_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-comic_light.png" alt="comic_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/popups/look-kids_light.webp" alt="kids_light" width="108">
</p>

### The widget gallery on a phone

`examples/gallery/gallery.tscn` at 390×844, in every preset:

<p>
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-default_dark.webp" alt="Gallery in default_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-scifi_dark.webp" alt="Gallery in scifi_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-medieval_dark.webp" alt="Gallery in medieval_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-material_dark.webp" alt="Gallery in material_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-arcade_dark.png" alt="Gallery in arcade_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-comic_dark.png" alt="Gallery in comic_dark" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-kids_dark.webp" alt="Gallery in kids_dark" width="108">
</p>
<p>
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-default_light.webp" alt="Gallery in default_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-scifi_light.webp" alt="Gallery in scifi_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-medieval_light.webp" alt="Gallery in medieval_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-material_light.webp" alt="Gallery in material_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-arcade_light.png" alt="Gallery in arcade_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-comic_light.png" alt="Gallery in comic_light" width="108">
  <img src="https://thruthesky.github.io/gohud/img/presets/gallery-kids_light.webp" alt="Gallery in kids_light" width="108">
</p>

| Preset | In one line |
|---|---|
| `default_dark` · `default_light` | The original gohud: rounded corners, a soft blue accent, graded shadows |
| `scifi_dark` · `scifi_light` | Chamfered corners, cyan neon edges and glow, a hexagonal joystick, targeting-bracket focus |
| `medieval_dark` · `medieval_light` | Iron and leather or parchment, antique-gold frames, rivets, engraved icons, Cinzel headings |
| `material_dark` · `material_light` | Material 3 for app screens: pill buttons, 28 dp dialogs, filled cards, M3 switches, Roboto |
| `arcade_light` | Magnet Mayhem’s painted sprites: green primary keys, blue info keys, cards, ribbons, keycaps and glyphs |
| `arcade_dark` | A code-drawn arcade cabinet: glossy pill keys, thick framed boards, a gold title ribbon, chunked bars |
| `retro_light` · `retro_dark` | **Arcade's copy, free to change** (`GoThemePresets.RETRO_LIGHT` / `RETRO_DARK`): the same painted keys, cards and gold ribbons from its own palettes, generators (`tools/theme_retro*.py`), skins (`GoSkinRetro`, `GoSkinRetroPainted`) and art (`assets/retro_light/`), so restyling it never moves a game that uses arcade. Already different: a blue plain key, tighter pills (16 dp sides, 20 dp label), a 28 dp ribbon title, a solid white HUD panel and notice with an ink rim, no corner magnet — and lean: no font of its own and none of arcade's game screens (scoreboard, leaderboard, stage select, World Tour, reward rows), about 0.7 MB of art in a build. The host's font draws the text. |
| `comic_dark` · `comic_light` | A comic panel: a bold ink outline and a hard shadow, a yellow caption box behind titles |
| `kids_dark` · `kids_light` | A toy box: jelly-candy keys and panels that squish under the finger, a rainbow joystick |

The full description of every preset, Material 3's token mapping and how to make your own theme are in the
[Presets reference](#presets--colours-and-shape) below.

## Install

Requires **Godot 4.7 or newer**. 4.7 is the supported floor and is recorded in `GoUi.MIN_ENGINE`;
`tools/check_all.sh` and CI run the suite on 4.7. gohud relies on APIs introduced in 4.5 (`DPITexture`,
`FoldableContainer`, accessibility properties), so engines before 4.5 fail while parsing.

### Let your AI coding agent install it

Paste this into Claude Code or Codex (or any coding agent that can run shell commands) inside your Godot project. It
installs the **gohud skill** — the full API, templates and recipes — and the add-on itself, then writes your menus,
HUDs and dialogs the gohud way.

```text
Install gohud for this Godot 4.7+ project, then use it for all game UI
(menus, HUD bars, quick slots, dialogs, bottom sheets, forms, themes).

1. Install the gohud AI skill.
   Claude Code - run these two commands in a shell:
     claude plugin marketplace add thruthesky/gohud
     claude plugin install gohud@gohud
   Any other agent (Codex, Cursor, Gemini CLI, ...):
     git clone --depth 1 https://github.com/thruthesky/gohud.git /tmp/gohud
     Copy /tmp/gohud/skills/gohud into whichever of these folders this agent reads:
     ~/.claude/skills/gohud, .claude/skills/gohud, .agents/skills/gohud.

2. Install the add-on itself, unless addons/gohud/plugin.cfg already exists here.
   In a git repository:
     git submodule add https://github.com/thruthesky/gohud.git addons/gohud
   Otherwise copy the clone to addons/gohud without its .git folder.
   Then run: godot --headless --path . --import
   (If godot is not on PATH, ask me where Godot 4.7+ is.)

3. Check the result: addons/gohud/plugin.cfg exists and the import printed
   no "SCRIPT ERROR" or "Parse Error" lines.

4. A new skill loads when the agent starts. Tell me if I have to restart you,
   then tell me what gohud can do and how to preview it.

Docs: https://thruthesky.github.io/gohud/
```

After a restart the agent knows gohud, and these commands open it in its own Godot window — no editor, no scene to find:

| Command | What it does |
|---|---|
| **`/gohud:preview`** | The **widget gallery** — every widget, a picker for all fourteen presets and the full icon set. Inside your project it uses your `addons/gohud`; without one, the copy bundled with the plugin |
| **`/gohud:preview demo`** | The **demo app** — a home screen, the 31-chapter guided tour that plays itself with real input, and *Explore widgets* to try one by hand |
| `/gohud:preview medieval` | Character sheet, satchel and quest journal in the medieval presets |
| `/gohud:preview icons` | Buttons made from the 1,000-icon library, with a live search |
| `/gohud:preview gallery --preset arcade_dark --phone` | One preset in a 390×844 phone window; `--size 1920x1080` for any size |
| `/gohud:preview res://ui/main_menu.tscn` | A scene of your own project, run inside that project |
| `/gohud:preview list` | Every target, preset id and demo chapter |
| `/gohud:features` · `/gohud:features hud` | Every feature, grouped, one line of code each — or one area in depth |
| `/gohud:update` | Updates the add-on and the skill together, then checks that they agree (`check` only reports) |

Installed as a plain skill in `~/.claude/skills/gohud`, write them with a space: `/gohud preview demo`. Previews need
Godot 4.7+ on your `PATH` (or `--godot /path/to/godot`). Or just ask: *"Build a pause menu with gohud"* or *"Add HP
bars and quick slots to my HUD in the sci-fi preset."* More on the [AI setup page](https://thruthesky.github.io/gohud/ai.html).

### From the Asset Store or a release ZIP

Extract into your project root so that you get `res://addons/gohud/`. That is all you need.
Optionally enable **Project → Project Settings → Plugins → gohud** (see [Plugin](#plugin)).

### As a git submodule

The repository root **is** the add-on folder, so it lands exactly where Godot expects it — handy when you develop
gohud alongside your game:

```bash
git submodule add https://github.com/thruthesky/gohud.git addons/gohud
git submodule update --init
```

Edit files in place, commit and push **inside** `addons/gohud`, then commit the updated submodule
pointer in your game. For reproducible builds, pin a tag or commit
(`git -C addons/gohud checkout v1.0.0`).

## Quick start

A confirmation you can `await`:

```gdscript
extends Node

func _ready() -> void:
	var dialogs := GoDialogs.new()
	add_child(dialogs)
	if await dialogs.confirm("Delete save", "This cannot be undone."):
		print("deleted")
```

For an irreversible action, pass `destructive = true` (the last argument of `confirm()`) and the
confirm button is drawn as a filled danger button.

A bottom sheet with a sticky search field and footer:

```gdscript
var sheet := GoSheet.new()
add_child(sheet)
sheet.open("Inventory")
sheet.toolbar().add_child(GoStyle.line_edit("Search…"))
sheet.toolbar().visible = true
for item in items:
	sheet.body.add_child(GoStyle.list_button(GoIconSet.BOX, item.name, _use.bind(item),
		Color.TRANSPARENT, item.description, false))
sheet.footer().add_child(GoStyle.button("Close", sheet.close, GoStyle.Tone.PRIMARY))
sheet.footer().visible = true
```

Rows with a description get equal top and bottom padding, and the title/description pair stays
vertically centred beside the icon even when the row grows taller.

A HUD corner:

```gdscript
var corner := GoHudAnchor.new()
corner.spot = GoHudAnchor.Spot.TOP_LEFT
corner.landscape_spot = GoHudAnchor.Spot.TOP_RIGHT
add_child(corner)

var hp := GoBar.new()
hp.label_text = "HP"
hp.ink = GoUi.color(GoTheme.DANGER_FILL)   # fill-only token: vivid on light themes too
hp.custom_minimum_size.x = 180
corner.add_child(hp)
hp.set_values(320, 500)
```

If a scrolling screen shares the display with that HUD, tell the form to keep clear of it — otherwise the
content slides underneath and the two sets of text overlap:

```gdscript
form.avoid_hud = true                 # keeps clear of every visible GoHudAnchor
joystick_anchor.reserve_space = false # …except ones that only appear under a finger
```

Each HUD rectangle is avoided in whichever direction costs the least area, so a bar in the top-right
corner is stepped around **downwards** on a portrait phone and **sideways** in landscape.

The nine spots divide the screen but do not guarantee the pieces miss each other: a wide snackbar at
`TOP_CENTER` lands squarely on a health bar at `TOP_RIGHT`. Tell the transient one to step aside:

```gdscript
notice_anchor.avoid_peers = true      # settles below the fixed HUD, keeping its horizontal alignment
notice_anchor.reserve_space = false   # and does not push the page around while it is up
```

## A tour in pictures

Every picture is the real widget, photographed by `tests/site_widget_shots.gd` in `default_dark` unless noted.
Each widget has its own page with code on the [All widgets](https://thruthesky.github.io/gohud/widgets-catalog.html)
site, in seventeen languages.

### Popups over a game

Windows open over the game, not instead of it: panels are 80 % opaque by default so the player stays oriented, the
scrim dims the world, and Escape or Android Back closes only the topmost one.

<table>
  <tr>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/dialog-confirm.webp" alt="A confirm dialog over a game" width="190"><br><code>GoDialogs.confirm()</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/sheet.webp" alt="An inventory bottom sheet with a search field" width="190"><br><code>GoSheet</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/coach-mark.webp" alt="A coach mark pointing at a real control" width="190"><br><code>GoCoachMark</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/drawer-left.webp" alt="A drawer sliding in from the left" width="190"><br><code>GoDrawer</code></td>
  </tr>
  <tr>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/popover.webp" alt="An item popover beside a quick slot" width="190"><br><code>GoPopover</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/prompt-card.webp" alt="A non-blocking prompt card" width="190"><br><code>GoPromptCard</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/snackbar.webp" alt="A snackbar with an action" width="190"><br><code>GoSnackbar</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/context-menu.webp" alt="A long-press context menu" width="190"><br><code>GoContextMenu</code></td>
  </tr>
  <tr>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/dialog-choose.webp" alt="Choose one of a few options" width="190"><br><code>GoDialogs.choose()</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/combobox.webp" alt="A combobox that searches inside names" width="190"><br><code>GoCombobox</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/surface-date.webp" alt="A date picker in a floating surface" width="190"><br><code>GoSurface</code> + <code>GoDatePicker</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/console.webp" alt="The developer console" width="190"><br><code>GoConsole</code></td>
  </tr>
</table>

The [popups guide](https://thruthesky.github.io/gohud/widgets-popups.html) shows every popup in every look.

### HUD

<table>
  <tr>
    <td width="50%"><img src="https://thruthesky.github.io/gohud/img/widgets/gobar.webp" alt="HP, MP and XP bars"><br><b><code>GoBar</code></b> — HP/MP/XP bars with value, fraction or percent readouts and eased changes</td>
    <td width="50%"><img src="https://thruthesky.github.io/gohud/img/widgets/goslot.webp" alt="Quick slots with counts, key hints and cooldowns"><br><b><code>GoSlot</code></b> — quick slots: icon, quantity, cooldown and shortcut on one face</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/goslotgrid.webp" alt="An inventory grid"><br><b><code>GoSlotGrid</code></b> — an inventory of slot cells</td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gostyle-hud_panel.webp" alt="A HUD panel"><br><b><code>GoStyle.hud_panel()</code></b> — the quiet panel a HUD sits on</td>
  </tr>
  <tr>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/widgets/gojoystick.webp" alt="A virtual joystick" width="220"><br><b><code>GoJoystick</code></b> — fixed, follow or relative, with a dead zone</td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/widgets/goradar.webp" alt="A stat radar with a dashed comparison" width="260"><br><b><code>GoRadar</code></b> — the stat pentagon, dashed for the gear you are about to equip</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/godonut.webp" alt="A donut chart with a legend"><br><b><code>GoDonut</code></b> — damage share or currency splits, said in words as well as colour</td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gorewardcalendar.webp" alt="A daily reward calendar"><br><b><code>GoRewardCalendar</code></b> — daily attendance: claimed, today, still to come</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gokbd.webp" alt="Key hints read from the InputMap"><br><b><code>GoKbd</code></b> — key caps that read the real binding from the InputMap</td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/widgets/gochoicecolumn.webp" alt="A choice column for a HUD side bar" width="200"><br><b><code>GoChoiceColumn</code></b> — a summon list on a HUD side bar, one tap acts</td>
  </tr>
</table>

### Buttons, choices and settings

<table>
  <tr>
    <td width="50%"><img src="https://thruthesky.github.io/gohud/img/widgets/gostyle-button.webp" alt="Primary, normal, outlined and danger buttons"><br><b><code>GoStyle.button()</code></b> — tones: primary, normal, outlined, bare, compact, danger</td>
    <td width="50%"><img src="https://thruthesky.github.io/gohud/img/widgets/gostyle-toggle.webp" alt="Toggles and checkboxes"><br><b><code>GoStyle.toggle()</code></b> · <code>checkbox()</code> — settings rows</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gostyle-tabs.webp" alt="Tabs"><br><b><code>GoStyle.tabs()</code></b></td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gostyle-segmented.webp" alt="A segmented control"><br><b><code>GoStyle.segmented()</code></b> — exactly one of a few</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gostyle-slider.webp" alt="A slider"><br><b><code>GoStyle.slider()</code></b></td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gostyle-chip.webp" alt="Chips"><br><b><code>GoStyle.chip()</code></b> · <code>filter_chip()</code> · <code>input_chip()</code></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gostyle-alert.webp" alt="Success, info, warning and danger alerts"><br><b><code>GoStyle.alert()</code></b></td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gostyle-list_row.webp" alt="List rows with icons and descriptions"><br><b><code>GoStyle.list_button()</code></b> — rows with an icon and a description</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gostyle-foldable.webp" alt="Foldable sections"><br><b><code>GoStyle.foldable()</code></b> — sections on <code>FoldableContainer</code></td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gostyle-card.webp" alt="Cards"><br><b><code>GoStyle.card()</code></b></td>
  </tr>
</table>

### Forms and input

<table>
  <tr>
    <td width="50%"><img src="https://thruthesky.github.io/gohud/img/widgets/gofield.webp" alt="A field with a label, hint and error"><br><b><code>GoField</code></b> — label, control, hint and per-field errors</td>
    <td width="50%"><img src="https://thruthesky.github.io/gohud/img/widgets/goform.webp" alt="A form that caps its width"><br><b><code>GoForm</code></b> — caps its width, avoids the keyboard and the HUD</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/goinputgroup.webp" alt="An input group with a button"><br><b><code>GoInputGroup</code></b> — an input and its buttons welded into one shape</td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gocodeinput.webp" alt="A gift code input"><br><b><code>GoCodeInput</code></b> — coupon and gift codes; paste, autofill and IME still work</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gocombobox.webp" alt="A combobox"><br><b><code>GoCombobox</code></b> — searches inside names, not just from their start</td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gorangeslider.webp" alt="A range slider"><br><b><code>GoRangeSlider</code></b> — two handles that never cross</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/godatepicker.webp" alt="A date picker"><br><b><code>GoDatePicker</code></b> — a month to tap, or a range</td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gotimepicker.webp" alt="A time picker dial"><br><b><code>GoTimePicker</code></b> — the clock dial, AM/PM or 24-hour</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gowheelpicker.webp" alt="A wheel picker"><br><b><code>GoWheelPicker</code></b> — a wheel that settles one item on its band</td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gosplitbutton.webp" alt="A split button" width="200"><br><b><code>GoSplitButton</code></b> — "Send ▾"</td>
  </tr>
</table>

### App screens, lists and data

<table>
  <tr>
    <td width="50%"><img src="https://thruthesky.github.io/gohud/img/widgets/goappbar.webp" alt="A top app bar"><br><b><code>GoAppBar</code></b> — lifts once the page under it scrolls</td>
    <td width="50%"><img src="https://thruthesky.github.io/gohud/img/widgets/gonavbar.webp" alt="A navigation bar with a badge"><br><b><code>GoNavBar</code></b> — three to five destinations, or a rail</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gosearchbar.webp" alt="A search bar"><br><b><code>GoSearchBar</code></b></td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gofab.webp" alt="Floating action buttons"><br><b><code>GoFab</code></b> — 40 to 96 dp, or extended with a label</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gotable.webp" alt="A sortable table"><br><b><code>GoTable</code></b> — numbers sort as numbers</td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/golistview.webp" alt="A lazy list view"><br><b><code>GoListView</code></b> — builds only the rows in view</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/goswiperow.webp" alt="Swipe rows"><br><b><code>GoSwipeRow</code></b> — swipe a row aside to delete or archive</td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/goreorderlist.webp" alt="A reorderable list"><br><b><code>GoReorderList</code></b> — drag rows into order</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gostepper.webp" alt="A stepper"><br><b><code>GoStepper</code></b> — numbered steps with a gate per step</td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gotabview.webp" alt="A tab view"><br><b><code>GoTabView</code></b> — tabs over pages that swipe</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/goprogress.webp" alt="Wavy and flat progress"><br><b><code>GoProgress</code></b> · <code>GoLoadingIndicator</code> — Material 3 Expressive waits</td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gobanner.webp" alt="A banner"><br><b><code>GoBanner</code></b> — a message that stays until dealt with</td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gocarousel.webp" alt="A carousel"><br><b><code>GoCarousel</code></b> — never moves on its own</td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/gopagination.webp" alt="Pagination"><br><b><code>GoPagination</code></b> — numbered pages or <i>Load more</i></td>
  </tr>
</table>

### Screen layouts

<table>
  <tr>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/widgets/goscaffold.webp" alt="An app screen scaffold" width="190"><br><code>GoScaffold</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/widgets/gohudanchor.webp" alt="HUD anchors in safe-area spots" width="190"><br><code>GoHudAnchor</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/widgets/goleftsidebar.webp" alt="A left side bar" width="190"><br><code>GoLeftSideBar</code></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/widgets/gosurface.webp" alt="A floating surface" width="190"><br><code>GoSurface</code></td>
  </tr>
</table>

### Painted by the skin

A `Theme` cannot change the joystick, quick slots or coach mark — code draws them — so each preset brings a
**skin** that draws them in its own shape. The same row of widgets under seven skins:

<table>
  <tr>
    <td width="50%"><img src="https://thruthesky.github.io/gohud/img/widgets/skin-default_dark.webp" alt="GoSkin"><br><code>GoSkin</code> — default</td>
    <td width="50%"><img src="https://thruthesky.github.io/gohud/img/widgets/skin-scifi_dark.webp" alt="GoSkinSciFi"><br><code>GoSkinSciFi</code></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/skin-medieval_dark.webp" alt="GoSkinMedieval"><br><code>GoSkinMedieval</code></td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/skin-material_dark.webp" alt="GoSkinMaterial"><br><code>GoSkinMaterial</code></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/skin-arcade_dark.png" alt="GoSkinArcade"><br><code>GoSkinArcade</code></td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/skin-comic_dark.png" alt="GoSkinComic"><br><code>GoSkinComic</code></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/skin-kids_dark.webp" alt="GoSkinKids"><br><code>GoSkinKids</code></td>
    <td></td>
  </tr>
</table>

---

# Reference

## Presets — colours *and* shape

A `Theme` can only restyle what the engine draws. Rounded corners are the only corners
`StyleBoxFlat` has, and the joystick, quick slots and coach mark are drawn by code, so a theme alone
can never change their shape. gohud therefore ships **presets**: a theme, a skin and an icon set,
picked as one unit.

```gdscript
GoUi.use_preset(GoThemePresets.MEDIEVAL_DARK)   # before building UI — theme, skin and icons together
```

| Preset | Look | Skin |
|---|---|---|
| `default_dark` | The original gohud: rounded corners, soft blue accent, graded shadows | `GoSkin` |
| `default_light` | The same shapes on a light palette | `GoSkin` |
| `scifi_dark` | Chamfered corners, cyan neon edges and glow, hexagonal joystick, targeting-bracket focus | `GoSkinSciFi` |
| `scifi_light` | The same angular shapes in a bright blueprint palette | `GoSkinSciFi` |
| `medieval_dark` | Dark iron and leather, antique-gold frames, rivets, engraved icons, Cinzel headings | `GoSkinMedieval` |
| `medieval_light` | Parchment, ink and bronze with the same forged frames | `GoSkinMedieval` |
| `material_light` | Material 3 for app screens: pill buttons, 28dp dialogs, filled cards, M3 switches, Roboto headings | `GoSkinMaterial` |
| `material_dark` | The same Material 3 shapes on the dark baseline | `GoSkinMaterial` |
| `kids_light` | For children — the toy box: every key, row, field, bar and panel a jelly candy (`GoStyleBoxJelly` — chunky outline, light top and deeper band, a white shine, a lip that sinks when pressed and a squish under the finger), a sunny ribbon behind window titles and a round candy close button, a crayon colour for each kind of control, candy slots, sticker badges, a rainbow joystick; cream and peach with a grape primary — the host font is kept so non-Latin scripts still draw | `GoSkinKids` |
| `kids_dark` | The same jelly toy box at night: blueberry ground, sunny-yellow primary, mint pills and a mint title ribbon | `GoSkinKids` |
| `comic_light` | A comic panel: a bold ink outline around every key, field, row and panel (`GoStyleBoxComic`) and a hard, faint shadow down and to the right of what stands off the page, gone while pressed; a yellow caption box behind window titles; navy ink on newsprint. The outline width, the shadow size and whether shadows show are one setting each (`GoUi.config.comic_border_width`, `comic_shadow_size`, `comic_shadow`), and `GoStyle.comic_shadow(node, on)` decides for one widget | `GoSkinComic` |
| `comic_dark` | The same comic page at night: chalk ink on navy, a sunny-yellow primary | `GoSkinComic` |
| `arcade_light` | Magnet Mayhem’s painted look: 9-slice PNG keys (`GoStyleBoxSprite`), green primary and success buttons, a blue info button (`GoInfoButton`), red danger and grey neutral buttons; painted cards, insets, keycaps, gold/red ribbons and round badges; the game’s white glyphs with default-icon fallback; a frosted modal scrim and six-chunk gauges. A plain `Button` is the engine's, as in the game (every painted key is a variation). The dropdown keeps the engine's arrow and its list the engine's radio marks, as in the game. Tooltips and container gaps are the engine's. Scroll bars use glossy blue tracks and thumbs. Fields, the horizontal slider and the switch are painted too; tabs and the vertical slider retain the code-drawn arcade shapes | `GoSkinArcadePainted` |
| `arcade_dark` | A code-drawn arcade cabinet at night: navy boards and page, glossy pill keys in bright paints, a gold ribbon and chunked gauges | `GoSkinArcade` |
| `retro_light` · `retro_dark` | **Arcade's copy, free to change** (`GoThemePresets.RETRO_LIGHT` / `RETRO_DARK`): the same painted keys, cards and gold ribbons from its own palettes, generators (`tools/theme_retro*.py`), skins (`GoSkinRetro`, `GoSkinRetroPainted`) and art (`assets/retro_light/`), so restyling it never moves a game that uses arcade. Already different: a blue plain key, tighter pills (16 dp sides, 20 dp label), a 28 dp ribbon title, a solid white HUD panel and notice with an ink rim, no corner magnet — and lean: no font of its own and none of arcade's game screens (scoreboard, leaderboard, stage select, World Tour, reward rows), about 0.7 MB of art in a build. The host's font draws the text. |

Pick one from **Project Settings → gohud → Theme → Preset**, or fill `preset` on your `GoConfig`.
Explicit `theme`, `skin` and `icons` fields still win over the preset, so you can take a preset and
override just one of them.

### Medieval

<img src="https://thruthesky.github.io/gohud/img/medieval-dark.png" alt="medieval_dark: a character sheet, satchel and quest journal built from the standard widgets" width="640">

Run [the medieval example](examples/medieval/medieval.tscn) with F6 to explore a character sheet, a
satchel of quick slots and a quest journal, all built from the standard widgets. Its buttons switch
between iron and parchment and open item details in a `GoDialogs` alert.

- Menu panels carry a rivet and a small corner ornament; the always-visible HUD panel keeps a quiet edge.
- Health, mana and stamina read as red, blue and olive fills.
- The engraved icon set redraws `bag`, `book`, `box`, `coin`, `crown`, `flag`, `heart`, `key`, `map`,
  `potion`, `shield`, `star`, `sword` and `user`, and adds `scroll` and `seal`. Every other name, such
  as `close`, falls back to the default set.
- Only titles and subtitles use the bundled Cinzel font; body text keeps your theme's font. Cinzel
  covers Latin script, so localized headings in other scripts need a font of your own (`shape.fonts`).

### Material 3

`material_light` and `material_dark` bring the Material 3 baseline (source colour `#6750A4`) to app screens —
social, news and shopping apps rather than games. Colours, corner sizes, component sizes and type sizes are the
values of the M3 token set; the generator writes them into gohud's ordinary tokens, so every widget reads them the
way it reads the other presets.

```gdscript
GoUi.config.shrink_type_on_mobile = false        # keep M3's type sizes on phones
GoUi.use_preset(GoThemePresets.MATERIAL_LIGHT)
var tonal := GoUi.color(&"md_secondary_container")   # every M3 colour role is a token as well
```

- Buttons are pills: a 40dp plate inside the 48dp touch target. The normal tone is M3's filled tonal button,
  `Tone.PRIMARY` the filled button, `Tone.BARE` the text button and `Tone.COMPACT` the 32dp extra-small button.
  A press shows the M3 state layer and the squarer pressed corner; a toggled-on button keeps that face (the engine
  draws one face for both), so a choice that must read as chosen belongs in `segmented()` or a filter chip.
- Dialogs and sheets are surface-container-high with 28dp corners, cards are filled with no outline, menus have
  16dp corners, tooltips are inverse-surface, and text fields are outlined (4dp corners, a 3dp primary outline when
  focused). Surfaces are opaque, icons are 24dp, and keyboard focus is the 3dp `secondary` ring 2dp outside the plate.
- Switches (52×32), checkboxes (18dp) and radio buttons (20dp) are drawn to the M3 tokens; the slider has the
  Expressive 16dp track and bar handle, and progress bars run on a `secondary-container` track.
- Text is the bundled Roboto at the M3 sizes and line heights (button and tab labels at weight 500). Body text uses
  it only while your project sets no font (`gui/theme/custom_font` or `gui/theme/custom`), so a Korean, Japanese or
  Chinese font of your own is not replaced.
- The skin, `GoSkinMaterial`, draws the segmented control as the Expressive connected button group (pill ends, 8dp
  inner corners, a 2dp gap, the chosen cell a full `secondary` pill — the small one keeps its pills inside the
  floating toolbar), chips as 32dp assist chips with an 18dp icon and a state layer when pressable, dividers in
  `outline-variant`, badges as filled pills, a drawer as the modal side sheet (16dp on the inner edge only),
  skeletons in `surface-container-highest` and an icon button's glyph at 24dp.
- The app components (below, [App screens](#app-screens)) follow their M3 component tokens here: the navigation
  bar with its 56×32 indicator, the top app bar that lifts on scroll, the FAB sizes, the search bar pill, filter
  and input chips, the floating toolbar, the split button, the wavy progress indicator, the Expressive loading
  indicator and the date picker — and so do the widgets [from Flutter](#from-flutter): the outlined button, the time
  picker's dial and boxes, the date range band, the banner, the stepper's markers, the wheel's band and a lifted row.

Where gohud's own checks win over the spec: on the light preset a card is surface-dim and the raised cell is
outline-variant (gohud keeps panel, card and raised cell 1.12:1 apart), `secondary` and `muted` are both
on-surface-variant, a disabled label stays readable (M3 fades it to 38%), snackbars keep a light plate, a filled
button's focus ring sits inside the plate in its on-colour, and the time picker's AM and PM are 48dp each (M3 splits
80dp into two 40dp halves, too small for a finger) with the hour and minute boxes as tall. A theme cannot hold spring motion, a button's shape
morphing, ripples or dynamic colour. Material is Google's public design system; these are unofficial presets built
from its tokens (material-web `tokens/versions/latest`, Material 3 v34.0.21).

### Arcade, comic and kids

Three looks for games that want to feel painted, inked or made of candy. `arcade_light` uses Magnet Mayhem’s
painted PNGs through `GoStyleBoxSprite` and `GoSkinArcadePainted`: green primary and success keys, blue info keys, grey
neutral keys, red danger keys, cards, ribbons, keycaps and badges. Its white glyphs fall back to gohud’s default
icons when a name is absent. Text fields (`LineEdit`, `TextEdit`) wear the game’s flat field, and the horizontal
slider (with `GoSliderGreen` and `GoSliderCyan`) and the switch are painted sprites; the switch's label stays ink
when it is on, 4 dp from the pill. Tabs and the vertical slider
are the known exception: they keep the arcade’s code-drawn shapes. A centred `GoSurface` is the game’s
`PaintedDialog`: the painted card, 400 dp wide, its rows 8 dp apart (`GoSkin.window_width()`, `GoSkin.window_gap()`), the red magnet in the
ribbon's corner instead of a close button (`GoSurface.corner`; Escape and Back still close it — or
`show_close_key = true` puts a round red close key in the other corner beside it), and a 34 dp title
on a 57 dp ribbon that shrinks to fit, no lower than 24 dp. Its parts are the game's too: `add_inset()`,
`add_line()`, `add_row()` and `add_gloss()` (the pale inset, 10 dp between 46 dp glyph buttons).
`arcade_dark` keeps `GoStyleBoxArcade`; comic and kids use their own `StyleBox` classes.

<table>
  <tr>
    <th width="34%">Arcade light — <code>GoStyleBoxSprite</code></th>
    <th width="33%">Comic — <code>GoStyleBoxComic</code></th>
    <th width="33%">Kids — <code>GoStyleBoxJelly</code></th>
  </tr>
  <tr>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/arcade/sheet-light.png" alt="An arcade_light bottom sheet" width="200"></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/comic/sheet-light.png" alt="A comic_light bottom sheet" width="200"></td>
    <td align="center"><img src="https://thruthesky.github.io/gohud/img/popups/look-kids_dark.webp" alt="A kids_dark dialog" width="200"></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/arcade/gostyle-button-light.png" alt="Painted arcade keys"></td>
    <td><img src="https://thruthesky.github.io/gohud/img/comic/gostyle-button-light.png" alt="Inked comic buttons"></td>
    <td><img src="https://thruthesky.github.io/gohud/img/widgets/skin-kids_dark.webp" alt="Jelly kids widgets"></td>
  </tr>
  <tr>
    <td><img src="https://thruthesky.github.io/gohud/img/arcade/gobar-dark.png" alt="Arcade status bars split into chunks"></td>
    <td><img src="https://thruthesky.github.io/gohud/img/comic/gobar-dark.png" alt="Comic status bars"></td>
    <td><img src="https://thruthesky.github.io/gohud/img/presets/gallery-kids_light.webp" alt="The gallery in kids_light" width="120"></td>
  </tr>
</table>

```gdscript
GoUi.use_preset(GoThemePresets.ARCADE_LIGHT)
shop_button.theme_type_variation = &"GoSuccessButton" # green painted key (arcade_light)
hp.segments = 6                                        # a chunked gauge (-1 asks the look, 0 is smooth)
GoUi.config.comic_shadow = false                       # every comic face drops its shadow at once
```

### Your own theme in one file

Inherit a built-in theme and write only what changes:

```bash
python3 addons/gohud/tools/new_theme.py kingdom --from medieval_dark --title "Kingdom"
python3 addons/gohud/tools/make_theme.py kingdom   # theme .tres, control artwork and skin resource
godot --headless --path . --import                 # import the new artwork once
```

```gdscript
GoUi.use_preset(&"kingdom")   # themes/presets/ is scanned, so it also appears in the preset picker
```

`themes/palettes/kingdom.json` spells out every inherited value, so it doubles as the list of what you
can change. Delete a key to keep the parent's value.

| Block | Controls |
|---|---|
| `from` | The parent: `dark`, `light`, `scifi_dark`, `medieval_dark`, … or another JSON theme. Inheritance cycles fail explicitly. |
| `palette` | Background, three surfaces, border, three text tones, accent, four status colours, scrim, shadow, track, and `*_vivid` fill colours. Text, borders and the accent are pushed to readable contrast by the builder. |
| `shape` | `kind` (`flat`, `cut`, `medieval`) and sizes (`radius`, `radius_small`, `radius_large`, `gap`, `gap_small`, `gap_large`, `padding`, `button_height`, `button_padding`). `cut` adds `cut_ratio`, `cut_max`, `corners`, `glow`, `edge`; `medieval` adds `material` (0 iron, 1 leather, 2 parchment), `grain_alpha`, `ornament_scale`, `bevel_strength` and `fonts` (`title`, `subtitle`, `caption`, `body`, `button` → addon-local `res://` font paths). |
| `skin` | `base` (`default`, `scifi`, `medieval`) and `dials` — 32 numbers such as slot borders, badge padding, joystick rings, chamfers and `slot_rivets`, written to `themes/skins/gohud_skin_<id>.tres` without touching skin code. |
| `icons` | The icon set resource. Kept from a JSON parent when omitted. |
| `dark`, `title` | How the picker lists it. |

Every dial with its default and meaning is listed on the
[theming page](https://thruthesky.github.io/gohud/theming-own.html#own), generated from the skin
scripts. `tools/check_scaffold.sh` builds a throwaway theme on every run, changes its accent and radius,
and checks generation, token propagation and contrast. Use `new_theme.py --new-skin` only when the
drawings themselves must change, and `new_theme.py --remove kingdom` to delete what it created.

A preset kept in your own project rather than inside the add-on is registered in code:

```gdscript
GoThemePresets.register(preload("res://ui/my_preset.tres"))
```

🛑 After generating new SVGs run `godot --headless --path . --import` once — until then the new
theme cannot be loaded.

## Configuration

Create a **GoConfig** resource (FileSystem dock → *New Resource…* → `GoConfig`) and register it in
one of two ways:

- **Project Settings → gohud → Config → Resource** (the field appears once the plugin is enabled), or
- in code, before building UI: `GoUi.config = preload("res://ui/gohud_config.tres")`.

Leave a field empty or at its default to keep gohud's behaviour. Nothing needs to be filled in.

| Group | Fields |
|---|---|
| Appearance | `preset`, `theme`, `token_fallback`, `skin`, `icons`, `color_overrides`, `metric_overrides`, `base_font_size`, `shrink_type_on_mobile`, `button_glow` (**off by default**) |
| Responsive | `scale_enabled` (1 unit = 1 dp, **off by default**), `scale_profile` (`DP` or `PER_INCH`: the base size kept, a handheld shrunk to `per_inch_units` per inch, at least `per_inch_min_height` tall), `mobile_max_dp`, `tablet_max_dp`, `read_gain_*`, `desktop_ui_gain`, `reference_short_side` (`DP`: enlarges a desktop canvas when the window's short side exceeds the reference; 0 = off), `max_window_scale` (4.0: caps that enlargement), `min_canvas_short` (0 = no canvas limit; the one-OS-dp floor takes precedence), `min_dp_per_unit` (1.0: that floor — lower it and a screen narrower than `min_canvas_short` is drawn smaller), `user_scale` (1.0: the player's UI size on the `DP` curve; on `PER_INCH` it multiplies the factor, so below 1 a desktop shows a larger canvas and smaller UI), `form_max_width_*`, `respect_safe_area` |
| Surface | `surface_max_width`, `surface_max_height`, `surface_height_ratio`, `surface_max_height_ratio`, `surface_width_ratio_portrait/landscape`, **`container_alpha`**, **`container_alpha_overrides`**, `dismiss_on_scrim`, **`scrim_blur`** (off: the flat dim instead of the look's blur, for a low quality tier), `surface_fade_in`, `fade_seconds`, `close_button_visual`, `suppress_pointer_focus_ring`, `close_on_back`, `close_on_os_back` (off: Android Back is left to the game) |
| Feedback | `haptics_enabled`, `haptic_tap/light/medium_ms` and amplitudes, `sound_cues` |
| Localization | `text_keys`, `text_overrides`, `number_formatter`, `load_builtin_translations` |
| Accessibility | `min_touch_size`, `reduce_motion`, `autowrap_text` |

Assigning `theme` or `icons` re-lays out open widgets automatically. After changing any other field
from code, call `GoUi.refresh()`.

## Icons

### Using icons

```gdscript
# A ready-to-add Control: TextureRect for texture sets, Label for icon-font sets.
var mark := GoUi.icons().node(GoIconSet.SETTINGS, 20, GoUi.color(GoTheme.SECONDARY))

# Put an icon on any Button (texture sets use Button.icon, font sets add a child label).
GoStyle.apply_icon(save_button, GoIconSet.SAVE)

# Icon-only button: 36 dp visual, 48 dp hit area. The tooltip key also becomes the accessible name.
var close := GoStyle.icon_button(GoIconSet.CLOSE, _on_close, -1, "close")
```

The names you can rely on are the 84 constants on `GoIconSet`. Any other name works too, as long as
a set in the lookup draws it — the medieval set adds `scroll` and `seal` this way. Browse and search every
drawing on the [Icons page](https://thruthesky.github.io/gohud/icons.html) and copy its name.

### Three sets, one lookup — 1,287 drawings

| Set | Names | Constants | Turn it on |
|---|---|---|---|
| Default | 84 | `GoIconSet` | always on |
| Medieval | 16 engraved redraws | — | `GoUi.use_preset(GoThemePresets.MEDIEVAL_DARK)` |
| Game — inventories, shops, items | 187 in 9 groups | `GoGameIcons` | `GoUi.add_icons(GoGameIcons.icon_set())` |
| Library — arrows, devices, weather, sport, faces … | 1,000 in 32 groups | `GoIconLibrary` | `GoUi.add_icons(GoIconLibrary.icon_set())` |

```gdscript
GoUi.use_preset(GoThemePresets.MEDIEVAL_DARK)
GoUi.add_icons(GoIconLibrary.icon_set())        # the library falls back to the game set: 1,271 names in one line

var grid := GoSlotGrid.new()                    # an inventory grid of GoSlot cells
grid.slot_count = 30
grid.set_cell(0, {"icon": GoGameIcons.APPLE, "quantity": 12, "tooltip": "Apple"})
menu.add_child(GoStyle.list_button(GoIconLibrary.CLOUD_RAIN, "Weather", open_weather))
```

`GoUi.add_icons()` puts a set in `GoConfig.extra_icons`, which `use_preset()` keeps — so the preset's own drawings
(the engraved sword above) stay on top and the added set only fills in the names the preset lacks.
(`GoUi.config.icons = GoGameIcons.icon_set()` still works, but it replaces the preset's set.)

The big sets hold **paths**, not textures: a drawing is read the first time its name is drawn. Adding the library
costs a table of paths (≈30 ms once on a desktop) instead of 1,000 textures. 🛑 Paths are strings, not dependencies —
an export that picks resources must include `addons/gohud/icons/` (the default "export all resources" needs nothing).

171 game drawings and all 1,000 library drawings use path data from [Tabler Icons](https://tabler.io/icons) 3.46.0
(MIT, © Paweł Kuna) — the same 24 px grid and 2 px round stroke as the default set; 16 game drawings were drawn for
gohud. The tables are `tools/make_game_icons.py` and `tools/icon_library_data.py`; running
`tools/make_game_icons.py` or `tools/make_icon_library.py` regenerates the SVGs, the set and the constants.

### How a name is found

1. **Every set's own drawings first** — the set in use, then each extra set, then their fallbacks, level by level.
   A set's own drawing is a texture, a path or an icon-font glyph.
2. Nothing drew it → an **alias** is tried (`gear` → `settings`, `x` → `close`). One hop only.
3. Still nothing → an empty box that keeps its space, with a warning in debug builds.

### Finding names — search, groups, aliases

```gdscript
var icons := GoUi.icons()
icons.search("arrow left", 5)        # best matches first: back, arrow_bar_left …
icons.group_names()                  # every group key
icons.names_in_group(&"weather")     # one group, in display order — every set's share of it
icons.canonical(&"gear")             # &"settings"
```

Names are lower_snake_case with the thing drawn first and its state last (`volume_off`, `battery_charging`), and
never carry a group prefix. Library names are Tabler's names with `_` for `-`; Tabler's names for drawings gohud
already had lead there as aliases (`map_pin` → `location`).

### Replacing the whole set with your own SVGs

```gdscript
var mine := GoIconSet.new()
mine.set_name = "In-house icons"
mine.attribution = "Drawn by our art team"
mine.textures = {
	GoIconSet.CLOSE: preload("res://ui/icons/close.svg"),
	GoIconSet.SETTINGS: preload("res://ui/icons/gear.svg"),
}
GoUi.config.icons = mine

# Or a whole folder — each file name becomes an icon name, read when first drawn
GoUi.config.icons = GoIconSet.from_folder("res://ui/icons", GoUi.icons())
```

Draw icons in white and let gohud tint them. Import SVGs as **DPITexture** (Import dock →
*Import As* → DPITexture) so they re-rasterize crisply when the UI is scaled.

### Using an icon font

```gdscript
var font_icons := GoIconSet.new()
font_icons.font = preload("res://ui/fonts/my_icon_font.otf")
font_icons.codepoints = {GoIconSet.CLOSE: 0xf00d, GoIconSet.SETTINGS: 0xf013}
font_icons.font_size_ratio = 0.9
font_icons.fallback = GoUi.DEFAULT_ICONS   # names you did not map still draw
GoUi.config.icons = font_icons
```

### Overriding only a few icons

Set `fallback` to `GoUi.icons()` (or `GoUi.DEFAULT_ICONS`) and define only the names you want to change — your
own drawings are found before any fallback. `icons/gohud_icons_medieval.tres` is a working example: 16 textures
over the default set.

> Commercial icon fonts are usually licensed for use inside your game, not for redistribution. Keep
> them in your project, not in a published fork of gohud. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## Theming

All tokens live in the **`GoHud`** theme type.

| Kind | Tokens |
|---|---|
| Colors | `background`, `surface`, `surface_soft`, `surface_high`, `border`, `text`, `secondary`, `muted`, `accent`, `on_accent`, `success`, `warning`, `danger`, `info`, `scrim`, `shadow`, `track` |
| Fill colors | `success_fill`, `warning_fill`, `danger_fill`, `info_fill`, `accent_fill` — for bars and other large areas; a theme without them falls back to the base name |
| Role colors | `heading` (a title's ink), `alert` (the colour a HUD warns in), `muted_fill` (a quiet grey fill) — `accent`, `danger` and `muted` unless a look names its own (`arcade_light`: Magnet Mayhem's gold, red and lavender grey); a theme without them falls back to those |
| Constants (dp) | `touch`, `button_height`, `gap_tiny`, `gap_small`, `gap`, `gap_large`, `padding`, `padding_compact`, `compact_padding_x`, `compact_padding_y`, `radius_small`, `radius`, `radius_large`, `screen_margin`, `scroll_deadzone`, `scroll_edge`, `scrollbar_width`, `list_glyph`, `icon_size`, `notice_duration_ms` |
| Panel opacity (%) | `panel_alpha`, `card_alpha`, `hud_alpha`, `notice_alpha`, `popup_alpha` — how solid a container's face is. 80 by default (100 for popup menus); a theme without them falls back to 100 |
| Styles | `panel`, `card`, `hud`, `notice`, `popup`, `empty`, `focus`, `focus_soft` |
| Text roles | `micro`, `compact`, `caption`, `body`, `button`, `subtitle`, `title` |

Type variations: `GoPanel`, `GoCard`, `GoButton`, `GoPrimaryButton`, `GoDangerButton`,
`GoDangerSolidButton`, `GoPrimaryGlowButton`, `GoDangerSolidGlowButton`, `GoBareButton`, `GoCompactButton`,
`GoIconButton`, `GoListButton`, `GoTitleLabel`, `GoSubtitleLabel`, `GoCaptionLabel`, `GoCompactLabel`, `GoMicroLabel`.

`arcade_light` adds the rest of Magnet Mayhem’s painted variations: `GoSuccessButton`; `GoInfoButton` (the blue pill); `GoSliderGreen` and
`GoSliderCyan` (a slider with a green or cyan fill); `GoWindowBlue`, `GoRibbonWide` and `GoRibbonWideTitle` (the stage-select window,
its wide ribbon and that ribbon's title); `GoLevelCard`, `GoLevelCardCurrent` and `GoLevelCardLocked` (the level tile in its three states);
`GoWell` (the map-preview well); `GoHudPanel` (the floating HUD panel); `GoBannerGold` and `GoNoticeGold` (a gold HUD
banner and notice pill); `GoChipDark` (a dark language chip) and `GoIconOnly` (a round icon-only button). Its flat parts are there too:
`GoPanelFlat` and `GoCardFlat` (a translucent panel and a white card, ink-rimmed); `GoChoiceButton` (a light choice
key that stays cyan while chosen); `GoBigButton` and `GoBigSecondaryButton` (big green and grey keys with a hard
bottom edge); `GoSmallLabel` (12 px, ink at 75%) and `GoBarLabel` (11 px); `GoScoreRow`, `GoScoreRowGold` and
`GoScoreHead` (a glossy blue scoreboard row, the winner's gold one, its transparent head row);
`GoScoreRowStripe`, `GoScoreRowStripeAlt` and `GoScoreRowStripeGold` (flat zebra rows for a long ranking — the
`surface` and `surface_soft` tokens and `surface` lerped 0.28 toward `warning_fill` for first place; no rim, corner or
shadow, padded 10 left and 16 right, so rows stacked with no separation read as stripes) with `GoScoreRowLabel` and
`GoScoreRowMutedLabel` (the body font at a medium weight, embolden 0.5, in the scoreboard's navy ink and the `muted`
ink for ranks and helper text; no outline, no font size of their own);
`GoScoreTable`, `GoScoreTableHead`, `GoScoreTableHeadLabel`, `GoScoreTableRow`, `GoScoreTableRowGold`,
`GoScoreTableRowOwn` and `GoScoreTableLabel` (the `GoScoreTable` ranking card: white, navy-rimmed, a blue head bar,
glossy pale rows, a gold first row and a cyan own row), `GoBestBar`, `GoBestBarLabel` and `GoBestBarEntry` (the
`GoBestBar` strip: a pale glossy bar and its inset pill) and `GoPodiumName` / `GoPodiumValue` (`GoPodium`'s plate text);
`GoScoreLabel` and `GoScoreHeadLabel` (heavy navy text), `GoScoreTitleLabel` and `GoScoreOutlineLabel`
(heavy white outlined title and badge text), `GoScoreButton`, `GoScorePrimaryButton`, `GoScoreTab`,
`GoScoreTabSelected` and `GoScoreGoldButton` (the same heavy lettering on blue, green, grey, selected blue and gold keys);
`GoScoreRibbon` (a rounded glossy gold title plate), `GoScoreRowOwn` (a stronger blue rim), `GoScorePanel` (the pale-blue scoreboard well), `GoStagePanel` (a glossy
stage selector plate), `GoArrowButton` (a compact square blue navigation key), `GoGoldButton` (a glossy gold menu action), `GoWhiteButton` and `GoBlackButton` (the pill painted white with an ink label and black with a white one — a "Sign in with Google" / "Sign in with Apple" key; no icon colour, so `GoIconSet.GOOGLE` keeps its colours and the white `GoIconSet.APPLE` reads on black) and `GoHardBadge` (a short red status
PanelContainer; use a `GoOutlineLabel` inside). `GoSurface.fit_flex_max_height` caps its scrolling list's natural
height in dp (0: unlimited). `GoSurface.title_width` centres a narrower floating ribbon (0 fills the header),
`title_height` sets its natural height, and `title_font_size` sets its starting size while preserving the fit floor. A plain title prefers `GoSurface.TITLE_FIT_LINES` lines while fitting its font; if its complete text still needs more lines at the floor, the header grows to keep them visible. An explicit `title_label.max_lines_visible` cap remains the caller's choice. `GoSurface.bare_card` drops the card's face (no fill, border or shadow, kept through restyles) so a full-screen page stands on whatever the host draws behind it — pair it with `scrim_transparent` and a non-opaque page. `GoGlyphButton.glyph_flip_h` mirrors its glyph without changing its label or layout; `GoTile` and `GoTileLit` (a loading block, unlit
and lit). A theme without them falls back to the base type. It also ships the game's painted HUD art (`assets/arcade_light/hud/`: the
player's head, the power bolt, the opponents badge, the stopwatch, the round pause key, and a stability shield painted
for gohud in the bolt's style) and touch art
(`assets/arcade_light/touch/`: the ATTRACT, REPULSE and JUMP keys, the stick's base and knob); a widget asks for one by
name with `GoUi.skin().widget_art(&"stopwatch")`, and every other look answers `null`. The scoreboard awards
`medal_gold`, `medal_silver` and `medal_bronze` are glossy numbered medals with ribbon tails, exposed by the same API.

Filled buttons sit flat. The two `*GlowButton` variations raise them with a soft shadow in the button's own colour
(a glow on the sci-fi shape): set `GoConfig.button_glow` for every filled button, or call
`GoStyle.glow(button)` for one.

A theme that lacks the `GoHud` tokens still works — missing tokens are filled from the default theme
while `token_fallback` is on.

Read tokens in code with `GoUi.color(GoTheme.ACCENT)`, `GoUi.metric(GoTheme.GAP)`,
`GoUi.font_size(GoTheme.ROLE_CAPTION)` and `GoUi.surface_alpha(GoTheme.BOX_PANEL)` — the last one
returns a **ratio** (0.0–1.0), not the percentage stored in the theme.

### Panel opacity — the game stays visible behind a container

**Popups, dialogs, sheets, cards and HUD panels are 80% opaque by default.** The remaining 20% lets the
world through: the fight carries on behind a confirm dialog, the map shows under an inventory sheet. In a
game this is not decoration — it is **what keeps the player oriented**. A fully solid panel erases where
they were standing the moment a window opens.

🛑 **Only the face thins out.** Text, icons, buttons, badges and quick slots stay sharp. Fading the content
along with the panel produces UI that cannot be read, and that is not a transparent window — it is a bug.
Borders and shadows are also left alone: a translucent panel reads as glass only while its outline is
crisp, and a faded outline leaves you unable to tell where the panel ends.

#### Five layers — the most specific wins

| Order | Where | Unit | Use it for |
|---|---|---|---|
| ① | the argument or field at that call — `surface.alpha`, `sheet.alpha`, `GoStyle.card(…, alpha)` | ratio `0.0–1.0` | **this one window** |
| ② | `GoConfig.container_alpha_overrides[kind]` | ratio `0.0–1.0` | **one kind** across the project |
| ③ | `GoConfig.metric_overrides[<kind>_alpha]` | **percent** `0–100` | projects that keep every measurement in one place |
| ④ | `GoConfig.container_alpha` | ratio `0.0–1.0` | **every panel** in the project at once |
| ⑤ | the theme's `GoHud/constants/<kind>_alpha` | **percent** `0–100` | what the look itself decides — **the source of truth** |

With none of them set the value is 1.0 (solid) — so a theme that predates these tokens, or someone else's
theme, draws exactly as it did before.

🔑 **Everywhere you handle opacity, it is a ratio (0.0–1.0)** — every widget's `alpha` field (including the
ones exported to the inspector), the `GoStyle` arguments, both `GoConfig` fields and what
`GoUi.surface_alpha()` returns. That matches `Color.a` and `modulate.a`. A negative value means "not set"
and falls through to the layer below.

🛑 **Percentages exist in exactly one layer: the theme's constants**, because a `Theme` constant cannot hold
a float. So the theme's `<kind>_alpha` and **the channel that overrides it** (`metric_overrides` — same
names, same integer type as the theme's measurements) are written as `80`. Everything else is `0.8`.

```gdscript
# ① One window only — a confirm dialog that must not hide the fight behind it
surface.alpha = 0.6
sheet.alpha = 0.7
dialogs.alpha = 0.9
drawer.alpha = 0.7
GoPopover.open(slot, body, {"alpha": 0.9})
var glass := GoStyle.card(Color.TRANSPARENT, -1.0, -1.0, -1.0, 0.5)

# ② Per kind — keep the HUD nearly solid, because its text sits straight over the world
GoUi.config.container_alpha_overrides = {
    GoTheme.BOX_PANEL: 0.7,   # dialogs and sheets can breathe
    GoTheme.BOX_HUD: 0.95,
}
GoUi.refresh()                # 🛑 call this to redraw widgets that are already open

# ③ The whole project — busy worlds want their panels back to solid
GoUi.config.container_alpha = 1.0
GoUi.refresh()

# ④ In the theme (the source of truth) — or in a palette JSON, where the generator
#    carries it down to the token:  GoHud/constants/panel_alpha = 70
```

#### What follows the value, and what does not

| Follows it — containers | Does not — things you press, and markers |
|---|---|
| `GoSurface` (the one shell behind dialogs, sheets and dropdowns) · `GoSheet` · `GoDialogs` · `GoDrawer` · `GoPopover` · `GoNotice` · `GoSnackbar` · `GoPromptCard` · `GoCoachMark` · `GoConsole` · `GoRibbonHeader` | every button · `GoSlot` (quick slots) · `GoBadge` · segmented controls · choice cells · chips · discs and avatars |
| `GoStyle.card()` · `hud_panel()` · `overlay_panel()` · `alert()` · `plate()` · `edge_card_panel()` · `style_notice_panel()` · `floating()` · `box()` · `surface()` | all text and icons |

- **Popup menus (`PopupMenu`) stay solid by default** (`popup_alpha` 100). The engine may put one in its own
  **window**, and there the OS does not composite it with the game — translucency comes out black instead of
  see-through. Projects that embed their subwindows (`gui_embed_subwindows`) can lower it.
- `GoStyle.plate()` keeps a fill colour you pass **exactly as given** — multiplying panel opacity into
  `Color(ink, 0.14)`, which already states its alpha, would cut the caller's intent twice.
- `GoStyle.floating(…, opaque = true)` ignores the value: filling the face solid is the whole point of that
  argument, for places where the world would otherwise show through the text.

#### Panels gohud did not build

```gdscript
var frame := PanelContainer.new()
add_child(frame)                   # 🛑 after it enters the tree — it reads the theme it inherits
GoStyle.fade_panel(frame)          # whatever theme and config decided
GoStyle.fade_panel(frame, 0.6)     # this panel at 60%
GoStyle.fade_panel(frame, 1.0)     # back to solid (the override is removed)
```

Calling it repeatedly fades the panel only once — the original face is recorded in a meta entry and every
call recomputes from that. After swapping themes, drop that memory with `GoStyle.forget_face(node)` so the
next call picks up the new theme's face.

#### Custom StyleBoxes behave the same

Faces drawn by hand — the cut-corner panel (`GoStyleBoxCut`), the forged frame (`GoStyleBoxMedieval`) —
fade their background only. Glow, rivets, corner engraving and bevels keep their strength; the medieval
face's grain and bevel were always proportional to the background alpha, so they thin out with the panel.

#### Drag it yourself — four places in the demos

Reading a number is not the same as dragging it. Four screens let you drag the value and watch the
panels thin out **as you drag**.

| Where | What it shows |
|---|---|
| **Home → Try it right here → SEEING THROUGH PANELS** | The home screen already draws a patterned backdrop, so lowering the value shows its grid and glow through the cards. `Apply to every panel` writes `GoConfig.container_alpha` and rebuilds the screen, so list rows, notices and floating panels follow too |
| **Guided tour, chapter 16 `Container opacity`** | The bot drags the value down, says that the floor is not a target, and drags it back. It asserts the **fill the panel actually received**, not the slider handle |
| **Widget gallery, `Container opacity`** | The same lab plus a `Busy background` toggle that puts a pattern behind the whole screen — the closest thing here to a HUD sitting over a game |
| **Medieval example** | Whether a face drawn by `_draw()` behaves the same: the iron fill thins out while rivets and bevels keep their strength |

All four host the **same widget** (`examples/gallery/opacity_lab.gd`), which puts the four ways to set the
value side by side — a factory argument, restyling a node in place, `GoStyle.fade_panel()`, and the
project-wide setting.
🛑 None of the demos builds its own slider: if only one of them were fixed, nothing would say which usage
is the correct one.

🔑 **Without a pattern behind it, this feature is invisible.** Over a flat colour, a translucent panel is
indistinguishable from a slightly different colour — which is why the lab draws its own pattern inside the
preview. The reverse also bites: a crisp pattern behind the **whole screen** leaves text that sits outside a
panel completely unreadable (measured on the first screenshot). Screen-wide patterns go on faintly.

### Skins and custom StyleBoxes

`GoSkin` owns the shapes a theme cannot reach — the joystick, quick slot faces, the coach-mark ring,
chips, skeletons, alerts, segmented controls, choice-grid cells and colour swatches, dividers and section headings. `GoSkinSciFi`,
`GoSkinMedieval` and `GoSkinMaterial` ship as subclasses. Subclass one and override only what you want to change;
everything you leave alone keeps its look.

```gdscript
class_name MySkin extends GoSkin

func slot_box(accent: Color, lit: bool) -> StyleBox:
    var box := GoStyleBoxCut.new()
    box.bg_color = accent
    return box
```

Seven custom `StyleBox` classes cover shapes `StyleBoxFlat` cannot make, and `GoTextureSprite` is the icon twin of
the painted one. All of them serialise into a `Theme` resource like any other StyleBox or icon.

| Class | Draws |
|---|---|
| `GoStyleBoxCut` | Chamfered corners, one thickened accent edge, an outer glow |
| `GoStyleBoxBracket` | Corner marks only, leaving the content unenclosed |
| `GoStyleBoxMedieval` | A forged frame with rivets, corner engraving, a bevel highlight and material grain |
| `GoStyleBoxJelly` | A jelly candy: a chunky outline, a lighter top and deeper band, a white shine and a lip that sinks when pressed |
| `GoStyleBoxComic` | A comic panel: a bold ink outline and a hard shadow down and to the right, sized by `GoConfig` |
| `GoStyleBoxSprite` | A painted PNG drawn in nine slices, with texture-pixel edges and a pixels-per-unit scale; used by `arcade_light` |
| `GoTextureSprite` | A draw-only `Texture2D` for theme icons (a slider handle, a switch pill): it reports a logical `draw_size` and draws larger art scaled into it, so the engine lays out and draws a 3× sprite at the game’s size. It has no RID, so it is not for `StyleBoxTexture`, `NinePatchRect` or shaders |
| `GoStyleBoxArcade` | A code-drawn arcade pill: a top-to-bottom gradient, a candy gloss, a deeper lip and an ink outline; a thick framed board; or a ribbon with swallow tails |

`GoStyle.surface()` returns whatever shape the skin produced. `GoStyle.box()`, `floating()` and
`disc()` keep their promise of returning a `StyleBoxFlat`, so existing calling code that tweaks
`bg_color` or `corner_radius` still compiles — but a custom shape cannot survive that path.

### Contrast is measured, not eyeballed

`python3 addons/gohud/tools/check_contrast.py` measures every theme against WCAG: body text 4.5:1,
large text, accent borders, icons and focus rings 3:1, decorative borders 2:1, adjacent surfaces
1.12:1. Button labels are measured on the state panel they sit on, and translucent panels are
composited over pure white and pure black first, since a HUD can land on any scene. Colours a skin
mixes while running (chips, slots) are measured inside Godot by the suite's `skin contrast` section.

## Widget reference

| Class | Base | Purpose |
|---|---|---|
| `GoSurface` | Control | Floating card shell with `CENTER`, `BOTTOM` and `ANCHOR` placement; fixed header, toolbar and footer; scrolling body; Escape/Back closes only the topmost surface; focus restore; drag-to-resize; corner art or a close button in the head's corner (`corner`, `corner_on_left`), and with `show_close_key` a close key in the other corner beside the art; with `show_corner_close` a big close key (`corner_close`, `corner_close_size` dp, 72 by default) centred on the card's own top-right corner, half of it hanging past the card |
| `GoSheet` | CanvasLayer | Bottom-sheet pages with back navigation, sticky toolbar and footer; `max_height_ratio` lets one sheet grow past the global 0.72 ceiling (a debug build warns when a ratio is cut) |
| `GoPage` | CanvasLayer | A full-screen page: title with back and close, a category rail (left in landscape, tabs on top in portrait) built from `{id, label, icon, badge}` data, an optional preview beside the content, opaque ground; Escape/Back closes only the topmost page |
| `GoDialogs` | Node | `await confirm()` and `await alert()`, with plain-text and translation-key variants; `destructive` draws a filled danger confirm button; `action_layout` stacks the buttons, puts them on one row or picks automatically; `await choose()` returns the index of one of a few options |
| `GoForm` | MarginContainer | Forms that cap their width per breakpoint, avoid the virtual keyboard (and, with `avoid_hud`, floating HUD pieces) and guarantee label wrapping |
| `GoScroll` | ScrollContainer | Touch-friendly scrolling — a finger swipe that starts on any card, panel or text inside scrolls it; the scrollbar tucks into the card padding; RTL-aware |
| `GoNotice` | PanelContainer | Snackbar that never takes input or focus |
| `GoPromptCard` | PanelContainer | Non-blocking question card; keeps pressed buttons alive across refreshes |
| `GoCoachMark` | Control | Guided tour that points at real controls; pressing the target advances; the card steps around HUD anchors and `keep_clear` controls |
| `GoHudAnchor` | Control | Pins HUD pieces to one of nine safe-area spots, with an optional landscape spot, `reserve_space` and `avoid_peers`; `keyboard_focus = false` keeps every button in the corner from swallowing Space / Enter |
| `GoBar` | Control | HP/MP/XP bars with value, fraction or percent readouts and eased changes; under `arcade_light` the painted HUD bar (a gradient in a rounded groove, an icon before the name) |
| `GoSlot` | Button | Quick slot with icon, quantity, cooldown and shortcut on a single face; shared hit areas in tight rows; `keyboard_focus` opts into Tab order |
| `GoJoystick` | Control | Virtual joystick in fixed, follow or relative mode, with dead zone |
| `GoIconButton` | Button | Icon-only button: small visual, full-size hit area, accessible name; the tooltip takes your own translation key; focus follows the look (off under arcade_light); `keyboard_focus = false` over gameplay |
| `GoStyle` | factory | Buttons, labels, list rows (and `restyle_list_row` for the chosen one), inputs, selects, dropdowns, segments with icons, chips (and `filter_chip`, `input_chip`), floating toolbars, the bottom app bar, outlined buttons (`Tone.OUTLINED`), cards, the item detail card (`item_card`), tables, tabs, wrap rows, responsive grids, foldable sections, empty states |
| `GoUi` | static | Current config, preset, theme, skin, icons, colors, metrics and strings |
| `GoThemePresets` | static | The fourteen built-in presets, presets found in `themes/presets/`, and `register()` for your own |
| `GoSkin` · `GoSkinSciFi` · `GoSkinMedieval` · `GoSkinMaterial` · `GoSkinKids` · `GoSkinComic` · `GoSkinArcade` · `GoSkinArcadePainted` | Resource | The shapes code draws, with numeric dials |
| `GoSafeArea` | Control / static | Usable rectangle excluding notches, rounded corners and the keyboard |
| `GoScale` | static | Breakpoint and dp math; the per-inch profile (`per_inch_factor`, `per_inch_canvas`, `web_dpi`, `cap_sides`) |
| `GoFeedback` | static | Sound and haptic routing |
| `GoBackPolicy` | static | Shared ownership of Android Back |

### Waiting, telling, counting

| Class | Base | Purpose |
|---|---|---|
| `GoSnackbar` | Node | A message at the bottom of the screen, on its own layer. It queues, merges a repeat of the same text into a counter, dodges the safe area and the keyboard, and can carry buttons — `await post()` returns the index of the one that was pressed, or `-1` when it expired. With no buttons it takes no input at all |
| `GoSpinner` | Control | An indeterminate wait. `GoSpinner.busy(button, true)` turns a button into a spinner **in place**: same size, disabled, and the label comes back on `false` — so a slow request cannot be fired twice |
| `GoBadge` | PanelContainer | The unread dot, the `NEW` tag and the `99+`. `attach()` hangs it half off the top-right corner of any control through anchors, so it follows when that control moves or resizes; `0` hides it |

### Forms and lists

| Class | Base | Purpose |
|---|---|---|
| `GoField` | VBoxContainer | Label, control, hint — and per-field errors. `set_error()` marks the box, says what is wrong under it, and makes that error the control's accessible description; the label and hint stay translated while the error does not (a server message is not a key) |
| `GoInputGroup` | HBoxContainer | An input and its buttons welded into one shape — search with a leading icon, a message row with Send, a quantity with − and +. The parts share one border and one focus ring |
| `GoCombobox` | Button | A picker that **searches inside** names, not just from their start, so "sword" finds "Rusty sword". Opens a `GoSurface` anchored to itself, keeps the chosen row highlighted, and falls back to a plain list when there are few items |
| `GoCodeInput` | VBoxContainer | Coupon and gift codes as separate cells. One hidden `LineEdit` holds the text so paste, autofill and an IME all keep working — the cells are drawn, not typed into. Cells wrap instead of overflowing on a phone |
| `GoTable` | VBoxContainer | Sortable headers and selectable rows. **Numbers sort as numbers** (a column of `2, 10` does not become `10, 2`), the sorted header shows its direction in a glyph as well as in colour, and rows keep a 48 dp touch height |
| `GoPagination` | HBoxContainer | Numbered pages that keep the current one centred with ellipses at the ends, or — with `mode = MORE` — a single *Load more* row, which is what a phone list actually wants |

### Shapes games actually use

| Class | Base | Purpose |
|---|---|---|
| `GoRewardCalendar` | VBoxContainer | Daily attendance: claimed, today, and still to come. Only today can be pressed, the streak is drawn as a run, and each day's state is spoken, not just coloured |
| `GoRadar` | Control | The stat pentagon — strength, agility, intellect, vitality, luck in one shape. `set_compare()` overlays a **dashed** second line for the gear you are about to equip (dashed, so colour-blind players still see two lines) |
| `GoDonut` | Control | Damage share, currency splits, party contribution. Beyond `collapse_to` slices the rest is merged into one, the centre carries the total, and `legend()` says every slice in words as well as in colour |
| `GoCarousel` | VBoxContainer | Event banners and character select. It **never moves on its own** — an auto-advancing banner steals the tap the player was aiming at; dots are pressable and the page is announced |
| `GoKbd` | HBoxContainer | Key caps for hints. `GoKbd.for_action(&"interact")` reads the real binding from the InputMap, so remapping a key changes the hint too, and `hide_on_handheld` keeps it off phones. `done` turns the caps green for a step the player has done |
| `GoKeyCluster` | Control | Four movement keys in an inverted T — W above A S D, or the arrow keys — as a controls page shows them. Each key is the look’s keycap (`GoSkin.key_cluster_box`); an arrow label is drawn as a triangle; `picked` fires when the player clicks a layout. Key names are never translated |
| `GoSideButton` | BaseButton | A side menu key — a big painted picture, a short outlined word under it and a `GoBadge` count on the picture's corner (`set_badge`): a main menu's DAILY QUESTS or ACHIEVEMENTS key. No plate; the picture darkens while held and pops with the look's press feel; the word shrinks to `label_width` (never under the fit floor); the whole key takes the press and keeps the touch floor |
| `GoRewardRow` | PanelContainer | One thing a player earns by progress — a daily quest, an achievement, a season task: one line of a table with a picture, a title, a bar with its `3 / 5`, the payment and the state (`IN_PROGRESS`, `READY` with a glowing claim pill, `CLAIMED` with a check sticker, `LOCKED` with a padlock); narrower than `WIDE_WIDTH` the bar moves under the title. arcade_light paints it to stand beside a `GoScoreTable` (`assets/arcade_light/rewards/`). Every row is `extent()` tall whatever its words, so it fits `GoListView.recycle`; a `description` (a short how-to line under the title, `GoRewardRowNote`) grows it by its lines, measured by `extent_for(title, description, width, state)`; `claim_pressed` hands back the row's `key`, once per READY, and a press begun on a row that moves to other data is dropped |
| `GoRewardBurst` | Control | The claim of a reward — the screen dims, the coin rises from the CLAIM key and bursts in turning rays, "+N" stamps in, COLLECT, and the coins curve into the balance pill, which bumps and counts up (`push`, `resolve`, `refuse`); `fly` is the light claim for a list — "+N" floats up and the coins fly straight to the pill, no scrim, no COLLECT. Covers the server's wait and shows only the amount it is told; taps inside `tap_lock` are ignored, a later tap skips to the reveal and never collects; queued claims play quicker; reduce motion fades only; `bottom_reserve` keeps a banner's band clear. arcade_light paints the light (`fx_rays`, `fx_glow`, `fx_ring`, `fx_sparkle`, `fx_glint`, `coin_heap`) and letters "+N" in `GoRewardAmount` |
| `GoReveal` | RefCounted | A screen that comes in step by step: `enter` (a `GoSurface` window springs in tilted and thumps), `pop`, `slam` (falls from big, spins, squashes on landing; with `fx` set it bursts and jolts the window), `slide` (from the side with overshoot), `pulse` (a shown item punches, optionally with a burst), `fade`, `key` (springs up from below; no presses until it shows) and `count` (a number counting up, its width held) at their own times, then `play()`; `finish()` skips to the end, `settle(item)` ends one item early, `is_shown(item)` says whether a key takes presses yet, `landing(item)` is when its slam hits, `landed(item)` reports it. Containers keep laying out; reduce motion fades, never punches and shows final counts. A result card's window, stars, numbers and keys |
| `GoRevealFx` | Control | The celebration round a `GoSurface` window, one pair of layers behind and over its card (`GoRevealFx.mount(window)`): `burst(item)` (flash, ring, sparkles), `rays(item)` (a turning sunburst behind the card), `confetti()`, `shake()` (a decaying jolt of the window), `breathe(item)` (a key that asks to be pressed), `clear()`. Reduce motion: still rays only |
| `GoFx` | RefCounted | The look's light and sparkles shared by `GoRewardBurst` and `GoRevealFx`: `light(art)`, `light_rect(art, side)`, `sparkles(count, life, speed, unit)`, `additive()` |
| `GoLevelCard` | Button | A stage-select tile: a thumbnail, the title, a subtitle row (a person icon and "OPPONENTS: 3"), and on the right a check on a cleared level, a padlock on a locked one (the tile is `disabled`), a tilted PLAY! tag on the current one. `selected` draws a gold ring; `stars` (0, no row) of `max_stars` (3) adds a row of rating stars under the subtitle. Faces come from `GoLevelCard` / `GoLevelCardCurrent` / `GoLevelCardLocked`; the texts shrink to fit (`GoStyle.fit_font_size`, which measures with the theme's font — in `arcade_light`, Nunito with its four CJK fallbacks, as the game measures) |
| `GoFoldTab` | Button | Folds a HUD panel into a small pill and back (MIR4 / Lineage W): unfolded a slim handle on the panel's edge with a chevron toward `side`; folded a pill keeping a glyph, a short `pill_text` and a slim `meter` gauge, the chevron turned back. `locked` holds it folded (`locked_pressed`). The host sizes the box and relays out on `fold_changed` (never emitted for a `folded` set from code); `GoFoldTab.fade_in(panel)` brings the panel back with the same short fade |
| `GoSignalBars` | PanelContainer | A phone-style signal meter — `max_bars` bars rising left to right, the first `bars` lit in the reading's tone (GOOD green, FAIR gold, POOR red — the `*_fill` tokens; NONE all dim) and an optional readout ("48 ms") in the outlined HUD text, so it reads on the scene with no board (`panel` adds the `GoHudPanel` one). The skin draws the bars (`GoSkin.draw_signal_bars`: painted keys in the arcade looks). Display only. `GoSignalBars.make(4, GoSignalBars.Tone.GOOD)` |
| `GoStarRow` | HBoxContainer | A row of rating stars — `stars` of `max_stars` lit, the rest dim: a level's best clear, a result screen's grade. arcade_light paints a gold star and a grey slot (`GoSkin.widget_art` `star` / `star_empty`); a look with no art uses the icon set's star in `warning_fill`. `GoStarRow.make(2)` |
| `GoCoverImage` | Control | A picture that fills its box — CSS `object-fit: cover`: scaled until it covers the rect, the overflow cut off, `focus` picks which part stays. Needs no `clip_contents` and ignores the mouse |
| `GoGlyphButton` | Button | A button with a glyph right beside its label, the glossy pill of an arcade menu — glyph, gap and label stand centred together. `Button.icon` cannot do this. The label stays a plain `text`, so translation and tests work as on any button |
| `GoSlider` | HSlider | A settings slider drawn the painted way: the fill runs a little past the handle's centre (never a sliver at the minimum) and the handle grows while it is held. It draws the theme's own HSlider parts, so `GoSliderGreen` / `GoSliderCyan` pick the fill; values, signals and touch are the stock HSlider's |
| `GoSwitch` | CheckButton | An on/off switch drawn the painted way: the theme's pill stands centred in its box and a caption (`set_texts("ON", "OFF")`) sits beside the knob, shrunk so every language fits. Toggling and touch are the stock CheckButton's |
| `GoMapPreview` | Control | A small map of a level: rectangles, circles and polygons with an outline, the links between them and the start dots, fitted and centred in a dark box or the theme's well; locked, a grey silhouette with no starts. The game passes only data |
| `GoChoiceColumn` | Control | A short column of choices tapped once — the summon list on a HUD side bar. A few rows at a time, scrolled up and down; **one tap on any row acts** (no wheel to settle first); the game marks any number of rows as chosen (`set_selected`) or greys them (`set_dimmed`), and rows can draw their own picture (`item_drawer`). Keyboard focus is off over gameplay, so the arrow keys stay with the player |
| `GoPerfReadout` | PanelContainer | An always-on performance band: fps, frame time and the worst frame, triangles, draw calls, nodes, RAM and VRAM; the fps ink turns from good to warning to bad. Samples the engine itself (no allocation per frame, writes only on change) or shows `show_stats()`; `one_line` for tight corners. Never takes input |
| `GoTaskCard` | PanelContainer | A lesson's card in a tutorial played through the game: a step line, a title (shrunk to one line), what to do, one keycap chip per part that ticks off (`✓`), a hint when stuck and a footer; `compact` folds it to one row (step, title, chips). No buttons, never takes input |
| `GoGestureHint` | Control | See-through ghost fingertips that play a touch gesture in a loop for a tutorial — `PINCH`: two fingertips spread apart diagonally (zoom in), pause, pinch back together, pause and fade, with short trails and arrows. Centres itself in its rect and scales to its short side; `play()` / `stop()` / `advance(delta)`; a still frame under `reduce_motion`. Never takes input — the player pinches through it |
| `GoEditFrame` | Control | The outline a layout editor draws round each thing the player can move: `IDLE` dashed ("this can move"), `SELECTED` solid with four handles, `WARNING` in warning ink (it overlaps another), `GHOST` veiled with a crossed-out eye (hidden by the player). `circle` rings a round thumb button. The editor sizes it and routes the drag; it never takes input |
| `GoSpotlight` | Control | Dims the screen round one thing (a rect, or a control it follows) and rings it, to say "this one"; the dim fades after `dim_seconds`, the ring stays. No card and no buttons — pair it with a `GoTaskCard`. Never takes input |
| `GoTouchButton` | Control | A round thumb button for a mobile action game: a round picture (`GoSkin.widget_art`) with its name under the icon (shrinks to fit), a cooldown ring (`cooling`, `cooldown` 0~1) and a pulse when ready; held it shrinks and darkens. `drag_aim` makes it a small stick too: hold and drag to aim, `aimed(pull)`. Display and input only |
| `GoNoticeFeed` | VBoxContainer | A notice feed (a kill feed): one-line rows that stack newest at the bottom, fade in and go on their own after `seconds`; `push(text, own)` — the player's own line stands out; `push_versus(left, picture, right, own, left_color, right_color)` — a killer / how / victim row, long names shrunk together to `max_row_width` (floor `fit_min_scale`), `font_size`, `row_alignment`. `max_items` rows are built up front and reused, so a burst builds nothing. Rows use the theme's `GoNotice` / `GoNoticeGold` panels, else `GoSkin.notice_box()`. Display only |
| `GoNameplate` | PanelContainer | A name plate over a character in a 3D world: a small rounded tag in the character's colour (the player's own in `GoSkin.nameplate_own_fill()`), `base_width` widening to the whole name up to `max_width` (a longer name shrinks to fit, never under `GoConfig.fit_min_scale`, then ends in "…"); `follow(camera, point)` centres it on the projected point and hides it behind the camera. Display only |
| `GoHudButton` | HBoxContainer | A HUD corner button: a picture button (`GoIconButton.art`, never keeps focus) with the key that does the same on a cap beside it ("Esc" by the pause button); `show_hint = false` on a touch screen. The cap is `GoSkin.hud_key_hint_box()`. Display only — it reports `pressed`, the game decides |
| `GoCountdown` | Label | The match-start count: 3 · 2 · 1 · GO! big on a disc (`show_step(text, final)`, `hide_step()`), each step popping in (scaled and faded, settling over 0.35 s; none under `reduce_motion`). The disc is `GoSkin.countdown_disc(final)`, the text `GoSkin.countdown_ink()` with a thick outline and a drop shadow. Display only — the caller says which step shows |
| `GoHudCard` | PanelContainer | One board of a match HUD's top row: an icon, then a gold name banner over HUD bars (the player card), a title beside a count, a caption over a clock (`set_clock`, red when the caller warns), or a gauge whose rim lights when an ability is ready (`set_lit`: dimmed while cooling, a pop when it lights). The board is `GoHudPanel`, the banner `GoBannerGold`; `padding` packs it tighter on a phone. Display only — the caller supplies every value |

### Over the screen

| Class | Base | Purpose |
|---|---|---|
| `GoDrawer` | CanvasLayer | A panel that slides in from either side, for screens wider than a phone. It respects the safe area, closes on Back and on the scrim, and mirrors itself in RTL |
| `GoPopover` | RefCounted | An info card beside the thing you pressed — the item tooltip, the "what is this stat" card. One at a time, flips to the other side when it would go off-screen, and follows its anchor on resize |
| `GoContextMenu` | RefCounted | Long-press (0.5 s) or right-click on any control. A finger that moves more than 12 dp cancels it, so a long list still scrolls |
| `GoRibbonHeader` | Control | A screen's title ribbon, first in a card's column: the look's plate (`ribbon_variation` for another) with a glyph and the title, shrunk to fit, hanging over the card's top edge, and the look's corner art (`corner`, `corner_on_left`). Magnet Mayhem's `RibbonHeader` in `arcade_light` |
| `GoFitBox` | Container | Keeps a whole card on the screen: centred in the safe area and, when too big, shrunk as one piece with what hangs over its edges (a `GoRibbonHeader`'s ribbon and corner art); a `flex` list scrolls before it shrinks past the fit floor. Magnet Mayhem's `FitBox` in `arcade_light`. A `GoSurface` does the same with `fit_mode = SCALE` |
| `GoConsole` | CanvasLayer | The developer console: registered commands, arguments, history and completion. `debug_only` defaults to `true`, so it cannot open in a shipped build |

### App screens

The parts of a social, news or shopping app screen. Each draws through a `GoSkin` hook, so the default, sci-fi and
medieval presets give it their own shape and Material gives it the M3 component's.

| Class | Base | Purpose |
|---|---|---|
| `GoNavBar` | PanelContainer | The three to five destinations along the bottom of an app screen — the chosen one on an indicator pill, a badge on any icon. `vertical` (or `GoNavBar.rail()`) is the navigation rail of a wide screen. A bottom bar grows by the gesture-bar inset |
| `GoAppBar` | PanelContainer | The top app bar: a back or menu button, the title, icon actions. `follow(scroll)` lifts it once the page under it scrolls; it grows by the status-bar inset |
| `GoFab` | Button | The screen's main action floating in the bottom corner — 40, 56, 80 or 96 dp, or extended with a label that folds to the icon while the list scrolls down (`follow`). `float_in(screen, above)` keeps it clear of a navigation bar and the gesture bar, mirrored in RTL |
| `GoSearchBar` | PanelContainer | The rounded search field at the top of a feed or a shop: a clear button once something is typed, room for an action or two, `submitted` on Enter |
| `GoSplitButton` | HBoxContainer | "Send ▾" — the label half runs the main action, the arrow half opens its variants |
| `GoProgress` | Control | How far a download or upload has come, as a line or a ring — wavy (Material 3 Expressive) or flat, with the 4 dp gap and the stop dot; `indeterminate` while the size is unknown |
| `GoLoadingIndicator` | Control | Material 3 Expressive's wait mark: one shape that turns and morphs through seven, on its own or on a round container. It stands still and breathes under `reduce_motion` |
| `GoDatePicker` | Container | A month to tap — today ringed, the picked day filled, `min_date`/`max_date`, Sunday- or Monday-first. Month and weekday names follow the game's language; seven columns fit a 320 dp phone (days stay 48 dp tall) |

```gdscript
var screen := VBoxContainer.new()                       # the screen's column, under a full-rect root
var bar := GoAppBar.make("Shop", GoIconSet.MENU, open_drawer)
bar.add_action(GoIconSet.SEARCH, &"search", open_search)
screen.add_child(bar)
var list := GoScroll.new()                               # the page that scrolls
list.size_flags_vertical = Control.SIZE_EXPAND_FILL
screen.add_child(list)
bar.follow(list)
var page := GoStyle.column()
list.add_child(page)
page.add_child(GoSearchBar.make("Search products", find))
var filters := GoStyle.wrap_row(GoUi.metric(GoTheme.GAP_SMALL))
for tag in ["In stock", "Free delivery", "On sale"]: filters.add_child(GoStyle.filter_chip(tag, false, refilter.bind(tag)))
page.add_child(filters)
var nav := GoNavBar.make([{"icon": GoIconSet.HOME, "text": "Home"}, {"icon": GoIconSet.USER, "text": "Me"}], 0, show_tab)
screen.add_child(nav)
var cart := GoFab.make(GoIconSet.PLUS, "Add to cart", add_to_cart)
cart.float_in(self, nav.get_combined_minimum_size().y)  # self: the screen's full-rect root; above the nav bar
cart.follow(list)
```

`GoStyle.filter_chip()` is a chip that toggles (several on at once — for "exactly one", use `segmented()`),
`GoStyle.input_chip()` an entered value with a ✕, and `GoStyle.toolbar()` a floating pill of icon actions.

### Layouts

Containers that draw nothing — they only place what they hold. The container ignores the mouse; its items keep their
own filters, focus and size flags.

| Class | Base | Purpose |
|---|---|---|
| `GoTopBar` | Container (`GoEdgeBar`) | Items along the top edge in one, two or three slots — the start slot at the start, the centre slot on the bar's centre however wide the sides are, the end slot at the far end. Under a plain control it pins itself to the edge, full width, and pads by the part of the notch it covers |
| `GoBottomBar` | Container (`GoEdgeBar`) | The same along the bottom edge. With one slot — on a top bar too — its items go to the start, the centre or the end, or spread with the same gap between every pair (`Justify.SPACE_BETWEEN`); an item marked `GoEdgeBar.GROW` takes the room left |
| `GoLeftSideBar` · `GoRightSideBar` | Container (`GoSideBar` → `GoEdgeBar`) | Down the left or right edge in one, two or three tiers — the top tier at the top, the middle tier on the middle, the bottom tier at the bottom; one tier goes to the top, the middle or the bottom. Buttons and panels (`thickness` sets the width). It keeps its physical side in Arabic and Hebrew, and `clear_of([top_bar, bottom_bar])` keeps it between them |
| `GoGrid` | Container | Columns of exactly equal width — a fixed count, or as many as fit a minimum cell width (`GoGrid.make(1, 160.0)`); a child's size flags act only inside its cell |

```gdscript
var bar := GoTopBar.make(3)
bar.add_start(GoStyle.icon_button(GoIconSet.BACK, go_back, -1, &"back"))
bar.add_center(GoStyle.label("Stage 3"))
bar.add_end(GoStyle.chip("1,250"))
screen.add_child(bar)                                     # not a container → pinned to the top edge
var actions := GoBottomBar.make(1, GoBottomBar.Justify.SPACE_BETWEEN)
actions.layout_direction = Control.LAYOUT_DIRECTION_LTR  # a HUD row keeps left and right in every language
for icon in [GoIconSet.EDIT, GoIconSet.HEART, GoIconSet.BELL]: actions.add_start(GoStyle.icon_button(icon, act.bind(icon)))
screen.add_child(actions)
```

`START` and `END` of a top or bottom bar follow the layout direction, so an app screen mirrors in Arabic and Hebrew;
a side bar stays on its side unless `follow_text_direction` is on. In the flow (under a
container) a bar is the first or last child of a column — keep the page that scrolls as its sibling; `pin_to_edge =
ALWAYS` holds the screen edge even from inside a container. Signatures and rules: the skill's `references/style.md` §1.

### From Flutter

The widgets a Flutter app reaches for that a game kit usually lacks — each drawn through a `GoSkin` hook, so it takes
every preset's shape and the M3 component's under Material. The skill's `references/flutter.md` maps the whole
Flutter catalogue to gohud and Godot.

| Flutter | gohud | What it does |
|---|---|---|
| `Scaffold` | `GoScaffold` | An app screen wired together: the app bar follows the page's scroll, the FAB floats above the bottom bar, the menu button opens the drawer |
| `ListView.builder` | `GoListView` | Builds only the rows in view (or rebinds a handful with `recycle()`), so a list of 100 000 costs what 20 do; `end_reached` asks for the next page |
| `RefreshIndicator` | `GoRefresh` | Pull the list down at its top to reload — `attach(scroll)`, then `finish()` when the data is in |
| `Dismissible` | `GoSwipeRow` | Swipe a row aside to delete or archive. Only a sideways drag is the row's, so the list still scrolls and a tap still opens it |
| `TabBarView` | `GoTabView` | Tabs over pages that swipe, kept in step |
| `ReorderableListView` | `GoReorderList` | Drag rows into order by a grip (or a long press); Up and Down on a focused grip do it from the keyboard |
| `InteractiveViewer` | `GoZoomView` | Pinch, wheel and double tap to zoom a map or a picture; it pans inside its edges |
| `SimpleDialog`, action sheet | `GoDialogs.choose()` | `await` one of a few options — a sheet on a phone, a card on a desktop |
| `MaterialBanner` | `GoBanner` | A message that stays on the page until dealt with ("You're offline — Retry") |
| `RangeSlider` | `GoRangeSlider` | Two handles that never cross; spoken as "40 – 220" |
| `showTimePicker` | `GoTimePicker` | The clock dial: hour, then minutes; AM/PM or a 24-hour inner ring |
| `showDateRangePicker` | `GoDatePicker.range_mode` | Two taps pick a range; the band runs from one end to the other |
| `CupertinoPicker` | `GoWheelPicker` | A wheel that spins and settles one item on its band |
| `Stepper` | `GoStepper` | Numbered steps with Next and Back, a gate per step (`can_continue`), steps marked done or wrong |
| `OutlinedButton` · `BottomAppBar` · `NavigationDrawer` · `SliverAppBar.large` | `Tone.OUTLINED` · `GoStyle.bottom_app_bar()` · `GoNavBar.drawer_list()` · `GoAppBar.expanded_title()` | |

```gdscript
var page := GoStyle.column()
var screen := GoScaffold.make("Mail", page, true)          # bar, scrolling page, menu button → drawer
screen.set_drawer(GoDrawer.new())
screen.set_fab(GoFab.make(GoIconSet.EDIT, "", compose))
add_child(screen)
for mail in inbox:
	page.add_child(GoSwipeRow.wrap(mail_row(mail),
		{"icon": GoIconSet.TRASH, "text": "Delete", "tone": GoTheme.DANGER, "action": delete.bind(mail)}))
var refresh := GoRefresh.attach(screen.scroll)
refresh.refresh_requested.connect(func() -> void:
	await sync_mail()
	refresh.finish())
var sort: int = await dialogs.choose("Sort by", ["Newest", "Unread first"])
```

### Subclass hooks

Every widget that builds child widgets does so through an overridable method, so a host that
subclasses gohud types (its own type hints, its own close glyph, its own modal system) gets those
subclasses *inside* the widgets without copying code:

| Hook | Widget | Default |
|---|---|---|
| `_make_scroll()` | `GoCoachMark`, `GoSurface` | `GoScroll.new()` |
| `_make_close_button()` | `GoPromptCard`, `GoSurface` | `GoIconButton.new()` |
| `_make_surface()` | `GoSheet`, `GoDialogs` | `GoSurface.new()` |
| `_should_pause()` | `GoCoachMark` | `GoSurface.is_any_open()` — hide the card while a modal is open |
| `GoScroll.as_horizontal(node)` | static | the configuration step of `horizontal()`, for `static func horizontal() -> MyScroll` |

`GoIconButton.native_texture_size = true` draws a texture icon at its own pixel size instead of
scaling it to the skin's glyph size (`GoSkin.icon_button_glyph`: 58 % of `visual_size`, 24 dp on the 36 dp button under
Material). `GoIconButton.art = texture` makes a picture the whole button (a painted round pause button): it fills
`visual_size` with no frame and darkens to `GoSkin.picture_press_tint()` while pressed.

## Plugin

Enabling the plugin does three things, all optional:

1. adds the **gohud → Config → Resource** and **gohud → Theme → Preset** project settings;
2. registers the **`GoRuntime`** autoload, which emits `breakpoint_changed`, `viewport_resized` and
   `keyboard_changed`, shrinks body text one step on phones, and — only when `scale_enabled` is on —
   sets `content_scale_factor` so one UI unit equals one dp;
3. adds the built-in translations to the project's translation list.

Without the plugin every widget still works; they poll the keyboard themselves and use the theme's
font sizes unchanged.

## Responsive behaviour

- Breakpoints use the screen's **short side in dp**: up to 576 is mobile, up to 991 is tablet,
  anything larger is desktop. Both limits are configurable.
- Surfaces cap their height at 72 % of the usable area by default, so a floating window always
  reads as floating; in landscape they use a narrower share of the width.
- Every widget measures against `GoSafeArea.usable_rect()`, which excludes notches and gesture bars
  on Android and iOS — under whatever stretch the project uses.
- `GoStyle.responsive_grid(min_cell_width)` recomputes its column count whenever its width changes.

## Localization

gohud's own 41 strings ship in **21 languages** (`i18n/gohud.csv`): English, Korean, Japanese,
Chinese (Simplified `zh` and Traditional `zh_TW`), Spanish, Portuguese, German, French, Italian,
Dutch, Polish, Russian, Ukrainian, Turkish, Vietnamese, Indonesian, Thai, Hindi, Arabic and Hebrew.
They load automatically; disable that with `load_builtin_translations`. Numbers, joysticks and scroll
rails stay left-to-right in RTL languages (`ar`, `he`) while content follows the application locale.

**Every glyph on screen is yours to change.** Widgets never hard-code display text — there is not a
single `label.text = "Retry"` anywhere in `widgets/`, `core/` or `services/`, and a test fails the
build if one appears. Text reaches the screen through exactly two doors:

| Where it comes from | How you change it |
|---|---|
| You pass it in — dialog titles and bodies, button labels, form fields, list rows, empty states | Just pass your own string or translation key |
| gohud supplies it — the 41 named strings below | `text_overrides` (literal) or `text_keys` (your own translation keys) |

```gdscript
# Your wording, no translation table involved
GoUi.config.text_overrides = {&"confirm": "Yes", &"cancel": "No"}

# Or point the names at keys your project already has
GoUi.config.text_keys[&"confirm"] = "MY_DIALOG_YES"
```

The 41 names: `close` `back` `next` `done` `skip` `confirm` `cancel` `search` `loading` `empty`
`retry` `menu` `more` `clear` `previous_month` `next_month`, five **format strings** — `bar_fraction`
(`{value} / {max}`), `bar_percent` (`{percent}%`), `coach_progress` (`{step} / {total}`), `slot_quantity`
(`×{count}`) and `slot_unknown` (`…`) — and the date picker's `date_month_year` (`{month} {year}`; Korean writes
`{year}년 {month}`), `month_1` … `month_12` and the one-letter weekday marks `weekday_0` (Sunday) … `weekday_6`.

Formats are translatable because punctuation is not universal: Turkish puts the percent sign in
*front* (`%50`), French separates it (`50 %`). Placeholders use `{name}`, so a translation that
drops one still renders instead of crashing.

Digit grouping is a hook rather than a format string, because Korean, Japanese and Chinese break at
10,000 and 100,000,000 rather than at thousands — the arithmetic differs, not just the text:

```gdscript
GoUi.config.number_formatter = func(amount: float) -> String:
    if absf(amount) >= 10_000.0: return "%.1f만" % (amount / 10_000.0)
    return str(roundi(amount))
```

> **Bring a font for your languages.** The bundled fonts are Cinzel, which only the medieval presets assign
> (to titles and subtitles), Roboto, which only the Material presets assign (to titles, captions and
> button labels — and to body text while the project sets no font of its own), and Magnet Mayhem's Nunito with
> Noto Sans CJK fallbacks, which `arcade_light` uses for all its text while the project sets no font of its own (its
> CJK files hold only the game's characters; the rest come from the system's fonts; `GoUi.set_locale(code)` switches the
> language with that language's CJK font leading the fallbacks). Thai, Arabic, Hebrew, Hindi and CJK need glyph coverage from
> your own theme font; a Latin-only font draws them as empty boxes and raises no error. Traditional
> Chinese needs its own coverage too: a Simplified subset does not contain those forms.

## Sound and haptics

gohud ships no audio. Route its cues to your audio system once:

```gdscript
GoFeedback.sound_handler = func(cue: String) -> void: $Audio.play(cue)
```

The cue names come from `GoConfig.sound_cues` (`ui_open`, `ui_click`, …) so you can match your own
sound files without touching code. Vibration runs only on Android and iOS, in three strengths.

## Accessibility

- Hit areas never drop below `min_touch_size` (48 dp), even when the visible control is smaller. Each look also
  declares its own `touch` token: 48 everywhere, 44 (Magnet Mayhem's) in `arcade_light`.
- Icon-only buttons expose their tooltip text through `accessibility_name`.
- `reduce_motion` turns off fades and pulsing highlights.
- Focus rings appear for keyboard and gamepad users, not after a tap or click. Filled buttons get a
  ring that contrasts with their own panel, and the contrast checker measures it there.
- Focus moves into a window when it opens, stays inside it, and returns where it was when it closes. When nothing
  inside can take it (arcade_light's controls are out of the focus order), the screen behind lets go of it instead, so
  Enter never presses the button that opened the window.
- Quick slots stay out of the Tab order by default; `GoSlot.keyboard_focus` opts them in when keyboard
  or gamepad is the only input.
- `GoStyle.Tone.DANGER_SOLID` (and `GoDialogs.confirm(..., destructive = true)`) keeps irreversible
  actions readable as danger on light themes, where a tinted danger label would read as black text.

## Verified

`tools/check_all.sh` is the single entry point. Each part sees something the others cannot:

| Check | What it catches |
|---|---|
| `run_tests.sh` at 390×844, 844×390, 768×1024 and 1280×800 | Widget behaviour and layout, RTL positions, keyboard focus, runtime skin contrast, every preset |
| `new_project_check.sh` (`--with-runtime`, `--zip`, `--export`) | Hidden dependencies on a host project, the release ZIP as shipped, Web export |
| `check_contrast.py` | WCAG contrast of every theme file, including button states and translucent panels |
| `check_generated.py` · `check_scaffold.sh` | Generated themes still match their palettes; a throwaway theme builds and passes contrast |
| `check_package.py` | Version bumps, changelog moves and ZIP contents, exercised in temporary copies |
| `check_site.py` | Website links, anchors, page language, glossary and generated dial tables |
| `check_mutations.sh` (opt-in) | Whether the suite notices when a rule is deliberately broken |

Latest recorded run — **2026-10-06**, release 1.3.0, Godot 4.7.2 (macOS, Apple Silicon, Compatibility renderer),
through `tools/release.sh --export` on the add-on files of this revision copied into an empty project:

| Check | Result |
|---|---|
| Headless suite in an empty project at 390×844, 844×390, 768×1024 and 1280×800 | 2,080/2,080 at each size |
| The other suites — later widgets, choice column, jelly, comic, arcade, templates, layout, exit | 1,131 · 76 · 71 · 164 · 235 · 77 · 214 · 5, all passing |
| The release ZIP installed into an empty project with the `GoRuntime` autoload enabled | 2,080/2,080 |
| Web export of that project | pass (`index.pck` 3.3 MB) |
| `check_contrast.py` across the fourteen themes | 0 failures |
| `check_generated.py` | 355 generated files match their sources |
| `check_scaffold.sh`, including a medieval parent | pass |
| `check_package.py` | 17 tests pass |
| `check_demo.sh` — the demo's home screen, tour and showreel at three sizes | 10/10 |

**Not part of this run:** physical Android or iOS devices, and the
Forward+ and Mobile renderers. The safe-area and haptics code paths only
activate on handheld platforms, so they are exercised by the suite but not on real hardware.

## Examples

| Example | Open | Shows |
|---|---|---|
| Gallery | `res://addons/gohud/examples/gallery/gallery.tscn`, F6 | Every widget, a picker for every installed preset, and the full icon set. Needs no server, autoload or project setup. |
| Medieval | `res://addons/gohud/examples/medieval/medieval.tscn`, F6 | A character sheet, satchel and quest journal in `medieval_dark` and `medieval_light`. |
| Icon buttons | `res://addons/gohud/examples/icon_buttons/icon_buttons.tscn`, F6 | Every way to put a library icon on a button — a toolbar of icon buttons, text buttons with an icon, toggles whose icon follows the state, menu rows, a segmented choice, a whole group and buttons found by a live search. |
| Demo app | `cd examples/demo && godot` | A home screen that opens the gallery, a guided 31-chapter tour (at Fast, every chapter in another theme), the showcase screen, the medieval look or a 20-second showreel — plus live widgets and one card per class. |

### Demo app

```bash
cd examples/demo && godot
```

Nothing to set up: if the add-on link or the import cache is missing, the app links, imports and
reopens itself once, then lands on its **home screen**. Five cards open the widget gallery, the
guided tour, the showcase screen, the medieval look and the showreel inside the same window — press
`1`–`5`, or click. Around them the page is itself a tour of the kit: a live HUD beside the pitch, six cards of
real widgets to press, and all 19 classes grouped by the job they do, each with the one line of
code that uses it. It is built from add-on widgets alone, holds its text to a readable measure,
folds to one column on a phone, and repaints with the preset picker.

**Start demo**, on the tour, plays 31 chapters with a visible cursor using real input — buttons,
fields, menus, scrolling, HUDs, dialogs, forms and more. **Explore widgets**, or any row in the
sidebar, opens a single widget for you to try by hand, with a **Play this widget** button that
lets the bot demonstrate just that one. All demo text is English. Large desktop windows enlarge
the UI along with the canvas.

```bash
bash examples/demo/run.sh                               # the same app, from the add-on root
bash examples/demo/run.sh -- --open=gallery             # skip the home screen
bash examples/demo/run.sh --record /tmp/gohud-demo.avi  # 1080p / 60 fps, complete tour
bash examples/demo/run.sh --record-showreel /tmp/reel.avi   # 1080p / 60 fps, 20 s: a widget every 0.5 s, theme changing each step
bash examples/demo/run.sh --shot /tmp/gohud-home.png
bash examples/demo/run.sh -- --explore=surfaces         # open the app on one widget
```

**C** toggles Cinema mode, **F11** toggles fullscreen, **Space** pauses, arrows change chapters,
and **Escape** returns to Start. While exploring, the arrows move between widgets and Space plays the
current one. Cinema mode hides the side panels and offers a countdown.
See [the demo guide](examples/demo/README.md) for recording, testing and ZIP setup.

## Documentation website

The site at **[https://thruthesky.github.io/gohud/](https://thruthesky.github.io/gohud/)** is plain
HTML in [`www/`](www/index.html) — English at the root, sixteen more languages in their own folders —
with definitions that open on hover, tap or keyboard focus. Every language has the same five pages:
overview, [install](www/install.html), [**AI SKILL**](www/ai.html), [widgets](www/widgets.html) and
[theming](www/theming.html). The header menu and the whole AI SKILL page are **generated** from
[`tools/site_nav.py`](tools/site_nav.py) and [`tools/site_ai_text.py`](tools/site_ai_text.py) —
edit those, not the 85 HTML files. The [**All widgets**](www/widgets-catalog.html) page — every widget and layout by
name with an example, in all seventeen languages — is generated from [`tools/site_catalog.py`](tools/site_catalog.py);
add a widget there when it ships. A GitHub Actions workflow
([`.github/workflows/pages.yml`](.github/workflows/pages.yml)) publishes `www/` itself as the site root.
Old `docs/www/` addresses keep working: `www/404.html` forwards pages, and images keep a copy at their old
address so the READMEs in released ZIPs still show them.

```bash
python3 addons/gohud/tools/make_site.py            # regenerate the glossary and skin-dial tables from source
python3 addons/gohud/tools/check_site.py           # links, anchors, language, glossary, generated tables
bash addons/gohud/tools/site_shots.sh /tmp/shots   # desktop and phone screenshots of every page
```

See [docs/README.md](docs/README.md) for the publishing details.

## Development

```bash
bash addons/gohud/tools/check_all.sh              # every check in one run
bash addons/gohud/tools/run_tests.sh              # headless checks inside the current project
bash addons/gohud/tools/new_project_check.sh      # install into an empty project, test, optionally --export
python3 addons/gohud/tools/check_contrast.py      # WCAG contrast for every theme
python3 addons/gohud/tools/new_theme.py kingdom --from medieval_dark   # scaffold a theme
python3 addons/gohud/tools/make_theme.py          # regenerate the themes; pass an id to build one
python3 addons/gohud/tools/make_icons.py          # regenerate the default icon SVGs
bash addons/gohud/tools/release.sh               # a release: every check → the ZIP → that ZIP in an empty project
bash addons/gohud/tools/package.sh                # only the ZIP, for the version in package.json
python3 addons/gohud/tools/check_package.py       # packaging regression checks in temporary copies
```

`release.sh` is the whole release in order — it runs every check, builds the ZIP and installs that very ZIP
into an empty project, stopping at the first failure. Committing, tagging and uploading stay with you.

`package.sh` requires Python 3 and packages the version written in `package.json`
(`{"version": "1.2.3"}`). It never raises that number — to release a new version, edit
`package.json` first. `--out DIR` changes the output folder. Versions must use the stable
`major.minor.patch` format.

A successful run sets `plugin.cfg` and `GoUi.VERSION` to that version. The first time a version is
packaged, pending `Unreleased` notes move into a dated entry for it, leaving an empty `Unreleased`
section; packaging a version `CHANGELOG.md` already has leaves the changelog alone and rebuilds that
version's ZIP, replacing the previous one. Version files remain unchanged if packaging fails.
A missing or malformed `package.json`, a README announcing a different version, missing documents and
references outside `addons/gohud/` fail validation.
The ZIP leaves out the website, tests, tools, `package.json` and the standalone `examples/usage` project.
Packaging checks in `check_all.sh` use temporary copies and do not touch your working copy.

## License

MIT — see [LICENSE](LICENSE). The code and the bundled artwork (84 default icons, 16 medieval icons
and the generated control artwork) were made for gohud and are MIT as well. The 187-icon game set and the
1,000-icon library are MIT too: 171 game icons and every library icon use path data from Tabler Icons (MIT,
Copyright (c) 2020-2026 Paweł Kuna), 16 game icons were drawn for gohud. The Cinzel and Roboto fonts are
distributed unmodified under the SIL Open Font License 1.1 (`assets/fonts/cinzel/OFL.txt`,
`assets/fonts/roboto/OFL.txt`); Nunito Bold and the Noto Sans KR / JP / SC / TC Bold subsets (`arcade_light`'s font,
Magnet Mayhem's own files) are under the same licence (`assets/fonts/nunito/OFL.txt`,
`assets/fonts/noto_sans_cjk/OFL.txt`); see
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
