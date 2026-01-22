extends Node

var music_player

@export var volume_music = 5.0
@export var volume_SFX: float

@export_category("player")
@export var game_over_music = preload("res://assets/Music/GamOver.wav")
@export var sound_attack_1 = preload("res://assets/SFX/player noises/attack_blub_voice.wav") 
@export var sound_attack_2 = preload("res://assets/SFX/player noises/attack_blub_voice_2.wav") 
@export var sound_attack_3 = preload("res://assets/SFX/player noises/attack_blub.wav")
@export var sound_attack_4 = preload("res://assets/SFX/player noises/attack_blub_2.wav")
@export var sound_steps = preload("res://assets/SFX/player noises/steps.wav")
@export var sound_died = preload("res://assets/SFX/player noises/died.wav")
@export var sound_hit = preload("res://assets/SFX/player noises/Autsch.wav")
@export var sound_joy = preload("res://assets/SFX/player noises/wahahuu.wav")

@export_category("Music")
@export var music_game_over = preload("res://assets/Music/GamOver.wav")
@export var music_overworld = preload("res://assets/Music/Overworld.wav")
@export var music_combat = preload("res://assets/Music/Action.wav")
@export var music_boss = preload("res://assets/Music/boss_music.mp3")
@export var music_power_up = preload("res://assets/Music/Disasterpeace - Paradise Marsh/wav/Disasterpeace - Paradise Marsh - 10 Found Souls.wav")
@export var music_pond = preload("res://assets/Music/Pond.wav")
@export var music_house = preload("res://assets/Music/Pond.wav")
@export var music_menu = preload("res://assets/Music/Pond.wav")


@export_category("enemies")
@export var sound_death_enemy = preload("res://assets/SFX/monster_death.wav") 
@export var sound_attack_enemy = preload("res://assets/SFX/monster_noise_1.wav")
@export var sound_hit_enemy = preload("res://assets/SFX/monster_noise_2.wav")
@export var sound_shoot_enemy = preload("res://assets/SFX/monster_shot.wav")
##pitch float
@export var boss_pitch = 0.3

enum MusicState {
	MENU,
	GAME_OVER,
	BOSS,
	POWER_UP,
	COMBAT,
	HOUSE,
	POND,
	OVERWORLD
}
var current_music_state: MusicState = MusicState.HOUSE
var previous_music_state: MusicState = MusicState.HOUSE
var previous_music_position: float = 0.0
var previous_overworld_position: float = 0.0


var is_combat_music = false
var is_game_over_music = false
var is_overworld_music = false
var is_house_music = false
var is_pond_music = false
var is_boss_music = false
var is_power_up_music = false
var is_menu_music = false

var enemies_in_combat := 0

func _ready():
	music_player = AudioStreamPlayer.new()
	add_child(music_player)
	music_player.volume_db = volume_music
	


func update_music(resume_position: float = 0.0):
	var old_stream = music_player.stream
	var old_time = resume_position
	if old_time == 0.0:
		old_time = music_player.get_playback_position()

	match current_music_state:
		MusicState.MENU:
			music_player.stream = music_menu
		MusicState.GAME_OVER:
			music_player.stream = music_game_over
		MusicState.BOSS:
			music_player.stream = music_boss
		MusicState.POWER_UP:
			music_player.stream = music_power_up
		MusicState.COMBAT:
			music_player.stream = music_combat
		MusicState.HOUSE:
			music_player.stream = music_house
		MusicState.POND:
			music_player.stream = music_pond
		MusicState.OVERWORLD:
			music_player.stream = music_overworld

	# Prevent restarting the same song unnecessarily
	if music_player.stream == old_stream:
		music_player.play(old_time)
		return

	music_player.play()


func play_music(new_state: MusicState):
	# If switching to combat, store previous state and position
	if new_state == MusicState.COMBAT:
		if current_music_state != MusicState.COMBAT:
			previous_music_state = current_music_state
			previous_music_position = music_player.get_playback_position()
	else:
		# If resuming a previous track (non-combat), use stored position
		if new_state == previous_music_state:
			current_music_state = new_state
			update_music(previous_music_position)
			return

	current_music_state = new_state
	update_music()



#region play_blabla_music

#instead of play_combat_music() we add or remove aggro
func add_aggro():
	enemies_in_combat += 1
	print("enemies: ", enemies_in_combat)
	if enemies_in_combat > 0:
		if current_music_state != MusicState.COMBAT:
			play_music(MusicState.COMBAT)

func remove_aggro():
	enemies_in_combat = max(enemies_in_combat - 1, 0)
	print("enemies: ", enemies_in_combat)
	if enemies_in_combat == 0:
		play_music(previous_music_state)








#just wor as setters for the flags
#maybe change sime stuff in there about volume, oneshot etc.
func play_combat_music():
	previous_music_state = current_music_state
	current_music_state = MusicState.COMBAT
	update_music(0.0)


func play_overworld_music():
	previous_music_state = current_music_state
	previous_music_position = music_player.get_playback_position()
	current_music_state = MusicState.OVERWORLD
	update_music(previous_overworld_position)

func play_game_over_music():
	previous_music_state = current_music_state
	current_music_state = MusicState.GAME_OVER
	update_music(0.0)

func play_pond_music():
	previous_music_state = current_music_state
	previous_music_position = music_player.get_playback_position()
	current_music_state = MusicState.POND
	update_music(0.0)


func play_house_music():
	previous_music_state = current_music_state
	previous_music_position = music_player.get_playback_position()
	current_music_state = MusicState.HOUSE
	update_music(0.0)


func play_boss_music():
	previous_music_state = current_music_state
	previous_music_position = music_player.get_playback_position()
	current_music_state = MusicState.BOSS
	update_music(0.0)


func play_power_up_music():
	previous_music_state = current_music_state
	current_music_state = MusicState.POWER_UP
	update_music(0.0)


func play_menu_music():
	previous_music_state = current_music_state
	previous_music_position = music_player.get_playback_position()
	current_music_state = MusicState.MENU
	update_music(0.0)

#endregion
