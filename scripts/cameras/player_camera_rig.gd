class_name PlayerCameraRig
extends Node3D

const InputRouterUtil = preload("res://scripts/core/input_router.gd")

@export var follow_smoothing := 10.0
@export var mouse_sensitivity := 0.0035
@export var stick_sensitivity := 2.4
@export var min_pitch := deg_to_rad(-45.0)
@export var max_pitch := deg_to_rad(18.0)

var player_slot := 1
var yaw := 0.0
var pitch := deg_to_rad(-18.0)
var target_player = null

@onready var yaw_pivot: Node3D = $YawPivot
@onready var pitch_pivot: Node3D = $YawPivot/PitchPivot
@onready var camera: Camera3D = $YawPivot/PitchPivot/SpringArm3D/Camera3D


func _ready() -> void:
	camera.current = true


func attach_to_player(player, slot: int) -> void:
	target_player = player
	player_slot = slot
	yaw = player.rotation.y
	global_position = player.get_camera_target().global_position


func apply_mouse_motion(relative: Vector2) -> void:
	if player_slot != 1:
		return

	yaw -= relative.x * mouse_sensitivity
	pitch = clamp(pitch - relative.y * mouse_sensitivity, min_pitch, max_pitch)


func _process(delta: float) -> void:
	if not is_instance_valid(target_player):
		return

	var look_vector: Vector2 = InputRouterUtil.get_look_vector(player_slot)
	if look_vector.length_squared() > 0.01:
		yaw -= look_vector.x * stick_sensitivity * delta
		pitch = clamp(pitch - look_vector.y * stick_sensitivity * delta, min_pitch, max_pitch)

	global_position = global_position.lerp(target_player.get_camera_target().global_position, min(1.0, follow_smoothing * delta))
	yaw_pivot.rotation.y = yaw
	pitch_pivot.rotation.x = pitch
	target_player.set_move_reference(camera.global_transform.basis)