extends RefCounted

# Guests receive the displayed tray, not the host's changing sequence.
const UNKNOWN := Vector2i(-1, -1)
const BEER := 5
const INVERTER := 9

var _tray: Dictionary
var _remaining := UNKNOWN
var _items_used := {}
var _pending_shooter := 0
var _inverted := false


func counts(state: Node) -> Vector2i:
	var tray: Dictionary = state.MAIN_active_sequence_dict
	if not is_same(_tray, tray):
		_tray = tray
		_items_used.clear()
		_pending_shooter = 0
		_inverted = false
		var shells: Array = tray.get("sequence_visible", [])
		_remaining = Vector2i(shells.count("live"), shells.count("blank"))
		if shells.is_empty() or shells.size() != _remaining.x + _remaining.y:
			_remaining = UNKNOWN

	if _remaining == UNKNOWN or not is_instance_valid(state.instance_handler):
		return UNKNOWN
	for player in state.instance_handler.instance_property_array:
		if not is_instance_valid(player):
			continue
		var id: int = player.get_instance_id()
		var used: int = player.stat_number_of_items_used
		var delta: int = used - _items_used.get(id, used)
		_items_used[id] = used
		if delta > 1:
			# Only the latest item type is available. Wait for a fresh tray.
			_remaining = UNKNOWN
			return UNKNOWN
		if delta == 1:
			match player.item_interaction.active_id:
				BEER:
					_consume(state.MAIN_shell_visible_to_eject)
				INVERTER:
					_inverted = not _inverted
		_check_shot(state, player, id)
	return _remaining


func _check_shot(state: Node, player: Node, id: int) -> void:
	# The game sets this length before the animation. Gate on the outcome
	# and use the length to deduplicate, even for consecutive identical shells.
	if state.MAIN_sequence_length_on_outcome != _remaining.x + _remaining.y:
		return
	var gun = player.shotgun
	if player.is_holding_shotgun:
		var anim = gun.animator_shotgun if player.is_active else gun.animator_shotgun_thirdperson
		if anim.current_animation.begins_with("user shoot "):
			_pending_shooter = id
	if _pending_shooter != id:
		return
	# ShootingOutcome starts the effect and records the ejected type together.
	# Finishing the animation also covers a skipped or inaudible effect.
	if not player.is_holding_shotgun or gun.speaker_live.playing or gun.speaker_blank.playing:
		_pending_shooter = 0
		_consume(state.MAIN_shell_visible_to_eject)


func _consume(kind: String) -> void:
	# The displayed totals still include the original type until this removal.
	if _inverted and kind in ["live", "blank"]:
		kind = "blank" if kind == "live" else "live"
	_inverted = false
	if kind == "live" and _remaining.x > 0:
		_remaining.x -= 1
	elif kind == "blank" and _remaining.y > 0:
		_remaining.y -= 1
	else:
		_remaining = UNKNOWN
