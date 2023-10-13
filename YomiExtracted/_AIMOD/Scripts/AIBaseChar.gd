extends "res://characters/BaseChar.gd"

#This piece of code adds onto BaseChar to grant additional variables to enableAI




# Declares vars that determine if character is controlled by AI.
var isAI = false
var AIDISubmitted = true
var actualAI = null
var currentAIDI = {'x': 0, 'y': 0}
var currentAINudge = {'x': 0, 'y': 0}
var averageOpponentDisplacement = 0
var tempDI = null
var tempNUDGE = null
# Called when the node enters the scene tree for the first time
func _ready():
	print("AI BaseChar found")
	pass

#this is called whenever di is updated
#
# process extra turns the DI coordinates into a vector node.
# what this code does is check if the fighter is ai and has the "FirstTry" key
# , which signifies if the AI just submitted the move.
# If it is an AI and has the key, then it determines the value of the key
# if True then it processes the DI input as normal, but if it isn't then it doesn't
# process anything. Instead it ensures that the di and nudge values are the same.
#
# This is to get around the problem of the AI's DI value updating to what the P2's
# wheel is. Another possible way is to only submit the value after P1 enters what they
# what to do, but my way intends to have the AI submit its action immediately
# This code just assigns values to current_di and current_nudge
#
# in game.gd it calls tick, which then calls tick_before then tick for each character
# In tick_before, the code gets all values from input then calls process_extra
func process_extra(extra):
	
#	if not is_ghost:
#		print(extra)
	#is fighter is an AI but isn't the ghost
	if isAI and not is_ghost and not ReplayManager.playback and extra.has("FIRSTTIME"):
		#PROBLEM: If the AI hasn't already submitted a move
		if extra["FIRSTTIME"]:
			print("Processing extra for AI")
			print(extra)
			.process_extra(extra)
			#don't think reassigning is needed
#			tempDI = current_di
#			tempNUDGE = current_nudge
			extra["FIRSTTIME"] = false
#		else:
#			current_di = tempDI
#			current_nudge = tempNUDGE
	else:
#		print("Skipped firstTry")
		.process_extra(extra)
	


#NOTE:
#The following functions are more for extra use in case another area needs it
#They may not actually be used anywhere.

#[returns whether a fighter is controlled by an AI]
#
# The way the code works, a players actions will be overwritten by AI if isAI is
# true.
func isAI():
	return isAI

# [Returns whether the fighter has a node for AI]
func hasAI():
	if actualAI != null:
		return true
	return false
	
#This function will assign a node (likely a pointer to actualAI)
#
func giveAI(AINODE):
	actualAI = AINODE



# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
#	pass
