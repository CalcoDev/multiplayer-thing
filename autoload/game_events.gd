extends Node

signal on_enemy_died

func emit_enemy_died() -> void:
    on_enemy_died.emit()