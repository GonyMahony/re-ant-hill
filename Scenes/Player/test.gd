extends Node2D

func _ready():
	$player.health_change.connect(_on_player_health_change)
	_on_player_health_change($player.current_health)

func _on_player_health_change(half_hearts: int):
	$Hud.set_health(half_hearts)
