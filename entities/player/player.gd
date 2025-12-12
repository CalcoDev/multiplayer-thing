class_name Player
extends CharacterBody2D

signal on_died

@onready var player_input_sync: PlayerInputMultiplayerSynchronizer = $"PlayerInputSyncrhonizerComponent"
@onready var weapon_root: Node2D = $"Visuals/WeaponRoot"
@onready var fire_rate_timer: Timer = $"FireRateTimer"
@onready var health_component: HealthComponent = $"HealthComponent"
@onready var visuals: Node2D = $"Visuals"
@onready var animation_player: AnimationPlayer = $"AnimationPlayer"
@onready var barrel_position: Marker2D = %"BarrelPosition"

var bullet_scene := preload("uid://5mg2gwb6rsgm")
var muzzle_flash_scene := preload("uid://b20gk0dqvghnk")

var input_multiplayer_authority: int

var is_respawn: bool
var is_dying: bool

@onready var display_name_label: Label = $"DisplayNameLabel"
var _display_name: String

@export_group("Movement")
@export var max_speed: float = 200.0
@export var acceleration: float = 800.0 * 2.0
@export var deceleration: float = 600.0 * 2.0
@export var turn_speed: float = 900.0 * 2.0

func _ready() -> void:
    if is_respawn:
        health_component.current_health = 1

    player_input_sync.set_multiplayer_authority(input_multiplayer_authority)

    display_name_label.text = _display_name
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer or player_input_sync.is_multiplayer_authority():
        display_name_label.visible = false

    is_dying = false
    health_component.on_died.connect(_on_died)
        
func try_fire() -> void:
    if not fire_rate_timer.is_stopped():
        return

    var bullet := bullet_scene.instantiate() as Bullet
    bullet.global_position = barrel_position.global_position
    bullet.start(player_input_sync.aim_vec)
    get_parent().add_child(bullet, true)

    fire_rate_timer.start()

    KCamera.get_active(self).shake_noise(5.0, 2.0, 0.15, true, Camera2D.Camera2DProcessCallback.CAMERA2D_PROCESS_IDLE)

    play_fire_effect.rpc()

func update_aim_direction() -> void:
    var aim_position := weapon_root.global_position + player_input_sync.aim_vec
    visuals.scale = Vector2.ONE if player_input_sync.aim_vec.x >= 0.0 else Vector2(-1, 1)
    weapon_root.look_at(aim_position)

func _process(_delta: float) -> void:
    update_aim_direction()

    if is_multiplayer_authority():
        if is_dying:
            # TODO(calco): do this ror style, show screen to make it seamless lmfao
            global_position = Vector2.RIGHT * 1000
            return

        if player_input_sync.is_attack_pressed:
            try_fire()


func set_display_name(display_name: String) -> void:
    # display_name_label.text = display_name
    _display_name = display_name

var _prev_inp := Vector2.ZERO
func _physics_process(delta: float) -> void:
    if not is_multiplayer_authority():
        return
    var inp := player_input_sync.move_vec
    var body := self

    if not (abs(_prev_inp.x) > 0.0 and abs(_prev_inp.y) > 0.0) and abs(inp.x) > 0.0 and abs(inp.y) > 0.0:
        body.global_position = body.global_position.round()
    if inp.length_squared() > 0.0:
        var curr_dir := body.velocity.normalized()
        var target_dir := inp.normalized()
        var dot := curr_dir.dot(target_dir)
        if abs(dot) < 0.0:
            body.velocity = body.velocity.move_toward(Vector2.ZERO, turn_speed * delta)
        else:
            body.velocity = body.velocity.move_toward(target_dir * max_speed, acceleration * delta)
    else:
        body.velocity = body.velocity.move_toward(Vector2.ZERO, deceleration * delta)
    move_and_slide()

    _prev_inp = inp

@rpc("authority", "call_local", "unreliable")
func play_fire_effect() -> void:
    if animation_player.is_playing():
        animation_player.stop()
    animation_player.play("fire")

    var muzzle_flash := muzzle_flash_scene.instantiate() as Node2D
    muzzle_flash.global_position = barrel_position.global_position
    muzzle_flash.global_rotation = barrel_position.global_rotation
    get_parent().add_child(muzzle_flash)

func kill() -> void:
    if not is_multiplayer_authority():
        push_error("Cannot call kill on non-server client!")
        return

    if not is_multiplayer_authority():
        return
    _kill.rpc()
    await get_tree().create_timer(0.5).timeout

    on_died.emit()
    queue_free.call_deferred()
    

@rpc("authority", "call_local", "reliable")
func _kill() -> void:
    is_dying = true
    player_input_sync.public_visibility = false

func _on_died() -> void:
    kill()