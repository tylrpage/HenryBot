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
		var randOption =  rng.randi_range(0, potential_moves.size() - 1)
		var tempOption = potential_moves[randOption]
		var extra = {"DI": {'x':0,'y':0}, "feint": false, "reverse":false}
		on_action_submitted(tempOption, tempInput, extra)
		locked_in = true
