extends CanvasLayer

const SP_SCRIPT := "res://scripts/ShellSpawner.gd"
const MP_SCRIPT := "res://multiplayer/scripts/global scripts/MP_GameStateManager.gd"
const UI_FONT := "res://fonts/fonts language/NotoSansSC-Regular_simplified chinese_new.ttf"
const HIDDEN := Vector2i(-1, -1)
const ORDINALS := ["", "一", "二", "三", "四", "五", "六", "七", "八", "九", "十"]
const EN_ORDINALS := ["", "Last", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th", "9th", "10th"]
const LIVE_COLOR := Color("ff8981")
const BLANK_COLOR := Color("8dbfff")

var _source: Node
var _multiplayer_game := false
var _guest
var _last_counts := HIDDEN
var _finished_load
var _tray
var _live_label: Label
var _blank_label: Label
var _notes: VBoxContainer
var _local_player: Node
var _items_used := 0
var _awaiting_call := false
var _message_seen := false
var _english := true


func _ready() -> void:
	var lang_path := OS.get_executable_path().get_base_dir().path_join("ShellCount/language.txt")
	if FileAccess.file_exists(lang_path):
		_english = FileAccess.get_file_as_string(lang_path).strip_edges().to_lower() != "zh-cn"
	layer = 110
	process_priority = 100
	hide()
	_build_readout()
	get_tree().node_added.connect(_on_node_added)
	set_process(false)


func _on_node_added(node: Node) -> void:
	var script = node.get_script()
	if script == null or script.resource_path not in [SP_SCRIPT, MP_SCRIPT]:
		return
	_source = node
	_multiplayer_game = script.resource_path == MP_SCRIPT
	_source.tree_exiting.connect(_on_source_exit.bind(node), CONNECT_ONE_SHOT)
	set_process(true)


func _on_source_exit(node: Node) -> void:
	if node != _source:
		return
	set_process(false)
	_source = null
	_guest = null
	_tray = null
	_local_player = null
	_awaiting_call = false
	_message_seen = false
	_prune_notes(0)
	_finished_load = null
	_last_counts = HIDDEN
	hide()


func _process(_delta: float) -> void:
	var current = _source.MAIN_active_sequence_dict if _multiplayer_game else _source.sequenceArray
	var new_load := not is_same(current, _tray)
	if new_load:
		_tray = current
		_prune_notes(0)
		_awaiting_call = false
	var counts := _read_counts(new_load)
	if counts == HIDDEN:
		if visible:
			hide()
			_prune_notes(0)
		_last_counts = HIDDEN
		return
	var total := counts.x + counts.y
	if counts != _last_counts and (visible or total > 0):
		_last_counts = counts
		show()
		_live_label.text = ("Live  %d" if _english else "实弹  %d") % counts.x
		_blank_label.text = ("Blank  %d" if _english else "虚弹  %d") % counts.y
		_prune_notes(total)
	if total > 0:
		_watch_phone(total)


func _read_counts(new_load: bool) -> Vector2i:
	if not _multiplayer_game:
		var manager = _source.roundManager
		if manager != null and manager.ignoring and manager.health_opponent == 0:
			_finished_load = _tray
		if is_same(_tray, _finished_load):
			return HIDDEN
		return _count(_tray, new_load)

	if _source.MAIN_running_win_routine:
		_finished_load = _tray
	if _tray.is_empty() or is_same(_tray, _finished_load):
		return HIDDEN
	if _tray.has("sequence_in_shotgun"):
		return _count(_tray.sequence_in_shotgun, new_load)
	if _guest == null:
		var folder := OS.get_executable_path().get_base_dir()
		_guest = load(folder.path_join("ShellCount/ShellCountGuest.gd")).new()
	return _guest.counts(_source)


func _count(shells: Array, new_load: bool) -> Vector2i:
	# Inverting a shell leaves the length unchanged. Only recount on removal or reload.
	if not new_load and shells.size() == _last_counts.x + _last_counts.y:
		return _last_counts
	return Vector2i(shells.count("live"), shells.count("blank"))


func _local_phone_label() -> Label:
	if not _multiplayer_game:
		if is_instance_valid(_source.dialogue):
			return _source.dialogue.dialogueUI
		return null
	if not is_instance_valid(_local_player):
		if not is_instance_valid(_source.instance_handler):
			return null
		for player in _source.instance_handler.instance_property_array:
			if is_instance_valid(player) and player.is_active:
				_local_player = player
				_items_used = player.stat_number_of_items_used
				break
	if not is_instance_valid(_local_player) or not _local_player.is_active:
		return null
	var used: int = _local_player.stat_number_of_items_used
	if used != _items_used:
		_items_used = used
		_awaiting_call = _local_player.item_interaction.active_id == 6
		_message_seen = false
	if _awaiting_call:
		return _local_player.dialogue.dialogueUI
	return null


func _watch_phone(total: int) -> void:
	# Read only the completed local subtitle. The host can have another player's
	# private answer in the shared game state, so never use that for notes.
	var label := _local_phone_label()
	if label == null or not label.visible or label.visible_ratio < 1.0:
		_message_seen = false
		return
	if _message_seen:
		return
	_message_seen = true
	_awaiting_call = false
	var lines := label.text.split("\n... ")
	if lines.size() != 2 or lines[1].strip_edges().is_empty():
		return
	var live := lines[1] == tr("LIVEROUND").replace("%s", "")
	if not live and lines[1] != tr("BLANKROUND").replace("%s", ""):
		return
	for position in range(2, mini(7, total) + 1):
		if lines[0] == tr("SEQUENCE%d" % position):
			_add_note(total - position + 1, live)
			return


func _note_text(from_end: int, live: bool) -> String:
	if _english:
		var ordinal: String = EN_ORDINALS[from_end]
		if from_end > 1:
			ordinal += " to last"
		return ordinal + (" · Live" if live else " · Blank")
	var position: String = "最后一发" if from_end == 1 else "倒数第%s发" % ORDINALS[from_end]
	return position + ("是实弹" if live else "是虚弹")


func _add_note(from_end: int, live: bool) -> void:
	var note := Label.new()
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.set_meta("from_end", from_end)
	note.text = _note_text(from_end, live)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_override("font", _live_label.get_theme_font("font"))
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", LIVE_COLOR if live else BLANK_COLOR)
	_notes.add_child(note)
	_notes.show()


func _prune_notes(total: int) -> void:
	for note in _notes.get_children():
		if note.get_meta("from_end") > total:
			_notes.remove_child(note)
			note.queue_free()
	_notes.visible = _notes.get_child_count() > 0


func _build_readout() -> void:
	var panel := PanelContainer.new()
	panel.name = "Readout"
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.offset_right = -14
	var width := 164 if _english else 144
	panel.offset_left = panel.offset_right - width
	panel.offset_top = 12
	panel.offset_bottom = 43
	panel.custom_minimum_size = Vector2(width, 32)
	panel.minimum_size_changed.connect(panel.reset_size)

	var style := StyleBoxFlat.new()
	style.bg_color = Color("100f10dc")
	style.set_corner_radius_all(3)
	style.content_margin_left = 9
	style.content_margin_right = 9
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	panel.add_theme_stylebox_override("panel", style)

	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 1)
	panel.add_child(rows)
	var row := HBoxContainer.new()
	row.name = "Counts"
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 9)
	rows.add_child(row)
	var font: Font = load(UI_FONT)
	_live_label = _make_label(row, "Live", LIVE_COLOR, font)
	var divider := ColorRect.new()
	divider.color = Color("ffffff42")
	divider.custom_minimum_size = Vector2(1, 15)
	divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(divider)
	_blank_label = _make_label(row, "Blank", BLANK_COLOR, font)
	_notes = VBoxContainer.new()
	_notes.name = "Notes"
	_notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notes.add_theme_constant_override("separation", 0)
	_notes.hide()
	rows.add_child(_notes)


func _make_label(row: HBoxContainer, id: String, tint: Color, font: Font) -> Label:
	var label := Label.new()
	label.name = id
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", tint)
	row.add_child(label)
	return label
