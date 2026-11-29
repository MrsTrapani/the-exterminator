extends Node3D

enum Summon { DRAGON, MEDUSA, BASILISK }

@export var cast_time: float = 5.0
@export var warning_time: float = 0.5
@export var damage: float = 180.0
@export var stun_duration: float = 2.0

@onready var player: CharacterBody3D = $"../Player"
@onready var boss: CharacterBody3D = $"../boss2"
@onready var skill_handler: Node = $"../SkillHandler"
@onready var dragon: Node3D = $Dragon
@onready var medusa: Node3D = $Medusa
@onready var basilisk: Node3D = $Basilisk

var is_running: bool = false
var run_number: int = 0
var summon: int = 0
var variant: int = 0
var active_sources: Array[Node3D] = []
var active_lines: Array[MeshInstance3D] = []
var active_effects: Array[Node3D] = []
var dragon_lines: Array[MeshInstance3D] = []
var dragon_effects: Array[Node3D] = []
var starting_action: int = 0
var acted: bool = false

func _ready() -> void:
	for group in dragon.get_children():
		for source in group.get_children():
			var line: MeshInstance3D = source.get_node("Arena2DangerLine")
			var effect: Node3D = source.get_node("VFXImpact_01")
			dragon_lines.append(line)
			dragon_effects.append(effect)
			effect.reparent(self)
	stop_mechanic()

func start_mechanic(forced_summon: int = -1, forced_variant: int = -1, combined: bool = false) -> void:
	if is_running or player.is_dead or boss.is_dead:
		return
	is_running = true
	var current_run := run_number
	summon = randi_range(0, 2) if forced_summon < 0 else clampi(forced_summon, 0, 2)
	variant = randi_range(0, 3) if forced_variant < 0 else clampi(forced_variant, 0, 3)
	if summon == Summon.DRAGON:
		dragon.show()
		for i in range(dragon.get_child_count()):
			dragon.get_child(i).visible = i == variant
		var group: Node3D = dragon.get_child(variant)
		for source in group.get_children():
			active_sources.append(source)
		var first_line := variant * 3
		for i in range(first_line, first_line + 3):
			active_lines.append(dragon_lines[i])
			active_effects.append(dragon_effects[i])
	elif summon == Summon.MEDUSA:
		medusa.show()
		for source in medusa.get_children():
			active_sources.append(source)
	else:
		basilisk.show()
	starting_action = player.action_number
	acted = false
	SignalHub.emit_boss_cast_started("Once Upon a Wing Strike" if combined else "Once Upon a Time: " + ["Dragon", "Medusa", "Basilisk"][summon], cast_time)
	await get_tree().create_timer(cast_time, false).timeout
	if current_run != run_number:
		return
	for line in active_lines:
		line.show()
	await get_tree().create_timer(warning_time, false).timeout
	if current_run != run_number:
		return
	resolve_mechanic()
	await get_tree().create_timer(1.0, false).timeout
	if current_run == run_number:
		stop_mechanic()

func _physics_process(_delta: float) -> void:
	if is_running and summon == Summon.BASILISK:
		acted = acted or player.action_number != starting_action or skill_handler.player_is_moving() or skill_handler.is_casting or player.is_attacking or player.rotating_camera

func looking_at(source: Node3D) -> bool:
	var to_source := source.global_position - player.global_position
	to_source.y = 0.0
	var yaw: float = player.rotation_indicator.global_rotation.y
	return Vector3(sin(yaw), 0.0, cos(yaw)).dot(to_source.normalized()) > 0.1

func contains_player(line: MeshInstance3D) -> bool:
	var point := line.to_local(player.global_position)
	var bounds := line.get_aabb()
	return point.x >= bounds.position.x and point.x <= bounds.end.x and point.z >= bounds.position.z and point.z <= bounds.end.z

func resolve_mechanic() -> void:
	var hit := false
	if summon == Summon.DRAGON:
		MusicPlayer.play_explosion()
		for line in active_lines:
			line.hide()
			hit = hit or contains_player(line)
		for effect in active_effects:
			effect.play_effect()
	elif summon == Summon.MEDUSA:
		for source in active_sources:
			hit = hit or looking_at(source)
	else:
		hit = acted or player.action_number != starting_action
	if hit:
		player.stun(stun_duration)
		player.take_damage(damage)

func stop_mechanic() -> void:
	run_number += 1
	is_running = false
	dragon.hide()
	medusa.hide()
	basilisk.hide()
	for line in dragon_lines:
		line.hide()
	for effect in dragon_effects:
		effect.stop_effect()
	active_sources.clear()
	active_lines.clear()
	active_effects.clear()
