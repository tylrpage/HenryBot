extends "res://ui/ActionSelector/ActionButtons.gd"

# Runs when actionable
func activate(refresh = true):
	.activate()
	
	if fighter.is_ai:
		on_action_submitted("Continue", null)
		locked_in = true
		print("Waiting")
