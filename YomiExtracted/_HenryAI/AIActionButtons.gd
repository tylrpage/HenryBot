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

var p1_initial_prop_list
var p2_initial_prop_list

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
		
		p1_initial_prop_list = get_props_to_save(prediction_game.p1)
		p2_initial_prop_list = get_props_to_save(prediction_game.p2)
		
		var props = []
		for prop in p2_initial_prop_list:
			if prop["usage"] & 1 << 13:
				props.append(prop["name"])
		
		# Needed to keep the game looking correct, otherwise the prediction game's camera is used
		game.camera.make_current()
		
func get_props_to_save(node: Node):
	var ret = []
	for prop in node.get_property_list():
		# Get all props with PROPERTY_USAGE_STORE_IF_NULL set, these seem to be the ones we want to copy
		if prop["usage"] & 1 << 13 > 0:
			# These props come with extra data, the actual value
			prop["value"] = node.get(prop["name"])
			if prop["name"] == "lasso_projectile":
				var x = 0
			ret.append(prop)
	return ret
	
func restore_node(node: Node, initial_props: Array):
	for prop in initial_props:
		if prop["name"] == "lasso_projectile" and node.get("lasso_projectile") != null:
				var x = 0
		node.set(prop["name"], prop["value"])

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
			var adv = get_move_score(p2_move)
			print("Next action: " + str(next_action) + ", predicted adv: " + str(adv))
	
			# Visually lock in, so that the player can see the ai decided something
			locked_in = true
		else:
			on_action_submitted(next_action, next_data, next_extra)
			
func get_move_score(p2_move) -> int:
	var timer_1 = CodeTimer.new("clear objects")
	timer_1.start()
	for object in prediction_game.objects:
		object.free()
	prediction_game.objects.clear()
	timer_1.end()
	print(timer_1.get_elapsed_str())
	
	# May need this restore functionality in the future?
	#restore_node(prediction_game.p1, p1_initial_prop_list)
	#restore_node(prediction_game.p2, p2_initial_prop_list)
	
	# Need to clear out the dictionary, since we are not re creating the prediction game, like is done for ghosts
	# Note: need to take care to clear it out in a way that doesnt change the dictionary we reference, because
	# other objects rely on referencing the same dict the game references and updates
	var timer_2 = CodeTimer.new("clear dict")
	timer_2.start()
	var objs_to_remove = []
	for obj in prediction_game.objs_map:
		if obj != "P1" and obj != "P2":
			objs_to_remove.append(obj)
	for obj in objs_to_remove:
		prediction_game.objs_map.erase(obj)
	timer_2.end()
	print(timer_2.get_elapsed_str())
		
	var timer_3 = CodeTimer.new("copy to")
	timer_3.start()
	game.copy_to(prediction_game, true)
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
		#print("FRAME: " + str(prediction_game.current_tick) + ", P1 actionable: " + str(prediction_game.ghost_p1_actionable) + ", P2 actionable: " + str(prediction_game.ghost_p2_actionable))
		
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
