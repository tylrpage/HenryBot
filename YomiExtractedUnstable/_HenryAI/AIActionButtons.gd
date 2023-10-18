extends "res://ui/ActionSelector/ActionButtons.gd"

# only available to ai fighters, real players dont use it, so it would be unecessary
var predictor

var next_action
var next_data
var next_extra

var forced_move_idx = 0
# Fill in this list to force the ai to make certain moves, once the list in run through, random moves are used
const forced_moves = ["VSlash", "ImpaleTeleport"]

func init(game, id):
	.init(game, id)
	
	if fighter.is_ai:
		predictor = preload("res://_HenryAI/Predictor.tscn").instance()
		add_child(predictor)
		predictor.init(game)
		
		# Needed to keep the game looking correct, otherwise the prediction game's camera is used
		game.camera.make_current()

# Runs when actionable
func activate(refresh = true):
	.activate()
	
	if fighter.is_ai:
		# Note: p2's activate is called when p1 locks in (at least in singleplayer)
		# The ai chooses a next move as soon as it's actionable but doesn't submit
		# it until p1 locks in, there were issues with the game soft locking when the
		# ai submitted moves as soon as it was actionable
		if not locked_in:
			var potential_moves = []
			for button in buttons:
				# visible means you can do it
				if button.is_visible():
					potential_moves.append(button.action_name)
					
			var rng = RandomNumberGenerator.new()
			rng.randomize()
			
			if forced_move_idx < forced_moves.size():
				next_action = forced_moves[forced_move_idx]
				forced_move_idx += 1
			else:
				# Pick a random move
				var random_move_idx =  rng.randi_range(0, potential_moves.size() - 1)
				next_action = potential_moves[random_move_idx]
			
			# DI is [-100,100]
			var rand_di_x = rng.randf_range(0, 200) - 100
			var rand_di_y = rng.randf_range(0, 200) - 100
			next_extra = {"DI": {'x': rand_di_x,'y': rand_di_y}, "feint": false, "reverse":false}
			
			# todo: choose data based on predictions
			next_data = {'x': -5, 'y':-5, "Melee Parry Timing":{"count":0}, "Block Height":{"x":1, "y":0}}
			
#			var timer = CodeTimer.new("potential_moves")
#			timer.start()
#			for action in potential_moves:
#				var p2_move = {
#					"action": action,
#					"data": next_data,
#					"extra": next_extra
#				}
#				var action_timer = CodeTimer.new("get_move_score")
#				action_timer.start()
#				var adv = get_move_score(p2_move)
#				action_timer.end()
#				print("Action: " + action + ", adv: " + str(adv) + ", " + action_timer.get_elapsed_str())
#			timer.end()
#			print("potential moves length: " + str(potential_moves.size()) + ", " + timer.get_elapsed_str())

			# pred 1 random move
			var p2_move = {
				"action": next_action,
				"data": next_data,
				"extra": next_extra
			}
			var adv = predictor.get_move_score(p2_move)
			print("Next action: " + str(next_action) + ", predicted adv: " + str(adv))
	
			# Visually lock in, so that the player can see the ai decided something
			locked_in = true
		else:
			on_action_submitted(next_action, next_data, next_extra)
