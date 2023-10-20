extends "res://ui/ActionSelector/ActionButtons.gd"

# only available to ai fighters, real players dont use it, so it would be unecessary
var predictor

var next_action
var next_data
var next_extra

var forced_move_idx = 0
# Fill in this list to force the ai to make certain moves, once the list in run through, random moves are used
const forced_moves = ["HSlash", "Roll", "WhiffInstantCancel", "Grab"]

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
			var p1_potential_moves = []
			for button in opponent_action_buttons.buttons:
				# visible means you can do it
				if button.is_visible():
					p1_potential_moves.append(button.action_name)
			var p2_potential_moves = []
			for button in buttons:
				# visible means you can do it
				if button.is_visible():
					p2_potential_moves.append(button.action_name)
					
			var rng = RandomNumberGenerator.new()
			rng.randomize()
			
			if forced_move_idx < forced_moves.size():
				next_action = forced_moves[forced_move_idx]
				forced_move_idx += 1
			else:
				# Pick a random move
				var random_move_idx =  rng.randi_range(0, p2_potential_moves.size() - 1)
				next_action = p2_potential_moves[random_move_idx]
			
			# DI is [-100,100]
			var rand_di_x = rng.randf_range(0, 200) - 100
			var rand_di_y = rng.randf_range(0, 200) - 100
			next_extra = {"DI": {'x': rand_di_x,'y': rand_di_y}, "feint": false, "reverse":false}
			
			# todo: choose data based on predictions
			next_data = {'x': -5, 'y':-5, "Melee Parry Timing":{"count":0}, "Block Height":{"x":1, "y":0}}
			
			# 2D array of scores
			var scores = []
			var timer = CodeTimer.new("all_possible_moves")
			timer.start()
			for p1_action_idx in p1_potential_moves.size():
				scores.append([])
				var p1_move = {
					"action": p1_potential_moves[p1_action_idx],
					"data": next_data,
					"extra": next_extra
				}
				for p2_action_idx in p2_potential_moves.size():
					var p2_move = {
						"action": p2_potential_moves[p2_action_idx],
						"data": next_data,
						"extra": next_extra
					}
					var score = predictor.get_move_score(p1_move, p2_move)
					scores[p1_action_idx].append(score)
			timer.end()
			
			print("Possibilities: " + str(p1_potential_moves.size() * p2_potential_moves.size()) + ", " + timer.get_elapsed_str())
			# print scores
			# print top header
			var initial_space = 20
			var header = " ".repeat(initial_space)
			for p2_move in p2_potential_moves:
				header += p2_move + " "
			print(header)
			# print rows
			for p1_move_idx in p1_potential_moves.size():
				var row = ""
				# add the p1 move
				row += p1_potential_moves[p1_move_idx] + " ".repeat(initial_space - p1_potential_moves[p1_move_idx].length())
				for p2_move_idx in p2_potential_moves.size():
					var score = scores[p1_move_idx][p2_move_idx]
					var spaces = p2_potential_moves[p2_move_idx].length() - str(score).length() + 1
					row += str(score) + " ".repeat(spaces)
				print(row)

#			var p1_move = {
#				"action": "ContinueAuto",
#				"data": next_data,
#				"extra": next_extra
#			}
#			# pred 1 random move
#			var p2_move = {
#				"action": next_action,
#				"data": next_data,
#				"extra": next_extra
#			}
#			var adv = predictor.get_move_score(p1_move, p2_move)
#			print("Next action: " + str(next_action) + ", score: " + str(adv))
	
			# Visually lock in, so that the player can see the ai decided something
			locked_in = true
		else:
			on_action_submitted(next_action, next_data, next_extra)
