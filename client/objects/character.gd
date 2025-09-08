extends CharacterBody2D

const Character:= preload("res://objects/Character.gd")
const Scene:= preload("res://objects/Character.tscn")
const packets := preload("res://packets.gd")

@onready var _nameplate: Label = $Nameplate
@onready var _collision_shape: CapsuleShape2D = $CollisionShape2D.shape
@onready var _anim: AnimatedSprite2D = $AnimatedSprite2D

var character_id: int
var character_name: String
var start_x: float
var start_y: float
var direction: float
var speed : float
var current_map: String
var is_player: bool

var last_dir := Vector2.DOWN

# --- Thêm biến net target cho remote player ---
var net_target_pos: Vector2 = Vector2.ZERO
var net_target_dir: float = 0.0
var net_target_speed: float = 0.0
var net_smooth := 10.0

static func instantiate(character_id: int, character_name: String,start_x: float,start_y: float,direction: float,speed : float,current_map: String, is_player: bool):
	var character := Scene.instantiate()
	character.character_id = character_id
	character.character_name = character_name
	character.start_x = start_x
	character.start_y = start_y
	character.direction = direction
	character.speed = speed
	character.current_map = current_map
	character.is_player = is_player
	return character

func _ready() -> void:
	position = Vector2(start_x, start_y)
	velocity = Vector2.ZERO
	_nameplate.text = character_name
	# có thể dùng direction để đặt last_dir nếu muốn; idle vẫn để IdleDown theo yêu cầu
	_play_idle(last_dir)

func _physics_process(delta: float) -> void:
	if is_player:
		# ===== LOCAL INPUT =====
		var x := int(Input.is_action_pressed("ui_right")) - int(Input.is_action_pressed("ui_left"))
		var y := int(Input.is_action_pressed("ui_down"))  - int(Input.is_action_pressed("ui_up"))
		var input_vec := Vector2(x, y)

		if input_vec == Vector2.ZERO:
			if velocity != Vector2.ZERO:
				velocity = Vector2.ZERO
				var p := packets.Packet.new()
				p.new_player_stop()
				WS.send(p)
			_play_idle(last_dir) # IdleDown như yêu cầu
		else:
			input_vec = input_vec.normalized()
			var desired_velocity := input_vec * speed

			var need_send := false
			if velocity == Vector2.ZERO:
				need_send = true
			elif abs(velocity.angle_to(desired_velocity)) > TAU / 15.0:
				need_send = true

			velocity = desired_velocity

			if need_send:
				var p2 := packets.Packet.new()
				var m := p2.new_player_direction()
				m.set_direction(velocity.angle())
				if m.has_method("set_speed"):
					m.set_speed(speed)
				WS.send(p2)

			last_dir = _primary_dir(input_vec)
			_play_walk(last_dir)

		self.velocity = velocity
		move_and_slide()

	else:
		# ===== REMOTE INTERPOLATION =====
		var moving := net_target_speed > 0.0

		if moving:
			var dir_vec := Vector2.RIGHT.rotated(net_target_dir)
			velocity = dir_vec * net_target_speed
			last_dir = _primary_dir(dir_vec)
			_play_walk(last_dir)
		else:
			velocity = Vector2.ZERO
			_play_idle(last_dir) # IdleDown như yêu cầu

		if net_target_pos != Vector2.ZERO:
			position = position.lerp(net_target_pos, clamp(net_smooth * delta, 0.0, 1.0))

		self.velocity = velocity
		move_and_slide()

func _primary_dir(v: Vector2) -> Vector2:
	if abs(v.x) > abs(v.y):
		return Vector2.RIGHT if v.x > 0.0 else Vector2.LEFT
	elif abs(v.y) > 0.0:
		return Vector2.DOWN if v.y > 0.0 else Vector2.UP
	return last_dir

func _play_walk(dir: Vector2) -> void:
	if dir == Vector2.RIGHT:
		_anim.play("WalkRight")
	elif dir == Vector2.LEFT:
		_anim.play("WalkLeft")
	elif dir == Vector2.UP:
		_anim.play("WalkUp")
	else:
		_anim.play("WalkDown")

func _play_idle(_dir: Vector2) -> void:
	# Theo yêu cầu: luôn IdleDown
	_anim.play("IdleDown")
