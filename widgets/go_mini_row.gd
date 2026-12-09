## 📋 **A mini board row** — one standings line on a `GoMiniBoard`: the player's own row (`own`) and the row the board
## points out (`hot`, e.g. the crown's holder) each have their own look. Add the row's cells as children (one
## `HBoxContainer` is usual).
##
## ```gdscript
## var row := GoMiniRow.new()
## row.own = fighter.is_player
## row.add_child(cells)
## row.hot = fighter.id == holder_id   # restyles at once
## ```
##
## Its box is `GoSkin.mini_row_box(own, hot)`.
## 🛑 Display only: the row shows what it is given.
@tool
class_name GoMiniRow
extends PanelContainer

## The player's own row.
@export var own := false:
	set(value):
		if own == value: return
		own = value
		_restyle()

## The row the board points out (the crown's holder).
@export var hot := false:
	set(value):
		if hot == value: return
		hot = value
		_restyle()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_restyle()


func _enter_tree() -> void:
	GoUi.watch(_restyle)
	if is_node_ready(): _restyle()


func _exit_tree() -> void:
	GoUi.unwatch(_restyle)


func _restyle() -> void:
	if not is_inside_tree(): return
	theme = GoUi.theme()
	add_theme_stylebox_override(&"panel", GoUi.skin().mini_row_box(own, hot))
