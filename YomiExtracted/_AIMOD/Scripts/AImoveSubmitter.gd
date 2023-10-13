extends "res://ui/ActionSelector/ActionButtons.gd"
#This is the core of the AI section
#
#
#
#
#

#General Notes:
#ReplayManager is always active, and appears to record each tick
#game.physics_process()referes to frame
#in base char in before tick, that's where the replay manager saves your moves

##declare variables to be used in the future##
#
# Variables in Input Variables:
	#UbuttonOptionsNames = all options available in string form
	#UbuttonOptions = all options in node/the actual buttons
	#UhurtBox = your position
	#EhurtBox = enemy's position
	#Ulast_vel = your last velocity
	#Elast_vel = the enemies last velocity
	#P1 = all active projectiles that came from you
	#P2 = all active projectiles that came from the enemy
	#"etc." = if there's multiple sources of projectiles (say minions or something else)
	 #they get their own array with the key being their name
	#Ucombo = your combo count
	#Ecombo = enemy's combo count
	
#
#
#
#
#


##record potential moves
var bestCombo
var inputVariables = {}
var bestOption = "ContinueAuto"
var officialExtra = null
var potentialOptions = []
var totalOptions = {}
var totalOptionsNum = 0
var tempInput = {'x': -5, 'y':-5}
var subInput
var DImove
var gameNode = null
##onready var gameLayer = get_node("GameLayer")

##these variables keep track of things that the AI may want to use
#onready var game_layer = $GameLayer
onready var totalTurns = 0

# Called when the node enters the scene tree for the first time.
#want to use so it can repeatedly access game state
func _ready():
#	print("AI move submitter ran")
	
	pass # Replace with function body.

##what is called to submit the AI's move
func determineBestOption():
	#ContinueAuto == do nothing, so is the base return result
	bestOption = "ContinueAuto"
#	gameLayer = get_node("GameLayer")
#	print(gameLayer)
	print("Total Turns: ")
	
	print(totalTurns)
#	print(fighter.state_machine.state)
	totalTurns+=1
	if gameNode == null:
		gameNode = Global.current_game
	# gameNode.objects prints all objects except P1, P2
	# gameNode.objs_map is .objects but with P1,P2
	#

	# If the fighter has an AI assigned to it, refer to the AI to pick the next
	# move. If it doesn't (AI reference == null), then start the random number
	# generator and pick a random move from the ones available.

	if fighter.get("AIEXTENSION") != null:
		print("Found fighter AI")
		##this inputs a lot of variables into the system
		
		#input all potential options (both names and button references
		var potentialOptionsNames = []
		for option in potentialOptions:
			potentialOptionsNames.append(option.action_name)
		potentialOptionsNames.append("ContinueAuto")
		inputVariables["UbuttonOptionsNames"] = potentialOptionsNames
		var potentialOptionsAA = potentialOptions
		inputVariables["UbuttonOptions"] = potentialOptionsAA
		
		#Input location of you and your opponent
		var hurtBoxAA = fighter.get_pos()
		inputVariables["UhurtBox"] = hurtBoxAA
		var enemyHurtBoxAA = fighter.opponent.get_pos()
		inputVariables["EhurtBox"] = enemyHurtBoxAA
		
		#get velocities of you and your opponent
		var last_velAA = fighter.last_vel
		inputVariables["Ulast_vel"] = last_velAA
		var oppLast_velAA = fighter.opponent.last_vel
		inputVariables["Elast_vel"] = oppLast_velAA
		
		#add combo counts
		var Ucombos = fighter.combo_count
		var Ecombos = fighter.opponent.combo_count
		inputVariables["Ucombo"] = Ucombos
		inputVariables["Ecombo"] = Ecombos
		
		
		#Input all objects that's aren't players: names
		#set each array to declare each player's objects
		var objectMap = {}
		#this gets the current game object if we don't already have it
		if gameNode == null:
			gameNode = Global.current_game
		# for each object in gameNode.objects:
			# object.disabled tells if it is on field or disabled
			# object.filename gives filename of object 
			#object.creator_name gives P1 or P2 depending on who made it
		
		#this creates a mini map that holds each creator and all their active
		#objects
		for object in gameNode.objects:
			#if the object was deleted move on to next
			if object.disabled:
				#apparently continue is a valid thing, I thought it was bad
				#practice for some reason
				continue
			#get creator
			var creatorName = object.creator_name
			#sort object by creator
			if objectMap.has(creatorName):
				objectMap[creatorName].append(object)
				continue
			#double check
			if not objectMap.has(creatorName):
				objectMap[creatorName] = [object]
		#add each array and add list
		inputVariables.merge(objectMap)
		
		
		##call calcMove which will be in the fighter's AI extension
		bestCombo = fighter.calcMove(inputVariables)
		
		##substitute current inputs with inputs that the AI picked
		bestOption = bestCombo["action"]
		subInput = bestCombo["input"]
		officialExtra = {"DI": {'x':bestCombo["DIX"],'y':bestCombo["DIY"]}, "feint": bestCombo["FEINT"], "reverse":bestCombo["REVERSE"]}
		officialExtra["FIRSTTIME"] = true
		print(bestCombo["DIX"])
		print(bestCombo["DIY"])
		
		##fighter.current_di = bestCombo["DI"]
	else:
	# this code picks a random move if nothing is available
		print("went for Random Gen")
		var rng = RandomNumberGenerator.new()
		rng.randomize()
