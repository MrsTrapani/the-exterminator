extends CharacterBody3D

@export var max_health: float = 24000.0

@onready var animated_sprite_3d: AnimatedSprite3D = $AnimatedSprite3D
@onready var rotation_indicator: Sprite3D = $RotationIndicator
@onready var wing_strike: Node = get_node_or_null("../WingStrike")

var current_health: float
var is_dead: bool = false
var is_selected: bool = false
var can_be_selected: bool = false
var damage_flash_remaining: float = 0.0
var animation_remaining: float = 0.0
var normal_modulate: Color

func _ready() -> void:
	current_health = max_health
	normal_modulate = animated_sprite_3d.modulate
	rotation_indicator.hide()
	animated_sprite_3d.play("idle")
	SignalHub.boss_cast_started.connect(play_cast_anim)

func _process(delta: float) -> void:
	if damage_flash_remaining > 0.0:
		damage_flash_remaining = maxf(0.0, damage_flash_remaining - delta)
		if damage_flash_remaining == 0.0:
			animated_sprite_3d.modulate = normal_modulate
	if is_dead:
		return
	if animation_remaining > 0.0:
		animation_remaining = maxf(0.0, animation_remaining - delta)
		if animation_remaining == 0.0:
			animated_sprite_3d.play("idle")

func _input(event: InputEvent) -> void:
	if not is_dead and can_be_selected and event.is_action_pressed("lmb") and not get_tree().root.has_node("BattleFade"):
		is_selected = not is_selected
		rotation_indicator.visible = is_selected

func _on_selection_zone_mouse_entered() -> void:
	can_be_selected = true

func _on_selection_zone_mouse_exited() -> void:
	can_be_selected = false

func play_cast_anim(cast_name: String, duration: float) -> void:
	if is_dead:
		return
	if cast_name.contains("Wing Strike") and is_instance_valid(wing_strike):
		play_wing_anim(wing_strike.is_left, duration + 0.9)
		return
	animated_sprite_3d.play("cast")
	animation_remaining = duration

func play_wing_anim(is_left: bool, duration: float) -> void:
	if is_dead:
		return
	animated_sprite_3d.play("strike_left" if is_left else "strike_right")
	animation_remaining = duration

func take_damage(amount: float) -> void:
	if is_dead or amount <= 0.0:
		return
	current_health = maxf(0.0, current_health - amount)
	animated_sprite_3d.modulate = Color(1.0, 0.2, 0.2, normal_modulate.a)
	damage_flash_remaining = 0.2
	SignalHub.emit_boss_health_changed()
	if current_health == 0.0:
		is_dead = true
		is_selected = false
		rotation_indicator.hide()
		play_death_anim()
		SignalHub.emit_boss_died()

func play_death_anim() -> void:
	damage_flash_remaining = 0.0
	animated_sprite_3d.modulate = normal_modulate
	animated_sprite_3d.play("dead")

func play_reveal_fly() -> void:
	animated_sprite_3d.speed_scale = float(animated_sprite_3d.sprite_frames.get_frame_count("fly")) / animated_sprite_3d.sprite_frames.get_animation_speed("fly") / 2.0
	animated_sprite_3d.play("fly")

func finish_reveal_fly() -> void:
	animated_sprite_3d.speed_scale = 1.0
	if not is_dead:
		animated_sprite_3d.play("idle")
