class_name GameUI
extends CanvasLayer

@export var enemy_manager: EnemyManager

@onready var timer_label: Label = %"TimerLabel"
@onready var round_label: Label = %"RoundLabel"

@onready var player_dispaly_name_label: Label = %"PlayerDisplayName"
@onready var health_progress_bar: ProgressBar = %"HealthProgressBar"

func _ready() -> void:
    enemy_manager.on_round_changed.connect(_on_round_begin)

func _process(_delta: float) -> void:
    timer_label.text = str(ceili(enemy_manager.get_round_time_remaining()))

func connect_player(player: Player) -> void:
    await player.ready
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
        player_dispaly_name_label.text = "Player"
    else:
        player_dispaly_name_label.text = player._display_name
    player.health_component.on_health_changed.connect(_on_health_changed)
    _on_health_changed(player.health_component.current_health, player.health_component.max_health)

func _on_round_begin(round_number: int) -> void:
    round_label.text = "Round %s" % round_number

func _on_health_changed(current_health: int, max_health: int) -> void:
    if abs(max_health) < 0.00001:
        health_progress_bar.value = 0.0
    else:
        health_progress_bar.value = clampf(current_health as float / max_health as float, 0.0, 1.0)