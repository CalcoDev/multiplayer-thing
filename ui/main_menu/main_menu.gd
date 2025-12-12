extends Control

var main_scene := preload("uid://xge4aq1noyn2")
var multiplayer_scene := preload("uid://m0wu5i6cqscd")

@onready var singleplayer_button: Button = $"VBoxContainer/SingleplayerButton"
@onready var multiplayer_button: Button = $"VBoxContainer/MultiplayerButton"
@onready var quit_button: Button = $"VBoxContainer/QuitButton"

func _ready() -> void:
    singleplayer_button.pressed.connect(_on_singleplayer_button_pressed)
    multiplayer_button.pressed.connect(_on_multiplayer_button_pressed)
    quit_button.pressed.connect(_on_quit_button_pressed)

func _on_singleplayer_button_pressed() -> void:
    get_tree().change_scene_to_packed(main_scene)

func _on_multiplayer_button_pressed() -> void:
    get_tree().change_scene_to_packed(multiplayer_scene)

func _on_quit_button_pressed() -> void:
    get_tree().quit()