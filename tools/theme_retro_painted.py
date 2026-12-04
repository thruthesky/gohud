"""🎨 **The painted arcade** — the `retro_painted` shape (`retro_light` only): Magnet Mayhem's painted look.

The arcade cabinet (`tools/theme_retro.py`) draws every part first, in this palette's colours; this shape then lays
the game's painted sprites (`assets/retro_light/painted/*.png`, drawn by `GoStyleBoxSprite`) and its flat pieces over
the variations the game uses, **with exactly the items and values of `UiTheme._build()`** in Magnet Mayhem
(`src/ui/ui_theme.gd`): the same edges (texture px), pixels per unit, tints, padding, colours, outlines and
constants. Parts with no painted art (rows, tabs, bars …) keep the arcade's code-drawn keys.

🔑 **The game builds its theme as `duplicate(retro_light)` plus aliases** from `tools/retro_painted_map.json`
   (written here): each mapped variation must carry the game variation's item set and nothing else — so every item
   `build()` or the arcade gave it is dropped first. The game adds its fonts on top; the sizes written here are the
   game's literal ones, or a `Cfg` size at its desktop value (`CFG_SIZES`: the HUD panel's and banner's padding, the
   language chip's font) — the game swaps in its touch value itself.
🛑 Change a value here only together with the game's `UiTheme` — the two must draw the same pixels.
"""
import json
import os
import re

RES = "res://addons/gohud"
SPRITE_SCRIPT = RES + "/widgets/go_stylebox_sprite.gd"
ICON_SCRIPT = RES + "/widgets/go_texture_sprite.gd"
PAINTED = RES + "/assets/retro_light/painted/"
# The stage-select art (the game's `assets/ui/stage`): a sprite named "stage/<file>" is drawn from here.
STAGE = RES + "/assets/retro_light/stage/"
# 🔤 The game's font (`UiTheme.get_font()`): Nunito Bold, then the four Noto Sans CJK Bold subsets in the game's
#    `fallback_order("")` — Korean, Japanese, Simplified, Traditional Chinese. The files are the game's own (subset to
#    its strings, with its vertical metrics: `tools/fonts/build_fonts.py` there), so a label is set exactly as in the
#    game. Glyphs outside the subsets come from the system (the files import with `allow_system_fallback`).
FONTS = RES + "/assets/fonts/"
FONT_BASE = ("font_nunito", FONTS + "nunito/Nunito-Bold.ttf")
FONT_TOUR = ("font_baloo2", FONTS + "baloo2/Baloo2.ttf")
# 🔤 Baloo 2 has no Cyrillic: the world-tour font falls back to Nunito Black (the game's build, Cyrillic only) before
#    the body font, so a Russian headline is as heavy as a Latin one rather than Nunito Bold's lighter strokes.
FONT_TOUR_CYRILLIC = ("font_nunito_black", FONTS + "nunito/Nunito-Black.ttf")
FONT_FALLBACKS = [("font_noto_%s" % code.lower(), FONTS + "noto_sans_cjk/NotoSans%s-Bold.ttf" % code)
                  for code in ("KR", "JP", "SC", "TC")]
# 🔤 The language each fallback leads for (`UiTheme.CJK_FONTS`): `GoUi.set_locale(code)` moves that language's font to
#    the front, so a Han character shared by Chinese, Japanese and Korean takes the shape the reader expects.
LOCALE_FONTS = {"ko": "font_noto_kr", "ja": "font_noto_jp", "zh_CN": "font_noto_sc", "zh_TW": "font_noto_tc"}
# 🔤 **The heavy chains' CJK weight.** An outer FontVariation's `variation_embolden` thickens only its own face: each
#    fallback is shaped from its own RID, and a variation with no fallbacks of its own uses its base font's fallbacks
#    raw (Godot 4.7 `FontVariation::_update_rids`, `Font::_update_rids_fb`). So every heavy chain carries its own four
#    CJK fallbacks — one FontVariation per Noto file (`cjk_chain()`) at the chain's weight — or its Korean, Japanese
#    and Chinese draw in plain Noto Sans CJK Bold, visibly thinner than its Latin. Noto's bold stems are already
#    thicker than Nunito's, and a dense Han glyph fills its counters well before the Latin value.
#    🛑 Tuned at the **smallest size the chain sets**, not at a title's size: rendered 2026-11-06 with the dense
#    需 鐵 接 続 磁 購 買 賺 at 24/28/30/40/60 px beside the Latin heavy face, under both arcade outlines (navy on a
#    white 6 px outline, white on a dark one). The old 0.6 (tuned at 48 px) closes 買's 目 and 需's 雨 dots at 28 px
#    — a shop key or a score at that size read as ink blots; 0.45 starts closing them under the dark outline; 0.4 is
#    the highest value whose counters stay open at 28 px in both looks.
SCORE_EMBOLDEN = 1.2           # `painted_score_font`: the scoreboard's heavy Nunito
SCORE_CJK_EMBOLDEN = 0.4       # … its Korean, Japanese and Chinese (0.45 starts closing 買 and 需 at 28 px)
TOUR_EMBOLDEN = 0.6            # `world_tour_font`: Baloo 2 at wght 800, the reference's extra-heavy lettering
TOUR_CJK_EMBOLDEN = 0.4        # … its Korean, Japanese and Chinese (0.45 starts closing 買 and 需 at 28 px)
MAP_PATH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "retro_painted_map.json")

SHAPE = dict(kind="retro_painted")
# 🔤 The heavy fonts with CJK fallbacks of their own (`cjk_chain`), named in the theme's `go_locale_chains` metadata.
LOCALE_CHAINS = ("world_tour_font", "painted_score_font", "painted_row_font")

# ── The game's constants (`UiTheme`) ──
WHITE = (1.0, 1.0, 1.0, 1.0)
INK = (0.164706, 0.196078, 0.376471, 1.0)                # #2a3260 — 🕹 retro (2026-12-03): one step lighter than arcade's #1d2340
# 🕹 Retro (2026-12-03): the rim of every code-drawn box — the colour the painted sprites' rim has after it was thinned
#    and lightened (`assets/retro_light/painted`), lighter than the text ink. `thin()` takes one step off a rim's width.
RIM = (0.270588, 0.309804, 0.494118, 1.0)                # #454f7e


def thin(width):
    """A rim one step thinner: 3 → 2, 4 → 3, 5 → 4 … (a 1 or 2 px line stays). The content margins are not touched, so
    a box keeps its size and its content only gains the pixel."""
    return width - 1 if width >= 3 else width


CONTROL_BLUE = (0.239216, 0.419608, 1.0, 1.0)            # #3d6bff
GOLD = (1.0, 0.788235, 0.156863, 1.0)                    # #ffc928
NOTIF_OWN = (1.0, 0.952941, 0.811765, 1.0)               # #fff3cf (`NotifPlayer`'s cream)
# The loading screen's unlit block and its rim, and a lit (gold) block's rim (`LOAD_TILE`, `LOAD_TILE_RIM`,
# `LOAD_TILE_LIT_RIM`).
LOAD_TILE = (0.180392, 0.215686, 0.4, 1.0)               # #2e3766
LOAD_TILE_RIM = (0.082353, 0.101961, 0.219608, 1.0)      # #151a38
LOAD_TILE_LIT_RIM = (0.788235, 0.541176, 0.0, 1.0)       # #c98a00
CHIP = (0.137255, 0.168627, 0.341176, 1.0)               # #232b57 (`LangChip`)
CHIP_PRESSED = (0.090196, 0.113725, 0.258824, 1.0)       # #171d42
CHIP_RIM = (0.435294, 0.584314, 1.0, 1.0)                # #6f95ff
ICON_PRESSED = (0.78, 0.78, 0.86, 1.0)                   # `PauseRound`'s pressed icon
DIFF_BG = (0.933333, 0.945098, 0.984314, 1.0)            # #eef1fb
DIFF_SELECTED = (0.498039, 0.894118, 1.0, 1.0)           # #7fe4ff
SECONDARY = (0.541176, 0.560784, 0.701961, 1.0)          # #8a8fb3
SECONDARY_HOVER = (0.603922, 0.623529, 0.752941, 1.0)    # #9a9fc0 (`BigSecondary`)
SECONDARY_PRESSED = (0.478431, 0.498039, 0.639216, 1.0)  # #7a7fa3
GREEN = (0.243137, 0.811765, 0.352941, 1.0)              # #3ecf5a (`Big`)
GREEN_HOVER = (0.333333, 0.862745, 0.439216, 1.0)        # #55dc70
GREEN_PRESSED = (0.203922, 0.721569, 0.305882, 1.0)      # #34b84e
DIFF_HOVER = (0.964706, 0.972549, 1.0, 1.0)              # #f6f8ff (`Diff`)
SMALL_INK = (0.164706, 0.196078, 0.376471, 0.75)          # `SmallLabel`: Color(INK, 0.75)
CLEAR = (0.0, 0.0, 0.0, 0.0)
FIELD_HINT = (0.4, 0.42, 0.53, 1.0)                       # #666b87: a hint grey that still reads (5.2:1 on white)
FIELD_SHUT = (0.875, 0.875, 0.875, 0.5)                   # the engine's read-only text grey
PANEL = (1.0, 1.0, 1.0, 1.0)
PRESSED_TINT = (0.8, 0.8, 0.86, 1.0)
DISABLED_TINT = (0.6, 0.6, 0.66, 0.85)
FADED_WHITE = (1.0, 1.0, 1.0, 0.6)
FLAT_SHADOW = (0.0, 0.0, 0.0, 0.18)                      # `UiTheme.box(shadow = true)`
PAINT_PPU = 3.0
TOUCH_TARGET = 44                                        # `Cfg.Touch.MIN_TARGET` (Apple's 44 pt)
MAP_PREVIEW_BG = (0.094118, 0.129412, 0.227451, 1.0)    # `Cfg.StagePreview.BACKGROUND` #18213a
MAP_PREVIEW_RIM = (0.345098, 0.384314, 0.482353, 1.0)   # `MapPreview.BORDER` #58627b
RIBBON_PPU = 3.4
KEYCAP_PPU = 5.5
# 🕹 Retro (2026-12-03): the sprites lost the outer 40 % of their navy rim (and the card its light-blue halo) and the
#    canvas was cropped by as much, so each edge is arcade's less that crop: the pills and ribbons 4 px, the keycap 3,
#    the card 11 (a 7 px halo + 4), the slider pills 2.
GLOSS_EDGE = (96, 61, 96, 62)
KEY_EDGE = (67, 67, 67, 77)
RIBBON_EDGE = (96, 76, 96, 76)
CARD_EDGE = (89, 89, 89, 129)
INSET_EDGE = (60, 60, 60, 60)
STAGE_RIBBON_PPU = 2.4
STAGE_WELL_PPU = 3.0
STAGE_CARD_PPU = 2.2
WINDOW_EDGE = (70, 70, 70, 70)
STAGE_RIBBON_EDGE = (200, 50, 200, 50)
STAGE_WELL_EDGE = (60, 60, 60, 60)
STAGE_CARD_EDGE = (60, 60, 60, 60)
GLOSS_FONT_SIZE = 20
# 🕹 Retro: a pill's side padding (arcade: 22) and label size (arcade: 22) — sized for a phone held upright.
GLOSS_PAD = 16.0
TITLE_FONT_SIZE = 54
BIG_FONT_SIZE = 24
DIFF_FONT_SIZE = 15
SMALL_FONT_SIZE = 12
BAR_FONT_SIZE = 11
KEYCAP_FONT_SIZE = 16
DROPDOWN_FONT_SIZE = 17
# 🔑 The game's `Cfg` sizes, at their desktop value (`src/client_config.gd`): the HUD panel's and the name banner's
#    clear space (`Cfg.Hud.PANEL_PADDING` / `BANNER_PADDING`; a touch screen uses 4 / 2) and the language chip's font.
HUD_PANEL_PADDING = 8.0
HUD_BANNER_PADDING = 4.0
CHIP_FONT_SIZE = 15
# The slider (`PaintedSlider`): a 76 px tall pill (arcade: 80) drawn 16 units tall, a 108 px handle drawn 36 units wide.
BAR_EDGE = (46, 36, 46, 36)
BAR_PPU = 4.75
BAR_HEIGHT = 16.0
HANDLE_SIZE = (36, 36)
# The switch (`PaintedSwitch` `SWITCH_SIZE`): the 186 × 71 pills drawn 76 × 29 units.
SWITCH_SIZE = (76, 29)
# The fills `PaintedSlider.use_fill()` offers: blue is HSlider itself, the others a variation each.
SLIDER_FILLS = {"HSlider": "slider_blue.png", "GoSliderGreen": "slider_green.png", "GoSliderCyan": "slider_cyan.png"}

