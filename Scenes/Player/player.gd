extends CharacterBody2D

signal health_change # needs the amount to change
signal died
signal revived

# knockback
@export var knockback_strength: float = 2000.0
@export var knockback_duration: float = 0.2
var is_being_knocked_back: bool = false
var knockback_velocity: Vector2 = Vector2.ZERO

## cooldown between attacks
@export var attack_cooldown: float = 0.5
@onready var attack_cooldown_timer =  $timers/AttackCooldown
@export var damage: int = 1
var is_attacking = false
var can_attack = true

##dash
@export var dash_cooldown = 0.5
@onready var dash_cooldown_timer =  $timers/DashCooldown
@export var dash_speed = 2000
@export var dash_duration = 0.25
var dash_timer = dash_duration
var can_dash = true
var is_dashing = false
var dash_direction = Vector2.ZERO

#death
var is_dead = false
var can_revive = false
@export var revive_time = 3.0
@onready var revive_timer = $timers/ReviveTimer


#sound
@onready var audio_player = $AudioStreamPlayer2D
#region SFX files
@export var audio_stuff: Resource
var sound_attack_1 = preload("res://assets/SFX/player noises/attack_blub_voice.wav") 
var sound_attack_2 = preload("res://assets/SFX/player noises/attack_blub_voice_2.wav") 
var sound_attack_3 = preload("res://assets/SFX/player noises/attack_blub.wav")
var sound_attack_4 = preload("res://assets/SFX/player noises/attack_blub_2.wav")
var sound_attacks = [sound_attack_3, sound_attack_4]
var sound_steps = preload("res://assets/SFX/player noises/steps.wav")
var sound_died = preload("res://assets/SFX/player noises/died.wav")
var sound_hit = preload("res://assets/SFX/player noises/Autsch.wav")
var sound_joy = preload("res://assets/SFX/player noises/wahahuu.wav")
#endregion

##pitch float
@export var boss_pitch = 1.0



@export var max_health: int = 12
@onready var current_health: int = max_health
@export var invincible_time = 0.8
@export var speed: int = 250
@export_range(0.0, 1.0, 0.01) var attack_speed_down: float = 0.5


#animations
@onready var animations = $CharacterAni/AnimationPlayer
var stop_animations = false
#cardinal directions:
#region Direction Ranges
var E =		Vector2(-PI/8,		PI/8)
var NE =	Vector2(PI/8,		3*PI/8)
var N = 	Vector2(3*PI/8,		5*PI/8)
var NW=  	Vector2(5*PI/8,		7*PI/8)
var W = 	Vector2(7*PI/8,		-7*PI/8)  # wrapped across π
var SW = 	Vector2(-7*PI/8,	-5*PI/8)
var S = 	Vector2(-5*PI/8,	-3*PI/8)
var SE = 	Vector2(-3*PI/8,	-PI/8)


const EPS = 0.001

var ATTACK_RIGHT = Vector2(-PI/4 - EPS,  PI/4 + EPS)
var ATTACK_UP    = Vector2( PI/4 - EPS, 3*PI/4 + EPS)
var ATTACK_LEFT  = Vector2( 3*PI/4 - EPS, -3*PI/4 + EPS) # wrapped
var ATTACK_DOWN  = Vector2(-3*PI/4 - EPS, -PI/4 + EPS)

#endregion

#region inputs
@export var is_player_2 = false

var walk_left = "walk_left"
var walk_right = "walk_right"
var walk_up = "walk_up"
var walk_down = "walk_down"
var attack = "attack"
#endregion

@onready var hurtTimer = $timers/HurtTimer
@onready var hurtBox = $HurtBox
@export var knockback_power: int = 2505

@onready var character = $CharacterAni

var direction = "down"
var move_direction
var last_direction = Vector2(1, 1) #to see where we looked at last and attack in that position if we stand still




var isHurt = false


func _ready() -> void:
	if is_player_2:
		walk_left = "walk_left_2"
		walk_right = "walk_right_2"
		walk_up = "walk_up_2"
		walk_down = "walk_down_2"
		attack = "attack_2"
	animations.connect("animation_finished", _on_animation_done)
	QuestHud._on_player_health_change(current_health)
	revive_timer.wait_time = revive_time
	attack_cooldown_timer.wait_time = attack_cooldown
	dash_cooldown_timer.wait_time = dash_cooldown
	hurtTimer.wait_time = invincible_time



