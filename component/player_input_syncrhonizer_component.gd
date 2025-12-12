class_name PlayerInputMultiplayerSynchronizer
extends MultiplayerSynchronizer

@export var aim_root: Node2D

var move_vec := Vector2.ZERO
var aim_vec := Vector2.RIGHT
var is_attack_pressed := false

func _process(_delta: float) -> void:
    if is_multiplayer_authority():
        _gather_input()

func _gather_input() -> void:
    move_vec = Input.get_vector("move_left", "move_right", "move_up", "move_down")
    aim_vec = aim_root.global_position.direction_to(aim_root.get_global_mouse_position())
    is_attack_pressed = Input.is_action_pressed("attack")