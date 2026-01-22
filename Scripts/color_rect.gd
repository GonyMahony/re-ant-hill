extends ColorRect

#how fast
@export var fade_speed := 6.0
var target_alpha := 0.0
var next_scene_path := ""

func _ready():
	#we need mouse filter, otherwise we wouldn't be able to press start button
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	color.a = 0.0

#fade in function
func fade_in():
	target_alpha = 0.0

#fade out function
func fade_out(scene_path: String):
	target_alpha = 1.0
	next_scene_path = scene_path

func _process(delta):
	#smooth transition
	color.a = lerp(color.a, target_alpha, fade_speed * delta)
	
	#when fully opaque and fade-out was triggered, change scene
	if target_alpha == 1.0 and color.a >= 0.99 and next_scene_path != "":
		get_tree().change_scene_to_file(next_scene_path)
		next_scene_path = "" #prevent repeating
