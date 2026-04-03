class_name InputRouter
extends RefCounted


static func ensure_default_actions() -> void:
	_setup_player_one()
	_setup_player_two()
	_setup_gamepad_player(2, 0)
	_setup_gamepad_player(3, 1)
	_setup_gamepad_player(4, 2)


static func get_move_vector(player_slot: int) -> Vector2:
	return Input.get_vector(
		_action(player_slot, "move_left"),
		_action(player_slot, "move_right"),
		_action(player_slot, "move_forward"),
		_action(player_slot, "move_back")
	)


static func get_look_vector(player_slot: int) -> Vector2:
	if player_slot == 1:
		return Vector2.ZERO

	return Vector2(
		Input.get_action_strength(_action(player_slot, "look_right")) - Input.get_action_strength(_action(player_slot, "look_left")),
		Input.get_action_strength(_action(player_slot, "look_down")) - Input.get_action_strength(_action(player_slot, "look_up"))
	)


static func is_jump_just_pressed(player_slot: int) -> bool:
	return Input.is_action_just_pressed(_action(player_slot, "jump"))


static func is_run_pressed(player_slot: int) -> bool:
	return Input.is_action_pressed(_action(player_slot, "run"))


static func uses_mouse_look(player_slot: int) -> bool:
	return player_slot == 1


static func _setup_player_one() -> void:
	_bind_key(_action(1, "move_left"), KEY_A)
	_bind_key(_action(1, "move_right"), KEY_D)
	_bind_key(_action(1, "move_forward"), KEY_W)
	_bind_key(_action(1, "move_back"), KEY_S)
	_bind_key(_action(1, "jump"), KEY_SPACE)
	_bind_key(_action(1, "run"), KEY_SHIFT)


static func _setup_player_two() -> void:
	_bind_key(_action(2, "move_left"), KEY_LEFT)
	_bind_key(_action(2, "move_right"), KEY_RIGHT)
	_bind_key(_action(2, "move_forward"), KEY_UP)
	_bind_key(_action(2, "move_back"), KEY_DOWN)
	_bind_key(_action(2, "jump"), KEY_ENTER)
	_bind_key(_action(2, "run"), KEY_SHIFT)


static func _setup_gamepad_player(player_slot: int, device_id: int) -> void:
	_bind_axis(_action(player_slot, "move_left"), JOY_AXIS_LEFT_X, -1.0, device_id)
	_bind_axis(_action(player_slot, "move_right"), JOY_AXIS_LEFT_X, 1.0, device_id)
	_bind_axis(_action(player_slot, "move_forward"), JOY_AXIS_LEFT_Y, -1.0, device_id)
	_bind_axis(_action(player_slot, "move_back"), JOY_AXIS_LEFT_Y, 1.0, device_id)
	_bind_axis(_action(player_slot, "look_left"), JOY_AXIS_RIGHT_X, -1.0, device_id)
	_bind_axis(_action(player_slot, "look_right"), JOY_AXIS_RIGHT_X, 1.0, device_id)
	_bind_axis(_action(player_slot, "look_up"), JOY_AXIS_RIGHT_Y, -1.0, device_id)
	_bind_axis(_action(player_slot, "look_down"), JOY_AXIS_RIGHT_Y, 1.0, device_id)
	_bind_button(_action(player_slot, "jump"), JOY_BUTTON_A, device_id)
	_bind_button(_action(player_slot, "run"), JOY_BUTTON_X, device_id)


static func _bind_key(action_name: String, keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	_add_event_if_missing(action_name, event)


static func _bind_button(action_name: String, button_index: JoyButton, device_id: int) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button_index
	event.device = device_id
	_add_event_if_missing(action_name, event)


static func _bind_axis(action_name: String, axis: JoyAxis, axis_value: float, device_id: int) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = axis_value
	event.device = device_id
	_add_event_if_missing(action_name, event)


static func _add_event_if_missing(action_name: String, event: InputEvent) -> void:
	_ensure_action(action_name)

	for existing_event in InputMap.action_get_events(action_name):
		if _events_match(existing_event, event):
			return

	InputMap.action_add_event(action_name, event)


static func _ensure_action(action_name: String) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)


static func _events_match(left_event: InputEvent, right_event: InputEvent) -> bool:
	if left_event.get_class() != right_event.get_class():
		return false

	if left_event is InputEventKey and right_event is InputEventKey:
		return left_event.physical_keycode == right_event.physical_keycode

	if left_event is InputEventJoypadButton and right_event is InputEventJoypadButton:
		return left_event.device == right_event.device and left_event.button_index == right_event.button_index

	if left_event is InputEventJoypadMotion and right_event is InputEventJoypadMotion:
		return left_event.device == right_event.device and left_event.axis == right_event.axis and sign(left_event.axis_value) == sign(right_event.axis_value)

	return false


static func _action(player_slot: int, suffix: String) -> String:
	return "p%d_%s" % [player_slot, suffix]