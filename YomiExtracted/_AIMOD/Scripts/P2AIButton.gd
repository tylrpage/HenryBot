extends "res://ui/GameSettingsPanelContainer.gd"
##This file is BASED ON MOREOPTIONS MOD BY Valkarin#1312
#
# Seriously tho this person saved my life cause like I can't deal with buttons 
# for the life of me.
#
# The purpose of this function is to load the button in and add it to the settings
# container.
#

onready var SettingContainer22 = get_node("VBoxContainer/ScrollContainer/GameSettingsContainer")

##TAKEN FROM MOREOPTIONS
##this code gets all Scenes from scenes folder
func get_scenes(path):
	var scenes = []
	var dir = Directory.new()
	dir.open(path)
	dir.list_dir_begin()
	print("path gotten")
	while true:
		var file = dir.get_next()
		if file == "":
			break
		elif not file.begins_with('.') and file.ends_with(".tscn") and not file.match("ModMain.gd"):
			scenes.append(file)
			
	dir.list_dir_end()
	return scenes

var AIButton = {}



##CODE TAKEN FROM MOREOPTIONS
##this sets up the P2AI button based on the moreoptions style of loading buttons
func _ready():
	process_priority = -10
	print("P2AIButton found")
	var mod_name = '_AIMOD'
	
	var scenes = get_scenes('res://%s/Scenes' % mod_name)
	#Adds to the UI
	print("Scene loaded")
	for x in scenes:
		var temp = load("res://%s/Scenes/%s" % [mod_name, x]).instance()
		##save scene in mod loader
		print(SettingContainer22)
		ModLoader.saveScene(temp, "res://ui/CSS/%s.tscn" % temp.name)
		if(SettingContainer22.get_node_or_null(temp.name) != null):
			return
		if(temp.name == "CharDistHeightContainer"):
			SettingContainer22.add_child_below_node(SettingContainer22.get_node("HBoxContainer3"), load("res://ui/CSS/%s.tscn" % temp.name).instance())
			continue
		
		SettingContainer22.add_child(load("res://ui/CSS/%s.tscn" % temp.name).instance())
	#this appends the AIButton code to the settings container
	AIButton = {
		##replace P2AIButton with P2AIButton/P2AI??
		"P2AI":SettingContainer22.get_node("P2AI"), 
	}
	
	settings_nodes.merge(AIButton)
