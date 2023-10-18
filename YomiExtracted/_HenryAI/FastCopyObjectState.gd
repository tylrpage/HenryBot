extends "res://ObjectState.gd"

func copy_to(state, profile:bool = false):
	var state_machine = get_node("..")
	if state_machine.current_state == self:
		print("copying state: " + name)
		.copy_to(state, profile)
