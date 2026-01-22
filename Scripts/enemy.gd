extends CharacterBody2D

signal aggro
# Index of Overlay this enemy is protecting
var overlay_index: int

# Basic Movement
var basic_speed = 50.0
var direction: Vector2 = Vector2.ZERO
var time_until_direction_change: float = 0.0

# Variables related to combat
var health: int
## The number of hitpoints on an enemy
@export var max_health: int = 2
var is_chasing: bool = false
var chasing_speed: float = 180.0
var target: CharacterBody2D = null

# Dashing
var dash_destination: Vector2 = Vector2.ZERO
## How close an enemy needs to get before initiating a dash.
@export var distance_to_start_dash: float = 450.0
## How far enemies dash.
@export var dash_range: float = 650.0
## How fast are enemies while dashing
@export var dash_speed: float = 700.0
## How long an enemy charges before dashing.
@export var dash_preparation_time: float = 0.4
## How long an enemy has to wait before dashing again
@export var dash_cooldown_time: float = 1.5
var is_preparing_dash: bool = false
var remaining_preparation_time: float
var is_dashing: bool = false
var is_waiting_after_dash: bool = false
var remaining_wait_after_dash_time: float
var moved_after_waiting: bool # Necessary for enemies to move a bit before dashing again
## How long enemies move before trying to dash again
@export var move_while_waiting_time: float = 0.5

# Randomize how often direction changes (in seconds)
## Minimum time before random direction changes.
@export var min_direction_change_time: float = 2.0
## Maximum time before random direction changes.
@export var max_direction_change_time: float = 5.0


#Sound
@onready var audio_player = $AudioStreamPlayer2D
var sound_death = preload("res://assets/SFX/monster_death.wav") 
var sound_attack = preload("res://assets/SFX/monster_noise_1.wav")
var sound_hit = preload("res://assets/SFX/monster_noise_2.wav")
var sound_shoot = preload("res://assets/SFX/monster_shot.wav")
##pitch float
@export var boss_pitch = 1.0

#animation
@onready var enemy_ani = $EnemyAni/AnimationPlayer

#death
var is_dead = false
@onready var death_timer = $death_timer




func _ready() -> void:
	health = max_health
	choose_new_direction()
	death_timer.wait_time = sound_death.get_length() * 0.5
	enemy_ani.connect("animation_finished", _on_animation_done)

func choose_new_direction():
	# Pick a random direction
	direction = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
	
	# Set a random time until next direction change
	time_until_direction_change = randf_range(min_direction_change_time, max_direction_change_time)


func _physics_process(delta: float) -> void:
	update_animation()
	behavior(delta)

func behavior(delta: float):
	if is_dead: return
	
	if is_chasing == false:
		# Count down the timer
		time_until_direction_change -= delta
		
		# Change direction when timer runs out
		if time_until_direction_change <= 0:
			choose_new_direction()
		
		# Move in the current directi2on
		velocity = direction * basic_speed
		move_and_slide()
		
		# Change direction if running into a wall
		if get_slide_collision_count() > 0:
			var collider = get_slide_collision(0).get_collider()
			
			#print("Enemy: Hit ", collider, " - changing direction")
			choose_new_direction()
	
	else:
		if is_preparing_dash:
			#play attack sound
			play_audio(sound_attack)
			# Wait out charging timer, then dash.
			velocity = Vector2.ZERO
			if remaining_preparation_time > 0:
				remaining_preparation_time -= delta
			else:
				is_preparing_dash = false
				is_dashing = true
				#print("An enemy is dashing!")
		
		elif is_dashing:
			# Dash logic
			if (dash_destination - position).length() > dash_speed * 0.1: # stop close to dash destination, but does not have to be exact.
				velocity = (dash_destination - position).normalized() * dash_speed
				move_and_slide()
				
				if get_slide_collision_count() > 0: # Stop dash when hitting a wall/the target/another enemy
					is_dashing = false
					is_waiting_after_dash = true
					velocity = Vector2.ZERO # stop movement after dashing
					
					# Scenario detection for possible special events later
					var collider = get_slide_collision(0).get_collider()
					#if collider == target:
						#print("An enemy hit the target and finished their dash.")
					#elif collider.get_script() == get_script():
						#print("An enemy hit another enemy and finished their dash.")
					#else:
						#print("An enemy hit the environment and finished their dash.")
			else:
				is_dashing = false
				is_waiting_after_dash = true
				velocity = Vector2.ZERO # stop movement after dashing
				#print("An enemy finished their dash.")
		
		elif is_waiting_after_dash:
			# Cooldown after dashing
			if remaining_wait_after_dash_time > 0.0:
				remaining_wait_after_dash_time -= delta
				
				# Small movement before dashing again to provide unpredictability
				if remaining_wait_after_dash_time < move_while_waiting_time:
					if moved_after_waiting == false:
						moved_after_waiting = true
						#print("An enemy started moving again.")
						velocity = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized() * chasing_speed
					move_and_slide()
				
			else:
				is_waiting_after_dash = false
				#print("An enemy is ready to dash again.")
		
		else:
			# If far away from player, walk towards them
			if get_vector_to_target().length() > distance_to_start_dash:
				
				direction = get_vector_to_target().normalized()
				
				velocity = direction * chasing_speed
				move_and_slide()
				
			# If close to player, dash-attack
			else:
				initiate_dash()

