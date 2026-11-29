extends Node3D

@export var cast_time: float = 3.0
@export var warning_time: float = 1.0
@export var growth_speed: float = 1.2
@export var quill_count: int = 3
@export var drop_interval: float = 2.0
@export var max_radius: float = 4.5
@export var puddle_duration: float = 20.0
@export var damage: float = 60.0
@export var drop_damage: float = 120.0
@export var explosion_damage: float = 200.0
@export var quill_scene: PackedScene = preload("res://_Scene/Entities/quill.tscn")

@onready var player: CharacterBody3D = $"../Player"
@onready var boss: CharacterBody3D = $"../boss2"

var is_running: bool = false
var run_number: int = 0
var puddles: Array[Dictionary] = []
var warning: Node3D
var tick_remaining: float = 1.0

func start_mechanic() -> void:
	if is_running or player.is_dead or boss.is_dead:
		return
	is_running = true
	var current_run := run_number
	SignalHub.emit_boss_cast_started("Spilled Ink", cast_time)
	var lead_time := maxf(0.0, cast_time - warning_time)
	if lead_time > 0.0:
		await get_tree().create_timer(lead_time, false).timeout
		if current_run != run_number:
			return
	for i in range(quill_count):
		create_warning()
		await get_tree().create_timer(warning_time, false).timeout
		if current_run != run_number:
			return
		var ink: MeshInstance3D = warning.get_node("Ink")
		var ink_area: Area3D = warning.get_node("Ink/Area3D")
		var danger: MeshInstance3D = warning.get_node("DangerZone")
		var drop_area: Area3D = warning.get_node("DangerZone/Area3D")
		warning.get_node("Sprite3D").show()
		ink.show()
		danger.hide()
		ink_area.set_deferred("monitoring", true)
		puddles.append({"node": warning, "ink": ink, "ink_area": ink_area, "drop_area": drop_area, "radius": 0.5, "age": 0.0})
		warning = null
		if drop_area.overlaps_body(player):
			player.take_damage(drop_damage)
		if current_run != run_number:
			return
		if i < quill_count - 1 and drop_interval > warning_time:
			await get_tree().create_timer(drop_interval - warning_time, false).timeout
			if current_run != run_number:
				return
	is_running = false

func create_warning() -> void:
	warning = quill_scene.instantiate()
	add_child(warning)
	warning.global_position = Vector3(player.global_position.x, 0.0, player.global_position.z)
	warning.get_node("Sprite3D").hide()
	warning.get_node("DangerZone").show()
	var ink: MeshInstance3D = warning.get_node("Ink")
	var ink_area: Area3D = warning.get_node("Ink/Area3D")
	var drop_area: Area3D = warning.get_node("DangerZone/Area3D")
	ink_area.collision_layer = 2
	ink_area.collision_mask = 3
	ink_area.input_ray_pickable = false
	ink_area.monitoring = false
	drop_area.collision_layer = 4
	drop_area.collision_mask = 1
	drop_area.input_ray_pickable = false
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.025, 0.18, 0.8)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.material_override = material
	ink.scale = Vector3(0.1, 1.0, 0.1)
	ink.hide()

func _physics_process(delta: float) -> void:
	if player.is_dead or boss.is_dead:
		return
	for puddle in puddles:
		puddle.age += delta
		puddle.radius = minf(max_radius, puddle.radius + growth_speed * delta)
		puddle.ink.scale = Vector3(puddle.radius / 5.0, 1.0, puddle.radius / 5.0)
	for i in range(puddles.size() - 1, -1, -1):
		if puddles[i].age >= puddle_duration:
			puddles[i].node.queue_free()
			puddles.remove_at(i)
	for i in range(puddles.size()):
		for j in range(i + 1, puddles.size()):
			if puddles[i].ink_area.overlaps_area(puddles[j].ink_area):
				puddles[j].node.queue_free()
				puddles[i].node.queue_free()
				puddles.remove_at(j)
				puddles.remove_at(i)
				MusicPlayer.play_explosion()
				player.take_damage(explosion_damage)
				return
	tick_remaining -= delta
	if tick_remaining <= 0.0:
		tick_remaining += 1.0
		for puddle in puddles:
			if puddle.ink_area.overlaps_body(player):
				player.take_damage(damage)
				break

func stop_mechanic() -> void:
	run_number += 1
	is_running = false
	if is_instance_valid(warning):
		warning.queue_free()
	warning = null
	for puddle in puddles:
		puddle.node.queue_free()
	puddles.clear()
	tick_remaining = 1.0
