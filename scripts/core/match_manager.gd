class_name MatchManager
extends Control

const InputRouterUtil = preload("res://scripts/core/input_router.gd")

const TEAM_RED := 0
const TEAM_BLUE := 1
const TEAM_NAMES := {
	TEAM_RED: "Red",
	TEAM_BLUE: "Blue",
}

const PLAYER_SCENE: PackedScene = preload("res://scenes/characters/Player.tscn")
const CAMERA_SCENE: PackedScene = preload("res://scenes/cameras/PlayerCameraRig.tscn")
const FLAG_SCENE: PackedScene = preload("res://scenes/gameplay/Flag.tscn")

@export_range(2, 4, 1) var local_player_count := 2
@export var respawn_delay := 2.5

var players: Array = []
var camera_rigs: Dictionary = {}
var flags: Dictionary = {}
var scores := {
	TEAM_RED: 0,
	TEAM_BLUE: 0,
}

@onready var world: Node3D = $World
@onready var players_root: Node3D = $World/Players
@onready var flags_root: Node3D = $World/Flags
@onready var red_flag_home: Marker3D = $World/Bases/RedFlagHome
@onready var blue_flag_home: Marker3D = $World/Bases/BlueFlagHome
@onready var red_capture_zone: Area3D = $World/Bases/RedCaptureZone
@onready var blue_capture_zone: Area3D = $World/Bases/BlueCaptureZone
@onready var hud = $HUDLayer/HUD
@onready var viewport_panels: Array = [
	$Viewports/P1Panel,
	$Viewports/P2Panel,
	$Viewports/P3Panel,
	$Viewports/P4Panel,
]
@onready var subviewports: Array = [
	$Viewports/P1Panel/SubViewport,
	$Viewports/P2Panel/SubViewport,
	$Viewports/P3Panel/SubViewport,
	$Viewports/P4Panel/SubViewport,
]


func _ready() -> void:
	InputRouterUtil.ensure_default_actions()
	red_capture_zone.body_entered.connect(_on_capture_zone_body_entered.bind(TEAM_RED))
	blue_capture_zone.body_entered.connect(_on_capture_zone_body_entered.bind(TEAM_BLUE))
	call_deferred("_finish_setup")


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and camera_rigs.has(1):
		var camera_rig = camera_rigs[1]
		camera_rig.apply_mouse_motion(event.relative)
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED


func _finish_setup() -> void:
	await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	start_match()


func start_match() -> void:
	_clear_node_children(players_root)
	_clear_node_children(flags_root)
	_clear_camera_rigs()
	players.clear()
	flags.clear()
	camera_rigs.clear()
	scores[TEAM_RED] = 0
	scores[TEAM_BLUE] = 0
	_apply_split_layout()
	_setup_viewport_worlds()
	_spawn_flags()
	_spawn_players()
	hud.update_score(scores[TEAM_RED], scores[TEAM_BLUE])
	hud.show_message("Steal the enemy flag and bring it home!")


func _spawn_flags() -> void:
	var red_flag = FLAG_SCENE.instantiate()
	red_flag.name = "RedFlag"
	flags_root.add_child(red_flag)
	red_flag.configure(TEAM_RED, red_flag_home)
	_connect_flag(red_flag)
	flags[TEAM_RED] = red_flag

	var blue_flag = FLAG_SCENE.instantiate()
	blue_flag.name = "BlueFlag"
	flags_root.add_child(blue_flag)
	blue_flag.configure(TEAM_BLUE, blue_flag_home)
	_connect_flag(blue_flag)
	flags[TEAM_BLUE] = blue_flag


func _spawn_players() -> void:
	var team_spawn_counts := {
		TEAM_RED: 0,
		TEAM_BLUE: 0,
	}

	for player_slot in range(1, local_player_count + 1):
		var team_id := TEAM_RED if player_slot % 2 == 1 else TEAM_BLUE
		var spawn_marker := _get_spawn_marker(team_id, team_spawn_counts[team_id])
		team_spawn_counts[team_id] += 1

		var player = PLAYER_SCENE.instantiate()
		player.setup_local_player(player_slot, team_id)
		player.tag_requested.connect(_on_tag_requested)
		players_root.add_child(player)
		player.respawn_at(spawn_marker.global_transform)
		players.append(player)
		_assign_viewport(player_slot, player)


func _assign_viewport(player_slot: int, player) -> void:
	var viewport = subviewports[player_slot - 1]
	for child in viewport.get_children():
		child.queue_free()

	var camera_rig = CAMERA_SCENE.instantiate()
	viewport.add_child(camera_rig)
	viewport.world_3d = world.get_world_3d()
	camera_rig.attach_to_player(player, player_slot)
	camera_rigs[player_slot] = camera_rig