# 🔑 The colour each sprite shows under its label — sampled at the middle of the PNG. `face_color` is never drawn;
#    it is what `check_contrast.py` measures text against (tinted like the face it belongs to).
# 🎁 The quest rows' art (`assets/retro_light/rewards/`): the plates are 2x (a 68 dp row), the bars and their 9-slice
#    ends stretch sideways only, and the padding leaves the plate's rim to the art.
REWARD_PLATE_EDGE = (96, 56, 96, 56)
REWARD_PLATE_PPU = 2.0
REWARD_PLATE_PAD = (12.0, 4.0, 4.0)
# 💬 The quest row's description: its size (the title is 22) and its ink, a navy softer than the board's #010339 that
#    still reads well over the cyan, gold and grey plates.
REWARD_NOTE_SIZE = 17
REWARD_NOTE_INK = (0.133, 0.2, 0.431, 1.0)                # #22336e
# 🪙 The reward burst's "+N": its size and its ink edge (the preview the owner approved: 62 and 11).
REWARD_AMOUNT_SIZE = 62
REWARD_AMOUNT_EDGE = 11
REWARD_BAR_EDGE = (28, 0, 28, 0)
REWARD_BAR_PPU = 1.7
ROW_CYAN_FACE = (0.709804, 0.890196, 0.984314, 1.0)     # #b5e3fb (the art's centre pixel, as below)
ROW_GOLD_FACE = (0.988235, 0.870588, 0.364706, 1.0)     # #fcde5d
ROW_DONE_FACE = (0.8, 0.854902, 0.937255, 1.0)          # #ccdaef
BAR_TRACK_FACE = (0.007843, 0.164706, 0.376471, 1.0)    # #022a60
BAR_BLUE_FACE = (0.003922, 0.615686, 0.992157, 1.0)     # #019dfd
BAR_GREEN_FACE = (0.168627, 0.913725, 0.172549, 1.0)    # #2be92c
FACES = {
    "rewards/row_cyan.png": ROW_CYAN_FACE, "rewards/row_gold.png": ROW_GOLD_FACE, "rewards/row_done.png": ROW_DONE_FACE,
    "rewards/bar_track.png": BAR_TRACK_FACE, "rewards/bar_blue.png": BAR_BLUE_FACE, "rewards/bar_green.png": BAR_GREEN_FACE,
    "btn_grey.png": (0.619608, 0.623529, 0.772549, 1.0),     # #9e9fc5
    "btn_blue.png": (0.305882, 0.52549, 0.988235, 1.0),      # #4e86fc
    "btn_red.png": (0.968627, 0.309804, 0.298039, 1.0),      # #f74f4c
    "btn_green.png": (0.337255, 0.858824, 0.419608, 1.0),    # #56db6b
    "btn_white.png": (0.929412, 0.941176, 0.968627, 1.0),    # #edf0f7 (tools/paint_arcade_sign_in.gd)
    "btn_black.png": (0.227451, 0.235294, 0.258824, 1.0),     # #3a3c42 (tools/paint_arcade_sign_in.gd)
    "card.png": (0.956863, 0.976471, 0.992157, 1.0),         # #f4f9fd
    "inset.png": (0.890196, 0.94902, 0.992157, 1.0),        # #e3f2fd
    "keycap.png": (0.945098, 0.94902, 0.976471, 1.0),       # #f1f2f9
    "ribbon_gold.png": (0.996078, 0.764706, 0.227451, 1.0),  # #fec33a
    "ribbon_red.png": (0.92549, 0.266667, 0.254902, 1.0),   # #ec4441
    "stage/window.png": (0.815686, 0.909804, 0.988235, 1.0),        # #d0e8fc
    "stage/world_tour_window.svg": (0.937255, 0.980392, 0.992157, 1.0),  # #eff9fd
    "stage/ribbon_title.png": (0.992157, 0.741176, 0.086275, 1.0),  # #fdbd16
    "stage/card_cleared.png": (0.862745, 0.92549, 0.984314, 1.0),   # #dcecfb
    "stage/card_current.png": (0.384314, 0.945098, 0.454902, 1.0),  # #62f174
    "stage/card_locked.png": (0.698039, 0.717647, 0.811765, 1.0),   # #b2b7cf
    "stage/well.png": (0.086275, 0.137255, 0.27451, 1.0),           # #162346
    "slider_track.png": (0.776471, 0.784314, 0.878431, 1.0),  # #c6c8e0
    "slider_blue.png": (0.176471, 0.560784, 0.996078, 1.0),   # #2d8ffe
    "slider_green.png": (0.215686, 0.878431, 0.521569, 1.0),  # #37e085
    "slider_cyan.png": (0.243137, 0.847059, 0.972549, 1.0),   # #3ed8f8
}

# Game variation → its gohud name. The values are what the game aliases; `GAME_ONLY` stays in the game.
# 🔑 The game's main actions (PLAY, CONFIRM, SAVE) are `GlossGreen`, so the green pill is gohud's primary key; the blue
#    pill (`GlossBlue`, the game's secondary actions) is `GoInfoButton`. `GoSuccessButton` is the green pill as well.
MAP = {
    "GlossGrey": "GoButton", "GlossBlue": "GoInfoButton", "GlossRed": "GoDangerButton",
    "GlossGreen": "GoPrimaryButton", "GlossToggle": "GoToggleButton",
    "PaintedCard": "GoCard", "InsetPanel": "GoInsetPanel", "KeycapPanel": "GoKeycapPanel", "Keycap": "GoKeycap",
    "RibbonTitle": "GoRibbon", "RibbonRed": "GoRibbonRed", "Notif": "GoNotice",
    "Title": "GoTitle", "OutlineLabel": "GoOutlineLabel",
    "StageWindow": "GoWindowBlue", "StageRibbon": "GoRibbonWide", "StageCard": "GoLevelCard",
    "StageCardNext": "GoLevelCardCurrent", "StageCardLocked": "GoLevelCardLocked",
    "ArcadePanel": "GoHudPanel", "HudBanner": "GoBannerGold", "NotifPlayer": "GoNoticeGold", "LangChip": "GoChipDark",
    "PauseRound": "GoIconOnly",
    "ScoreRow": "GoScoreRow", "ScoreRowWin": "GoScoreRowGold", "ScoreHead": "GoScoreHead",
    "LoadTile": "GoTile", "LoadTileLit": "GoTileLit",
    # The game's flat parts (`UiTheme.box()` / `_button_boxes()`), older than the painted set but still drawn — the
    # difficulty choice, the big result keys, the small labels — so the game can alias every variation it builds.
    "HudPanel": "GoPanelFlat", "Card": "GoCardFlat", "Diff": "GoChoiceButton", "Big": "GoBigButton",
    "BigSecondary": "GoBigSecondaryButton", "SmallLabel": "GoSmallLabel", "BarLabel": "GoBarLabel",
}
# Variations the game draws in code, not as a UiTheme variation — kept out of MAP (whose keys are all UiTheme names):
# gohud variation → where the game builds it. The game can use the gohud one directly.
CODE_BUILT = {"GoWell": "MapPreview.set_well() (a SpriteBox of stage/well.png)",
              "GoRibbonWideTitle": "StageSelect._add_header() / RoomList (a Title label with outline_size 8)",
              "GoMapPreview": "MapPreview._init() (UiTheme.box(Cfg.StagePreview.BACKGROUND, 6, 1, BORDER, false, 0, 0))"}
