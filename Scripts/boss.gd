extends CharacterBody2D

# Target
var target: CharacterBody2D = null

# Movement Variables
enum MovementMode { WANDERING, CHASING, STANDING_STILL }
var current_movement_mode: MovementMode = MovementMode.WANDERING

@export var speed: float = 50
@export var chase_speed: float = 250

var anchor: Vector2 = Vector2.ZERO
@export var anchor_range: float = 600.0
var movement_destination: Vector2 = Vector2.ZERO
@export var max_wait_time: float = 1.0
@export var min_wait_time: float = 0.5
var remaining_wait_time: float
@export var wandering_distance: float = 100

# Combat variables
var health: int
@export var max_health: int = 25
var power: int = 0
var is_hurt: bool = false
@onready var healthbar = $CanvasLayer/BossBar

# Ability weighting
@export var chainsaw_weight: int = 1
@export var projectile_weight: int = 4
@export var swarm_weight: int = 1

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var projectile_scene = preload("res://Scenes/boss_projectile.tscn")
@onready var enemy_scene = preload("res://Scenes/enemy.tscn")

#Sound
@onready var audio_player = $AudioStreamPlayer2D
var sound_death = preload("res://assets/SFX/monster_death.wav") 
var sound_attack = preload("res://assets/SFX/monster_noise_1.wav")
var sound_hit = preload("res://assets/SFX/monster_noise_2.wav")
var sound_shoot = preload("res://assets/SFX/monster_shot.wav")
##pitch float
@export var boss_pitch = 0.3

#death
var is_dead = false
@onready var death_timer = $death_timer

# Attack states (only one can be true at a time)
enum AttackState { NONE, CHAINSAW, SWARM_CHARGING, PROJECTILE_CHARGING }
var current_attack: AttackState = AttackState.NONE

# Attack parameters
@export var chainsaw_spin_speed: float = 10.0
@export var chainsaw_duration: float = 5.0
@export var chainsaw_cooldown: float = 3.0

@export var projectile_count: int = 12
@export var projectile_spawn_distance: float = 200.0
@export var projectile_charge_time: float = 1.
@export var projectile_cooldown: float = 2.0

@export var swarm_charge_time: float = 1.0
@export var swarm_enemy_count: int = 4
@export var swarm_spawn_distance: float = 300.0
@export var swarm_summoning_sickness: float = 5.0
@export var swarm_cooldown: float = 10.0

@onready var attack_timer: Timer = $Attack_Timer
@onready var cooldown_timer: Timer = $Cooldown_Timer
@onready var hurt_timer: Timer = $HurtTimer

#intro
var is_intro_playing: bool = true

func _ready() -> void:
	# Connect timer signal
	attack_timer.timeout.connect(_on_attack_timer_timeout)
	
	death_timer.wait_time = sound_death.get_length() * 0.5
	
	# Initialize boss
	max_health = max_health + (power * 2)
	health = max_health
	anchor = global_position

	#healthbar initialization 
	healthbar.init_health(health)
	
	choose_new_destination()
	
	# Find player
	target = get_parent().get_node("player")
	
	# Stand still for intro
	set_movement_mode(MovementMode.STANDING_STILL)
	await get_tree().create_timer(2.0).timeout
	is_intro_playing = false
	
	# Start first attack
	choose_random_attack()

func choose_new_destination():
	if is_dead:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	
	var direction: Vector2 = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
	var potential_destination = global_position + direction * wandering_distance
	
	var attempts = 0
	var max_attempts = 50
	
	# Keep trying until we get a valid destination or hit max attempts
	while not check_destination_validity(potential_destination) and attempts < max_attempts:
		direction = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
		potential_destination = global_position + direction * wandering_distance
		attempts += 1
	
	# If we couldn't find a valid destination, stay at current position
	if attempts >= max_attempts:
		movement_destination = global_position
	else:
		movement_destination = potential_destination
	
	remaining_wait_time = randf_range(min_wait_time, max_wait_time)

func check_destination_validity(dest: Vector2) -> bool:
	# Check if destination is within anchor range
	return (dest - anchor).length() <= anchor_range

func _physics_process(delta: float) -> void:
	if is_dead: return
	if is_intro_playing:
		velocity = Vector2.ZERO
		return
	match current_movement_mode:
		MovementMode.WANDERING:
			handle_wandering_movement(delta)
		MovementMode.CHASING:
			handle_chasing_movement(delta)
		MovementMode.STANDING_STILL:
			handle_standing_still()
	
	# Handle movement animation
	update_movement_animation()

func update_movement_animation():
	if is_dead:
		animation_player.stop()
		return
	if current_attack == AttackState.CHAINSAW:
		return
	if velocity.length() > 0:  # If moving
		if not animation_player.is_playing() or animation_player.current_animation != "idle":
			animation_player.play("idle")  # Replace "walk" with your animation name
	else:  # If standing still
		if animation_player.is_playing() and animation_player.current_animation == "idle":
			animation_player.stop()

func handle_wandering_movement(delta: float):
	if (movement_destination - global_position).length() > speed * 0.1:
		velocity = (movement_destination - global_position).normalized() * speed
	elif remaining_wait_time > 0:
		velocity = Vector2.ZERO
		remaining_wait_time -= delta
	else:
		choose_new_destination()
	
	move_and_slide()
	
	if get_slide_collision_count() > 0:
		choose_new_destination()

func handle_chasing_movement(delta: float):
	if target == null:
		set_movement_mode(MovementMode.WANDERING)
		return
	
	velocity = (target.global_position - global_position).normalized() * chase_speed
	move_and_slide()

