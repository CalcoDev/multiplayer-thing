class_name HurtboxComponent
extends Area2D

signal on_hit_by_hitbox(hitbox_component: HitboxComponent)

@export var health_component: HealthComponent

func _ready() -> void:
    area_entered.connect(_on_area_entered)

func _on_area_entered(other: Area2D) -> void:
    if other is not HitboxComponent:
        return

    var hitbox_component := other as HitboxComponent
    health_component.damage(hitbox_component.damage)
    hitbox_component.register_hurtbox_hit(self)
    on_hit_by_hitbox.emit(hitbox_component)