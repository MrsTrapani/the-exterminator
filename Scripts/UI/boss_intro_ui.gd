extends Control

@export var t_map_name: String = ""
@export var t_boss_name: String = ""

@onready var spinning_icon: TextureRect = $SpinningIcon
@onready var map_name: RichTextLabel = $MapName
@onready var boss_name: RichTextLabel = $BossName
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@export var player: CharacterBody3D

var is_spinning: bool = false

func _ready() -> void:
	if not t_map_name.is_empty():
		map_name.text = t_map_name
	if not t_boss_name.is_empty():
		boss_name.text = t_boss_name
	animation_player.play("RESET")
	spinning_icon.modulate = Color(1.0, 1.0, 1.0, 0.0)
	map_name.modulate.a = 0.0
	boss_name.modulate.a = 0.0

func _physics_process(delta: float) -> void:
	if is_spinning:
		spinning_icon.rotation -= (5.0 / 20) * delta

func play_boss_info_anim(duration: float = 9.0) -> void:
	var restore_movement: bool = player.can_move
	player.can_move = false
	player.stop_camera_rotation()
	is_spinning= true
	animation_player.speed_scale = 9.0 / maxf(0.1, duration)
	animation_player.play("on_spawn")
	await animation_player.animation_finished
	animation_player.play_backwards("on_spawn")
	await animation_player.animation_finished
	is_spinning = false
	spinning_icon.modulate = Color(1.0, 1.0, 1.0, 0.0)
	map_name.modulate.a = 0.0
	boss_name.modulate.a = 0.0
	animation_player.speed_scale = 1.0
	if restore_movement and not player.is_dead:
		player.can_move = true
