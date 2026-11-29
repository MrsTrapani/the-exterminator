extends Node

@export var battle_resource: BattleResource
@export var repeat_timeline: bool = false
@export var enrage_cast_time: float = 10.0

@export var spilledink_dialogue: String
@export var tiltilation_dialogue: String
@export var dragon_dialogue: String
@export var medusa_dialogue: String
@export var basilisk_dialogue: String
@export var onceuponatime_dialogue: String
@export var wingstrike_dialogue: String
@export var bookmarkslice_dialogue: String
@export var afterwords_dialogue: String
@export var onceuponawing_dialogue: String
@export var satisfyingend_dialogue: String

@onready var player: CharacterBody3D = $"../Player"
@onready var boss: CharacterBody3D = $"../boss2"
@onready var battle_ui: Control = $"../BattleUI"
@onready var tiltilation: Node3D = $"../Tiltilation"
@onready var once_upon_a_time: Node3D = $"../OnceUponATime"
@onready var wing_strike: Node3D = $"../WingStrike"
@onready var spilled_ink: Node3D = $"../SpilledInk"
@onready var bookmark_slice: Node3D = $"../BookmarkSlice"

var battle_started: bool = false
var has_started: bool = false
var is_busy: bool = false
var elapsed_time: float = 0.0
var next_mechanic: int = 0
var timeline: Array[Dictionary] = []
var run_number: int = 0

func _ready() -> void:
	SignalHub.player_died.connect(stop_battle)
	SignalHub.boss_died.connect(stop_battle)
	read_battle()

func read_battle() -> void:
	timeline.clear()
	if battle_resource == null:
		return
	for line in battle_resource.line:
		var parts := line.split(",")
		if parts.size() == 2 and parts[0].strip_edges().is_valid_float():
			timeline.append({"time": float(parts[0]), "mechanic": parts[1].strip_edges()})
	timeline.sort_custom(sort_by_time)

func sort_by_time(first: Dictionary, second: Dictionary) -> bool:
	return first.time < second.time

func start_battle() -> void:
	if has_started or player.is_dead or boss.is_dead or not player.can_move or GameState.is_loading:
		return
	has_started = true
	battle_started = true
	battle_ui.battle_started = true
	elapsed_time = 0.0
	next_mechanic = 0

func _process(delta: float) -> void:
	if not battle_started:
		return
	elapsed_time += delta
	if repeat_timeline and not is_busy and next_mechanic >= timeline.size() and not timeline.is_empty():
		elapsed_time = 0.0
		next_mechanic = 0
	if is_busy or next_mechanic >= timeline.size():
		return
	if elapsed_time >= timeline[next_mechanic].time:
		var mechanic_name: String = timeline[next_mechanic].mechanic
		next_mechanic += 1
		is_busy = true
		var current_run := run_number
		await play_mechanic(mechanic_name)
		if current_run == run_number:
			is_busy = false

func play_mechanic(mechanic_name: String, show_dialogue: bool = true) -> void:
	match mechanic_name:
		"SpilledInk":
			if show_dialogue:
				battle_ui.show_boss_speech(spilledink_dialogue)
			await spilled_ink.start_mechanic()
		"Tiltilation":
			if show_dialogue:
				battle_ui.show_boss_speech(tiltilation_dialogue)
			await tiltilation.start_mechanic()
		"Dragon":
			if show_dialogue:
				battle_ui.show_boss_speech(dragon_dialogue)
			await once_upon_a_time.start_mechanic(0)
		"Medusa":
			if show_dialogue:
				battle_ui.show_boss_speech(medusa_dialogue)
			await once_upon_a_time.start_mechanic(1)
		"Basilisk":
			if show_dialogue:
				battle_ui.show_boss_speech(basilisk_dialogue)
			await once_upon_a_time.start_mechanic(2)
		"OnceUponATime":
			if show_dialogue:
				battle_ui.show_boss_speech(onceuponatime_dialogue)
			await once_upon_a_time.start_mechanic()
		"WingStrike":
			if show_dialogue:
				battle_ui.show_boss_speech(wingstrike_dialogue)
			await wing_strike.start_mechanic()
		"BookmarkSlice":
			if show_dialogue:
				battle_ui.show_boss_speech(bookmarkslice_dialogue)
			await bookmark_slice.start_mechanic()
		"Afterwords":
			if show_dialogue:
				battle_ui.show_boss_speech(afterwords_dialogue)
			var current_run := run_number
			SignalHub.emit_boss_cast_started("Afterwords", enrage_cast_time)
			await get_tree().create_timer(enrage_cast_time, false).timeout
			if current_run == run_number and battle_started and not boss.is_dead and not player.is_dead:
				player.take_damage(player.max_health)
		"OnceUponAWingStrike":
			if show_dialogue:
				battle_ui.show_boss_speech(onceuponawing_dialogue)
			wing_strike.prepare()
			await once_upon_a_time.start_mechanic(-1, -1, true)
			if battle_started:
				await wing_strike.resolve_mechanic()
		"ASatisfyingEnd":
			if show_dialogue:
				battle_ui.show_boss_speech(satisfyingend_dialogue)
			for part in ["SpilledInk", "OnceUponATime", "Tiltilation", "WingStrike"]:
				if not battle_started:
					return
				await play_mechanic(part, false)

func stop_battle() -> void:
	run_number += 1
	battle_started = false
	is_busy = false
	tiltilation.stop_mechanic()
	once_upon_a_time.stop_mechanic()
	wing_strike.stop_mechanic()
	spilled_ink.stop_mechanic()
	bookmark_slice.stop_mechanic()
	battle_ui.battle_started = false
	battle_ui.stop_boss_cast()
