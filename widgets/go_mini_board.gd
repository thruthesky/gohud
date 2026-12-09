## 📋 **A mini board** — a small corner card for a mode's clock and a few standings rows (`GoMiniRow`), drawn to hide
## as little of the play as it can. Add the clock and the rows as children (one `VBoxContainer` is usual).
##
## ```gdscript
## var board := GoMiniBoard.new()
## var column := VBoxContainer.new()
## board.add_child(column)
## column.add_child(clock_line)
## column.add_child(GoMiniRow.new())
## ```
##
## Its box is `GoSkin.mini_board_box()`.
## 🛑 Display only: the board shows what it is given.
@tool
class_name GoMiniBoard
extends PanelContainer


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
	add_theme_stylebox_override(&"panel", GoUi.skin().mini_board_box())
