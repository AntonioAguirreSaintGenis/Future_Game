extends CharacterBody2D

enum States { IDLE, MOVE, ATTACK1, ATTACK2, CHOOSE_ATTACK }
enum Types { FLYING, DEFAULT, SIDES }

@export var type = Types.DEFAULT

@onready var animated_sprite = $AnimatedSprite2D
@onready var target: CharacterBody2D = get_parent().get_node("Player") 
@onready var hitbox1 = $Hitbox1
@onready var hitbox2 = $Hitbox2
@onready var hurtbox = $Hurtbox_enemy1
@onready var collision = $CollisionShape2D
@onready var timer2 = $Timer2
@onready var feet = $Feet
@onready var body = $Body

var rng = RandomNumberGenerator.new()
var random_int
var state = States.IDLE
var health = 300
var damage = 100
var speed = 50
var timer_start
var direction
var can_be_hit = true
var agro = false
var start_state = States.MOVE
var pos = Vector2i(-1, -1)
var room_cell = Vector2i(-1, -1)
var difficulty = 1
var id
var frozen = false
var push = 10

var gravity = ProjectSettings.get_setting("physics/2d/default_gravity")

func _ready():
	rng.randomize()
	random_int = rng.randi_range(1, 3)
	# each enemy gets its own material so they don't all flash together
	animated_sprite.material = animated_sprite.material.duplicate()
	
func _physics_process(delta):
	if frozen:
		return
	if not is_on_floor():
		velocity.y += gravity * delta
	direction = target.position.x - position.x
	if state == States.MOVE:
		if abs(direction) > 20:
			velocity.x = sign(direction) * speed
		else:
			state = States.CHOOSE_ATTACK
		if feet.is_colliding() and not body.is_colliding():
			velocity.y = -5
		else:
			if not is_on_floor():
				velocity.y += gravity * delta
		direction = sign(direction)
		animated_sprite.play("idle")
		animated_sprite.flip_h = direction > 0
		animated_sprite.offset.x = direction * 5
		hitbox1.scale.x = -direction
		hitbox2.scale.x = -direction
		feet.scale.x = -direction
		body.scale.x = -direction
	else:
		velocity.x = 0
		if state == States.CHOOSE_ATTACK:
			timer_start = false
			rng.randomize()
			random_int = rng.randi_range(1, 3)
			if random_int == 1:
				state = States.ATTACK2
			elif random_int > 1:
				state = States.ATTACK1
		elif state == States.ATTACK1:
			handle_attack(0.7, 0.5, "attack1", 2, 7, hitbox1)
		elif state == States.ATTACK2:
			handle_attack(0.7, 0.5, "attack2", 0, 15, hitbox2)
		else:
			animated_sprite.play("idle")
			
	move_and_slide()

#attack is an str wich has for value either attack1 or attack2
func handle_attack(time1, time2, attack, frame1, frame2, hitbox):
	var timer
	if animated_sprite.animation != attack:
		animated_sprite.play(attack)
	elif animated_sprite.frame ==  frame1 and not timer_start:
			timer_start = true
			animated_sprite.pause()
			timer = get_tree().create_timer(time1)
			await timer.timeout
			while frozen:
				await get_tree().physics_frame
			animated_sprite.frame += 1
			if attack == "attack2":
				hitbox2.hit(damage, direction)
				hitbox.collision_mask = 1 + 2
			else:
				hitbox1.hit(damage, direction)
			animated_sprite.play()
	elif animated_sprite.frame == frame2:
			animated_sprite.pause()
			timer = get_tree().create_timer(time2)
			await timer.timeout
			while frozen:
				await get_tree().physics_frame
			state = States.MOVE
			hitbox.collision_mask = 2	

func hitable():
	return can_be_hit

func take_damage(damage, direction):
	can_be_hit = false
	timer2.start(1)
	health -= damage
	if health <= 0:
		get_parent().delete_enemy(room_cell, id)
		queue_free()
	else:
		hit_flash_freeze(6, Vector2(push * direction, 0))

func _on_timer_2_timeout():
	can_be_hit = true

func _on_detection_body_entered(body):
	if body == target and agro == false:
		state = States.MOVE
		agro = true # Replace with function body.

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
