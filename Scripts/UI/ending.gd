extends CanvasLayer

@export var dialogue: DialogueResource
@export var start_cue: String = "start"
@export var balloon_scene: PackedScene = preload("res://Assets/2D/UI/Speech/balloon.tscn")
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var title_button: Button = $TitleButton

var dialogue_balloon: Node

func _ready() -> void:
	title_button.hide()
	MusicPlayer.stop_bgm()
	start_dialogue.call_deferred()

func start_dialogue() -> void:
	if dialogue == null or is_instance_valid(dialogue_balloon):
		return
	dialogue_balloon = Engine.get_singleton("DialogueManager").show_dialogue_balloon_scene(balloon_scene, dialogue, start_cue, [self])
	dialogue_balloon.tree_exited.connect(finish_dialogue, CONNECT_ONE_SHOT)

func flash_red() -> void:
	animation_player.play("modulatered")

func finish_dialogue() -> void:
	dialogue_balloon = null
	animation_player.play("RESET")
	title_button.show()
	title_button.grab_focus()

func _on_title_button_pressed() -> void:
	get_tree().change_scene_to_file("res://_Scene/UI/title.tscn")

func _exit_tree() -> void:
	if is_instance_valid(dialogue_balloon):
		dialogue_balloon.queue_free()
