extends Node3D

@onready var decor: Node3D = $Arena/Decor
@onready var player: CharacterBody3D = $Player
@onready var aggro_range: Area3D = $AggroRange

var battle_started: bool = false
var can_melee: bool = false
var can_ranged: bool = false

func _ready() -> void:
	SignalHub.player_died.connect(player_died)

func start_battle() -> void:
	if battle_started or player.is_dead or not player.can_move or GameState.is_loading:
		return
	battle_started = true

func stop_battle() -> void:
	battle_started = false
	can_melee = false
	can_ranged = false
	player.stop_melee_effect()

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

func _on_aggro_range_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		start_battle()

func _on_melee_zone_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		can_melee = true

func _on_melee_zone_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		can_melee = false

func _on_range_zone_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		can_ranged = true

func _on_range_zone_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		can_ranged = false

func _physics_process(delta: float) -> void:
	if not battle_started and aggro_range.overlaps_body(player):
		start_battle()
	decor.rotation_degrees.y += (360.0 / 120) * delta
