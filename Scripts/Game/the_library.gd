extends Node3D

@export var debug: bool = true
@export var debug_skills: Array[SkillResource]
@export var battle_ui: Control
@export var boss_intro_ui: Control
@export var opening_speech: String

@onready var decor: Node3D = $Arena/Decor
@onready var player: CharacterBody3D = $Player
@onready var aggro_range: Area3D = $AggroRange
@onready var tiltilation: Node3D = $Tiltilation
@onready var skill_handler: Node = $SkillHandler
@onready var battle_manager: Node = $BattleManager
@onready var boss: CharacterBody3D = $boss2
@onready var camera_3d: Camera3D = $Camera3D
@onready var animation_player: AnimationPlayer = $AnimationPlayer

var battle_started: bool = false

func _ready() -> void:
	MusicPlayer.play_library_music()
	if debug and GameState.skills.is_empty():
		GameState.skills = debug_skills.duplicate()
		GameState.skill_selected = GameState.skills.size()
	battle_ui.update_skillbar()
	SignalHub.player_died.connect(player_died)
	SignalHub.boss_died.connect(boss_died)
	if GameState.is_loading:
		player.can_move = false
		await SignalHub.battle_loading_finished
		player.can_move = true
	if not GameState.boss2_intro_seen:
		await play_cam_anim()
	battle_ui.show_boss_speech(opening_speech)

func play_cam_anim() -> void:
	player.can_move = false
	player.velocity = Vector3.ZERO
	player.stop_camera_rotation()
	battle_ui.hide()
	camera_3d.make_current()
	var duration := animation_player.get_animation("boss_anim").length
	animation_player.play("boss_anim")
	await boss_intro_ui.play_boss_info_anim(duration)
	if animation_player.is_playing():
		await animation_player.animation_finished
	boss.finish_reveal_fly()
	GameState.boss2_intro_seen = true
	await get_tree().create_timer(2.0).timeout
	player.camera.make_current()
	battle_ui.show()
	player.can_move = not get_tree().root.has_node("BattleFade")

func start_battle() -> void:
	if battle_started or player.is_dead or boss.is_dead or not player.can_move or GameState.is_loading:
		return
	battle_manager.start_battle()
	battle_started = battle_manager.battle_started

func stop_battle() -> void:
	battle_manager.stop_battle()
	battle_started = false
	battle_ui.battle_started = false
	skill_handler.stop_skills()
	battle_ui.stop_boss_cast()

func _on_death_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		body.take_damage(body.max_health)

func player_died() -> void:
	stop_battle()
	if get_tree().root.has_node("BattleFade"):
		return
	var fade := preload("res://Scripts/UI/battle_fade.gd").new()
	fade.name = "BattleFade"
	get_tree().root.add_child(fade)
	fade.reset_battle()

func boss_died() -> void:
	MusicPlayer.stop_bgm()
	MusicPlayer.stop_sfx2()
	GameState.boss_2_killed = true
	stop_battle()
	player.can_move = false
	player.velocity = Vector3.ZERO
	player.stop_camera_rotation()
	await battle_ui.show_boss_speech("This chapter... was supposed to last longer.")
	if player.is_dead or get_tree().root.has_node("BattleFade"):
		return
	var fade := preload("res://Scripts/UI/battle_fade.gd").new()
	fade.name = "BattleFade"
	get_tree().root.add_child(fade)
	fade.return_to_village(2.0)

func _on_aggro_range_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		start_battle()

func _physics_process(delta: float) -> void:
	if not battle_started and aggro_range.overlaps_body(player):
		start_battle()
	decor.rotation_degrees.y += (360.0 / 120) * delta
