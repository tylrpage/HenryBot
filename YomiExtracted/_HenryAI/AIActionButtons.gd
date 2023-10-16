extends "res://ui/ActionSelector/ActionButtons.gd"

const max_prediction_ticks = 100

# only available to ai fighters, real players dont use it, so it would be unecessary
var prediction_game

var next_action
var next_data
var next_extra

var forced_move_idx = 0
# Fill in this list to force the ai to make certain moves, once the list in run through, random moves are used
const forced_moves = ["VSlash", "ImpaleTeleport"]

func init(game, id):
	.init(game, id)
	
	if fighter.is_ai:
		prediction_game = preload("res://Game.tscn").instance()
		prediction_game.name = "PredictionGame"
		prediction_game.is_ghost = true
		prediction_game.ghost_hidden = true
		prediction_game.ghost_freeze = false
		add_child(prediction_game)
		prediction_game.start_game(true, game.match_data)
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
			next_data = {'x': -5, 'y':-5}
			
			# Simulate a grab
			for object in prediction_game.objects:
				object.free()
			prediction_game.objects.clear()
			prediction_game.objs_map = {
				"P1": prediction_game.objs_map["P1"],
				"P2": prediction_game.objs_map["P2"],
			}
			prediction_game.current_tick = -1
			prediction_game.ghost_tick = 0
			game.copy_to(prediction_game)
			prediction_game.p1.queued_action = "ContinueAuto"
			prediction_game.p1.queued_data = null
			prediction_game.p1.queued_extra = null
			prediction_game.p1.is_ghost = true
			prediction_game.ghost_p1_actionable = false
			
			print("action: %s" % next_action)

			prediction_game.p2.queued_action = next_action
			prediction_game.p2.queued_data = next_data
			prediction_game.p2.queued_extra = next_extra
			prediction_game.p2.is_ghost = true
			prediction_game.ghost_p2_actionable = false
			
			var p1_actionable_frame = null
			var p2_actionable_frame = null
			for i in max_prediction_ticks:
				# Freeze ticks stop the pause the sim, so that you see a pause in the ghost
				# game when a player becomes actionable
				# But they only decrement on physics_process, which our sim doesnt do, so we never want it
				prediction_game.ghost_actionable_freeze_ticks = 0
				prediction_game.ghost_tick()
				
				# tick debugging
				#print("FRAME: " + str(prediction_game.current_tick) + ", P1 actionable: " + str(prediction_game.ghost_p1_actionable) + ", P2 actionable: " + str(prediction_game.ghost_p2_actionable))
				
				if (prediction_game.ghost_p1_actionable):
					# Setting an action when actionable seem necessary to continue the sim
					# todo: dig into the game's ghost to see if/how they get around this
					prediction_game.p1.queued_action = "ContinueAuto"
					if (p1_actionable_frame == null):
						p1_actionable_frame = prediction_game.current_tick
				if (prediction_game.ghost_p2_actionable):
					prediction_game.p2.queued_action = "ContinueAuto"
					if (p2_actionable_frame == null):
						p2_actionable_frame = prediction_game.current_tick
					
				# Early exit sim once both are actionable
				if p1_actionable_frame != null and p2_actionable_frame != null:
					break
			
			# Calculate advtange, taking care to handle unkown actionable frames from either player
			var adv_str
			if p1_actionable_frame == null and p2_actionable_frame == null:
				adv_str = "?"
			elif p1_actionable_frame == null:
				adv_str = ">" + str(max_prediction_ticks - p2_actionable_frame)
			elif p2_actionable_frame == null:
				adv_str = "<" + str(p1_actionable_frame - max_prediction_ticks)
			else:
				adv_str = str(p1_actionable_frame - p2_actionable_frame)
				
			# Print prediction results
			var p1_actionable_frame_str = "?" if p1_actionable_frame == null else str(p1_actionable_frame)
			var p2_actionable_frame_str = "?" if p2_actionable_frame == null else str(p2_actionable_frame)
			print("P1: " + p1_actionable_frame_str + ", P2: " + p2_actionable_frame_str + ", adv: " + adv_str)
	
			# Visually lock in, so that the player can see the ai decided something
			locked_in = true
		else:
			on_action_submitted(next_action, next_data, next_extra)
