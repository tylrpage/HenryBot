extends "res://ui/CSS/CharacterSelect.gd"

#onready var gameSetting = $"%GameSettingsContainer"

func get_scenes(path):
	var scenes = []
	var dir = Directory.new()
	dir.open(path)
	dir.list_dir_begin()
	
	while true:
		var file = dir.get_next()
		if file == "":
			break
		elif not file.begins_with('.') and file.ends_with(".tscn") and not file.match("ModMain.gd"):
			scenes.append(file)
			
	dir.list_dir_end()
	
	return scenes

#I don't know what this does I just think I need it for things to not break at
# a molecular level