# The `Cfg` sizes written at their desktop value (the game swaps the touch value in itself).
CFG_SIZES = {
    "GoHudPanel": "content margins from Cfg.Hud.PANEL_PADDING = %g (touch: Cfg.Hud.PANEL_PADDING_TOUCH)"
                  % HUD_PANEL_PADDING,
    "GoBannerGold": "content margins from Cfg.Hud.BANNER_PADDING = %g (touch: Cfg.Hud.BANNER_PADDING_TOUCH)"
                    % HUD_BANNER_PADDING,
    "GoChipDark": "font_size is Cfg.Menu.CHIP_FONT = %d (no touch value)" % CHIP_FONT_SIZE,
}
# Every variation the game builds has a gohud name now; none stays in the game.
GAME_ONLY = {}
BASES = {
    "GoButton": "Button", "GoPrimaryButton": "Button", "GoDangerButton": "Button", "GoSuccessButton": "Button",
    "GoInfoButton": "Button", "GoToggleButton": "Button", "GoKeycap": "Button",
    "GoCard": "PanelContainer", "GoInsetPanel": "PanelContainer", "GoKeycapPanel": "PanelContainer",
    "GoRibbon": "PanelContainer", "GoRibbonRed": "PanelContainer", "GoNotice": "PanelContainer",
    "GoTitle": "Label", "GoOutlineLabel": "Label", "GoRibbonWideTitle": "Label",
    "GoWorldTourTitle": "Label", "GoWorldTourCaption": "Label", "GoWorldTourButton": "GoPrimaryButton",
    "GoWindowBlue": "PanelContainer", "GoWorldTourWindow": "PanelContainer", "GoRibbonWide": "PanelContainer", "GoWell": "PanelContainer",
    "GoLevelCard": "Button", "GoLevelCardCurrent": "Button", "GoLevelCardLocked": "Button",
    "GoHudPanel": "PanelContainer", "GoBannerGold": "PanelContainer", "GoNoticeGold": "PanelContainer",
    "GoChipDark": "Button", "GoIconOnly": "Button",
    "GoScoreRow": "PanelContainer", "GoScoreRowGold": "PanelContainer", "GoScoreHead": "PanelContainer",
    "GoTile": "Panel", "GoTileLit": "Panel",
    "GoPanelFlat": "PanelContainer", "GoCardFlat": "PanelContainer", "GoChoiceButton": "Button",
    "GoBigButton": "Button", "GoBigSecondaryButton": "Button", "GoSmallLabel": "Label", "GoBarLabel": "Label",
    "GoMapPreview": "Panel",
    "GoScoreRowOwn": "PanelContainer", "GoScorePanel": "PanelContainer", "GoStagePanel": "PanelContainer",
    "GoArrowButton": "Button", "GoGoldButton": "Button", "GoHardBadge": "PanelContainer",
    "GoScoreLabel": "Label", "GoScoreHeadLabel": "Label", "GoScoreTitleLabel": "Label",
    "GoScoreOutlineLabel": "Label", "GoScoreButton": "GoInfoButton", "GoScorePrimaryButton": "GoPrimaryButton",
    "GoScoreTab": "GoButton", "GoScoreTabSelected": "GoInfoButton", "GoScoreGoldButton": "GoGoldButton",
    "GoScoreRibbon": "PanelContainer",
    "GoWhiteButton": "Button", "GoBlackButton": "Button",
    "GoScoreRowStripe": "PanelContainer", "GoScoreRowStripeAlt": "PanelContainer",
    "GoScoreRowStripeGold": "PanelContainer", "GoScoreRowLabel": "Label", "GoScoreRowMutedLabel": "Label",
    # 🏆 The podium leaderboard (GoScoreTable, GoBestBar, GoPodium).
    "GoScoreTable": "PanelContainer", "GoScoreTableHead": "PanelContainer", "GoScoreTableHeadLabel": "Label",
    "GoScoreTableRow": "PanelContainer", "GoScoreTableRowGold": "PanelContainer",
    "GoScoreTableRowOwn": "PanelContainer", "GoScoreTableLabel": "Label",
    "GoBestBar": "PanelContainer", "GoBestBarLabel": "Label", "GoBestBarEntry": "Button",
    "GoPodiumName": "Label", "GoPodiumValue": "Label",
    # 🎁 The quest rows (GoRewardRow): their plates, and the bar's track and fills under ProgressBar's own part names.
    "GoRewardRow": "PanelContainer", "GoRewardRowGold": "PanelContainer", "GoRewardRowDone": "PanelContainer",
    "GoRewardBar": "ProgressBar", "GoRewardBarGreen": "ProgressBar", "GoRewardRowNote": "Label",
    # 🪙 The reward burst's "+N" (GoRewardBurst): gold on the ink edge.
    "GoRewardAmount": "Label",
}
# 🏆 The leaderboard controls (GoCategoryButton, GoPageStepper, GoStatePanel, GoBoardTitle): `leaderboard_controls()`.
LEADERBOARD_CONTROL_BASES = {
    "GoCategoryButton": "Button", "GoCategoryButtonSelected": "Button",
    "GoPagePlate": "PanelContainer", "GoPageLabel": "Label",
    "GoStatePanel": "PanelContainer", "GoStateHeader": "PanelContainer", "GoStateHeading": "Label",
    "GoStateBody": "Label", "GoBoardTitle": "Label", "GoBoardPill": "PanelContainer", "GoBoardPillLabel": "Label",
    "GoPillGreen": "GoPrimaryButton", "GoPillBlue": "GoInfoButton", "GoPillRed": "GoDangerButton",
}
BASES.update(LEADERBOARD_CONTROL_BASES)
# 🦓 The flat zebra rows' padding (left, top, right, bottom): a slim lead-in before the rank, a little more before the
#    right edge's value, nothing above or below — the row's height is its content's, the stripes touch.
STRIPE_MARGINS = (10, 0, 16, 0)
# The gold first row: `surface` this far toward `warning_fill` (the game's GOLD) — a soft gold, not a gold plate.
STRIPE_GOLD_MIX = 0.28
# The rows' medium weight: lighter than the scoreboard's heavy 1.2 (`painted_score_font`), heavier than the body's 0.
ROW_EMBOLDEN = 0.5
ROW_CJK_EMBOLDEN = 0.3         # … its Korean, Japanese and Chinese (a step under the scoreboard's 0.4, the 28 px ceiling)
FONT_STATES = ("font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color")


def cjk_chain(boxes, chain, embolden):
    """`chain`'s own CJK fallbacks: a FontVariation per Noto Sans CJK file at `embolden`, in `FONT_FALLBACKS`' order
    (KR JP SC TC) — the outer chain's embolden never reaches a fallback. Each wraps its Noto file as `base_font`, which
    is how `GoUi.set_font_locale()` maps it back to its language (`go_locale_fonts`). Returns their `SubResource`s."""
    refs = []
    for rid, _ in FONT_FALLBACKS:
        bid = "%s_%s" % (chain, rid[len("font_"):])
        boxes[bid] = ("FontVariation", ['base_font = ExtResource("%s")' % rid, "variation_embolden = %g" % embolden])
        refs.append('SubResource("%s")' % bid)
    return refs


def _times(a, b):
    return tuple(round(a[i] * b[i], 6) for i in range(4))


