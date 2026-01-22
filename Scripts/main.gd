extends Node2D

@export var enemy_pull_duration: float = 2.0

var spawned_second_wave: bool = false
var spawned_third_wave: bool = false
var spawned_boss: bool = false

# Organize overlay nodes into groups/waves
@export var overlay_wave_1: Array[Node2D] = []
@export var overlay_wave_2: Array[Node2D] = []
@export var overlay_wave_3: Array[Node2D] = []
# Add more waves as needed

var enemy_overlay_map: Dictionary = {}
var active_overlay_nodes: Array[Node2D] = []  # Currently active overlays

@onready var enemy_scene = preload("res://Scenes//enemy.tscn")
@onready var boss_scene = preload("res://Scenes/boss.tscn")
@onready var explosion: GPUParticles2D = $GPUParticles2D
@onready var game_over_layer = $GameOverEffect
var enemies: Array[CharacterBody2D] = []

var current_wave: int = 0






func _ready() -> void:
	# Start with first wave
	spawn_wave(1)
	#print("tried to spawn first wave")




func spawn_wave(wave_number: int):
	var wave_overlays: Array[Node2D] = []
	
	match wave_number:
		1:
			wave_overlays = overlay_wave_1
		2:
			wave_overlays = overlay_wave_2
		3:
			wave_overlays = overlay_wave_3
		_:
			print("Invalid wave number: ", wave_number)
			return
	
	current_wave = wave_number
	print("Spawning wave ", wave_number, " with ", wave_overlays.size(), " enemies")
	
	# Add these overlays to active list and spawn enemies
	for i in range(wave_overlays.size()):
		var overlay_node = wave_overlays[i]
		active_overlay_nodes.append(overlay_node)
		
		var enemy = spawn_enemy(overlay_node.get_child(0).global_position)
		enemy.overlay_index = active_overlay_nodes.size() - 1  # Index in active array
		enemy_overlay_map[enemy] = overlay_node

func fade_overlays(index: int):
	print("fading overlay ", index)
	
	for enemy in enemy_overlay_map.keys():
		if is_instance_valid(enemy) and enemy.overlay_index == index:
			var overlay_node = enemy_overlay_map[enemy]
			if is_instance_valid(overlay_node):
				var tween = create_tween()
				tween.tween_property(overlay_node, "modulate:a", 0.0, 2.0)
			return

func trigger_explosion():
	explosion.emitting = true

func spawn_enemy(coordinates: Vector2) -> CharacterBody2D:
	var enemy_instance = enemy_scene.instantiate()
	enemy_instance.position = coordinates
	add_child(enemy_instance)
	enemies.push_back(enemy_instance)
	return enemy_instance

func clean_enemy_array():
	enemies = enemies.filter(func(enemy): return is_instance_valid(enemy))

func spawn_boss(coordinates: Vector2) -> CharacterBody2D:
	MusicManager.play_boss_music()
	clean_enemy_array()
	var power: int = enemies.size()
	
	# Store initial positions and calculate distances
	var enemy_data = []
	for enemy in enemies:
		var route = coordinates - enemy.global_position
		var distance = route.length()
		enemy_data.append({
			"enemy": enemy,
			"start_pos": enemy.global_position,
			"target_pos": coordinates,
			"distance": distance
		})
	
	# Animate all enemies moving to the spawn point
	var time_elapsed = 0.0
	while time_elapsed < enemy_pull_duration:
		time_elapsed += get_process_delta_time()
		var progress = time_elapsed / enemy_pull_duration  # 0.0 to 1.0
		
		for data in enemy_data:
			if is_instance_valid(data.enemy):
				# Lerp (linear interpolation) from start to target
				data.enemy.global_position = data.start_pos.lerp(data.target_pos, progress)
		
		await get_tree().process_frame  # Wait one frame
	
	# Kill all enemies at the spawn point
	for data in enemy_data:
		if is_instance_valid(data.enemy):
			data.enemy.queue_free()
	
	enemies.clear()  # Clear the array
	
	trigger_explosion() # particle effect
	
	# Spawn the boss
	var boss_instance = boss_scene.instantiate()
	boss_instance.global_position = coordinates
	boss_instance.power = power # Set power based on number of enemies
	add_child(boss_instance)
	return boss_instance


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta: float) -> void:
	#if !music_player.playing: play_audio(music_overworld)




func _on_player_died():
	MusicManager.play_game_over_music()
	game_over_layer.fade_to_monochrome()

func _on_test_timer_timeout() -> void:
	#spawn_boss(Vector2(1928.0,2500.0))
	pass


func _on_player_revived() -> void:
	game_over_layer.fade_back_to_color()




func _on_trigger_second_wave_body_entered(body: Node2D) -> void:
	if body.name == "player":
		if spawned_second_wave == false:
			spawn_wave(2)
			spawned_second_wave = true


func _on_trigger_third_wave_body_entered(body: Node2D) -> void:
	if body.name == "player":
		if spawned_third_wave == false:
			spawn_wave(3)
			spawned_third_wave = true


func _on_trigger_third_wave_2_body_entered(body: Node2D) -> void:
	if body.name == "player":
		if spawned_third_wave == false:
			spawn_wave(3)
			spawned_third_wave = true


func _on_trigger_boss_body_entered(body: Node2D) -> void:
	if body.name == "player":
		if spawned_boss == false:
			spawn_boss(Vector2(-5000.0,-3500.0))
			spawned_boss = true


func _on_overworld_theme_trigger_area_entered(area: Area2D) -> void:
	MusicManager.play_overworld_music()


func _on_pond_theme_trigger_2_area_entered(area: Area2D) -> void:
	MusicManager.play_pond_music()
