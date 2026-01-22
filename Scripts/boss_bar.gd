extends ProgressBar


@onready var timer = $Timer
@onready var damage_bar = $DamageBar

var health = 0 : set = _set_health 

#called every time we are trying to change the health variable 
func _set_health(new_health):
	var prev_health = health
	health = min(max_value, new_health)
	value = health 
	
	if health <= 0:
		queue_free()
	
	#taking damage case, so we start timer of the white part of the bar
	if health < prev_health:
		timer.start()
	else: 
		damage_bar.value = health 
		
#setting the health from the actual boss scene that holds healthbar
func init_health(_health):
	health = _health
	max_value = health
	value = health
	damage_bar.max_value = health
	damage_bar.value = health


func _on_timer_timeout():
	damage_bar.value = health
