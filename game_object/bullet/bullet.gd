class_name Bullet
extends Node2D

const SPEED := 600

@onready var life_timer: Timer = $"LifeTimer"
@onready var hitbox_component: HitboxComponent = $"HitboxComponent"

var direction := Vector2.ZERO

@warning_ignore("shadowed_variable")
func start(direction: Vector2) -> void:
    self.direction = direction

func _ready() -> void:
    life_timer.timeout.connect(func():
        if is_multiplayer_authority():
            queue_free())
    
    hitbox_component.on_hit_hurtbox.connect(func(_hurtbox_component: HurtboxComponent):
        if is_multiplayer_authority():
            queue_free())

func _process(delta: float) -> void:
    global_position += direction * SPEED * delta
    rotation = direction.angle()

func register_collision() -> void:
    queue_free()