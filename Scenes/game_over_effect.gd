extends CanvasLayer

@onready var mono_rect := $ColorRect

func fade_to_monochrome():
	var tween = create_tween()
	tween.tween_property(
		mono_rect.material,
		"shader_parameter/fade",
		1.0,
		1.5
	)

func fade_back_to_color():
	var tween = create_tween()
	tween.tween_property(
		mono_rect.material,
		"shader_parameter/fade",
		0.0,
		1.5
	)
