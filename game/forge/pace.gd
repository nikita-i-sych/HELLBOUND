extends SceneTree
# Fixed-step regression through one whole location. No HP, cooldown, spawn or
# position writes. Players rank offers, visit vendors and move via direction inputs.
const Pilot=preload("res://forge/pilot.gd")
func _init():
	for count in [1,4]:
		for seed_value in [64,451]: Pilot.new().play(count,seed_value)
	quit()