#		print(potentialOptions.size())
		if potentialOptions.size() > 0:
			var randOption =  rng.randi_range(0,potentialOptions.size()-1)
			var tempOption = potentialOptions[randOption]
			bestOption = tempOption.action_name
			
		subInput = tempInput
		potentialOptions.clear()
		var newXDI = rng.randf_range(0,2)-1
		var newYDI = rng.randf_range(0,2)-1
		
		officialExtra = {"DI": {'x':newXDI,'y':newYDI}, "feint": false, "reverse":false}
		officialExtra["FIRSTTIME"] = true
		
		#var newXNudge = newXDI * 20
		#var newYNudge = newXDI * 20
		#fighter.current_nudge= {"x": String(newXNudge),"y": String(newYNudge)}
	print(bestOption)
	print("")
	



###OVEERWRITE### (until better sollution found)
#
# This overrides the func activate() in actionButtons.gd to do 2 things:
# 1. It takes the portion calculates whether a button will be shown and appends a
# portion of code that adds each button shown to potentialOptions[]. This creates
# an accurate list of all options the AI could realistically take. Options like
# free/continue auto don't normally appear in the list bc they're always available.
# NOTE: in the code, showing is always true, so the nested for loop is what stops
# buttons from appearing.
#
# 2. Adds a small addendum that checks if fighter.isAI, and calls
# determineBestOption() before autosubmitting the result to override the player.
# The way of doing this is based on the implementation of a dummy fighter (seen
# above where the AI submits its choice).
#
# NOTE: you have to override the entire function to correctly determine when
# the AI can correctly move