func _setup_viewport_worlds() -> void:
	for viewport in subviewports:
		viewport.disable_3d = false
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		viewport.world_3d = world.get_world_3d()


func _apply_split_layout() -> void:
	var layout_rects := _get_layout_rects(local_player_count)

	for panel_index in range(viewport_panels.size()):
		var panel = viewport_panels[panel_index]
		if panel_index < layout_rects.size():
			var rect := layout_rects[panel_index]
			panel.visible = true
			panel.anchor_left = rect.position.x
			panel.anchor_top = rect.position.y
			panel.anchor_right = rect.position.x + rect.size.x
			panel.anchor_bottom = rect.position.y + rect.size.y
			panel.offset_left = 0.0
			panel.offset_top = 0.0
			panel.offset_right = 0.0
			panel.offset_bottom = 0.0
		else:
			panel.visible = false


func _get_layout_rects(player_count: int) -> Array[Rect2]:
	if player_count <= 1:
		return [Rect2(0.0, 0.0, 1.0, 1.0)]

	if player_count == 2:
		return [
			Rect2(0.0, 0.0, 1.0, 0.5),
			Rect2(0.0, 0.5, 1.0, 0.5),
		]

	var grid := [
		Rect2(0.0, 0.0, 0.5, 0.5),
		Rect2(0.5, 0.0, 0.5, 0.5),
		Rect2(0.0, 0.5, 0.5, 0.5),
		Rect2(0.5, 0.5, 0.5, 0.5),
	]

	return grid.slice(0, player_count)


func _get_spawn_marker(team_id: int, team_index: int) -> Marker3D:
	var spawn_markers := _get_spawn_markers_for_team(team_id)
	return spawn_markers[team_index % spawn_markers.size()]


func _get_spawn_markers_for_team(team_id: int) -> Array:
	if team_id == TEAM_RED:
		return [
			$World/SpawnPoints/RedSpawnA,
			$World/SpawnPoints/RedSpawnB,
		]

	return [
		$World/SpawnPoints/BlueSpawnA,
		$World/SpawnPoints/BlueSpawnB,
	]


func _on_tag_requested(target, source) -> void:
	if not is_instance_valid(target) or not target.is_active() or not is_instance_valid(source):
		return

	var carried_flag = target.get_carried_flag()
	if carried_flag != null:
		carried_flag.drop_at(target.global_position)

	target.apply_tag()
	hud.start_respawn(target.player_slot, respawn_delay)

	if carried_flag != null:
		hud.show_message("P%d knocked the %s flag loose!" % [source.player_slot, TEAM_NAMES[carried_flag.team_id]])
	else:
		hud.show_message("P%d tagged P%d!" % [source.player_slot, target.player_slot])

	var respawn_timer := get_tree().create_timer(respawn_delay)
	respawn_timer.timeout.connect(_on_respawn_timeout.bind(target))


func _on_respawn_timeout(player) -> void:
	if not is_instance_valid(player):
		return

	var spawn_marker := _get_spawn_marker(player.team_id, player.player_slot)
	player.respawn_at(spawn_marker.global_transform)
	hud.clear_respawn(player.player_slot)
	hud.show_message("P%d is back in the game!" % player.player_slot)


func _on_capture_zone_body_entered(body: Node, team_id: int) -> void:
	if not body.has_method("get_carried_flag"):
		return

	var player = body
	if not player.is_active() or player.team_id != team_id:
		return

	var carried_flag = player.get_carried_flag()
	if carried_flag == null:
		return

	var flag = carried_flag
	if flag.team_id == team_id:
		return

	scores[team_id] += 1
	player.set_carried_flag(null)
	flag.capture(player)
	hud.update_score(scores[TEAM_RED], scores[TEAM_BLUE])
	hud.show_message("%s team scores!" % TEAM_NAMES[team_id])


func _connect_flag(flag) -> void:
	flag.picked_up.connect(_on_flag_picked_up)
	flag.dropped.connect(_on_flag_dropped)
	flag.returned_home.connect(_on_flag_returned_home)


func _on_flag_picked_up(flag, carrier) -> void:
	hud.show_message("P%d stole the %s flag!" % [carrier.player_slot, TEAM_NAMES[flag.team_id]])


func _on_flag_dropped(flag, _drop_position: Vector3) -> void:
	hud.show_message("The %s flag is loose!" % TEAM_NAMES[flag.team_id])


func _on_flag_returned_home(flag) -> void:
	hud.show_message("The %s flag returned home." % TEAM_NAMES[flag.team_id])


func _clear_node_children(node: Node) -> void:
	for child in node.get_children():
		child.queue_free()


func _clear_camera_rigs() -> void:
	for viewport in subviewports:
		for child in viewport.get_children():
			child.queue_free()