def restyle(pal, consts, boxes, T, flat, C, contrast):
    """Lay the game's painted variations over the arcade theme `build()` and `theme_retro.restyle` made."""

    def drop(type_name):
        T[:] = [entry for entry in T if not entry.split(" = ")[0].startswith(type_name + "/")]

    def setT(key, value):
        T[:] = [entry for entry in T if entry.split(" = ")[0] != key]
        T.append("%s = %s" % (key, value))

    def put(key, bid):
        setT(key, 'SubResource("%s")' % bid)

    def sprite(bid, file, edge, ppu, margin_h, margin_top, margin_bottom, tint=WHITE):
        """`UiTheme.sprite_box()` as a `GoStyleBoxSprite` sub-resource."""
        lines = ['script = ExtResource("sprite")',
                 "content_margin_left = %g" % margin_h, "content_margin_top = %g" % margin_top,
                 "content_margin_right = %g" % margin_h, "content_margin_bottom = %g" % margin_bottom,
                 'texture = ExtResource("%s")' % texture_id(file),
                 "edge = Vector4(%g, %g, %g, %g)" % edge,
                 "pixels_per_unit = %r" % float(ppu)]
        if tint != WHITE:
            lines.append("tint = %s" % C(tint))
        lines.append("face_color = %s" % C(_times(FACES[file], tint)))
        boxes[bid] = ("StyleBox", lines)
        return bid

    def icon(bid, file, size, tint=WHITE):
        """The art squeezed into `size` canvas units (`draw_texture_rect` in the game) as a `GoTextureSprite`."""
        lines = ['script = ExtResource("sprite_icon")', 'texture = ExtResource("%s")' % texture_id(file),
                 "draw_size = Vector2(%g, %g)" % size]
        if tint != WHITE:
            lines.append("tint = %s" % C(tint))
        boxes[bid] = ("Texture2D", lines)
        return bid

    def arcade(bid, top, bottom, rim, radius=12, edge=2, margins=(12, 4, 12, 6), lip=0, shine=0.7,
               pressed=False, stroke=False):
        """Small reusable glossy arcade plates; the drawing remains entirely inside its allocated rectangle."""
        lines = ['script = ExtResource("arcade")']
        if rim == INK:
            rim = RIM
        edge = thin(edge)
        lines += ["content_margin_%s = %g" % (side, margin) for side, margin in
                  zip(("left", "top", "right", "bottom"), margins)]
        lines += ["bg_color = %s" % C(top), "bottom_color = %s" % C(bottom),
                  "border_color = %s" % C(rim), "border_width = %g" % edge, "radius = %g" % radius,
                  "lip = %g" % lip, "shine = %g" % shine, "band = 0"]
        if pressed:
            lines.append("pressed = true")
        if stroke:
            lines.append("gloss = 1")          # GoStyleBoxArcade.Gloss.STROKE: no dash at the top's middle
        boxes[bid] = ("StyleBox", lines)
        return bid

    def box(bid, bg, radius, border, border_color=RIM, shadow=False, margin_h=14.0, margin_v=8.0, bottom=None,
            outer=None, expand_top=0.0):
        """`UiTheme.box()` (and `chunky_box()` through `bottom` / `outer`) as a StyleBoxFlat sub-resource."""
        lines = ["content_margin_left = %g" % margin_h, "content_margin_top = %g" % margin_v[0],
                 "content_margin_right = %g" % margin_h, "content_margin_bottom = %g" % margin_v[1],
                 "bg_color = %s" % C(bg)]
        if border_color == INK:
            border_color = RIM
        if bottom is not None:
            bottom = thin(bottom)
        border = thin(border)
        if outer is not None and outer[0] == INK:
            outer = (RIM, thin(outer[1]), outer[2])
        for side in ("left", "top", "right"):
            lines.append("border_width_%s = %d" % (side, border))
        lines.append("border_width_bottom = %d" % (bottom if bottom is not None else border))
        lines.append("border_color = %s" % C(border_color))
        for corner in ("top_left", "top_right", "bottom_right", "bottom_left"):
            lines.append("corner_radius_%s = %d" % (corner, radius))
        if outer is not None:
            lines += ["shadow_color = %s" % C(outer[0]), "shadow_size = %d" % outer[1],
                      "shadow_offset = Vector2(%g, %g)" % outer[2]]
        elif shadow:
            lines += ["shadow_color = %s" % C(FLAT_SHADOW), "shadow_size = 1", "shadow_offset = Vector2(0, 4)"]
        if expand_top:
            lines.append("expand_margin_top = %g" % expand_top)
        boxes[bid] = ("StyleBoxFlat", lines)
        return bid

    boxes["painted_empty"] = ("StyleBoxEmpty", [])
    # 🔤 One font for every part, as in the game: the theme's default font (every type without a font of its own
    #    falls back to it before the engine's).
    boxes["painted_font"] = ("FontVariation", ['base_font = ExtResource("%s")' % FONT_BASE[0],
                                               "fallbacks = Array[Font]([%s])" % ", ".join(
                                                   'ExtResource("%s")' % rid for rid, _ in FONT_FALLBACKS)])
    # A rounded, heavy display face for the world-tour art: Nunito Black for Cyrillic, Nunito Bold for any other mark
    # Baloo lacks (the body font's base, which used to answer here as the body font's first face), then its own heavy
    # CJK (`cjk_chain`; `GoUi.set_font_locale()` reorders them) — so only the CJK weight changed.
    boxes["world_tour_font"] = ("FontVariation", ['base_font = ExtResource("%s")' % FONT_TOUR[0],
                                                 'variation_opentype = {2003265652: 800.0}', # TextServer.name_to_tag("wght")
                                                 "variation_embolden = %g" % TOUR_EMBOLDEN,
                                                 "fallbacks = Array[Font]([%s])" % ", ".join(
                                                     ['ExtResource("%s")' % FONT_TOUR_CYRILLIC[0],
                                                      'ExtResource("%s")' % FONT_BASE[0]]
                                                     + cjk_chain(boxes, "world_tour_font", TOUR_CJK_EMBOLDEN))])
    setT("default_font", 'SubResource("painted_font")')
    # 🔑 Baked in — a theme loaded straight from disk sets every label as the game does — and named, so `GoUi.theme()`
    #    lifts it when the project chose a font of its own (gohud never replaces a project's font).
    setT("metadata/go_body_font_baked", 'SubResource("painted_font")')
    # 🔤 Which fallback leads for which language — read by `GoUi.set_font_locale()` (the game's `set_locale_font()`).
    setT("metadata/go_locale_fonts", "{%s}" % ", ".join('"%s": ExtResource("%s")' % (code, rid)
                                                         for code, rid in LOCALE_FONTS.items()))
    # 👆 The look's touch floor is the game's `Cfg.Touch.MIN_TARGET` (44), not the 48 every other look declares.
    setT("GoHud/constants/touch", str(TOUCH_TARGET))
    for type_name, base in BASES.items():
        drop(type_name)
        setT(type_name + "/base_type", '&"%s"' % base)

    # ── 💊 The glossy pills (`_gloss_button`): one sprite in every state, darker pressed, faded off. ──
    def gloss(type_name, file):
        stem = "painted_%s" % type_name
        # 🕹 Retro: 16 at the sides (arcade 22) — two keys side by side in a 354 dp phone window keep a short label
        #    on one line.
        normal = sprite(stem + "_normal", file, GLOSS_EDGE, PAINT_PPU, GLOSS_PAD, 3.0, 6.0)
        pressed = sprite(stem + "_pressed", file, GLOSS_EDGE, PAINT_PPU, GLOSS_PAD, 5.0, 4.0, PRESSED_TINT)
        disabled = sprite(stem + "_disabled", file, GLOSS_EDGE, PAINT_PPU, GLOSS_PAD, 3.0, 6.0, DISABLED_TINT)
        for state, bid in (("normal", normal), ("hover", normal), ("pressed", pressed), ("hover_pressed", pressed),
                           ("disabled", disabled), ("focus", "painted_empty")):
            put("%s/styles/%s" % (type_name, state), bid)
        for slot in FONT_STATES:
            setT("%s/colors/%s" % (type_name, slot), C(WHITE))
        setT("%s/colors/font_disabled_color" % type_name, C(FADED_WHITE))
        setT("%s/font_sizes/font_size" % type_name, GLOSS_FONT_SIZE)
        setT("%s/constants/outline_size" % type_name, 4)
        setT("%s/colors/font_outline_color" % type_name, C(INK))
        setT("%s/constants/h_separation" % type_name, 10)

    # 🕹 Retro: the plain key is the blue pill — arcade's grey one read as "cannot press" beside a green key on a
    #    phone. Grey stays the toggle's off face (and a disabled key is every pill faded).
    gloss("GoButton", "btn_blue.png")
    gloss("GoPrimaryButton", "btn_green.png")
    gloss("GoInfoButton", "btn_blue.png")
    gloss("GoDangerButton", "btn_red.png")
    gloss("GoSuccessButton", "btn_green.png")
    # The toggle (`_gloss_toggle`): the grey pill, blue while it is on.
    gloss("GoToggleButton", "btn_grey.png")
    # 🔑 The sign-in keys (gohud's own, not the game's): the blue pill repainted white and black
    #    (tools/paint_arcade_sign_in.gd) — "Sign in with Google" stands on white with ink text, "Sign in with Apple" on
    #    black with the white outlined label of every pill. Icons stay white (the engine's), so a glyph is drawn as
    #    painted: the Google G keeps its colours, the white Apple logo reads on the black key.
    gloss("GoWhiteButton", "btn_white.png")
    for slot in FONT_STATES:
        setT("GoWhiteButton/colors/%s" % slot, C(INK))
    setT("GoWhiteButton/colors/font_disabled_color", C(SMALL_INK))
    setT("GoWhiteButton/constants/outline_size", 0)
    gloss("GoBlackButton", "btn_black.png")
    on = sprite("painted_GoToggleButton_on", "btn_blue.png", GLOSS_EDGE, PAINT_PPU, 22.0, 3.0, 6.0)
    put("GoToggleButton/styles/pressed", on)
    put("GoToggleButton/styles/hover_pressed", on)
    boxes.pop("painted_GoToggleButton_pressed", None)

    # ── ⌨ A keyboard key (`_keycap`): no disabled face and no outline of its own, as in the game. ──
    normal = sprite("painted_GoKeycap_normal", "keycap.png", KEY_EDGE, KEYCAP_PPU, 10.0, 3.0, 8.0)
    pressed = sprite("painted_GoKeycap_pressed", "keycap.png", KEY_EDGE, KEYCAP_PPU, 10.0, 6.0, 5.0, PRESSED_TINT)
    for state, bid in (("normal", normal), ("hover", normal), ("pressed", pressed), ("hover_pressed", pressed),
                       ("focus", "painted_empty")):
        put("GoKeycap/styles/%s" % state, bid)
    for slot in FONT_STATES:
        setT("GoKeycap/colors/%s" % slot, C(INK))
    setT("GoKeycap/font_sizes/font_size", KEYCAP_FONT_SIZE)

    # ── 🗂 Panels: the painted card, the inset, a label drawn as a key, the gold and red ribbons. ──
    put("GoCard/styles/panel", sprite("painted_GoCard", "card.png", CARD_EDGE, PAINT_PPU, 24.0, 20.0, 22.0))
    put("GoInsetPanel/styles/panel", sprite("painted_GoInsetPanel", "inset.png", INSET_EDGE, PAINT_PPU, 14.0, 8.0, 8.0))
    put("GoKeycapPanel/styles/panel", sprite("painted_GoKeycapPanel", "keycap.png", KEY_EDGE, KEYCAP_PPU, 9.0, 1.0, 5.0))
    put("GoRibbon/styles/panel", sprite("painted_GoRibbon", "ribbon_gold.png", RIBBON_EDGE, RIBBON_PPU, 22.0, 6.0, 12.0))
    put("GoRibbonRed/styles/panel", sprite("painted_GoRibbonRed", "ribbon_red.png", RIBBON_EDGE, RIBBON_PPU, 22.0, 6.0,
                                           12.0))
    # 🔔 The notice: `chunky_box(PANEL, 16, 12, 2, 3, 5, CONTROL_BLUE, true)` — the padding counts the rim.
    # 🕹 Retro: an ink rim and no outer line (the skin's `notice_box` draws the same).
    put("GoNotice/styles/panel", box("painted_GoNotice", PANEL, 16, 3, INK, margin_h=12.0,
                                     margin_v=(2.0 + 3, 2.0 + 5), bottom=5))

    # 🔔 The player's own notice (`NotifPlayer`): the same pill, cream inside a gold rim.
    put("GoNoticeGold/styles/panel", box("painted_GoNoticeGold", NOTIF_OWN, 16, 3, GOLD, margin_h=12.0,
                                         margin_v=(2.0 + 3, 2.0 + 5), bottom=5, outer=(INK, 3, (0, 2))))
    # 🏁 Scoreboards: pale-blue glossy rows, a gold first place and a strong blue rim around the player's row.
    score_top, score_bottom = (0.91, 0.975, 1.0, 1.0), (0.70, 0.865, 0.97, 1.0)
    score_rim = (0.22, 0.70, 1.0, 1.0)
    for type_name, top, bottom, rim, edge in (
            ("GoScoreRow", score_top, score_bottom, score_rim, 2),
            ("GoScoreRowGold", (1.0, 0.96, 0.63, 1.0), (1.0, 0.81, 0.22, 1.0), GOLD, 2),
            ("GoScoreRowOwn", score_top, score_bottom, CONTROL_BLUE, 3)):
        put(type_name + "/styles/panel", arcade("painted_" + type_name, top, bottom, rim, edge=edge))
    put("GoScorePanel/styles/panel", arcade("painted_GoScorePanel", (0.86, 0.95, 1.0, 1.0),
        (0.78, 0.91, 0.99, 1.0), score_rim, margins=(6, 5, 6, 5), shine=0.25))
    put("GoStagePanel/styles/panel", arcade("painted_GoStagePanel", score_top, score_bottom, CONTROL_BLUE,
        radius=14, margins=(12, 3, 12, 3), shine=0.8))
    put("GoScoreRibbon/styles/panel", arcade("painted_GoScoreRibbon", (1.0, 0.94, 0.30, 1.0),
        (1.0, 0.50, 0.015, 1.0), INK, radius=36, edge=4, margins=(22, 6, 22, 12), lip=3, shine=0.95))
    # The header stays transparent: one board behind it, its text aligned exactly over the rows' columns.
    boxes["painted_GoScoreHead"] = ("StyleBoxEmpty", ["content_margin_left = 12", "content_margin_right = 12"])
    put("GoScoreHead/styles/panel", "painted_GoScoreHead")
    # Short noninteractive status pill. Its label uses GoOutlineLabel and can fit to the available width.
    put("GoHardBadge/styles/panel", sprite("painted_GoHardBadge", "btn_red.png", GLOSS_EDGE, 6.0, 10, 2, 3))
    # Compact square navigation buttons use the same candy gloss as the menu pills without their wide end caps.
    for state in ("normal", "hover", "pressed", "hover_pressed", "disabled"):
        down = state in ("pressed", "hover_pressed")
        tint = DISABLED_TINT if state == "disabled" else WHITE
        put("GoArrowButton/styles/" + state, arcade("painted_GoArrowButton_" + state,
            _times((0.25, 0.65, 1.0, 1.0), tint), _times((0.02, 0.22, 0.98, 1.0), tint), INK,
            radius=12, edge=3, margins=(6, 3, 6, 5), lip=3, shine=0.9, pressed=down))
    put("GoArrowButton/styles/focus", "painted_empty")
    for slot in FONT_STATES:
        setT("GoArrowButton/colors/" + slot, C(WHITE))
    setT("GoArrowButton/colors/font_outline_color", C(INK))
    setT("GoArrowButton/constants/outline_size", 4)
    setT("GoArrowButton/font_sizes/font_size", GLOSS_FONT_SIZE)
    # A gold menu action, matching the scoreboard's awards and title ribbon.
    for state in ("normal", "hover", "pressed", "hover_pressed", "disabled"):
        down = state in ("pressed", "hover_pressed")
        tint = DISABLED_TINT if state == "disabled" else WHITE
        put("GoGoldButton/styles/" + state, arcade("painted_GoGoldButton_" + state,
            _times((1.0, 0.94, 0.38, 1.0), tint), _times((1.0, 0.72, 0.04, 1.0), tint), INK,
            radius=24, edge=3, margins=(22, 3, 22, 6), lip=3, shine=0.9, pressed=down))
    put("GoGoldButton/styles/focus", "painted_empty")
    for slot in FONT_STATES:
        setT("GoGoldButton/colors/" + slot, C(WHITE))
    setT("GoGoldButton/colors/font_outline_color", C(INK))
    setT("GoGoldButton/constants/outline_size", 4)
    setT("GoGoldButton/constants/h_separation", 10)
    setT("GoGoldButton/font_sizes/font_size", GLOSS_FONT_SIZE)
    # Heavy scoreboard typography is opt-in, leaving the rest of the game's menus and dialogs unchanged. The body font
    # emboldened, with heavy CJK fallbacks of its own (`cjk_chain`): the body's own fallbacks would stay thin.
    boxes["painted_score_font"] = ("FontVariation", ['base_font = SubResource("painted_font")',
                                                   "variation_embolden = %g" % SCORE_EMBOLDEN,
                                                   "fallbacks = Array[Font]([%s])" % ", ".join(
                                                       cjk_chain(boxes, "painted_score_font", SCORE_CJK_EMBOLDEN))])
    score_ink = (0.025, 0.035, 0.22, 1.0)
    for type_name, size, ink, outline in (
            ("GoScoreLabel", 26, score_ink, 0), ("GoScoreHeadLabel", 22, score_ink, 0),
            ("GoScoreTitleLabel", 42, WHITE, 6), ("GoScoreOutlineLabel", 15, WHITE, 4),
            ("GoScoreButton", 24, WHITE, 6), ("GoScorePrimaryButton", 24, WHITE, 6),
            ("GoScoreTab", 18, WHITE, 4), ("GoScoreTabSelected", 18, WHITE, 4),
            ("GoScoreGoldButton", 24, score_ink, 6)):
        put(type_name + "/fonts/font", "painted_score_font")
        setT(type_name + "/font_sizes/font_size", size)
        setT(type_name + "/colors/font_color", C(ink))
        setT(type_name + "/colors/font_outline_color", C(WHITE if type_name == "GoScoreGoldButton" else score_ink))
        setT(type_name + "/constants/outline_size", outline)
        if BASES[type_name] != "Label":
            for slot in FONT_STATES:
                setT(type_name + "/colors/" + slot, C(ink))

    leaderboard_controls(setT, put, arcade, box, C)

    # 🦓 **Flat zebra rows** for a long ranking list: no rim, no corners, no shadow, no gloss — rows stacked with no
    #    gap read as alternating light and grey stripes, not a pile of pills. Every fill is a palette token as written
    #    out above (`GoHud/colors/*`), so the stripes follow the palette: `surface`, `surface_soft`, and the first row
    #    `surface` lerped toward `warning_fill`.
    def token(name):
        key = "GoHud/colors/%s" % name
        for entry in T:
            head, _, value = entry.partition(" = ")
            if head == key:
                return tuple(float(v) for v in value[len("Color("):-1].split(","))
        raise SystemExit("theme_retro_painted: no %s token to build the score stripes from" % key)

    surface = token("surface")
    gold_fill = token("warning_fill")
    soft_gold = tuple(round(surface[i] + (gold_fill[i] - surface[i]) * STRIPE_GOLD_MIX, 6) for i in range(4))
    for type_name, fill in (("GoScoreRowStripe", surface), ("GoScoreRowStripeAlt", token("surface_soft")),
                            ("GoScoreRowStripeGold", soft_gold)):
        bid = "painted_" + type_name
        boxes[bid] = ("StyleBoxFlat", ["content_margin_%s = %g" % (side, margin) for side, margin in
                                       zip(("left", "top", "right", "bottom"), STRIPE_MARGINS)]
                      + ["bg_color = %s" % C(fill)])
        put(type_name + "/styles/panel", bid)
    # 🔤 The rows' lettering: the body font at a medium weight, the scoreboard's navy ink (the muted ink for ranks and
    #    helper text), no outline. No font size: the caller sizes its rows.
    boxes["painted_row_font"] = ("FontVariation", ['base_font = SubResource("painted_font")',
                                                 "variation_embolden = %g" % ROW_EMBOLDEN,
                                                 "fallbacks = Array[Font]([%s])" % ", ".join(
                                                     cjk_chain(boxes, "painted_row_font", ROW_CJK_EMBOLDEN))])
    # 🔤 The chains `GoUi.set_font_locale()` reorders besides the body font, so a Han character keeps the language's
    #    shape in every face.
    setT("metadata/go_locale_chains", "Array[Font]([%s])" % ", ".join(
        'SubResource("%s")' % name for name in LOCALE_CHAINS))
    for type_name, ink in (("GoScoreRowLabel", score_ink), ("GoScoreRowMutedLabel", token("muted"))):
        put(type_name + "/fonts/font", "painted_row_font")
        setT(type_name + "/colors/font_color", C(ink))
        setT(type_name + "/constants/outline_size", 0)
    # 🏆 **The podium leaderboard** (`GoScoreTable`, `GoBestBar`, `GoPodium`): a white card with a navy rim and a deep
    #    blue lip, a glossy blue head bar (white lettering, light-blue column rules), glossy pale rows — gold for the
    #    first place, cyan in a cyan rim for the player's own — and a glossy pale-blue bar for the player's best with a
    #    white-blue inset pill. Every text is the scoreboard's heavy navy face; the widgets size it.
    board_ink = (0.004, 0.012, 0.224, 1.0)                                   # #010339 (the rows' lettering)
    board_rim = (0.035, 0.153, 0.42, 1.0)                                    # #09276b
    put("GoScoreTable/styles/panel", box("painted_GoScoreTable", WHITE, 14, 3, board_rim, margin_h=19.0,
                                         margin_v=(10.0, 12.0), bottom=6))
    put("GoScoreTableHead/styles/panel", arcade("painted_GoScoreTableHead", (0.137, 0.545, 0.96, 1.0),
        (0.063, 0.416, 0.80, 1.0), (0.10, 0.45, 0.88, 1.0), radius=9, edge=1, margins=(0, 4, 0, 4), shine=0.45))
    setT("GoScoreTableHead/colors/separator_color", C((0.33, 0.70, 0.99, 1.0)))
    for type_name, top, bottom, rim, edge in (
            ("GoScoreTableRow", (0.95, 0.975, 0.99, 1.0), (0.83, 0.895, 0.955, 1.0), (0.64, 0.76, 0.87, 1.0), 2),
            ("GoScoreTableRowGold", (0.995, 0.96, 0.55, 1.0), (0.995, 0.80, 0.14, 1.0), (0.99, 0.68, 0.07, 1.0), 2),
            ("GoScoreTableRowOwn", (0.84, 0.95, 1.0, 1.0), (0.66, 0.89, 0.995, 1.0), (0.18, 0.78, 0.99, 1.0), 3)):
        put(type_name + "/styles/panel", arcade("painted_" + type_name, top, bottom, rim, radius=9, edge=edge,
                                                margins=(8, 0, 8, 0), shine=0.35))
    put("GoBestBar/styles/panel", arcade("painted_GoBestBar", (0.95, 0.99, 1.0, 1.0), (0.66, 0.92, 0.99, 1.0),
        (0.0, 0.17, 0.48, 1.0), radius=16, edge=3, margins=(40, 3, 14, 3), shine=0.8))
    for state in ("normal", "hover", "pressed", "hover_pressed"):
        down = state in ("pressed", "hover_pressed")
        put("GoBestBarEntry/styles/" + state, arcade("painted_GoBestBarEntry_" + state, (0.955, 0.98, 0.995, 1.0),
            (0.74, 0.89, 0.99, 1.0), (0.34, 0.75, 0.98, 1.0), radius=10, edge=2, margins=(10, 2, 10, 2),
            shine=0.5, pressed=down))
    put("GoBestBarEntry/styles/disabled", "painted_GoBestBarEntry_normal")
    put("GoBestBarEntry/styles/focus", "painted_empty")
    for type_name, size in (("GoScoreTableHeadLabel", 20), ("GoScoreTableLabel", 22), ("GoBestBarLabel", 23),
                            ("GoBestBarEntry", 25), ("GoPodiumName", 22), ("GoPodiumValue", 24)):
        put(type_name + "/fonts/font", "painted_score_font")
        setT(type_name + "/font_sizes/font_size", size)
        head = type_name == "GoScoreTableHeadLabel"
        setT(type_name + "/colors/font_color", C(WHITE if head else board_ink))
        setT(type_name + "/colors/font_outline_color", C(board_rim))
        setT(type_name + "/constants/outline_size", 5 if head else 0)
    setT("GoPodiumName/fonts/font", 'SubResource("painted_row_font")')
    for slot in FONT_STATES:
        setT("GoBestBarEntry/colors/" + slot, C(board_ink))
    # 🎁 **The quest rows** (`GoRewardRow`): a painted plate per state, and a bar whose track and fills share one outline.
    for type_name, file in (("GoRewardRow", "row_cyan"), ("GoRewardRowGold", "row_gold"),
                            ("GoRewardRowDone", "row_done")):
        put(type_name + "/styles/panel", sprite("painted_" + type_name, "rewards/%s.png" % file, REWARD_PLATE_EDGE,
                                                REWARD_PLATE_PPU, *REWARD_PLATE_PAD))
    put("GoRewardBar/styles/background", sprite("painted_GoRewardBar_track", "rewards/bar_track.png", REWARD_BAR_EDGE,
                                                REWARD_BAR_PPU, 0.0, 0.0, 0.0))
    put("GoRewardBar/styles/fill", sprite("painted_GoRewardBar_fill", "rewards/bar_blue.png", REWARD_BAR_EDGE,
                                          REWARD_BAR_PPU, 0.0, 0.0, 0.0))
    put("GoRewardBarGreen/styles/fill", sprite("painted_GoRewardBarGreen_fill", "rewards/bar_green.png",
                                               REWARD_BAR_EDGE, REWARD_BAR_PPU, 0.0, 0.0, 0.0))
    # 💬 A quest row's description (`GoRewardRow.description`): how to earn it, under the title — the rows' lighter face
    #    in a softer navy, a size under the title's 22, so the two read as a title and its note on every plate.
    put("GoRewardRowNote/fonts/font", "painted_row_font")
    setT("GoRewardRowNote/font_sizes/font_size", REWARD_NOTE_SIZE)
    setT("GoRewardRowNote/colors/font_color", C(REWARD_NOTE_INK))
    setT("GoRewardRowNote/constants/outline_size", 0)
    # 🪙 The reward burst's "+N" (`GoRewardBurst`): the look's gold on a thick ink edge, as big as a title and bigger, so
    #    it reads over the burst's light and the navy dim.
    setT("GoRewardAmount/font_sizes/font_size", REWARD_AMOUNT_SIZE)
    setT("GoRewardAmount/colors/font_color", C(GOLD))
    setT("GoRewardAmount/colors/font_outline_color", C(INK))
    setT("GoRewardAmount/constants/outline_size", REWARD_AMOUNT_EDGE)
    # 🧱 The loading screen's floor blocks (`LoadTile`: `chunky_box(LOAD_TILE, 9, 0, 0, 3, 8, LOAD_TILE_RIM)`; lit,
    #    `LoadTileLit`: GOLD in LOAD_TILE_LIT_RIM) — navy until lit, then gold. Plain Panels: the padding is the rim.
    put("GoTile/styles/panel", box("painted_GoTile", LOAD_TILE, 9, 3, LOAD_TILE_RIM, margin_h=0.0,
                                   margin_v=(0.0 + 3, 0.0 + 8), bottom=8))
    put("GoTileLit/styles/panel", box("painted_GoTileLit", GOLD, 9, 3, LOAD_TILE_LIT_RIM, margin_h=0.0,
                                      margin_v=(0.0 + 3, 0.0 + 8), bottom=8))
    # 🎮 The HUD's blue-rimmed panel (`arcade_panel_box(pad)`: `chunky_box(PANEL, 18, pad + 5, pad, 5, 8, CONTROL_BLUE,
    #    true)`) and its gold name banner (`hud_banner_box(pad)`: `chunky_box(GOLD, 12, pad + 3, pad, 3, 5)`).
    pad = HUD_PANEL_PADDING
    # 🕹 Retro: a big keycap — solid white, a 3 px ink rim, a 5 px bottom edge (the skin's `hud_panel_box`).
    put("GoHudPanel/styles/panel", box("painted_GoHudPanel", PANEL, 16, 3, INK, margin_h=pad + 3.0,
                                       margin_v=(pad + 3, pad + 5), bottom=5))
    pad = HUD_BANNER_PADDING
    put("GoBannerGold/styles/panel", box("painted_GoBannerGold", GOLD, 12, 3, INK, margin_h=pad + 3.0,
                                         margin_v=(pad + 3, pad + 5), bottom=5))

    # ── 🗺 The stage select: the light-blue window, its swallow-tail ribbon (the 200 px tails stay, the plate between
    #    them stretches), the map preview's dark well (`MapPreview.set_well()`). ──
    put("GoWindowBlue/styles/panel", sprite("painted_GoWindowBlue", "stage/window.png", WINDOW_EDGE, PAINT_PPU, 24.0,
                                            20.0, 22.0))
    # The World Tour's detail card: a near-white body in a thin light rim, a navy edge and a sky-blue lip below.
    put("GoWorldTourWindow/styles/panel", sprite("painted_GoWorldTourWindow", "stage/world_tour_window.svg",
                                                 (90, 90, 90, 120), PAINT_PPU, 22.0, 20.0, 24.0))
    put("GoRibbonWide/styles/panel", sprite("painted_GoRibbonWide", "stage/ribbon_title.png", STAGE_RIBBON_EDGE,
                                            STAGE_RIBBON_PPU, 70.0, 6.0, 12.0))
    put("GoWell/styles/panel", sprite("painted_GoWell", "stage/well.png", STAGE_WELL_EDGE, STAGE_WELL_PPU, 0.0, 0.0,
                                      0.0))

    # 🃏 A level card (`_stage_card_button`): one sprite in every state (pressed darker), no padding and no label colours
    #    of its own — the card widget lays out its own text.
    def level_card(type_name, file):
        stem = "painted_%s" % type_name
        normal = sprite(stem + "_normal", file, STAGE_CARD_EDGE, STAGE_CARD_PPU, 0.0, 0.0, 0.0)
        pressed = sprite(stem + "_pressed", file, STAGE_CARD_EDGE, STAGE_CARD_PPU, 0.0, 0.0, 0.0, PRESSED_TINT)
        for state, bid in (("normal", normal), ("hover", normal), ("pressed", pressed), ("hover_pressed", pressed),
                           ("disabled", normal), ("focus", "painted_empty")):
            put("%s/styles/%s" % (type_name, state), bid)

    level_card("GoLevelCard", "stage/card_cleared.png")
    level_card("GoLevelCardCurrent", "stage/card_current.png")
    level_card("GoLevelCardLocked", "stage/card_locked.png")

    # 🌐 The language chip (`_lang_chip`): a dark navy pill with a light-blue rim, `chunky_box(bg, 22, 16, 0, 3, 4, rim,
    #    true)`; no disabled face, as in the game.
    chip = box("painted_GoChipDark", CHIP, 22, 3, CHIP_RIM, margin_h=16.0, margin_v=(0.0 + 3, 0.0 + 4), bottom=4,
               outer=(INK, 3, (0, 2)))
    chip_down = box("painted_GoChipDark_pressed", CHIP_PRESSED, 22, 3, CHIP_RIM, margin_h=16.0,
                    margin_v=(0.0 + 3, 0.0 + 4), bottom=4, outer=(INK, 3, (0, 2)))
    for state, bid in (("normal", chip), ("hover", chip), ("pressed", chip_down), ("hover_pressed", chip_down),
                       ("focus", "painted_empty")):
        put("GoChipDark/styles/%s" % state, bid)
    for slot in FONT_STATES:
        setT("GoChipDark/colors/%s" % slot, C(WHITE))
    setT("GoChipDark/font_sizes/font_size", CHIP_FONT_SIZE)
    setT("GoChipDark/constants/h_separation", 8)

    # ⏸ A frameless key whose icon is the button (`PauseRound`): nothing drawn in any state, the icon darker pressed.
    for state in ("normal", "hover", "pressed", "hover_pressed", "focus", "disabled"):
        put("GoIconOnly/styles/%s" % state, "painted_empty")
    setT("GoIconOnly/colors/icon_pressed_color", C(ICON_PRESSED))
    setT("GoIconOnly/colors/icon_hover_pressed_color", C(ICON_PRESSED))

    # ── 🧱 The game's flat parts: the translucent panel and the white card (`box(..., shadow = true)`). ──
    put("GoPanelFlat/styles/panel", box("painted_GoPanelFlat", PANEL, 14, 3, INK, shadow=True, margin_h=14.0,
                                        margin_v=(8.0, 8.0)))
    put("GoCardFlat/styles/panel", box("painted_GoCardFlat", WHITE, 24, 4, INK, shadow=True, margin_h=36.0,
                                       margin_v=(26.0, 26.0)))

    # 🔘 `_button_boxes()`: a flat key with a 7 px bottom edge (the hard shadow); pressed, the edge is 4 px and the key
    #    steps down 3 px (`expand_margin_top = -3`, the word 3 px lower) — the CSS `:active` the game copies.
    def flat_button(type_name, bg, hover, pressed_bg, margin_h, margin_v, ink, size, outline):
        stem = "painted_%s" % type_name
        normal = box(stem + "_normal", bg, 12, 3, INK, margin_h=margin_h, margin_v=(margin_v, margin_v), bottom=7)
        hov = box(stem + "_hover", hover, 12, 3, INK, margin_h=margin_h, margin_v=(margin_v, margin_v), bottom=7)
        down = box(stem + "_pressed", pressed_bg, 12, 3, INK, margin_h=margin_h, margin_v=(margin_v + 3.0, margin_v),
                   bottom=4, expand_top=-3.0)
        for state, bid in (("normal", normal), ("hover", hov), ("pressed", down), ("hover_pressed", down),
                           ("focus", "painted_empty")):
            put("%s/styles/%s" % (type_name, state), bid)
        for slot in FONT_STATES:
            setT("%s/colors/%s" % (type_name, slot), C(ink))
        setT("%s/font_sizes/font_size" % type_name, size)
        setT("%s/constants/outline_size" % type_name, outline)
        setT("%s/colors/font_outline_color" % type_name, C(INK))

    flat_button("GoBigButton", GREEN, GREEN_HOVER, GREEN_PRESSED, 34.0, 6.0, WHITE, BIG_FONT_SIZE, 3)
    flat_button("GoBigSecondaryButton", SECONDARY, SECONDARY_HOVER, SECONDARY_PRESSED, 34.0, 6.0, WHITE, BIG_FONT_SIZE, 3)
    flat_button("GoChoiceButton", DIFF_BG, DIFF_HOVER, DIFF_SELECTED, 14.0, 6.0, INK, DIFF_FONT_SIZE, 0)
    # The chosen one (`.diff.selected`) is not a key going down but a key staying lit: cyan, a 4 px edge, the word 3 px
    # lower, no step — so it replaces `_button_boxes`' pressed face, as the game does.
    selected = box("painted_GoChoiceButton_pressed", DIFF_SELECTED, 12, 3, INK, margin_h=14.0, margin_v=(9.0, 6.0),
                   bottom=4)
    put("GoChoiceButton/styles/pressed", selected)
    put("GoChoiceButton/styles/hover_pressed", selected)

    # ── 🔤 Labels: ink by default; the title and the outlined label white with a 6 px ink outline. ──
    setT("Label/colors/font_color", C(INK))
    setT("Label/colors/font_outline_color", C(INK))
    setT("Label/constants/outline_size", 0)
    setT("GoTitle/font_sizes/font_size", TITLE_FONT_SIZE)
    setT("GoTitle/colors/font_color", C(WHITE))
    setT("GoTitle/constants/outline_size", 5)
    setT("GoTitle/constants/line_spacing", -6)
    setT("GoOutlineLabel/colors/font_color", C(WHITE))
    setT("GoOutlineLabel/constants/outline_size", 5)
    # The title on a wide ribbon (`GoRibbonWide`): the title's, with the stage ribbons' wider 8 px outline.
    setT("GoRibbonWideTitle/font_sizes/font_size", TITLE_FONT_SIZE)
    setT("GoRibbonWideTitle/colors/font_color", C(WHITE))
    setT("GoRibbonWideTitle/constants/outline_size", 8)
    setT("GoRibbonWideTitle/constants/line_spacing", -6)
    for variation in ("GoWorldTourTitle", "GoWorldTourButton", "GoWorldTourCaption"):
        setT(variation + "/fonts/font", 'SubResource("world_tour_font")')
    setT("GoWorldTourTitle/colors/font_color", C(WHITE))
    setT("GoWorldTourTitle/colors/font_outline_color", C(INK))
    setT("GoWorldTourTitle/constants/outline_size", 12)
    setT("GoWorldTourTitle/font_sizes/font_size", TITLE_FONT_SIZE)
    setT("GoWorldTourButton/constants/outline_size", 10)
    setT("GoWorldTourButton/colors/font_outline_color", C(INK))
    setT("GoWorldTourCaption/colors/font_color", C(INK))
    setT("GoWorldTourCaption/font_sizes/font_size", 28)
    # The small print (12 px, ink at 75%) and a gauge's caption (11 px, the ink it inherits).
    setT("GoSmallLabel/font_sizes/font_size", SMALL_FONT_SIZE)
    setT("GoSmallLabel/colors/font_color", C(SMALL_INK))
    setT("GoBarLabel/font_sizes/font_size", BAR_FONT_SIZE)
    # 🗺️ The map thumbnail's dark box (`MapPreview._init()`). GoMapPreview reads `panel` off this type before its own
    #    `_flat_box()`, so the look owns it — a skin that wants another frame changes it here, not in the widget.
    put("GoMapPreview/styles/panel", box("painted_GoMapPreview", MAP_PREVIEW_BG, 6, 1, MAP_PREVIEW_RIM,
                                         margin_h=0.0, margin_v=(0.0, 0.0)))

    # ── 🔽 The dropdown (`_dropdown`): a white, ink-rimmed box and a matching list. ──
    drop_box = box("painted_dropdown", WHITE, 10, 3, INK, margin_h=12.0, margin_v=(6.0, 6.0), bottom=5)
    down = box("painted_dropdown_pressed", DIFF_BG, 10, 3, INK, margin_h=12.0, margin_v=(6.0, 6.0), bottom=5)
    for state in ("normal", "hover", "focus"):
        put("OptionButton/styles/%s" % state, drop_box)
    put("OptionButton/styles/pressed", down)
    put("OptionButton/styles/hover_pressed", down)
    put("OptionButton/styles/hover_pressed_mirrored", down)
    for slot in FONT_STATES:
        setT("OptionButton/colors/%s" % slot, C(INK))
    setT("OptionButton/font_sizes/font_size", DROPDOWN_FONT_SIZE)
    # The arcade outlined the white label of its painted dropdown; ink on the white box takes no outline. The game
    # leaves the disabled dropdown to the engine: here it is the same white box, its label the muted ink.
    setT("OptionButton/constants/outline_size", 0)
    put("OptionButton/styles/disabled", drop_box)
    setT("OptionButton/colors/font_disabled_color", C(pal["muted"]))
    # 🛑 A right-to-left layout draws the `*_mirrored` faces, which `make_theme.py` points at the arcade's blue keys —
    #    each takes the painted box of its left-to-right state (the boxes are symmetric).
    for state, bid in (("normal", drop_box), ("hover", drop_box), ("pressed", down), ("disabled", drop_box)):
        put("OptionButton/styles/%s_mirrored" % state, bid)
    put("PopupMenu/styles/panel", box("painted_list", WHITE, 12, 3, INK, shadow=True, margin_h=6.0, margin_v=(6.0, 6.0)))
    put("PopupMenu/styles/hover", box("painted_list_hover", DIFF_SELECTED, 8, 0, INK, margin_h=6.0,
                                      margin_v=(4.0, 4.0)))
    setT("PopupMenu/colors/font_color", C(INK))
    setT("PopupMenu/colors/font_hover_color", C(INK))
    setT("PopupMenu/font_sizes/font_size", DROPDOWN_FONT_SIZE)
    setT("PopupMenu/constants/v_separation", 10)
    # The game's settings dropdowns keep the engine's arrow (12 px, 4 from the edge), and their lists the engine's
    # radio marks and row padding: an OptionButton's items are radio items, so the marks are drawn. `make_theme.py`
    # gives both the arcade's own; they go, so the dropdown and its list draw as the game's do.
    # (Its disabled tint stays: the game never disables a dropdown, and gohud gives every key's icon a colour.)
    unset = ["OptionButton/icons/arrow", "OptionButton/constants/arrow_margin"]
    unset += ["PopupMenu/icons/%s" % mark for mark in ("checked", "unchecked", "radio_checked", "radio_unchecked")]
    unset += ["PopupMenu/icons/%s_disabled" % mark for mark in ("checked", "unchecked", "radio_checked", "radio_unchecked")]
    unset += ["PopupMenu/constants/%s" % c for c in ("h_separation", "icon_max_width", "item_start_padding",
                                                      "item_end_padding")]
    T[:] = [entry for entry in T if entry.split(" = ")[0] not in unset]

    # ── ✏ The text field (`join_lobby.gd`, `create_room.gd`, `secret_prompt.gd`): a white box with a grey rim, a blue
    #    ring over it while typing, the pale blue when it cannot be typed in; ink text and caret. The game has no
    #    multi-line field; TextEdit wears the same three boxes so the two never look like two themes. ──
    field = box("painted_field", WHITE, 10, 2, SECONDARY, margin_v=(8.0, 8.0))
    typing = box("painted_field_focus", CLEAR, 10, 3, CONTROL_BLUE, margin_v=(8.0, 8.0))
    fixed = box("painted_field_read_only", DIFF_BG, 10, 2, SECONDARY, margin_v=(8.0, 8.0))
    for type_name in ("LineEdit", "TextEdit"):
        put("%s/styles/normal" % type_name, field)
        put("%s/styles/focus" % type_name, typing)
        put("%s/styles/read_only" % type_name, fixed)
        setT("%s/colors/font_color" % type_name, C(INK))
        setT("%s/colors/caret_color" % type_name, C(INK))
    # The hint is a grey, never the ink of typed text — the game's fields left it at the engine's pale grey (1.2:1 on
    # the white box, below the contrast bar), so it is the darkest grey that still reads as a hint. The text while
    # the field is shut keeps the engine's pale grey and fades into the pale blue (`join_lobby.gd` while it joins).
    for key in ("LineEdit/colors/font_placeholder_color", "TextEdit/colors/font_placeholder_color"):
        setT(key, C(FIELD_HINT))
    for key in ("LineEdit/colors/font_uneditable_color", "TextEdit/colors/font_readonly_color"):
        setT(key, C(FIELD_SHUT))

    # ── 🎚 The slider (`PaintedSlider`): the grey pill track, the coloured fill up to the handle, the round handle. ──
    #    The track's 8 + 8 padding is the bar's height: the engine draws the track and the fill as tall as the
    #    track's minimum size, centred, and the fill ends at the handle's centre (the game's ends 2 units past it,
    #    under the handle). The handle is 36 units wide, so the value maps where it is drawn, as in the game.
    half = BAR_HEIGHT / 2.0
    put("HSlider/styles/slider", sprite("painted_slider_track", "slider_track.png", BAR_EDGE, BAR_PPU, 0.0, half, half))
    for type_name, file in SLIDER_FILLS.items():
        if type_name != "HSlider":
            drop(type_name)
            setT(type_name + "/base_type", '&"HSlider"')
        fill = sprite("painted_%s_fill" % type_name, file, BAR_EDGE, BAR_PPU, 0.0, 0.0, 0.0)
        put("%s/styles/grabber_area" % type_name, fill)
        put("%s/styles/grabber_area_highlight" % type_name, fill)
    handle = icon("painted_slider_handle", "slider_handle.png", HANDLE_SIZE)
    put("HSlider/icons/grabber", handle)
    put("HSlider/icons/grabber_highlight", handle)
    # The game has no disabled slider; the handle fades like every painted part that is off.
    put("HSlider/icons/grabber_disabled", icon("painted_slider_handle_disabled", "slider_handle.png", HANDLE_SIZE,
                                               DISABLED_TINT))

    # ── 🔘 The switch (`PaintedSwitch`): the grey pill with the knob left, the green one with the knob right, at the
    #    game's size in every direction (the game draws them unflipped right to left too); off, they fade. The game's
    #    switch draws no focus ring. ──
    put("CheckButton/styles/focus", "painted_empty")
    # The label beside it is ink in every state, as the game's labels are: the pill says on or off, so the words must
    # not turn blue with it (Button's pressed colours would leak through otherwise). The pill keeps its own colours
    # (white, the engine default the game leaves), and it sits the engine's 4 from its label, as the game's does.
    for slot in ("font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"):
        setT("CheckButton/colors/%s" % slot, C(INK))
    for slot in ("icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color",
                 "icon_focus_color"):
        setT("CheckButton/colors/%s" % slot, C(WHITE))
    setT("CheckButton/constants/h_separation", "4")
    for on, file in ((True, "toggle_on.png"), (False, "toggle_off.png")):
        key = "checked" if on else "unchecked"
        stem = "painted_" + file[:-len(".png")]
        lit = icon(stem, file, SWITCH_SIZE)
        off = icon(stem + "_disabled", file, SWITCH_SIZE, DISABLED_TINT)
        for suffix in ("", "_mirrored"):
            put("CheckButton/icons/%s%s" % (key, suffix), lit)
            put("CheckButton/icons/%s_disabled%s" % (key, suffix), off)

    # 🔘 A plain Button is the engine's, as in the game (whose theme sets no Button item): the arcade's blue pill there
    #    would paint buttons the game draws flat, and leak its outline, gap and disabled face into every Button
    #    variation that leaves those items unset (the chip's label outlined, the keycap's 4 gap at 10).
    drop("Button")
    # 💬 The rest the game's theme leaves to the engine and still draws: its tooltips (dark, light text), the 4 px gap
    #    of every box and grid it does not override, and the scroll bars of the controls card and the room list.
    for type_name in ("TooltipPanel", "TooltipLabel", "BoxContainer", "HBoxContainer", "VBoxContainer",
                      "GridContainer", "HFlowContainer", "VFlowContainer", "ScrollContainer"):
        drop(type_name)

    # A visible blue scrollbar in every retro_light scroll: no engine-grey fallback chrome.
    for type_name in ("HScrollBar", "VScrollBar"):
        drop(type_name)
        vertical = type_name == "VScrollBar"
        margin = (9, 0, 9, 0) if vertical else (0, 9, 0, 9)
        track = arcade("painted_" + type_name + "_track", score_top, score_bottom, score_rim,
                       radius=8, margins=margin, shine=0.3)
        for state in ("scroll", "scroll_focus"):
            put(type_name + "/styles/" + state, track)
        for state in ("grabber", "grabber_highlight", "grabber_pressed"):
            top = (0.18, 0.60, 1.0, 1.0) if state == "grabber" else (0.35, 0.72, 1.0, 1.0)
            thumb = arcade("painted_" + type_name + "_" + state, top, (0.02, 0.25, 0.98, 1.0),
                           INK, radius=8, margins=(9, 9, 9, 9), shine=0.9)
            put(type_name + "/styles/" + state, thumb)
        for action, direction in (("decrement", "up" if vertical else "left"),
                                  ("increment", "down" if vertical else "right")):
            art = icon("painted_" + type_name + "_" + action, "score/scroll_" + direction + ".svg", (18, 18))
            for suffix in ("", "_highlight", "_pressed"):
                put(type_name + "/icons/" + action + suffix, art)

    if LEAN:
        lean(boxes, T)

    # 🧹 The arcade faces nothing points at any more go, so the file holds only what it draws.
    #    Every reference counts — a fallback list names several on one line. 🕹 Retro: until nothing more goes — a
    #    face only a dropped face pointed at (a font's CJK fallbacks) goes with it.
    while True:
        used = set()
        for entry in T:
            used.update(re.findall(r'SubResource\("([^"]+)"\)', entry.partition(" = ")[2]))
        for bid, (_, body) in boxes.items():
            for line in body:
                used.update(re.findall(r'SubResource\("([^"]+)"\)', line))
        gone = [bid for bid in boxes if bid not in used]
        if not gone:
            break
        for bid in gone:
            del boxes[bid]
    write_map()


