extends Control

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var proceed_button: TextureButton = $ProceedButton

func _ready() -> void:
	MusicPlayer.play_main_music()
	sprite.play("Idle_B")


func _on_proceed_button_pressed() -> void:
	if proceed_button.disabled:
		return
	proceed_button.disabled = true
	var result := get_tree().change_scene_to_file("res://_Scene/Test/test.tscn")
	if result != OK:
		proceed_button.disabled = false
		push_error("Could not open village: " + error_string(result))
