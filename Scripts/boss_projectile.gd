extends Node2D

var direction: Vector2
var damage: int = 1
var speed: float = 300.0
var lifetime: float = 10.0

func _ready() -> void:
	direction = direction.normalized()
	await get_tree().create_timer(lifetime).timeout
	queue_free()

func _process(delta: float) -> void:
	# Move the projectile
	position += direction * speed * delta
	# Rotate projectile
	$ProjectileArea.rotation += delta * 10


func _on_area_2d_body_entered(body: Node2D) -> void:
	print("A projectile hit something")
	queue_free()