# 🕹 Retro is lean: the theme carries no font of its own and none of arcade's game screens — the scoreboard and the
#    leaderboard, the stage select and its level cards, the World Tour, the reward rows (arcade's Magnet Mayhem
#    screens). They pulled 1.4 MB of fonts (Nunito, Baloo 2, Noto Sans CJK) and the stage / rewards art into every
#    game that loads the theme, and a `.tres` cannot load with one of its files left out of the build.
#    The host's own font draws the text (`GoConfig.theme` / the project's default font), as with every look but
#    arcade's. A game that needs those screens uses arcade_light. Set False to bake them in again.
LEAN = True
# What makes a theme item heavy: a font file, or art of the stage / rewards folders.
LEAN_HEAVY = re.compile(r'ExtResource\("(font_|stage_|stagesvg_|rewards_)')


def lean(boxes, T):
    """Drop every theme type that draws with a font file or the stage / rewards art (see `LEAN`), the theme's own
    default font and the metadata that names its fonts. The faces they leave unused go in `restyle`'s sweep."""
    def heavy(bid, seen):
        if bid in seen or bid not in boxes:
            return False
        seen.add(bid)
        body = "\n".join(boxes[bid][1])
        return bool(LEAN_HEAVY.search(body)) or any(heavy(inner, seen) for inner in re.findall(r'SubResource\("([^"]+)"\)', body))

    types = set()
    for entry in T:
        key, _, value = entry.partition(" = ")
        if LEAN_HEAVY.search(value) or any(heavy(bid, set()) for bid in re.findall(r'SubResource\("([^"]+)"\)', value)):
            types.add(key.split("/")[0])
    types.discard("metadata")
    T[:] = [entry for entry in T if entry.split("/")[0] not in types
            and entry.partition(" = ")[0] not in ("default_font", "metadata/go_body_font_baked", "metadata/go_locale_fonts",
                                                 "metadata/go_locale_chains")]