func handleInput():
	if is_dead:
		if Input.is_anything_pressed() && can_revive:#press any key to restart
			revive()
		velocity = Vector2.ZERO
		return
	move_direction = Input.get_vector(walk_left, walk_right, walk_up, walk_down)
	velocity = move_direction.normalized()*speed
	if can_dash && Input.is_action_just_pressed("dash"):
		is_dashing = true
	if can_attack:
		if Input.is_action_pressed(attack):
			play_audio(sound_attacks.pick_random())
			is_attacking = true
			can_attack = false
	if is_attacking:
		velocity *= attack_speed_down
	if is_dashing:
		can_attack = false


func handle_dash(delta):
	print("handle_dash")
	if dash_timer == dash_duration:
		dash_direction = move_direction
	if dash_timer > 0.0:
		velocity = move_direction * dash_speed
		dash_timer -= delta
	else:
		is_dashing = false
		can_attack = true
		dash_timer = dash_duration


func _physics_process(delta):
	# Apply knockback if active
	#TODO: get this out of the fucking physics process wtf is this shit holy moly
	if is_being_knocked_back:
		velocity = knockback_velocity
		move_and_slide()
		return  # Don't process normal movement during knockback
	handleInput()
	if is_dashing:
		handle_dash(delta)
	updateAnimation()
	move_and_slide()
	


#region hit death and knockback

func hurtByEnemy(enemy_body):
	if is_dashing: return
	knockback(enemy_body.global_position)# apply knockback
	if isHurt || is_dead: return
	play_audio(sound_hit)
	current_health -= 1
	QuestHud._on_player_health_change(current_health)
	isHurt = true
	
	
	if current_health <= 0:
		died_dead_4_sho()
		return
	
	hurtTimer.start()
	await hurtTimer.timeout
	isHurt = false

func knockback(enemy_position: Vector2):
	# Calculate direction away from enemy
	var knockback_direction = (global_position - enemy_position).normalized()
	
	# Apply knockback velocity
	knockback_velocity = knockback_direction * knockback_strength
	is_being_knocked_back = true
	
	# Smooth decay over time
	var tween = create_tween()
	tween.tween_property(self, "knockback_velocity", Vector2.ZERO, knockback_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func(): is_being_knocked_back = false)

func died_dead_4_sho():
	is_dead = true
	#$CollisionShape2D.disabled = true
	#$HurtBox/CollisionShape2D.disabled = true
	#$HurtBox.process_mode = Node.PROCESS_MODE_DISABLED
	play_audio(sound_died)
	died.emit()
	can_attack = false
	revive_timer.start()
	#animations.play("death") # wait for Kriiiis

func revive():
	revived.emit()
	current_health = max_health
	print(current_health, "max_health: ", max_health)
	QuestHud._on_player_health_change(current_health)
	#$CollisionShape2D.disabled = false
	#$HurtBox/CollisionShape2D.disabled = false
	#$HurtBox.process_mode = Node.PROCESS_MODE_PAUSABLE
	can_revive = false
	can_attack = true
	get_tree().change_scene_to_file("res://Scenes/house_inside.tscn")
	is_dead = false
#endregion

#region animation
func angle_in_range(angle: float, range: Vector2) -> bool:
	var a = wrapf(angle, -PI, PI)
	var a1 = wrapf(range.x, -PI, PI)
	var a2 = wrapf(range.y, -PI, PI)

	# Normal case (no wrap)
	if a1 <= a2:
		return a >= a1 and a <= a2

	# Wrapped case (example: 7π/8 → -7π/8)
	return a >= a1 or a <= a2




