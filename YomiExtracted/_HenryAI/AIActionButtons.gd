extends "res://ui/ActionSelector/ActionButtons.gd"

var tempInput = {'x': -5, 'y':-5}

# Runs when actionable
func activate(refresh = true):
	.activate()
	
	if fighter.is_ai:
		
		var potential_moves = []
		for button in buttons:
			# visible means you can do it
			if button.is_visible():
				potential_moves.append(button.action_name)
				
		var rng = RandomNumberGenerator.new()
		rng.randomize()
		var random_move_idx =  rng.randi_range(0, potential_moves.size() - 1)
		var random_option = potential_moves[random_move_idx]
		
		# DI is [-100,100]
		var rand_di_x = rng.randf_range(0, 200) - 100
		var rand_di_y = rng.randf_range(0, 200) - 100
		var extra = {"DI": {'x': rand_di_x,'y': rand_di_y}, "feint": false, "reverse":false}
		
		on_action_submitted(random_option, tempInput, extra)
		locked_in = true
