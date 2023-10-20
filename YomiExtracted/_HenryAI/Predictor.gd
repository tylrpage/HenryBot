extends Node2D

const max_prediction_ticks = 100
const max_states_stack_size = 3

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
	
func reduce_state_stack(o: BaseObj) -> Array:
	var removed: Array = []
	var extra_count = o.state_machine.states_stack.size() - max_states_stack_size
	if (extra_count > 0):
		for i in extra_count:
			# add it in "backwards" so its gets re added in the right order
			removed.push_front(o.state_machine.states_stack.pop_front())
	return removed
	
func re_add_state_stack(o: BaseObj, removed_states: Array):
	for state in removed_states:
		o.state_machine.states_stack.push_front(state)
	
func remove_non_stacked_states(o: BaseObj, state_stack: Array) -> Dictionary:
	var state_stack_names = []
	for state in state_stack:
		state_stack_names.append(state.name)
	
	var non_current_states = {}
	for state in o.state_machine.states_map:
		if not (state in state_stack_names):
			non_current_states[state] = o.state_machine.states_map[state]
			
	for non_current_state in non_current_states:
		o.state_machine.states_map.erase(non_current_state)
		
	return non_current_states

func add_states(o: BaseObj, states: Dictionary):
	for state in states:
		o.state_machine.states_map[state] = states[state]

# Copies game state from game into our predicton game, meant to be faster than Game.copy_to()
func copy_from(game:Game):
	var p1_removed_stack_elements: Array = reduce_state_stack(game.p1)
	var p2_removed_stack_elements: Array = reduce_state_stack(game.p2)
	var p1_removed_states: Dictionary = remove_non_stacked_states(prediction_game.p1, game.p1.state_machine.states_stack)
	var p2_removed_states: Dictionary = remove_non_stacked_states(prediction_game.p2, game.p2.state_machine.states_stack)
	
	game.copy_to(prediction_game)
	
	re_add_state_stack(game.p1, p1_removed_stack_elements)
	re_add_state_stack(game.p2, p2_removed_stack_elements)
	add_states(prediction_game.p1, p1_removed_states)
	add_states(prediction_game.p2, p2_removed_states)

# simulates moves and returns a score
func get_move_score(p1_move, p2_move) -> int:
	# Free and clear objects and effects, game.copy_to() also does this but
	# sometimes the entries in effects can be null which game.copy_to() doesnt
	# check for, resulting in an error. So we clear it ourselves here
	for object in prediction_game.objects.duplicate():
		if is_instance_valid(object):
			object.free()
	prediction_game.objects.clear()
	for fx in prediction_game.effects.duplicate():
		if is_instance_valid(fx):
			fx.free()
	prediction_game.effects.clear()
	
	# Need to clear out the dictionary, since we are not re creating the prediction game, like is done for ghosts
	# Note: need to take care to clear it out in a way that doesnt change the dictionary we reference, because
	# other objects rely on referencing the same dict the game references and updates
	var objs_to_remove = []
	for obj in prediction_game.objs_map:
		if obj != "P1" and obj != "P2":
			objs_to_remove.append(obj)
	for obj in objs_to_remove:
		prediction_game.objs_map.erase(obj)
		
	prediction_game.current_tick = -1
	prediction_game.ghost_tick = 0
		
	copy_from(game)
	
	prediction_game.p1.queued_action = p1_move["action"]
	prediction_game.p1.queued_data = p1_move["data"]
	prediction_game.p1.queued_extra = p1_move["extra"]
	prediction_game.p1.is_ghost = true
	prediction_game.ghost_p1_actionable = false

	prediction_game.p2.queued_action = p2_move["action"]
	prediction_game.p2.queued_data = p2_move["data"]
	prediction_game.p2.queued_extra = p2_move["extra"]
	prediction_game.p2.is_ghost = true
	prediction_game.ghost_p2_actionable = false
	
	var p1_actionable_frame = null
	var p2_actionable_frame = null
	# -1, 0, or 1, depending on if p2 was hit, neither, or p2
	var hit_mult: int = 0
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
			# This means we landed a hit
			if (prediction_game.p2.current_state().get("hitstun") != null):
				var current_state = prediction_game.p2.current_state()
				# Calculate how much frame advantage we get from this hit
				# Note: this is not exact because they could recover quicker if they go from HurtAerial to HurtGrounded
				p2_actionable_frame = current_state.hitstun - current_state.current_tick + prediction_game.current_tick
				hit_mult = -1
				break
				
		if (prediction_game.ghost_p2_actionable):
			prediction_game.p2.queued_action = "ContinueAuto"
			if (p2_actionable_frame == null):
				p2_actionable_frame = prediction_game.current_tick
			if (prediction_game.p1.current_state().get("hitstun") != null):
				var current_state = prediction_game.p1.current_state()
				p1_actionable_frame = current_state.hitstun - current_state.current_tick + prediction_game.current_tick
				hit_mult = 1
				break
			
		# Early exit sim once both are actionable
		if p1_actionable_frame != null and p2_actionable_frame != null:
			break
	
	# Calculate frame advantage, taking care to handle unknown actionable frames from either player
	var frame_advantage: int = 0
	if p1_actionable_frame == null and p2_actionable_frame == null:
		frame_advantage = 0
	elif p1_actionable_frame == null:
		frame_advantage = max_prediction_ticks - p2_actionable_frame + 1
	elif p2_actionable_frame == null:
		frame_advantage = p1_actionable_frame - max_prediction_ticks - 1
	else:
		frame_advantage = p1_actionable_frame - p2_actionable_frame
		
	# "bucket" the frame advantage, the idea being that some small advantages or disadvantages
	# arent that big of a deal
	var frame_adv_score: int = 0
	if frame_advantage < -5:
		frame_adv_score = -2
	elif frame_advantage < -1:
		frame_adv_score = -1
	elif frame_advantage <= 1:
		frame_adv_score = 0
	elif frame_advantage <= 5:
		frame_adv_score = 1
	else:
		frame_adv_score = 2
		
	# Getting a hit (or getting hit) is weighted a lot more heavily
	var hit_mult_score = hit_mult * 10
	var final_score = frame_adv_score + hit_mult_score
		
	return final_score