def leaderboard_controls(setT, put, arcade, box, C):
    """🏆 The podium leaderboard's controls, code-drawn: the art in `assets/retro_light/leaderboard/` (when the theme
    ships it) goes over these faces at run time through `GoSkinRetroPainted` (`category_button_art`, …), so a
    missing picture still leaves the same look in candy gloss."""
    ink = (0.025, 0.035, 0.22, 1.0)          # the scoreboard's navy ink
    orange = (0.94, 0.45, 0.05, 1.0)          # the selected category's rim
    states = ("normal", "hover", "pressed", "hover_pressed", "disabled")
    # 🗂 The category buttons: a blue glossy plate with an ink rim (white outlined words), gold with an orange rim
    #    when selected (navy words). The left padding leaves the icon its room; the right one the chevron's.
    for type_name, top, bottom, rim, word, outline in (
            ("GoCategoryButton", (0.27, 0.62, 1.0, 1.0), (0.04, 0.27, 0.86, 1.0), INK, WHITE, 6),
            ("GoCategoryButtonSelected", (1.0, 0.93, 0.36, 1.0), (1.0, 0.70, 0.05, 1.0), orange, ink, 0)):
        for state in states:
            down = state in ("pressed", "hover_pressed")
            tint = DISABLED_TINT if state == "disabled" else WHITE
            put("%s/styles/%s" % (type_name, state), arcade("painted_%s_%s" % (type_name, state),
                _times(top, tint), _times(bottom, tint), rim, radius=20, edge=4, margins=(16, 6, 16, 10), lip=4,
                shine=0.9, pressed=down, stroke=True))
        put(type_name + "/styles/focus", "painted_empty")
        put(type_name + "/fonts/font", "painted_score_font")
        setT(type_name + "/font_sizes/font_size", 23)
        for slot in FONT_STATES:
            setT("%s/colors/%s" % (type_name, slot), C(word))
        setT(type_name + "/colors/font_outline_color", C(INK))
        setT(type_name + "/constants/outline_size", outline)
        setT(type_name + "/constants/line_spacing", -4)
    # 💊 The difficulty pills and the state panel's PLAY / TRY AGAIN: the gloss pills' faces with the scoreboard's
    #    bold white words in a thick ink outline (the plain gloss buttons' words are thin and unoutlined).
    for type_name in ("GoPillGreen", "GoPillBlue", "GoPillRed"):
        put(type_name + "/fonts/font", "painted_score_font")
        setT(type_name + "/font_sizes/font_size", 21)
        for slot in FONT_STATES:
            setT("%s/colors/%s" % (type_name, slot), C(WHITE))
        setT(type_name + "/colors/font_outline_color", C(INK))
        setT(type_name + "/constants/outline_size", 6)
    # 📄 The page stepper's cream plate and its bold page name.
    put("GoPagePlate/styles/panel", arcade("painted_GoPagePlate", (1.0, 0.99, 0.95, 1.0), (0.97, 0.91, 0.78, 1.0),
                                           INK, radius=16, edge=3, margins=(22, 4, 22, 8), lip=3, shine=0.6))
    put("GoPageLabel/fonts/font", "painted_score_font")
    setT("GoPageLabel/font_sizes/font_size", 28)
    setT("GoPageLabel/colors/font_color", C(ink))
    setT("GoPageLabel/constants/outline_size", 0)
    # 🪧 The state panel: a big pale-blue card in a navy rim; its optional blue window header strip. The card's
    #    padding is only its rim, so the header spans it edge to edge; `GoStatePanel` pads its body itself.
    put("GoStatePanel/styles/panel", arcade("painted_GoStatePanel", (0.95, 0.98, 1.0, 1.0), (0.83, 0.92, 0.99, 1.0),
                                            INK, radius=26, edge=4, margins=(4, 4, 4, 4), shine=0.15))
    put("GoStateHeader/styles/panel", arcade("painted_GoStateHeader", (0.20, 0.55, 1.0, 1.0), (0.05, 0.30, 0.88, 1.0),
                                             INK, radius=24, edge=4, margins=(26, 10, 26, 12), lip=3, shine=0.7,
                                             stroke=True))
    # The heading in the rounded display face, heavy navy; the body line in the scoreboard's bold.
    put("GoStateHeading/fonts/font", "world_tour_font")
    setT("GoStateHeading/font_sizes/font_size", 73)
    setT("GoStateHeading/colors/font_color", C(ink))
    setT("GoStateHeading/colors/font_outline_color", C(WHITE))
    setT("GoStateHeading/constants/outline_size", 6)
    setT("GoStateHeading/constants/line_spacing", -14)
    put("GoStateBody/fonts/font", "painted_score_font")
    setT("GoStateBody/font_sizes/font_size", 31)
    setT("GoStateBody/colors/font_color", C(ink))
    setT("GoStateBody/constants/outline_size", 0)
    # 🏷 The board title: big white words with a thick ink outline, and the navy pill under it.
    put("GoBoardTitle/fonts/font", "world_tour_font")
    setT("GoBoardTitle/font_sizes/font_size", 67)
    setT("GoBoardTitle/colors/font_color", C(WHITE))
    setT("GoBoardTitle/colors/font_outline_color", C(INK))
    setT("GoBoardTitle/constants/outline_size", 14)
    # A deep ink shadow under the outline: the painted titles stand off the backdrop.
    setT("GoBoardTitle/colors/font_shadow_color", C(INK))
    setT("GoBoardTitle/constants/shadow_offset_x", 0)
    setT("GoBoardTitle/constants/shadow_offset_y", 4)
    setT("GoBoardTitle/constants/shadow_outline_size", 14)
    setT("GoBoardTitle/constants/line_spacing", -14)
    put("GoBoardPill/styles/panel", box("painted_GoBoardPill", (0.07, 0.16, 0.45, 1.0), 26, 3,
                                        (0.20, 0.45, 0.95, 1.0), margin_h=24.0, margin_v=(4.0, 6.0), bottom=4,
                                        outer=(INK, 2, (0, 2))))
    put("GoBoardPillLabel/fonts/font", "painted_score_font")
    setT("GoBoardPillLabel/font_sizes/font_size", 24)
    setT("GoBoardPillLabel/colors/font_color", C(WHITE))
    setT("GoBoardPillLabel/colors/font_outline_color", C(INK))
    setT("GoBoardPillLabel/constants/outline_size", 3)


