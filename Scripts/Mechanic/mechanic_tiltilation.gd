extends Node3D

enum TiltDirection { LEFT, RIGHT, BACK, FRONT }

@export var cast_time: float = 3.0
@export var tilt_angle: float = 25.0
@export var tip_time: float = 0.75
@export var hold_time: float = 2.0
@export var return_time: float = 0.75
@export var slide_speed: float = 3.0
@export var debug_tilt: bool = true

@onready var arena_main: MeshInstance3D = $"../Arena/boss_2_arena/ArenaMain"
@onready var ring_large: MeshInstance3D = $"../Arena/boss_2_arena/RingLarge"
@onready var player: CharacterBody3D = $"../Player"
@onready var text_1: Label3D = $T1
@onready var text_2: Label3D = $T2
@onready var text_3: Label3D = $T3

var is_running: bool = false
var is_tilting: bool = false
var direction: int = -1
var remaining_directions: Array[int] = []
var elapsed_time: float = 0.0
var downhill: Vector3 = Vector3.ZERO
var previous_basis: Basis = Basis.IDENTITY
var arena_transform: Transform3D
var ring_transform: Transform3D
var restore_movement: bool = false

func _ready() -> void:
	arena_transform = arena_main.transform
	ring_transform = ring_large.transform
	text_1.hide()
	text_2.hide()
	text_3.hide()
	SignalHub.player_died.connect(stop_mechanic)

func _unhandled_input(event: InputEvent) -> void:
	if debug_tilt and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_T:
		start_mechanic()
		get_viewport().set_input_as_handled()

func choose_direction() -> int:
	if remaining_directions.is_empty():
		remaining_directions.assign([TiltDirection.LEFT, TiltDirection.RIGHT, TiltDirection.BACK, TiltDirection.FRONT])
		remaining_directions.shuffle()
		if remaining_directions.back() == direction:
			var first := remaining_directions[0]
			remaining_directions[0] = remaining_directions[-1]
			remaining_directions[-1] = first
	return remaining_directions.pop_back()

func start_mechanic(forced_direction: int = -1) -> void:
	if is_running or player.is_dead or not player.can_move or GameState.is_loading:
		return
	direction = choose_direction() if forced_direction < 0 else clampi(forced_direction, 0, 3)
	downhill = [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][direction]
	is_running = true
	elapsed_time = 0.0
	previous_basis = Basis.IDENTITY
	SignalHub.emit_boss_cast_started("Tilt-ilation: " + ["Left", "Right", "Back", "Front"][direction], cast_time)
	text_3.text = ["Right to left.", "Left to right.", "Front to back.", "Back to front."][direction]
	text_1.show()
	text_2.show()
	text_3.show()
	while is_running:
		await get_tree().physics_frame

func _physics_process(delta: float) -> void:
	if not is_running:
		return
	if player.is_dead:
		stop_mechanic()
		return
	elapsed_time += delta
	if elapsed_time < cast_time:
		return
	if not is_tilting:
		is_tilting = true
		restore_movement = player.can_move
		player.can_move = false
		player.stun(tip_time + hold_time + return_time)
		player.dash_remaining = 0.0
		player.velocity = Vector3.ZERO
		player.stop_camera_rotation()
		player.stop_cast_anim()
		player.stop_melee_effect()
	var tilt_elapsed := elapsed_time - cast_time
	var amount: float
	if tilt_elapsed < tip_time:
		amount = smoothstep(0.0, tip_time, tilt_elapsed)
	elif tilt_elapsed < tip_time + hold_time:
		amount = 1.0
	elif tilt_elapsed < tip_time + hold_time + return_time:
		amount = 1.0 - smoothstep(0.0, return_time, tilt_elapsed - tip_time - hold_time)
	else:
		stop_mechanic()
		return
	var axis := Vector3.UP.cross(downhill).normalized()
	var tilt_basis := Basis(axis, deg_to_rad(tilt_angle) * amount)
	var pivot := arena_main.get_parent() as Node3D
	if player.is_on_floor():
		var local_position := pivot.to_local(player.global_position)
		player.global_position = pivot.to_global(tilt_basis * previous_basis.inverse() * local_position)
	arena_main.transform = Transform3D(tilt_basis, Vector3.ZERO) * arena_transform
	ring_large.transform = Transform3D(tilt_basis, Vector3.ZERO) * ring_transform
	previous_basis = tilt_basis
	player.tilt_velocity = downhill * slide_speed * amount

func stop_mechanic() -> void:
	text_1.hide()
	text_2.hide()
	text_3.hide()
	if is_tilting:
		var pivot := arena_main.get_parent() as Node3D
		if player.is_on_floor() and not player.is_dead:
			player.global_position = pivot.to_global(previous_basis.inverse() * pivot.to_local(player.global_position))
		if not player.is_dead:
			player.can_move = restore_movement
	arena_main.transform = arena_transform
	ring_large.transform = ring_transform
	player.tilt_velocity = Vector3.ZERO
	player.velocity.x = 0.0
	player.velocity.z = 0.0
	previous_basis = Basis.IDENTITY
	is_tilting = false
	is_running = false
