extends CanvasLayer

var fade_time: float = 0.6
var black: ColorRect

func _ready() -> void:
	layer = 100
	black = ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func reset_battle() -> void:
	var tween := create_tween()
	tween.tween_property(black, "color:a", 1.0, fade_time)
	await tween.finished
	var tree := get_tree()
	var result := tree.reload_current_scene()
	if result != OK:
		push_error("Could not reset battle: " + error_string(result))
		queue_free()
		return
	await tree.scene_changed
	var battle_ui: Control = tree.current_scene.get_node_or_null("BattleUI")
	var player: CharacterBody3D = tree.current_scene.get_node("Player")
	tween = create_tween()
	tween.tween_property(black, "color:a", 0.0, fade_time)
	await tween.finished
	var intro: Control = tree.current_scene.get_node_or_null("BossIntroUI")
	if not player.is_dead and (battle_ui == null or not battle_ui.tutorial.visible) and (intro == null or not intro.is_spinning):
		player.can_move = true
	queue_free()

func fade_out(duration: float = 0.6) -> void:
	var tween := create_tween()
	tween.tween_property(black, "color:a", 1.0, duration)
	await tween.finished

func fade_in(duration: float = 0.6) -> void:
	var tween := create_tween()
	tween.tween_property(black, "color:a", 0.0, duration)
	await tween.finished

func return_to_village(duration: float = 2.0) -> void:
	await fade_out(duration)
	var tree := get_tree()
	var result := tree.change_scene_to_file("res://_Scene/Test/test.tscn")
	if result != OK:
		push_error("Could not return to village: " + error_string(result))
		await fade_in(duration)
		queue_free()
		return
	await tree.scene_changed
	var player: CharacterBody3D = tree.current_scene.get_node("Player")
	player.can_move = false
	player.set_physics_process(false)
	await fade_in(duration)
	var intro: Control = tree.current_scene.get_node_or_null("BossIntroUI")
	player.can_move = intro == null or not intro.is_spinning
	player.set_physics_process(true)
	queue_free()