func update_animation():
	if is_dead:
		enemy_ani.play("death")
	if !enemy_ani.current_animation == "hit" && !enemy_ani.current_animation == "death":
		enemy_ani.play("enemy")

func get_vector_to_target() -> Vector2: # useful tool
	if target != null:
		return target.position - position
	else:
		print("Error: No target found.")
		return Vector2(0,0)


func _on_detection_area_body_entered(body: Node2D) -> void:
	# setting target reference
	if body is CharacterBody2D:
		if body.name == "player":  # automatically sets player as target when entering range
			#print("Player entered an enemy's detection range!")
			target = body
			enter_chase_mode()


func _on_recognition_area_body_exited(body: Node2D) -> void:
	# Delete target reference

	if body == target:
		#print("Player left an enemy's detection range!")
		
		# Housekeeping
		is_preparing_dash = false
		is_dashing = false
		is_waiting_after_dash = false
		dash_destination = Vector2.ZERO
		moved_after_waiting = false
		exit_chase_mode()


func enter_chase_mode():
	#print("An enemy is beginning to chase.")
	#MusicManager.add_aggro()#for main script music
	is_chasing = true


func exit_chase_mode():
	#print("An enemy abandoned the chase.")
	#MusicManager.remove_aggro()# for main script music
	target = null
	is_chasing = false


func initiate_dash():
	#print("An enemy is beginning to dash!")
	
	if target != null: # preventing possible errors
		dash_destination = position + get_vector_to_target().normalized() * dash_range # Where to dash?
		is_preparing_dash = true # Preparing to dash
		
		# Housekeeping
		remaining_preparation_time = dash_preparation_time
		remaining_wait_after_dash_time = dash_cooldown_time
		moved_after_waiting = false
	#else:
		#print("Error: Tried to perform dash, but no target found.")


func take_damage(damage: int) -> int:
	#play sound_hit
	play_audio(sound_hit)

	
	health = health - damage
	#print("enemy got hit")
	enemy_ani.play("hit")
	if health <= 0:
		death()
	return health


func death():
	set_collision_layer_value(1, false)
	is_dead = true
	update_animation()
	#print("enemy died dead 4 sho")
	target = null
	$HitBox.queue_free()
	play_audio(sound_death)
	if get_parent().has_method("fade_overlays"):
		get_parent().fade_overlays(overlay_index)
		#print("fading an overlay")
	death_timer.start()


func play_audio(sound: AudioStream):
	#if boss or something idk:
	audio_player.pitch_scale = boss_pitch
	if audio_player.playing &&audio_player.stream != sound_death && sound == sound_death:
		#if sound_death is not playing, play it with highest priority, otherwise dont interrupt sounds
		audio_player.stream = sound
		audio_player.play()
	elif !audio_player.playing:
		audio_player.stream = sound
		audio_player.play()

func _on_animation_done(anim_name: StringName) -> void:
	#if anim_name == "hit":
		#print("hit animation done")
	#if anim_name == "death":
		#print("death animation done")
	pass

func _on_hit_box_area_entered(area: Area2D) -> void:
	if is_dead: return
	if area.name == "Brush":
		if area.get_parent().visible == true:
			take_damage(area.get_parent().get_parent().get_parent().damage) #parent is brush, parent is CharacterAni, parent is player and player has var damage
	if area.name == "BossHitBox":
		death() # Kill if hitting the boss




func _on_death_timer_timeout() -> void:
	#MusicManager.remove_aggro()
	queue_free()
