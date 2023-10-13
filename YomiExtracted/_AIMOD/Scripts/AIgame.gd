extends "res://game.gd"
##This code just updates the value of p2AI if game is singleplayer
##BASED ON MOREOPTIONS MOD BY Valkarin#1312
func start_game(singleplayer:bool, match_data:Dictionary):
	.start_game(singleplayer, match_data)
	if singleplayer:
		p2.isAI = match_data["P2AI"]
		

##fuck this shit (paragraph explains reasoning behind code)
#
# So as ticks process, the 4 variables p1_turn, p2_turn, p1.state_interruptable, etc.
# update over time. When all variables are true, the game goes to the next turn.
# However, when the AI is used somehow the code to update p1.state_interruptable is missed.
# This makes it so the code softlocks (like you're waiting for your opponent online). And
# the code below makes the tick process as normal, but if the softlock state happens then
# it will update p1.state_interruptable manually to prevent softlocking.
#
# It checks if p2 is AI so it shouldn't happen in a multiplayer match, but if an
# AI is overriding your opponents moves there's a bigger problem.
func process_tick():
	##normal process tick
	.process_tick()
	##if the very specific softlock state happens resolve it
	if p1_turn and not p1.state_interruptable and p2_turn and p2.state_interruptable and p2.isAI:
		p2.state_interruptable = false
		print("Oh God oh fuck softlock resolved")