def texture_id(file):
    """"btn_blue.png" → `painted_btn_blue`; "stage/window.png" → `stage_window`."""
    if file.startswith("stage/") and file.endswith(".svg"):
        return "stagesvg_" + file[len("stage/"):-len(".svg")]
    if file.startswith("stage/"):
        return "stage_" + file[len("stage/"):-len(".png")]
    if file.startswith("score/"):
        return "score_" + file[len("score/"):-len(".svg")]
    if file.startswith("rewards/"):
        return "rewards_" + file[len("rewards/"):-len(".png")]
    return "painted_" + file[:-len(".png")]


def texture_path(rid):
    if rid.startswith("stagesvg_"):
        return STAGE + rid[len("stagesvg_"):] + ".svg"
    if rid.startswith("stage_"):
        return STAGE + rid[len("stage_"):] + ".png"
    if rid.startswith("score_"):
        return RES + "/assets/retro_light/score/" + rid[len("score_"):] + ".svg"
    if rid.startswith("rewards_"):
        return RES + "/assets/retro_light/rewards/" + rid[len("rewards_"):] + ".png"
    return PAINTED + rid[len("painted_"):] + ".png"


def used_assets(assets, boxes, T):
    """The arcade drawings (`ExtResource("<name>")`) the theme still points at, in their order."""
    text = "\n".join(list(T) + [line for _, body in boxes.values() for line in body])
    return [name for name in assets if 'ExtResource("%s")' % name in text]


