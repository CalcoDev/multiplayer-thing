extends Node

var player_scene := preload("uid://duto3uger1ur3")
var enemy_scene := preload("uid://b7g0udw0vd5cv")

var main_menu_scene := preload("uid://bo43rt5sx1ped")

@onready var multiplayer_spawner: MultiplayerSpawner = $"MultiplayerSpawner"
@onready var player_spawn_position: Marker2D = $"PlayerSpawnPosition"
@onready var enemy_manager: EnemyManager = $"EnemyManager"

@onready var game_ui: GameUI = $"GameUI"
@onready var pause_menu: PauseMenu = $"PauseMenu"

@onready var lobby_manager: LobbyManager = $"LobbyManager"

var player_dictionary: Dictionary[int, Player] = {}
var dead_peers: Array[int] = []

var player_name_dictionary: Dictionary[int, String] = {}

func _ready() -> void:
    multiplayer_spawner.spawn_function = func(data: Dictionary):
        var player := player_scene.instantiate() as Player
        player.name = str(data["peer_id"])
        player.input_multiplayer_authority = data["peer_id"]
        player.global_position = player_spawn_position.global_position
        player.set_display_name(data["display_name"])

        player.is_respawn = data["is_respawning"]

        if multiplayer.get_unique_id() == data["peer_id"]:
            game_ui.connect_player(player)

        if is_multiplayer_authority():
            player.on_died.connect(_on_player_died.bind(data["peer_id"]))

        player_dictionary[data["peer_id"]] = player
        return player

    peer_ready.rpc_id(1, MultiplayerConfig.display_name)
    multiplayer.server_disconnected.connect(_on_server_disconnected)

    if is_multiplayer_authority():
        enemy_manager.on_round_complete.connect(_on_round_completed)
        enemy_manager.on_game_completed.connect(_on_game_completed)
        multiplayer.peer_disconnected.connect(_on_peer_disconnected)

    pause_menu.on_quit_requested.connect(_on_quit_requested)

    lobby_manager.on_all_peers_ready.connect(_on_all_peers_ready)


func check_game_over() -> void:
    var game_over := true
    print("Checking game ofver: ", dead_peers)
    print("self: ", multiplayer.get_unique_id())
    for connected_peer_id in multiplayer.get_peers():
        if not dead_peers.has(connected_peer_id):
            game_over = false
            break
    if game_over and not multiplayer.get_unique_id() in dead_peers:
        game_over = false
    
    if game_over:
        end_game.call_deferred()

func end_game() -> void:
    get_tree().paused = false
    multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
    # TODO(calco): For some god forsaken reason godot doesn't like change_scene_to_packed in multiplayer????
    get_tree().change_scene_to_file("res://ui/main_menu/main_menu.tscn")

func respawn_dead_peers() -> void:
    for peer_id in dead_peers:
        if not multiplayer.get_peers().has(peer_id):
            continue
        multiplayer_spawner.spawn({
            "peer_id": peer_id,
            "display_name": player_name_dictionary[peer_id],
            "is_respawning": true,
        })
    dead_peers.clear()

func _on_game_completed() -> void:
    end_game()

@rpc("any_peer", "call_local", "reliable")
func peer_ready(display_name: String) -> void:
    var sender_id := multiplayer.get_remote_sender_id()
    player_name_dictionary[sender_id] = display_name
    multiplayer_spawner.spawn({
        "peer_id": sender_id,
        "display_name": display_name,
        "is_respawning": false,
    })
    enemy_manager.synchronize(sender_id)

func _on_player_died(peer_id: int) -> void:
    dead_peers.append(peer_id)
    check_game_over()

func _on_round_completed() -> void:
    respawn_dead_peers.call_deferred()

func _on_server_disconnected() -> void:
    end_game.call_deferred()

func _on_peer_disconnected(peer_id: int) -> void:
    if player_dictionary.has(peer_id):
        var player := player_dictionary[peer_id]
        if is_instance_valid(player):
            player_dictionary[peer_id].kill()
        player_dictionary.erase(peer_id)

func _on_quit_requested() -> void:
    end_game()

func _on_all_peers_ready() -> void:
    lobby_manager.close_lobby()
    enemy_manager.start()