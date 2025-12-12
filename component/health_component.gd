class_name HealthComponent
extends Node

signal on_died()
signal on_damaged()
signal on_health_changed(current_health: int, max_health: int)

@export var max_health: int = 1

var current_health: int:
    get:
        return _current_health
    set(value):
        _current_health = value
        on_health_changed.emit(_current_health, max_health)
var _current_health: int

func _ready() -> void:
    current_health = max_health

func damage(amount: int) -> void:
    current_health = clampi(current_health - amount, 0, max_health)
    on_damaged.emit()
    if current_health == 0:
        on_died.emit()

func get_percentage() -> float:
    if abs(max_health) < 0.0001:
        return 0.0
    return clampf(current_health as float / max_health as float, 0.0, 1.0)