extends "res://ui/UILayer.gd"
## This file is BASED ON MOREOPTIONS MOD BY Valkarin#1312
#
# Awesome mod btw
#

onready var gameSetting22 = $"%CharacterSelect".get_node("GameSettingsPanelContainer/VBoxContainer/ScrollContainer/GameSettingsContainer")

##this makes sure that the ai option isn't available if the multiplayer button is pressed
##idk if this works
func _on_singleplayer_pressed():
	gameSetting22.get_node("%s/" % "P2AI").visible = true
	._on_singleplayer_pressed()

func on_multiplayer_pressed():
	gameSetting22.get_node("%s/" % "P2AI").visible = false
	.on_multiplayer_pressed()