func updateAnimation():
	if stop_animations:
		return
	
	
	if is_dead:
		animations.play("death")
		return
	
	
	if isHurt:
		animations.play("death")
		
	
	if velocity.length() > 0 and !is_attacking:# update last_direction
		last_direction = velocity.normalized()

	
	#idle
	if velocity.length() == 0 && !is_attacking:
		if last_direction == Vector2(0,0): #did not walk yet
			character.scale.x = 1
			animations.play("idle_front")
		#if last_direction == Vector2(0,1): #down = front
		if angle_in_range(last_direction.angle(), N): #down = front
			character.scale.x = 1
			animations.play("idle_front")
		#if last_direction == Vector2(0,-1): #up = back
		if angle_in_range(last_direction.angle(), S):
			character.scale.x = 1
			animations.play("idle_back")
		#if last_direction == Vector2(-1,0): #left
		if angle_in_range(last_direction.angle(), W):
			character.scale.x = 1
			animations.play("idle_side")
		#if last_direction == Vector2(1,0): #right
		if angle_in_range(last_direction.angle(), E):
			character.scale.x = -1
			animations.play("idle_side")
		#if last_direction == Vector2(-1,-1): #left up
		if angle_in_range(last_direction.angle(), SW):
			character.scale.x = -1
			animations.play("idle_back_quarter")
		#if last_direction == Vector2(-1,1): #left down
		if angle_in_range(last_direction.angle(), NW):
			character.scale.x = 1
			animations.play("idle_front_quarter")
		#if last_direction == Vector2(1,-1): #right up
		if angle_in_range(last_direction.angle(), SE):
			character.scale.x = 1
			animations.play("idle_back_quarter")
		#if last_direction == Vector2(1,1): #right down
		if angle_in_range(last_direction.angle(), NE):
			character.scale.x = -1
			animations.play("idle_front_quarter")
		return
	#print(move_direction)
	
	
	#attacks
	if is_attacking: #first the attacks and return
		if angle_in_range(last_direction.angle(), ATTACK_LEFT): #left
			character.scale.x = 1
			animations.play("attack_side")
			return
		elif angle_in_range(last_direction.angle(), ATTACK_RIGHT): #right
			character.scale.x = -1
			animations.play("attack_side")
			return
		elif angle_in_range(last_direction.angle(), ATTACK_DOWN): #down
			character.scale.x = 1
			animations.play("attack_back")
			return
		elif angle_in_range(last_direction.angle(), ATTACK_UP): #up
			character.scale.x = 1
			animations.play("attack_front")
			return
		else:
			animations.play("attack_front")#down
			return
	
	#walking
	if velocity.length() > 0:
		# Use same range detection as idle
		if angle_in_range(last_direction.angle(), N):
			character.scale.x = 1
			animations.play("walk_front")
		elif angle_in_range(last_direction.angle(), S):
			character.scale.x = 1
			animations.play("walking_back")
		elif angle_in_range(last_direction.angle(), W):
			character.scale.x = 1
			animations.play("walk_side")
		elif angle_in_range(last_direction.angle(), E):
			character.scale.x = -1
			animations.play("walk_side")
		elif angle_in_range(last_direction.angle(), SW):
			character.scale.x = -1
			animations.play("walk_back_quarter")
		elif angle_in_range(last_direction.angle(), NW):
			character.scale.x = 1
			animations.play("walk_front_quarter")
		elif angle_in_range(last_direction.angle(), SE):
			character.scale.x = 1
			animations.play("walk_back_quarter")
		elif angle_in_range(last_direction.angle(), NE):
			character.scale.x = -1
			animations.play("walk_front_quarter")

#endregion

func play_audio(sound: AudioStream):
	#if boss or something idk:
	if audio_player.playing &&audio_player.stream != sound_died && sound == sound_died:
		# if sound_death is not playing, play it with highest priority, otherwise dont interrupt sounds
		audio_player.stream = sound
		audio_player.play()
	elif !audio_player.playing:
		audio_player.stream = sound
		audio_player.play()

 
#region signals

func _on_attack_cooldown_timeout() -> void:
	can_attack = true
	
func _on_hurt_box_area_entered(area: Area2D) -> void:
	print("an area enters the hurtbox")
	if area.name == "HitBox" or area.name == "BossHitBox" or area.name == "ProjectileArea": hurtByEnemy(area.get_parent())



func _on_revive_timer_timeout() -> void:
	can_revive = true


func _on_animation_done(anim_name: StringName) -> void:
	if anim_name == "death":
		stop_animations = true
	is_attacking = false
	attack_cooldown_timer.start()
	#$CharacterAni/Weapon/Brush.visible = false

func _on_dash_cooldown_timeout() -> void:
	can_dash = true


#endregion