func activate(refresh = true):
	if visible:
		return 
	active = true
	var user_facing = game.singleplayer or Network.player_id == player_id
	if Network.multiplayer_active:
		if user_facing:
			$"%YouLabel".show()
			modulate = Color.white
			Network.action_submitted = false
		else :
			$"%YouLabel".hide()
			modulate = Color("b3b3b3")
	else :
		$"%YouLabel".hide()

	var showing = true
	if game.current_tick == 0:
		$"%UndoButton".set_disabled(true)
	else :
		$"%UndoButton".set_disabled(false)
	if Network.multiplayer_active or SteamLobby.SPECTATING:
		$"%UndoButton".hide()

	$"%ReverseButton".set_disabled(true)
	$"%ReverseButton".pressed = false
	$"%FeintButton".pressed = false

	current_action = null
	current_button = null
	var state = fighter.state_machine.state
	
	if showing:
		Network.turns_ready = {
			1:false, 
			2:false
		}
		show()

		

		for button in buttons:
			button.hide()
			button.set_disabled(true)
			if button.data_node:
				button.data_node.hide()
	


	if not user_facing:
		$"%SelectButton".disabled = true
	else :
		$"%SelectButton".disabled = game.spectating

	var cancel_into
	if not fighter.busy_interrupt:
		cancel_into = (state.interrupt_into if not fighter.state_hit_cancellable else state.hit_cancel_into)
		if turbo_mode and fighter.opponent.current_state().state_name != "Grabbed":
			if fighter.is_grounded():
				cancel_into.append("Grounded")
			else :
				cancel_into.append("Aerial")
		if fighter.feinting and fighter.opponent.current_state().busy_interrupt_type != CharacterState.BusyInterrupt.Hurt:
			cancel_into.append("Grounded")
			cancel_into.append("Aerial")
	else :
		cancel_into = state.busy_interrupt_into
	any_available_actions = false

	fighter_extra.hide()
	for button in buttons:
		var found = false
		for category in cancel_into:
			if not fighter.action_cancels.has(category):
				continue
			
			for cancel_state in fighter.action_cancels[category]:
				if not (cancel_state.state_name == button.action_name and cancel_state.is_usable() and (cancel_state.allowed_in_stance())):
					continue
				
				if cancel_state.state_name == state.state_name:
					if fighter.state_hit_cancellable and not state.self_hit_cancellable and not turbo_mode:
						continue
					elif not fighter.state_hit_cancellable and not state.self_interruptable and not turbo_mode:
						continue
				if fighter.state_hit_cancellable and cancel_state.state_name in state.hit_cancel_exceptions:
					continue
				elif fighter.state_interruptable and cancel_state.state_name in state.interrupt_exceptions:
					continue
				var excepted = false
				if fighter.state_hit_cancellable:
					for c in state.hit_cancel_exceptions:
						if c in cancel_state.interrupt_from:
							excepted = true
				if not excepted and fighter.state_interruptable:
					for c in state.interrupt_exceptions:
						if c in cancel_state.interrupt_from:
							excepted = true
				if excepted:
					continue
				found = true
				$"%ReverseButton".set_disabled(false)

				any_available_actions = true
				
				if showing:
					potentialOptions.append(button)
					button.set_disabled(false)
					button.show()
				break





	if showing:









		continue_button.set_pressed(true)
		continue_button.on_pressed()

	show_categories()
	
	if not fighter.busy_interrupt:
		fighter_extra.show()
		fighter_extra.show_options()
	fighter_extra.reset()
	
	if fighter.dummy:
		on_action_submitted("ContinueAuto", null)
		hide()

	if fighter.isAI:
		determineBestOption()
		on_action_submitted(bestOption,subInput,officialExtra)
		
	if fighter.will_forfeit:
		on_action_submitted("Forfeit", null, null)
		fighter.dummy = true

	fighter.any_available_actions = any_available_actions
	if user_facing and $"%AutoButton".pressed:
		if not any_available_actions:
			print("no available actions!")
			on_action_submitted("Continue", null)
			current_action = "Continue"
	$"%ReverseButton".hide()
	yield (get_tree(), "idle_frame")
	if not $"%ReverseButton".disabled:
		$"%ReverseButton".show()

	if is_instance_valid(continue_button):
		continue_button.show()
		continue_button.set_disabled(false)

	button_pressed = false
	send_ui_action("Continue")
	if user_facing:
		if Network.multiplayer_active:
			yield (get_tree().create_timer(0.25), "timeout")
		$"%SelectButton".shortcut = preload("res://ui/ActionSelector/SelectButtonShortcut.tres")






	if player_id == 1:
		if Network.p1_undo_action:
			var input = Network.p1_undo_action
			on_action_submitted(input["action"], input["data"], input["extra"])
			Network.p1_undo_action = null
	if player_id == 2:
		if Network.p2_undo_action:
			var input = Network.p2_undo_action
			on_action_submitted(input["action"], input["data"], input["extra"])
			Network.p2_undo_action = null
