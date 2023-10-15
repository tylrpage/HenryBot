extends "res://ui/ActionSelector/ActionButtons.gd"

var tempInput = {'x': -5, 'y':-5}

# only available to ai fighters, real players dont use it, so it would be unecessary
var prediction_game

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
	
	if fighter.is_ai and can_lock_in:
		var potential_moves = []
		for button in buttons:
			# visible means you can do it
			if button.is_visible():
				potential_moves.append(button.action_name)
				
		# Pick a random move
		var rng = RandomNumberGenerator.new()
		rng.randomize()
		var random_move_idx =  rng.randi_range(0, potential_moves.size() - 1)
		var random_option = potential_moves[random_move_idx]
		
		# DI is [-100,100]
		var rand_di_x = rng.randf_range(0, 200) - 100
		var rand_di_y = rng.randf_range(0, 200) - 100
		var extra = {"DI": {'x': rand_di_x,'y': rand_di_y}, "feint": false, "reverse":false}
		
		# Simulate a grab
		for object in prediction_game.objects:
			object.free()
		prediction_game.objects.clear()
		for object in prediction_game.objs_map:
			if object != "P1" and object != "P2":
				prediction_game.objs_map.erase(object)
		game.copy_to(prediction_game)
		prediction_game.p1.queued_action = "ContinueAuto"
		prediction_game.p1.queued_data = null
		prediction_game.p1.queued_extra = null
		prediction_game.p1.is_ghost = true

		prediction_game.p2.queued_action = "ContinueAuto"
		prediction_game.p2.queued_data = null
		prediction_game.p2.queued_extra = null
		prediction_game.p2.is_ghost = true
		var both_actionable = false
		while (not both_actionable):
			prediction_game.ghost_tick()
			both_actionable = prediction_game.ghost_p1_actionable and prediction_game.ghost_p2_actionable
		# todo: p1_ghost_ready_tick is null because it gets cleared when actionable, find another way to find first actionable frame
		print("P1: " + str(prediction_game.p1_ghost_ready_tick) + ", P2: " + str(prediction_game.p2_ghost_ready_tick))
		
#		if "GunThrow" in potential_moves:
#			random_option = "GunThrow"
		on_action_submitted(random_option, tempInput, extra)
		locked_in = true
