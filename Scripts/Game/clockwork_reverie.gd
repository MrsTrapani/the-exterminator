extends Node3D

@export var debug: bool = false
@export var debug_skills: Array[SkillResource]
@export var battle_ui: Control
@export var boss_intro_ui: Control
@export var pause_ui: Control

@export var opening_speech: String

@onready var arena_bottom: Node3D = $Arena/Arena_Bottom
@onready var arena_decal: MeshInstance3D = $Arena/ArenaDecal
@onready var decor: Node3D = $Arena/Decor
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var camera_3d: Camera3D = $Camera3D
@onready var boss_cam: Camera3D = $BossCam
@onready var player: CharacterBody3D = $Player
@onready var battle_manager: Node = $BattleManager
@onready var boss: CharacterBody3D = $Boss1

var death_sequence_started: bool = false





func _ready() -> void:
	MusicPlayer.play_stage_music()
	SignalHub.boss_died.connect(play_death_sequence)
	pause_ui.hide()
	if debug and GameState.skills.is_empty():
		GameState.skills = debug_skills.duplicate()
		GameState.skill_selected = GameState.skills.size()
	battle_ui.update_skillbar()
	if GameState.is_loading:
		battle_ui.player.can_move = false
		await SignalHub.battle_loading_finished
		battle_ui.player.can_move = true
	if not GameState.boss1_intro_seen:
		player.can_move = false
		player.velocity = Vector3.ZERO
		player.stop_camera_rotation()
		camera_3d.make_current()
		battle_ui.hide()
		var duration := animation_player.get_animation("boss_intro").length
		animation_player.play("boss_intro")
		await boss_intro_ui.play_boss_info_anim(duration)
		if animation_player.is_playing():
			await animation_player.animation_finished
		battle_ui.show()
		player.camera.make_current()
		GameState.boss1_intro_seen = true
		player.can_move = not get_tree().root.has_node("BattleFade")
	if not GameState.boss_1_tutorial_seen:
		battle_ui.show_tutorial()
	if GameState.boss_1_tutorial_seen:
		battle_ui.show_boss_speech(opening_speech)

func _on_aggro_range_body_entered(body: Node3D) -> void:
	if body.is_in_group("player") and not battle_ui.battle_started:
		battle_ui.start_battle()


func _physics_process(delta: float) -> void:
	arena_bottom.rotation_degrees.y -= (360.0 / 20) * delta
	arena_decal.rotation_degrees.y -= (360.0 / 120) * delta
	decor.rotation_degrees.y += (360.0 / 120) * delta

func play_death_sequence() -> void:
	if death_sequence_started:
		return
	GameState.boss_1_killed = true
	death_sequence_started = true
	MusicPlayer.stop_bgm()
	MusicPlayer.stop_sfx2()
	player.can_move = false
	player.velocity = Vector3.ZERO
	player.stop_camera_rotation()
	player.set_physics_process(false)
	battle_manager.stop_battle()
	battle_ui.stop_boss_speech()
	var fade := preload("res://Scripts/UI/battle_fade.gd").new()
	fade.name = "BattleFade"
	get_tree().root.add_child(fade)
	await fade.fade_out()
	boss_cam.current = true
	await fade.fade_in()
	boss.play_death_anim()
	await battle_ui.show_boss_speech("Bested by such a tiny creature... How the mighty has fallen!")
	await battle_ui.show_boss_speech("Beware, spellblade... You are treading a dangerous path. Your end is nigh.")
	fade.return_to_village(2.0)
