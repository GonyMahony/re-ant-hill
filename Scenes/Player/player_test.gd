extends CharacterBody2D

signal health_change

## cooldown between attacks
@export var attack_cooldown: float = 0.5
@export var attack_duration: float = 0.5
@onready var attack_duration_timer =  $timers/AttackDuration
@onready var attack_cooldown_timer =  $timers/AttackCooldown
var is_attacking = false
var can_attack = true



@export var max_health: int = 6
@onready var current_health: int = max_health * 2
@export var speed: int = 250
@export_range(0.0, 1.0, 0.01) var attack_speed_down: float = 0.5

@onready var animations = $AnimationPlayer
#@onready var effects_animations = $Effects
@onready var hurtTimer = $timers/HurtTimer
@onready var hurtBox = $HurtBox
@export var knockback_power: int = 500


var direction = "down"
var isHurt = false


func _ready() -> void:
	attack_duration_timer.wait_time = attack_duration
	attack_cooldown_timer.wait_time = attack_cooldown


func handleInput():
	var move_direction = Input.get_vector("walk_left", "walk_right", "walk_up", "walk_down")
	velocity = move_direction.normalized()*speed
	if can_attack:
		if Input.is_action_pressed("attack"):
			attack_duration_timer.start()
			is_attacking = true
			can_attack = false
	if is_attacking:
		velocity *= attack_speed_down
		print(velocity)


func _physics_process(delta):
	handleInput()
	
	updateAnimation()
	move_and_slide()
	
	#for i in get_slide_collision_count():
		#var coll = get_slide_collision(i).get_collider()
		#if coll.is_in_group("Enemies") and not isHurt:
			#print("Player hit by enemy:", coll.name)
			#hurtByEnemy(coll)


func hurtByEnemy(enemy_body):
	if isHurt: return
	current_health -= 1
	print("Player hit! Current health:", current_health)
	if current_health <= 0:
		current_health = max_health * 2
	health_change.emit(current_health)
	isHurt = true
	knockback(enemy_body.velocity)
	hurtTimer.start()
	await hurtTimer.timeout
	isHurt = false

#func hurtByEnemy(area):
	#if isHurt: return
	#current_health -= 1
	#print("Player hit! Current health:", current_health)
	#if current_health <= 0:
		#current_health = max_health
	#health_change.emit(current_health)
	#isHurt = true
	#knockback(area.get_parent().velocity)
	##effects_animations.play("hurtBlink")
	#hurtTimer.start()
	#await hurtTimer.timeout
	##effects_animations.play("RESET")
	#isHurt = false


func knockback(enemy_velocity: Vector2):
	var knockback_direction = (enemy_velocity - velocity).normalized() * knockback_power
	velocity = knockback_direction
	move_and_slide() 


func updateAnimation():
	if velocity.length() == 0 && !is_attacking:
		if animations.is_playing(): animations.play("idle")
		return
	if velocity.x < 0: direction = "left"
	elif velocity.x > 0: direction = "right"
	elif velocity.y < 0: direction = "up"
	elif velocity.y > 0: direction = "down"
	

	if is_attacking: animations.play("attack_" + direction)
	else: animations.play("walk_" + direction)


func _on_attack_duration_timeout() -> void:
		is_attacking = false
		attack_cooldown_timer.start()


func _on_attack_cooldown_timeout() -> void:
	can_attack = true
	
	
