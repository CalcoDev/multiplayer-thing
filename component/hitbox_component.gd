class_name HitboxComponent
extends Area2D

signal on_hit_hurtbox(hurtbox_component: HurtboxComponent)

@export var damage: int = 1

func register_hurtbox_hit(hurtbox_component: HurtboxComponent) -> void:
    on_hit_hurtbox.emit(hurtbox_component)