class_name CTFFlag
extends Node3D

signal picked_up(flag, carrier)
signal dropped(flag, drop_position)
signal returned_home(flag)
signal captured(flag, carrier)

enum FlagState {
	HOME,
	CARRIED,
	DROPPED,
}

const TEAM_COLORS := {
	0: Color(0.95, 0.22, 0.22),
	1: Color(0.20, 0.45, 1.0),
}

@export var team_id := 0
@export var return_delay := 6.0
@export var carry_height_offset := 0.35

var home_parent: Node = null
var home_transform := Transform3D.IDENTITY
var carrier = null
var state := FlagState.HOME

@onready var pole_mesh: MeshInstance3D = $Pole
@onready var cloth_mesh: MeshInstance3D = $Cloth
@onready var pickup_area: Area3D = $PickupArea
@onready var pickup_shape: CollisionShape3D = $PickupArea/CollisionShape3D
@onready var return_timer: Timer = $ReturnTimer


func _ready() -> void:
	pickup_area.body_entered.connect(_on_pickup_area_body_entered)
	return_timer.timeout.connect(return_home)
	return_timer.wait_time = return_delay
	_apply_team_visuals()


func configure(new_team_id: int, new_home_marker: Node3D) -> void:
	team_id = new_team_id
	home_parent = get_parent()
	home_transform = new_home_marker.global_transform
	return_timer.wait_time = return_delay
	_apply_team_visuals()
	reset_to_home()


func can_be_picked_by(player) -> bool:
	return state != FlagState.CARRIED and player.is_active() and not player.has_flag() and player.team_id != team_id


func pick_up(player) -> void:
	if not can_be_picked_by(player):
		return

	if carrier != null and carrier != player:
		carrier.set_carried_flag(null)

	carrier = player
	state = FlagState.CARRIED
	return_timer.stop()
	pickup_area.monitoring = false
	pickup_shape.disabled = true
	reparent(player.get_carry_socket())
	position = Vector3(0.0, carry_height_offset, 0.0)
	rotation = Vector3(deg_to_rad(10.0), deg_to_rad(20.0), 0.0)
	player.set_carried_flag(self)
	picked_up.emit(self, player)


func drop_at(drop_position: Vector3) -> void:
	if home_parent == null:
		return

	if carrier != null:
		carrier.set_carried_flag(null)

	carrier = null
	state = FlagState.DROPPED
	reparent(home_parent, true)
	global_position = drop_position + Vector3.UP * 1.0
	rotation = Vector3.ZERO
	pickup_shape.disabled = false
	pickup_area.monitoring = true
	return_timer.start(return_delay)
	dropped.emit(self, global_position)


func return_home() -> void:
	if home_parent == null:
		return

	if carrier != null:
		carrier.set_carried_flag(null)

	carrier = null
	state = FlagState.HOME
	reparent(home_parent)
	global_transform = home_transform
	rotation = Vector3.ZERO
	pickup_shape.disabled = false
	pickup_area.monitoring = true
	return_timer.stop()
	returned_home.emit(self)


func reset_to_home() -> void:
	if home_parent == null:
		return

	if carrier != null:
		carrier.set_carried_flag(null)

	carrier = null
	state = FlagState.HOME
	reparent(home_parent)
	global_transform = home_transform
	rotation = Vector3.ZERO
	pickup_shape.disabled = false
	pickup_area.monitoring = true
	return_timer.stop()


func capture(capturing_player) -> void:
	captured.emit(self, capturing_player)
	reset_to_home()


func _apply_team_visuals() -> void:
	if pole_mesh == null or cloth_mesh == null:
		return

	var pole_material := StandardMaterial3D.new()
	pole_material.albedo_color = Color(0.9, 0.9, 0.95)
	pole_mesh.material_override = pole_material

	var team_color: Color = TEAM_COLORS.get(team_id, Color.WHITE)
	var cloth_material := StandardMaterial3D.new()
	cloth_material.albedo_color = team_color
	cloth_material.emission_enabled = true
	cloth_material.emission = team_color
	cloth_material.emission_energy_multiplier = 1.0
	cloth_mesh.material_override = cloth_material


func _on_pickup_area_body_entered(body: Node) -> void:
	if not body.has_method("has_flag"):
		return

	var player = body
	if can_be_picked_by(player):
		pick_up(player)