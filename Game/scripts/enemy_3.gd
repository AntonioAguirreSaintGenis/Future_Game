extends CharacterBody2D

enum States { IDLE, ATTACK, ATTACKING }
enum Types { FLYING, DEFAULT, SIDES }

@export var type = Types.SIDES

@onready var animated_sprite = $AnimatedSprite2D
@onready var target: CharacterBody2D = get_tree().current_scene.get_node("Player")
@onready var hurtbox = $Hurtbox
@onready var collision = $CollisionShape2D
@onready var timer = $Timer
@onready var timer2 = $Timer2
@onready var shot = "res://scenes/ennemies/enemy_3_shot.tscn"
@onready var detection: CollisionShape2D = $Detection/CollisionShape2D

var rng = RandomNumberGenerator.new()
var random_int
var state = States.IDLE
var health = 350
var damage = 100
var speed = 50
var timer_start
var direction
var can_be_hit = true
var agro = false
var start_state = States.ATTACK
var offset
var pos = Vector2i(-1, -1)
var room_cell = Vector2i(-1, -1)
var difficulty = 2
var id
var frozen
var push = 5

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")

func _ready():
	rng.randomize()
	direction = sign(target.global_position.x - global_position.x)
	offset = animated_sprite.offset.x
	animated_sprite.material = animated_sprite.material.duplicate()

func _physics_process(delta):
	if frozen:
		return
	if not is_on_floor():
		velocity.y += gravity * delta
	if animated_sprite.animation != "shoot1" and animated_sprite.animation != "shoot2":
		direction = sign(target.global_position.x - global_position.x)
	move_and_slide()

func _process(delta):
	if agro:
		animated_sprite.flip_h = direction > 0
		hurtbox.scale.x = -direction
		if direction < 0:
			animated_sprite.offset.x = offset
		else:
			animated_sprite.offset.x = -offset
		if state == States.IDLE:
			animated_sprite.play("idle")
			if not timer_start:
				timer.start(rng.randi_range(3, 4))
				timer_start = true
				await timer.timeout
				while frozen:
					await get_tree().physics_frame
				state = States.ATTACK
				timer_start = false
		elif state == States.ATTACK:
			attack()
			state = States.ATTACKING
	else:
		animated_sprite.play("idle")
		
func attack():
	direction = (target.global_position.x - global_position.x)
	direction = sign(direction)
	damage = 1
	animated_sprite.play("charge shot")
	if not timer_start:
		timer.start(3)
		timer_start = true
		await timer.timeout
		while frozen:
				await get_tree().physics_frame
		#create here
		var new_shot = load(shot).instantiate()
		add_child(new_shot)
		animated_sprite.play("wait shot")
		timer.start(rng.randi_range(1, 2))
		await timer.timeout
		while frozen:
				await get_tree().physics_frame
		animated_sprite.play("shoot1")
		timer.start(0.4)
		await timer.timeout
		while frozen:
				await get_tree().physics_frame
		new_shot.start_shot()
		animated_sprite.play("shoot2")
		timer.start(0.2)
		await timer.timeout
		while frozen:
				await get_tree().physics_frame
		timer_start = false
		state = States.IDLE
		if detection != null and detection.shape is CircleShape2D:
			var radius = detection.shape.radius * detection.global_scale.x
			if abs(target.global_position.x - detection.global_position.x) > radius:
				agro = false
		
func hitable():
	return can_be_hit

func take_damage(damage, direction):
	can_be_hit = false
	timer2.start(0.75)
	health -= damage
	if health <= 0:
		get_parent().delete_enemy(room_cell, id)
		queue_free()
	else:
		hit_flash_freeze(6, Vector2(push * direction, 0))

func _on_timer_2_timeout():
	can_be_hit = true

func set_pos(new_room_cell: Vector2i, tile_pos: Vector2i, new_id, room_size, layers):
	room_cell = new_room_cell
	pos = tile_pos
	id = new_id

func generate():
	var tilemap = get_parent()
	position = tilemap.map_to_local(pos)

func de_generate():
	queue_free()
	
func hit_flash_freeze(frames: int = 6, knockback: Vector2 = Vector2.ZERO):
	frozen = true
	animated_sprite.speed_scale = 0.0
	animated_sprite.material.set_shader_parameter("flash_amount", 1.0)
	var step = knockback / frames
	for i in frames:
		await get_tree().physics_frame
		move_and_collide(step)
	animated_sprite.material.set_shader_parameter("flash_amount", 0.0)
	animated_sprite.speed_scale = 1.0
	frozen = false
