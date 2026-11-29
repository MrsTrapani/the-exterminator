extends Node3D

@export var warning_time: float = 1.5
@export var sweep_time: float = 1.5
@export var damage: float = 200.0

@onready var player: CharacterBody3D = $"../Player"
@onready var boss: CharacterBody3D = $"../boss2"
@onready var bookmark: Sprite3D = $Sprite3D
@onready var danger_zone: Node3D = $DangerZone
@onready var hit_area: Area3D = $Area3D

var is_running: bool = false
var is_sweeping: bool = false
var has_hit: bool = false
var elapsed_time: float = 0.0
var start_rotation: Vector3
var warning_rotation: Vector3

func _ready() -> void:
	start_rotation = rotation
	warning_rotation = danger_zone.rotation
	hit_area.input_ray_pickable = false
	stop_mechanic()

func start_mechanic() -> void:
	if is_running or player.is_dead or boss.is_dead:
		return
	is_running = true
	is_sweeping = false
	has_hit = false
	elapsed_time = 0.0
	rotation = start_rotation
	danger_zone.rotation = warning_rotation
	danger_zone.show()
	bookmark.hide()
	SignalHub.emit_boss_cast_started("Bookmark Slice", warning_time)
	while is_running:
		await get_tree().physics_frame

func _physics_process(delta: float) -> void:
	if not is_running:
		return
	elapsed_time += delta
	if elapsed_time < warning_time:
		danger_zone.rotation.y = warning_rotation.y + PI * elapsed_time / warning_time
		return
	if not is_sweeping:
		MusicPlayer.play_sword_swing()
		danger_zone.hide()
		danger_zone.rotation = warning_rotation
		bookmark.show()
		is_sweeping = true
		hit_area.set_deferred("monitoring", true)
	var progress := clampf((elapsed_time - warning_time) / sweep_time, 0.0, 1.0)
	rotation.y = start_rotation.y + PI * progress
	if not has_hit and hit_area.overlaps_body(player):
		_on_area_3d_body_entered(player)
	if progress >= 1.0:
		stop_mechanic()

func _on_area_3d_body_entered(body: Node3D) -> void:
	if is_sweeping and not has_hit and body == player:
		has_hit = true
		player.take_damage(damage)

func stop_mechanic() -> void:
	is_running = false
	is_sweeping = false
	hit_area.set_deferred("monitoring", false)
	bookmark.hide()
	danger_zone.hide()
	rotation = start_rotation
	danger_zone.rotation = warning_rotation
