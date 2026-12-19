extends SceneTree
# Fixed-step regression through one whole location. No HP, cooldown, spawn or
# position writes. Players choose first offers and use keyboard movement.
const Pilot=preload("res://forge/pilot.gd")
func _init():
	for count in [1,4]:
		for seed_value in [64,451]: Pilot.new().play(count,seed_value)
	quit()