def ext_resources(boxes):
    """The `[ext_resource]` lines the sprite boxes need — the script, then each texture once, in name order."""
    heads = {body[0] for _, body in boxes.values() if body}
    lines = []
    if 'script = ExtResource("sprite")' in heads:
        lines.append('[ext_resource type="Script" path="%s" id="sprite"]' % SPRITE_SCRIPT)
    if 'script = ExtResource("sprite_icon")' in heads:
        lines.append('[ext_resource type="Script" path="%s" id="sprite_icon"]' % ICON_SCRIPT)
    if any(body[:1] == ['base_font = ExtResource("%s")' % FONT_BASE[0]] for _, body in boxes.values()):
        for rid, path in [FONT_BASE, FONT_TOUR, FONT_TOUR_CYRILLIC] + FONT_FALLBACKS:
            lines.append('[ext_resource type="FontFile" path="%s" id="%s"]' % (path, rid))
    if not lines:
        return []
    files = sorted({line.split('ExtResource("')[1].split('"')[0] for _, body in boxes.values() for line in body
                    if line.startswith(("texture = ExtResource(\"painted_", "texture = ExtResource(\"stage_", "texture = ExtResource(\"stagesvg_", "texture = ExtResource(\"score_",
                                                  "texture = ExtResource(\"rewards_"))})
    for rid in files:
        lines.append('[ext_resource type="Texture2D" path="%s" id="%s"]' % (texture_path(rid), rid))
    return lines


def write_map():
    """`tools/retro_painted_map.json` — the game's names for the variations above (generated, do not edit)."""
    sizes = {"GoButton": GLOSS_FONT_SIZE, "GoPrimaryButton": GLOSS_FONT_SIZE, "GoInfoButton": GLOSS_FONT_SIZE,
             "GoDangerButton": GLOSS_FONT_SIZE,
             "GoSuccessButton": GLOSS_FONT_SIZE, "GoToggleButton": GLOSS_FONT_SIZE, "GoKeycap": KEYCAP_FONT_SIZE,
             "GoTitle": TITLE_FONT_SIZE, "OptionButton": DROPDOWN_FONT_SIZE, "PopupMenu": DROPDOWN_FONT_SIZE,
             "GoChipDark": CHIP_FONT_SIZE, "GoBigButton": BIG_FONT_SIZE, "GoBigSecondaryButton": BIG_FONT_SIZE,
             "GoChoiceButton": DIFF_FONT_SIZE, "GoSmallLabel": SMALL_FONT_SIZE, "GoBarLabel": BAR_FONT_SIZE}
    body = {"_help": "Generated by tools/theme_retro_painted.py — do not edit by hand. Magnet Mayhem's UiTheme "
                     "variation name → the gohud_retro_light variation that carries exactly its items and values. "
                     "The game builds its theme as duplicate(retro_light) plus these names as aliases. game_only "
                     "lists the game's variations that stay in the game (why in _game_only_why).",
            "_font": {"_help": "The theme's default_font is the game's UiTheme.get_font(): a FontVariation of base "
                               "font + fallbacks. GoUi.set_locale(code) (or set_font_locale) puts the language's "
                               "own CJK font first, as UiTheme.set_locale_font() does (locale_fonts).",
                      "base_font": FONT_BASE[1], "fallbacks": [path for _, path in FONT_FALLBACKS],
                      "locale_fonts": {code: dict(FONT_FALLBACKS)[rid] for code, rid in LOCALE_FONTS.items()},
                      "locale_chains": {"_help": "The heavy fonts (theme metadata go_locale_chains) with CJK "
                                                 "fallbacks of their own at this weight; set_font_locale reorders "
                                                 "them as the body's.",
                                        "world_tour_font": TOUR_CJK_EMBOLDEN, "painted_score_font": SCORE_CJK_EMBOLDEN,
                                        "painted_row_font": ROW_CJK_EMBOLDEN}},
            "_font_sizes": {"_help": "Only the default font is written; no variation has a font of its own. The font sizes written are the game's literal ones or a Cfg "
                                     "size's desktop value (named in _cfg_sizes).",
                            "written": sizes, "left_to_game": []},
            "_cfg_sizes": {"_help": "Values that are a Cfg size in the game, written at their desktop value; where "
                                    "Cfg has a touch value (named per entry) the game swaps it in itself.", **CFG_SIZES},
            "_code_built": {"_help": "gohud variations the game builds in code rather than as a UiTheme variation: "
                                     "gohud variation → where the game builds it.", **CODE_BUILT},
            "_base_types": {"_help": "Base types this shape styles as the game does (the game pins base types itself).",
                            "types": ["Label", "OptionButton", "PopupMenu"]}}
    body.update(MAP)
    body["game_only"] = sorted(GAME_ONLY)
    body["_game_only_why"] = dict(sorted(GAME_ONLY.items()))
    with open(MAP_PATH, "w", encoding="utf-8") as fh:
        json.dump(body, fh, ensure_ascii=False, indent=2)
        fh.write("\n")
