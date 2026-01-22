extends Node2D
var exiting = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	MusicManager.play_house_music()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass

#entering and exiting the house
func _on_area_2d_area_shape_entered(area_rid: RID, area: Area2D, area_shape_index: int, local_shape_index: int) -> void:
	$arrow.visible = true
	exiting = true



func _on_area_2d_area_shape_exited(area_rid: RID, area: Area2D, area_shape_index: int, local_shape_index: int) -> void:
	$arrow.visible = false
	exiting = false
	
func _input(event: InputEvent) -> void:
	if Input.is_action_just_pressed("attack") and exiting:
		get_tree().change_scene_to_file("res://Scenes/main.tscn")
	
	if Input.is_action_just_pressed("attack"):
		$player/Sprite2D.visible = false
