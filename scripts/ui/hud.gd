class_name MatchHUD
extends Control

var respawn_deadlines: Dictionary = {}

@onready var score_label: Label = $ScoreLabel
@onready var message_label: Label = $MessageLabel
@onready var respawn_label: Label = $RespawnLabel


func _process(_delta: float) -> void:
	if respawn_deadlines.is_empty():
		respawn_label.text = ""
		return

	var parts: Array[String] = []
	var now: float = Time.get_ticks_msec() / 1000.0

	for player_slot in respawn_deadlines.keys():
		var remaining: float = max(float(respawn_deadlines[player_slot]) - now, 0.0)
		parts.append("P%d %.1fs" % [int(player_slot), remaining])

	parts.sort()
	respawn_label.text = "Respawn: " + ", ".join(parts)


func update_score(red_score: int, blue_score: int) -> void:
	score_label.text = "Red %d - Blue %d" % [red_score, blue_score]


func show_message(message: String) -> void:
	message_label.text = message


func start_respawn(player_slot: int, duration: float) -> void:
	respawn_deadlines[player_slot] = float(Time.get_ticks_msec()) / 1000.0 + duration


func clear_respawn(player_slot: int) -> void:
	respawn_deadlines.erase(player_slot)