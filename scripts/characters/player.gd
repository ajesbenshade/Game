class_name CTFPlayer
extends CharacterBody3D

const InputRouterUtil = preload("res://scripts/core/input_router.gd")

signal tag_requested(target, source)
signal tagged(player)
signal respawned(player)

const TEAM_COLORS := {
	0: Color(0.95, 0.22, 0.22),
	1: Color(0.20, 0.45, 1.0),
}

@export var walk_speed := 7.0
@export var run_speed := 11.0
@export var jump_velocity := 7.0
@export var acceleration := 22.0
@export var air_acceleration := 8.0
@export var rotation_speed := 12.0
@export var carry_speed_multiplier := 0.78
@export var gravity_scale := 1.0
@export var player_slot := 1
@export var team_id := 0

var active := true
var move_reference := Basis.IDENTITY
var carried_flag: Node3D = null
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var body_mesh: MeshInstance3D = $VisualRoot/Body
@onready var accent_mesh: MeshInstance3D = $VisualRoot/Accent
@onready var tag_area: Area3D = $TagArea
@onready var tag_shape: CollisionShape3D = $TagArea/CollisionShape3D
@onready var camera_target: Marker3D = $CameraTarget
@onready var carry_socket: Marker3D = $CarrySocket


func _ready() -> void:
	tag_area.body_entered.connect(_on_tag_area_body_entered)
	_apply_team_visuals()


func setup_local_player(slot: int, team: int) -> void:
	player_slot = slot
	team_id = team
	name = "Player%d" % player_slot
	_apply_team_visuals()


func _physics_process(delta: float) -> void:
	if not active:
		velocity = Vector3.ZERO
		return

	if not is_on_floor():
		velocity.y -= gravity * gravity_scale * delta
	elif InputRouterUtil.is_jump_just_pressed(player_slot):
		velocity.y = jump_velocity

	var input_vector: Vector2 = InputRouterUtil.get_move_vector(player_slot)
	var desired_direction := _get_move_direction(input_vector)
	var speed := run_speed if InputRouterUtil.is_run_pressed(player_slot) else walk_speed

	if carried_flag != null:
		speed *= carry_speed_multiplier

	var desired_velocity := desired_direction * speed
	var applied_acceleration := acceleration if is_on_floor() else air_acceleration

	velocity.x = move_toward(velocity.x, desired_velocity.x, applied_acceleration * delta)
	velocity.z = move_toward(velocity.z, desired_velocity.z, applied_acceleration * delta)

	if desired_direction.length_squared() > 0.001:
		rotation.y = lerp_angle(rotation.y, atan2(-desired_direction.x, -desired_direction.z), min(1.0, rotation_speed * delta))

	move_and_slide()


func _get_move_direction(input_vector: Vector2) -> Vector3:
	if input_vector.length_squared() <= 0.001:
		return Vector3.ZERO

	var forward := -move_reference.z
	forward.y = 0.0
	forward = forward.normalized()

	var right := move_reference.x
	right.y = 0.0
	right = right.normalized()

	return (right * input_vector.x + forward * input_vector.y).normalized()


func set_move_reference(new_basis: Basis) -> void:
	move_reference = new_basis


func get_camera_target() -> Marker3D:
	return camera_target


func get_carry_socket() -> Marker3D:
	return carry_socket


func set_carried_flag(flag_node: Node3D) -> void:
	carried_flag = flag_node


func get_carried_flag() -> Node3D:
	return carried_flag


func has_flag() -> bool:
	return carried_flag != null


func is_active() -> bool:
	return active


func apply_tag() -> void:
	active = false
	velocity = Vector3.ZERO
	visible = false
	collision_shape.disabled = true
	tag_shape.disabled = true
	tag_area.monitoring = false
	tagged.emit(self)


func respawn_at(spawn_transform: Transform3D) -> void:
	global_transform = spawn_transform
	velocity = Vector3.ZERO
	visible = true
	active = true
	collision_shape.disabled = false
	tag_shape.disabled = false
	tag_area.monitoring = true
	respawned.emit(self)


func _apply_team_visuals() -> void:
	if body_mesh == null or accent_mesh == null:
		return

	var team_color: Color = TEAM_COLORS.get(team_id, Color.WHITE)
	_apply_color(body_mesh, team_color.darkened(0.15))
	_apply_color(accent_mesh, team_color, 1.2)


func _apply_color(mesh_instance: MeshInstance3D, color: Color, emission_energy: float = 0.0) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color

	if emission_energy > 0.0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission_energy

	mesh_instance.material_override = material


func _on_tag_area_body_entered(body: Node) -> void:
	if not active or body == self or not body.has_method("has_flag"):
		return

	var enemy = body
	if not enemy.is_active() or enemy.team_id == team_id:
		return

	if enemy.has_flag():
		tag_requested.emit(enemy, self)
	elif has_flag():
		tag_requested.emit(self, enemy)