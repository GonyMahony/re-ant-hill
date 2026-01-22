extends CanvasLayer

@export var full_heart: Texture2D
@export var half_heart: Texture2D
@export var empty_heart: Texture2D

var max_hearts := 6          # 6 full hearts = 12 HP
var current_health := 12

@onready var hearts := $HBoxContainer.get_children()

func _ready():
	update_hearts()

func set_health(new_health: int):
	current_health = clamp(new_health, 0, max_hearts * 2)
	update_hearts()

func update_hearts():
	var health_left = current_health

	for heart in hearts:
		if health_left >= 2:
			heart.texture = full_heart
		elif health_left == 1:
			heart.texture = half_heart
		else:
			heart.texture = empty_heart

		health_left -= 2


func _on_player_health_change(half_hearts: int) -> void:
	set_health(half_hearts)
