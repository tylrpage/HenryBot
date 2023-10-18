extends Node2D

const max_prediction_ticks = 100

var game: Game
var prediction_game: Game

func init(game: Game):
	self.game = game
	
	prediction_game = preload("res://Game.tscn").instance()
	prediction_game.is_ghost = true
	prediction_game.ghost_hidden = true
	prediction_game.ghost_freeze = false
	add_child(prediction_game)
	prediction_game.start_game(true, game.match_data)

# Copies game state from game into our predicton game, meant to be faster
# the Game.copy_to()
func copy_from(game:Game):
	# The below code is copied from Game.copy_to()
	if not prediction_game.game_started:
		return 
	game.p1.copy_to(prediction_game.p1)
	game.p2.copy_to(prediction_game.p2)
	prediction_game.p1.hp = game.p1.hp
	prediction_game.p2.hp = game.p2.hp
	prediction_game.clean_objects()
	for object in prediction_game.objects:
		object.free()
	for fx in prediction_game.effects:
		fx.free()
	for object in game.objects:
		if is_instance_valid(object):
			if not object.disabled:
				var new_obj = load(object.filename).instance()
				prediction_game.on_object_spawned(new_obj)
				object.copy_to(new_obj)
			else :
				prediction_game.objs_map[str(prediction_game.objs_map.size() + 1)] = null
	prediction_game.camera.limit_left = game.camera.limit_left
	prediction_game.camera.limit_right = game.camera.limit_right

func get_move_score(p2_move) -> int:
	for object in prediction_game.objects:
		object.free()
	prediction_game.objects.clear()
	
	# Need to clear out the dictionary, since we are not re creating the prediction game, like is done for ghosts
	# Note: need to take care to clear it out in a way that doesnt change the dictionary we reference, because
	# other objects rely on referencing the same dict the game references and updates
	var objs_to_remove = []
	for obj in prediction_game.objs_map:
		if obj != "P1" and obj != "P2":
			objs_to_remove.append(obj)
	for obj in objs_to_remove:
		prediction_game.objs_map.erase(obj)
		
	var timer_3 = CodeTimer.new("copy from")
	timer_3.start()
	copy_from(game)
	timer_3.end()
	print(timer_3.get_elapsed_str())
	
	prediction_game.p1.queued_action = "ContinueAuto"
	prediction_game.p1.queued_data = null
	prediction_game.p1.queued_extra = null
	prediction_game.p1.is_ghost = true
	prediction_game.ghost_p1_actionable = false

	prediction_game.p2.queued_action = p2_move["action"]
	prediction_game.p2.queued_data = p2_move["data"]
	prediction_game.p2.queued_extra = p2_move["extra"]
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
		#print("FRAME: " + str(predictor.current_tick) + ", P1 actionable: " + str(predictor.ghost_p1_actionable) + ", P2 actionable: " + str(predictor.ghost_p2_actionable))
		
		if (prediction_game.ghost_p1_actionable):
			# Setting an action when actionable seem necessary to continue the sim
			# todo: dig into the game's ghost to see if/how they get around this
			prediction_game.p1.queued_action = "ContinueAuto"
			if (p1_actionable_frame == null):
				p1_actionable_frame = prediction_game.current_tick
			return -1
		if (prediction_game.ghost_p2_actionable):
			prediction_game.p2.queued_action = "ContinueAuto"
			if (p2_actionable_frame == null):
				p2_actionable_frame = prediction_game.current_tick
			return 1
			
		# Early exit sim once both are actionable
		if p1_actionable_frame != null and p2_actionable_frame != null:
			break
	
	# Calculate advtange, taking care to handle unkown actionable frames from either player
	var adv_str
	if p1_actionable_frame == null and p2_actionable_frame == null:
		return 0
	elif p1_actionable_frame == null:
		return max_prediction_ticks - p2_actionable_frame + 1
	elif p2_actionable_frame == null:
		return p1_actionable_frame - max_prediction_ticks - 1
	else:
		return p1_actionable_frame - p2_actionable_frame
