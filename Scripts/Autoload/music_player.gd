extends Node

@onready var bgm: AudioStreamPlayer = $BGM
@onready var sfx: AudioStreamPlayer = $SFX
@onready var sfx2: AudioStreamPlayer = $SFX2
@onready var footsteps: AudioStreamPlayer = $Footsteps

@export_group("BGM")
@export var main_music: AudioStream
@export var corrupted_music: AudioStream
@export var stage_music: AudioStream
@export var library_music: AudioStream

@export_group("SFX")
@export var ui_hover: AudioStream
@export var button_click: AudioStream
@export var dialogue_confirmed: AudioStream
@export var item_received: AudioStream
@export var clock_tick: AudioStream
@export var clock_chime: AudioStream
@export var explosion: AudioStream
@export var sword_swings: Array[AudioStream]
@export var grass_steps: Array[AudioStream]
@export var wood_steps: Array[AudioStream]

var last_explosion: int = -1000

func _ready() -> void:
	get_tree().node_added.connect(connect_button)

func connect_button(node: Node) -> void:
	if node is BaseButton:
		if not node.mouse_entered.is_connected(play_ui_hover):
			node.mouse_entered.connect(play_ui_hover)
		if not node.pressed.is_connected(play_button_click):
			node.pressed.connect(play_button_click)

func play_main_music() -> void:
	play_bgm(corrupted_music if GameState.boss_2_killed else main_music)

func play_stage_music() -> void:
	play_bgm(stage_music)

func play_library_music() -> void:
	play_bgm(library_music)

func play_bgm(music_file: AudioStream) -> void:
	if music_file == null:
		return
	bgm.stream = music_file
	bgm.play()

func stop_bgm() -> void:
	bgm.stop()

func play_ui_hover() -> void:
	play_sfx(ui_hover)

func play_button_click() -> void:
	play_sfx(button_click)

func play_dialogue_confirmed() -> void:
	play_sfx(dialogue_confirmed)

func play_item_received() -> void:
	play_sfx(item_received)

func play_sfx(sfx_file: AudioStream) -> void:
	if sfx_file == null:
		return
	sfx.stream = sfx_file
	sfx.play()

func stop_sfx() -> void:
	sfx.stop()
	sfx.stream = null

func play_sfx2(sfx_file: AudioStream) -> void:
	if sfx_file == null:
		return
	sfx2.stream = sfx_file
	sfx2.play()

func stop_sfx2() -> void:
	sfx2.stop()
	sfx2.stream = null

func play_sword_swing(is_heavy: bool = false) -> void:
	if sword_swings.is_empty():
		return
	play_sfx2(sword_swings.back() if is_heavy else sword_swings[randi_range(0, maxi(0, sword_swings.size() - 2))])

func play_clock_tick() -> void:
	play_sfx2(clock_tick)

func play_clock_chime() -> void:
	play_sfx2(clock_chime)

func play_explosion() -> void:
	var now := Time.get_ticks_msec()
	if now - last_explosion < 80:
		return
	last_explosion = now
	play_sfx2(explosion)

func play_footstep(on_wood: bool = false) -> void:
	var steps := wood_steps if on_wood else grass_steps
	if steps.is_empty():
		return
	footsteps.stream = steps.pick_random()
	footsteps.play()

func stop_footsteps() -> void:
	footsteps.stop()
