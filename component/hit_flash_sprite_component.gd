extends Sprite2D

@export var flash_duration: float = 0.15
@export var health_component: HealthComponent

func _ready() -> void:
    health_component.on_damaged.connect(_on_damaged)

var shader_tween: Tween

@rpc("authority", "call_local", "unreliable")
func play_flash() -> void:
    if shader_tween and shader_tween.is_valid():
        shader_tween.kill()

    shader_tween = create_tween()
    shader_tween.tween_property(material, "shader_parameter/u_percent", 0, flash_duration)\
        .from(1)\
        .set_trans(Tween.TRANS_QUINT)\
        .set_ease(Tween.EASE_IN)

func _on_damaged() -> void:
    if is_multiplayer_authority():
        play_flash.rpc()