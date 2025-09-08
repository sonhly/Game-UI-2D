extends Node

const packets := preload("res://packets.gd")
const Character := preload("res://objects/character.gd")

@onready var _line_edit: LineEdit = $UI/LineEdit
@onready var _log: Log = $UI/Log
@onready var _world: Node2D = $World

var _players := {} # { int: Character }

func _ready() -> void:
	WS.connection_closed.connect(_on_ws_connection_closed)
	WS.packet_received.connect(_on_ws_packet_received)
	_line_edit.text_submitted.connect(_on_line_edit_text_submitted)

func _handle_chat_msg(sender_id: int, chat_msg: packets.ChatMessage) -> void:
	_log.chat("Client %d" % sender_id, chat_msg.get_msg())

func _handle_player_msg(sender_id:int, player_msg: packets.PlayerMessage) -> void:
	var character_id := player_msg.get_id()
	var character_name := player_msg.get_name()
	var x := player_msg.get_x()
	var y := player_msg.get_y()
	var direction := player_msg.get_direction()
	var speed := player_msg.get_speed()
	var current_map := player_msg.get_currentmap()
	var is_player := (character_id == GameManager.client_id)

	if not _players.has(character_id):
		# Spawn mới
		var character: Character = Character.instantiate(
			character_id, character_name, x, y, direction, speed, current_map, is_player
		)
		_world.add_child(character)
		_players[character_id] = character
	else:
		var character: Character = _players[character_id]

		# Với chính mình (owner): có thể server “chốt” lại pos → cập nhật trực tiếp
		if is_player:
			character.position = Vector2(x, y)
			# đồng bộ lại speed/direction nếu server gửi
			if "speed" in character:
				character.speed = speed
			if "direction" in character:
				character.direction = direction
		else:
			# Remote player: đẩy target để nội suy + animated ở trong character.gd
			if "net_target_pos" in character:
				character.net_target_pos = Vector2(x, y)
			else:
				# Fallback nếu chưa có trường net: đặt trực tiếp (tạm)
				character.position = Vector2(x, y)

			if "net_target_dir" in character:
				character.net_target_dir = direction
			elif "direction" in character:
				character.direction = direction

			if "net_target_speed" in character:
				character.net_target_speed = speed
			elif "speed" in character:
				character.speed = speed

func _on_line_edit_text_submitted(new_text: String) -> void:
	if new_text.strip_edges().is_empty():
		return
	var packet := packets.Packet.new()
	var chat_msg := packet.new_chat()
	chat_msg.set_msg(new_text)

	var err := WS.send(packet)
	if err != OK:
		_log.error("Error sending chat message: %s" % [str(err)])
	else:
		_log.chat("You", new_text)
	_line_edit.clear()

func _on_ws_connection_closed() -> void:
	_log.warning("Connection closed")

func _on_ws_packet_received(packet: packets.Packet) -> void:
	var sender_id := packet.get_sender_id()
	if packet.has_chat():
		_handle_chat_msg(sender_id, packet.get_chat())
		return
	if packet.has_player():
		_handle_player_msg(sender_id, packet.get_player())
