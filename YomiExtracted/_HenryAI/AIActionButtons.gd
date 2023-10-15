extends "res://ui/ActionSelector/ActionButtons.gd"

# only available to ai fighters, real players dont use it, so it would be unecessary
var prediction_game

var next_action
var next_data
var next_extra

func init(game, id):
	.init(game, id)
	
	if fighter.is_ai:
		prediction_game = preload("res://Game.tscn").instance()
		prediction_game.name = "PredictionGame"
		prediction_game.is_ghost = true
		prediction_game.ghost_hidden = true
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
					
			# Pick a random move
			var rng = RandomNumberGenerator.new()
			rng.randomize()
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
			prediction_game.current_tick = game.current_tick
			game.copy_to(prediction_game)
			prediction_game.p1.queued_action = "ContinueAuto"
			prediction_game.p1.queued_data = null
			prediction_game.p1.queued_extra = null
			prediction_game.p1.is_ghost = true
			
			print("action: %s" % next_action)

			prediction_game.p2.queued_action = next_action
			prediction_game.p2.queued_data = next_data
			prediction_game.p2.queued_extra = next_extra
			prediction_game.p2.is_ghost = true
			var both_actionable = false
			var p1_actionable_frame = null
			var p2_actionable_frame = null
			while (not both_actionable):
				prediction_game.ghost_tick()
				
				# tick debugging
				print("FRAME: " + str(prediction_game.current_tick))
				
				if (p1_actionable_frame == null and prediction_game.ghost_p1_actionable):
					p1_actionable_frame = prediction_game.current_tick
				if (p2_actionable_frame == null and prediction_game.ghost_p2_actionable):
					p2_actionable_frame = prediction_game.current_tick
				else:
					# This is needed to have p2 follow up, or he never becomes actionable?
					prediction_game.p2.queued_action = "ContinueAuto"
				both_actionable = prediction_game.ghost_p1_actionable and prediction_game.ghost_p2_actionable
			# todo: p1_ghost_ready_tick is null because it gets cleared when actionable, find another way to find first actionable frame
			print("P1: " + str(p1_actionable_frame) + ", P2: " + str(p2_actionable_frame) + ", adv: " + str(- prediction_game.p1.blocked_hitbox_plus_frames + prediction_game.p2.blocked_hitbox_plus_frames))
			
	#		if "GunThrow" in potential_moves:
	#			next_action = "GunThrow"
	
			locked_in = true
		else:
			on_action_submitted(next_action, next_data, next_extra)
