class_name LobbyManager
extends Node

signal on_all_peers_ready()
signal on_self_peer_ready()

var ready_peer_ids: Array[int] = []
var is_lobby_closed: bool = false

func _ready() -> void:
    if is_multiplayer_authority():
        multiplayer.peer_disconnected.connect(_on_peer_disconnected)
    
    if multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
        on_all_peers_ready.emit.call_deferred()

func _input(event: InputEvent) -> void:
    if event.is_action_pressed("lobby_ready"):
        request_peer_ready.rpc_id(1)
        get_viewport().set_input_as_handled()

func close_lobby() -> void:
    is_lobby_closed = true

@rpc("authority", "call_local", "reliable")
func set_peer_ready(peer_id: int) -> void:
    if peer_id == multiplayer.get_unique_id():
        pass

@rpc("any_peer", "call_local", "reliable")
func request_peer_ready() -> void:
    if not is_multiplayer_authority() or is_lobby_closed:
        return

    var sender_id := multiplayer.get_remote_sender_id()
    if not ready_peer_ids.has(sender_id):
        ready_peer_ids.append(sender_id)
    try_all_peers_ready()

func try_all_peers_ready() -> void:
    if check_all_peers_ready():
        on_all_peers_ready.emit()

func check_all_peers_ready() -> bool:
    for peer_id in multiplayer.get_peers():
        if not ready_peer_ids.has(peer_id):
            return false
    if ready_peer_ids.has(1):
        return true
    return false
    
func _on_peer_disconnected(_peer_id: int) -> void:
    try_all_peers_ready()