func handle_standing_still():
	velocity = Vector2.ZERO


func set_movement_mode(mode: MovementMode):
	current_movement_mode = mode
	match mode:
		#MovementMode.WANDERING:
			#print("Boss is now wandering.")
		#MovementMode.CHASING:
			#print("Boss is now chasing the target.")
		MovementMode.STANDING_STILL:
			print("Boss is standing still.")
			velocity = Vector2.ZERO

#damage and death

func take_damage(damage: int):
	health = health - damage
	healthbar.health = health #updating the health bar
	if health <= 0:
		death()

func damage(area: Area2D):
	if is_dead || is_hurt: return # if dead or iframes dont hurt
	if area.name == "Brush":
		var weapon = area.get_parent()
		if weapon.visible:  # Check visibility instead of is_attacking
			#print_rich("[color=red]Boss got hit[/color]")
			play_audio(sound_hit) #play sound_hit
			animation_player.play("hit")
			hurt_timer.start() #iframes
			is_hurt = true
			hurt_timer.start()
			take_damage(weapon.get_parent().get_parent().damage) # get damage number from player script

func death():
	set_collision_layer_value(1, false)
	is_dead = true
	target = null
	play_audio(sound_death)
	death_timer.start()
	update_movement_animation()
	rotation_degrees = -30
	animation_player.play("death")
	await get_tree().create_timer(2).timeout
	print("this will load now")
	get_tree().change_scene_to_file("res://Scenes/gameover.tscn")
	
	

func _on_death_timer_timeout() -> void:
	queue_free()

func _on_hurt_timer_timeout() -> void:
	is_hurt = false

func _on_boss_hurt_box_area_entered(area: Area2D) -> void:
	damage(area)

# === ATTACK SELECTION ===
func choose_random_attack():
	if is_dead: return
	var total_weight = chainsaw_weight + projectile_weight + swarm_weight
	var random_value = randf() * total_weight
	
	if random_value < chainsaw_weight:
		chainsaw_attack()
	elif random_value < chainsaw_weight + projectile_weight:
		projectile_attack_charge()
	else:
		swarm_attack_charge()

func start_cooldown(cooldown_time: float):
	cooldown_timer.wait_time = cooldown_time
	cooldown_timer.start()

func _on_cooldown_timer_timeout():
	choose_random_attack()

# === ATTACK TIMER HANDLER ===
func _on_attack_timer_timeout():
	match current_attack:
		AttackState.CHAINSAW:
			end_chainsaw()
		AttackState.SWARM_CHARGING:
			launch_swarm()
		AttackState.PROJECTILE_CHARGING:
			launch_projectiles()

# === CHAINSAW ATTACK ===
func chainsaw_attack():
	play_audio(sound_attack)
	current_attack = AttackState.CHAINSAW
	set_movement_mode(MovementMode.CHASING)
	animation_player.play("bayblade")
	attack_timer.wait_time = chainsaw_duration
	attack_timer.start()

func end_chainsaw():
	current_attack = AttackState.NONE
	animation_player.stop()
	set_movement_mode(MovementMode.WANDERING)
	start_cooldown(chainsaw_cooldown)

# === PROJECTILE ATTACK ===
func projectile_attack_charge():
	current_attack = AttackState.PROJECTILE_CHARGING
	set_movement_mode(MovementMode.STANDING_STILL)
	attack_timer.wait_time = projectile_charge_time
	attack_timer.start()

func launch_projectiles():
	play_audio(sound_shoot)
	for i in range(projectile_count):
		var angle = (TAU / projectile_count) * i
		var direction = Vector2(cos(angle), sin(angle))
		var spawn_pos = global_position + (direction * projectile_spawn_distance)
		spawn_projectile(spawn_pos, direction)
	
	current_attack = AttackState.NONE
	set_movement_mode(MovementMode.WANDERING)
	start_cooldown(projectile_cooldown)

func spawn_projectile(spawn_position: Vector2, shoot_direction: Vector2):
	var projectile = projectile_scene.instantiate()
	projectile.global_position = spawn_position
	projectile.direction = shoot_direction
	get_parent().add_child(projectile)

# === SWARM ATTACK ===
func swarm_attack_charge():
	current_attack = AttackState.SWARM_CHARGING
	set_movement_mode(MovementMode.STANDING_STILL)
	attack_timer.wait_time = swarm_charge_time
	attack_timer.start()

func launch_swarm():
	play_audio(sound_shoot)
	
	# 120 degrees = 2.094 radians (or PI * 2/3)
	var spawn_arc = deg_to_rad(120)  # Total arc width
	var start_angle = -PI / 2 - (spawn_arc / 2)  # Start from top-left of boss
	
	for i in range(swarm_enemy_count):
		# Distribute enemies evenly within the 120 degree arc
		var angle = start_angle + (spawn_arc / (swarm_enemy_count - 1)) * i if swarm_enemy_count > 1 else start_angle
		var direction = Vector2(cos(angle), sin(angle))
		var spawn_pos = global_position + (direction * swarm_spawn_distance)
		spawn_enemy(spawn_pos)
	
	# Stay still for a few seconds after summoning
	await get_tree().create_timer(swarm_summoning_sickness).timeout
	
	current_attack = AttackState.NONE
	set_movement_mode(MovementMode.WANDERING)
	start_cooldown(swarm_cooldown)

func spawn_enemy(coordinates: Vector2) -> CharacterBody2D:
	var enemy_instance = enemy_scene.instantiate()
	enemy_instance.global_position = coordinates
	get_parent().add_child(enemy_instance)
	return enemy_instance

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
