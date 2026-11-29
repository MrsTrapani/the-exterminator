extends Node3D

@export var cast_time: float = 4.0
@export var warning_time: float = 0.5
@export var damage: float = 240.0

@onready var player: CharacterBody3D = $"../Player"
@onready var boss: CharacterBody3D = $"../boss2"
@onready var left: MeshInstance3D = $Left
@onready var right: MeshInstance3D = $Right
@onready var left_effect: Node3D = $Left/VFXImpact_01
@onready var right_effect: Node3D = $Right/VFXImpact_01

var is_running: bool = false
var is_left: bool = false
var run_number: int = 0

func _ready() -> void:
	left_effect.reparent(self)
	right_effect.reparent(self)
	stop_mechanic()

func prepare() -> void:
	is_left = player.global_position.x < global_position.x
	is_running = true

func start_mechanic() -> void:
	if is_running or player.is_dead or boss.is_dead:
		return
	prepare()
	var current_run := run_number
	SignalHub.emit_boss_cast_started("Wing Strike", cast_time)
	await get_tree().create_timer(cast_time, false).timeout
	if current_run != run_number:
		return
	await resolve_mechanic()

func resolve_mechanic() -> void:
	if not is_running:
		return
	var current_run := run_number
	var danger := left if is_left else right
	var effect := left_effect if is_left else right_effect
	danger.show()
	boss.play_wing_anim(is_left, warning_time + 0.4)
	await get_tree().create_timer(warning_time, false).timeout
	if current_run != run_number:
		return
	danger.hide()
	MusicPlayer.play_explosion()
	effect.play_effect()
	if contains_player(danger):
		player.take_damage(damage)
	await get_tree().create_timer(1.0, false).timeout
	if current_run == run_number:
		stop_mechanic()

func contains_player(danger: MeshInstance3D) -> bool:
	var point := danger.to_local(player.global_position)
	var bounds := danger.get_aabb()
	return point.x >= bounds.position.x and point.x <= bounds.end.x and point.z >= bounds.position.z and point.z <= bounds.end.z

func stop_mechanic() -> void:
	run_number += 1
	is_running = false
	left.hide()
	right.hide()
	left_effect.stop_effect()
	right_effect.stop_effect()
