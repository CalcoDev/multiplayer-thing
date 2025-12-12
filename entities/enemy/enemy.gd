extends CharacterBody2D

var impact_particles_scene := preload("uid://c2coog5e8wntw")
var ground_particles_scene := preload("uid://cc77v8vjoetcv")

@onready var target_acquisition_timer: Timer = $"TargetAcquisitionTimer"
@onready var attack_cooldown_timer: Timer = $"AttackCooldownTimer"
@onready var charge_attack_timer: Timer = $"ChargeAttackTimer"
@onready var health_component: HealthComponent = $"HealthComponent"
@onready var visuals: Node2D = $"Visuals"

@onready var hurtbox_component: HurtboxComponent = $"HurtboxComponent"
@onready var hitbox_collision_shape: CollisionShape2D = %"HitboxCollisionShape"

@onready var alert_sprite: Sprite2D = $"AlertSprite"

var target_position: Vector2
var state_machine := CallableStateMachine.new()

var default_collision_mask: int
var default_collision_layer: int

var alert_tween: Tween

var current_state: String:
    get:
        return state_machine.current_state
    set(value):
        var state := Callable.create(self, value)
        state_machine.change_state(state)

func _notification(what: int) -> void:
    if what == NOTIFICATION_SCENE_INSTANTIATED:
        state_machine.add_states(state_spawn, enter_state_spawn, Callable())
        state_machine.add_states(state_normal, enter_state_normal, Callable())
        state_machine.add_states(state_charge, enter_state_charge, exit_state_charge)
        state_machine.add_states(state_attack, enter_state_attack, exit_state_attack)

func _ready() -> void:
    default_collision_mask = collision_mask
    default_collision_layer = collision_layer
    hitbox_collision_shape.disabled = true

    if is_multiplayer_authority():
        state_machine.set_initial_state(state_spawn)
        health_component.on_died.connect(_on_health_component_died)
        hurtbox_component.on_hit_by_hitbox.connect(_on_hit_by_hitbox)
    
    alert_sprite.scale = Vector2.ZERO

func _process(_delta: float) -> void:
    state_machine.update()
    if is_multiplayer_authority():
        move_and_slide()


# spawn state
func enter_state_spawn() -> void:
    var tween := create_tween()
    tween.tween_property(visuals, "scale", Vector2.ONE, 0.4)\
        .from(Vector2.ZERO)\
        .set_ease(Tween.EASE_OUT)\
        .set_trans(Tween.TRANS_BACK)
    await tween.finished
    state_machine.change_state(state_normal)

func state_spawn() -> void:
    pass

# normal state
func enter_state_normal() -> void:
    acquire_target()
    target_acquisition_timer.start()

func state_normal() -> void:
    if is_multiplayer_authority():
        velocity = global_position.direction_to(target_position) * 100

        if target_acquisition_timer.is_stopped():
            acquire_target()
            target_acquisition_timer.start()

        if attack_cooldown_timer.is_stopped() and global_position.distance_to(target_position) < 150:
            state_machine.change_state(state_charge)

    flip()

# charge state
func enter_state_charge() -> void:
    if is_multiplayer_authority():
        acquire_target()
        charge_attack_timer.start()
    
    if alert_tween and alert_tween.is_valid():
        alert_tween.kill()
    alert_tween = create_tween()
    alert_tween.tween_property(alert_sprite, "scale", Vector2.ONE, 0.2)\
        .set_ease(Tween.EASE_OUT)\
        .set_trans(Tween.TransitionType.TRANS_BACK)

func state_charge() -> void:
    if is_multiplayer_authority():
        velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-15 * get_process_delta_time()))
        if charge_attack_timer.is_stopped():
            state_machine.change_state(state_attack)

func exit_state_charge() -> void:
    if alert_tween and alert_tween.is_valid():
        alert_tween.kill()
    alert_tween = create_tween()
    alert_tween.tween_property(alert_sprite, "scale", Vector2.ZERO, 0.2)\
        .set_ease(Tween.EASE_IN)\
        .set_trans(Tween.TransitionType.TRANS_BACK)

# attack state
func enter_state_attack() -> void:
    if is_multiplayer_authority():
        collision_layer = 1
        collision_mask = 1 << 0
        hitbox_collision_shape.disabled = false
        velocity = global_position.direction_to(target_position) * 400

func state_attack() -> void:
    if is_multiplayer_authority():
        velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-3 * get_process_delta_time()))
        if velocity.length() <25:
            state_machine.change_state(state_normal)
    
    flip()

func exit_state_attack() -> void:
    if is_multiplayer_authority():
        collision_layer = default_collision_layer
        collision_mask = default_collision_mask
        hitbox_collision_shape.disabled = true

        attack_cooldown_timer.start()


func flip() -> void:
    visuals.scale = Vector2.ONE if global_position.x < target_position.x else Vector2(-1, 1)

func acquire_target() -> void:
    var min_dist := 999999999999.0
    var min_player: Player
    for node: Player in get_tree().get_nodes_in_group(&"player"):
        var dist := node.global_position.distance_squared_to(global_position)
        if dist < min_dist:
            min_player = node
            min_dist = dist
    if min_player:
        target_position = min_player.global_position

@rpc("authority", "call_local", "unreliable")
func spawn_hit_particles() -> void:
    var hit_particles := impact_particles_scene.instantiate() as Node2D
    # TODO(calco): Figure out how to get the exact hit position lol
    hit_particles.z_index = 100
    hit_particles.global_position = hurtbox_component.global_position
    get_parent().add_child(hit_particles)

@rpc("authority", "call_local", "unreliable")
func spawn_death_particles() -> void:
    var ground_particles := ground_particles_scene.instantiate() as Node2D
    var fx_node := get_tree().get_first_node_in_group(&"arena_clip_mask")
    if fx_node:
        fx_node.add_child(ground_particles)
        ground_particles.global_position = global_position

func _on_health_component_died() -> void:
    GameEvents.emit_enemy_died()
    spawn_death_particles.rpc()
    queue_free()

func _on_hit_by_hitbox(_hitbox_component: HitboxComponent) -> void:
    spawn_hit_particles.rpc()