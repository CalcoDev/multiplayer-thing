class_name EnemyManager
extends Node

signal on_game_completed()
signal on_round_changed(round_number: int)

signal on_round_complete()

const ROUND_BASE_TIME := 4
const ROUND_GROWTH := 5
const BASE_ENEMY_SPAWN_TIME := 2.0
const ENEMY_SPAWN_TIME_GROWTH := -0.15

const MAX_ROUNDS := 10

@export var enemy_scene: PackedScene
@export var enemy_spawn_root: Node

@onready var spawn_interval_timer: Timer = $"SpawnIntervalTimer"
@onready var spawn_rect: ReferenceRect = $"../SpawnRect"

@onready var round_timer: Timer = $"RoundTimer"

var _round_count := 0
var round_count:
    get:
        return _round_count
    set(value):
        _round_count = value
        on_round_changed.emit(_round_count)

var spawned_enemies := 0

func _ready() -> void:
    spawn_interval_timer.timeout.connect(_on_spawn_interval_timeout)
    round_timer.timeout.connect(_on_round_timer_timeout)

    GameEvents.on_enemy_died.connect(_on_enemy_died)

func start() -> void:
    if is_multiplayer_authority():
        begin_round()

func synchronize(to_peer_id: int = -1) -> void:
    if not is_multiplayer_authority():
        return
    
    var data := {
        "round_timer_is_running": not round_timer.is_stopped(),
        "round_timer_time_left": round_timer.time_left,
        "round_count": round_count
    }

    on_round_changed.emit(round_count)
    if to_peer_id > -1 and to_peer_id != 1:
        _synchronize.rpc_id(to_peer_id, data)
    else:
        _synchronize.rpc(data)

@rpc("authority", "call_remote", "reliable")
func _synchronize(data: Dictionary) -> void:
    round_timer.wait_time = max(0.001, data["round_timer_time_left"])
    if data["round_timer_is_running"]:
        round_timer.start()
    round_count = data["round_count"]

func begin_round() -> void:
    round_count += 1
    round_timer.wait_time = ROUND_BASE_TIME + (round_count - 1) * ROUND_GROWTH
    round_timer.start()

    spawn_interval_timer.wait_time = BASE_ENEMY_SPAWN_TIME + (round_count - 1) * ENEMY_SPAWN_TIME_GROWTH
    spawn_interval_timer.start()

    synchronize()

func check_round_completed() -> void:
    if not round_timer.is_stopped():
        return
    
    if spawned_enemies == 0:
        if is_multiplayer_authority():
            print("round complete")
            on_round_complete.emit()
            
            if round_count == MAX_ROUNDS:
                game_complete()

            begin_round()
        return

func game_complete() -> void:
    await get_tree().create_timer(2.0).timeout
    on_game_completed.emit()

func get_random_spawn_pos() -> Vector2:
    var x := randi_range(0, roundi(spawn_rect.size.x))
    var y := randi_range(0, roundi(spawn_rect.size.y))
    return spawn_rect.position + Vector2(x, y)

func spawn_enemy() -> void:
    var enemy := enemy_scene.instantiate() as Node2D
    enemy.global_position = get_random_spawn_pos()
    enemy_spawn_root.add_child(enemy, true)
    spawned_enemies += 1

func get_round_time_remaining() -> float:
    return round_timer.time_left

func _on_spawn_interval_timeout() -> void:
    if not is_multiplayer_authority():
        return
    spawn_enemy()
    spawn_interval_timer.start()

func _on_round_timer_timeout() -> void:
    if is_multiplayer_authority():
        spawn_interval_timer.stop()
        check_round_completed()
        print("round over")

func _on_enemy_died() -> void:
    spawned_enemies -= 1
    check_round_completed()