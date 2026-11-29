extends Node3D

@export var loadout_ui: Control
@onready var directional_light: DirectionalLight3D = $DirectionalLight3D
@onready var player: CharacterBody3D = $Player
@onready var camera_3d: Camera3D = $Camera3D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var boss_intro_ui: Control = $BossIntroUI
@onready var ui: Control = $UI
var is_leaving: bool = false

func _ready() -> void:
	MusicPlayer.play_main_music()
	if GameState.boss_2_killed:
		directional_light.rotation_degrees.x = 0.0
		directional_light.light_color = Color(1.0, 0.8, 0.8)
	elif GameState.boss_1_killed:
		directional_light.rotation_degrees.x = -20.0
	directional_light.shadow_enabled = true
	loadout_ui.hide()
	SignalHub.loadout_requested.connect(show_loadout)
	SignalHub.loadout_confirmed.connect(enter_battle)
	if not GameState.village_intro_seen:
		await play_cam_anim()

func enter_battle() -> void:
	if is_leaving:
		return
	is_leaving = true
	var result := get_tree().change_scene_to_file("res://_Scene/UI/battle_loading.tscn")
	if result != OK:
		is_leaving = false
		loadout_ui.update_button()

func show_loadout(is_opening: bool) -> void:
	if is_opening:
		loadout_ui.show()
		loadout_ui.unfurl_loadout()
	if not is_opening:
		loadout_ui.hide()
		loadout_ui.close_loadout()

func play_cam_anim() -> void:
	player.can_move = false
	player.velocity = Vector3.ZERO
	player.stop_camera_rotation()
	ui.hide()
	camera_3d.make_current()
	var duration := animation_player.get_animation("camera_pan").length
	animation_player.play("camera_pan")
	await boss_intro_ui.play_boss_info_anim(duration)
	if animation_player.is_playing():
		await animation_player.animation_finished
	GameState.village_intro_seen = true
	player.camera.make_current()
	ui.show()
	player.can_move = not get_tree().root.has_node("BattleFade")
