extends Node

##doesn't need mod priority
const MOD_PRIORITY = -10002

# more options parasite mode notes (where I try to force this code to work with moreOptions
# by adding onto more options so it works).
#
# when more options goes first, it thinks that its being loaded twice so gives an error of duplicate variables
# when AI goes first it does nothing bc it can't find the more_options files
#



##get path to scripts
func get_scripts(path):
	var scripts = []
	var dir = Directory.new()
	dir.open(path)
	
	if not dir.list_dir_begin() == OK:
		print("FAILED TO LOAD SCRIPTS")
		return
	
	while true:
		var file = dir.get_next()
		if file == "":
			break
		elif not file.begins_with('.') and file.ends_with(".gd"):
			scripts.append(file)
			
	dir.list_dir_end()
	
	return scripts

##initialize mod loader and loads scripts
func _init(modLoader = ModLoader):
	##put mod name here
	var mod_name = '_AIMOD'
	print("AI MOD INITIALIZED")
	##this calls the get scripts function to get all scripts at the location
	var scripts = get_scripts("res://%s/Scripts" % mod_name)
	##then loads every script into the mod loader
	for x in scripts:
		modLoader.installScriptExtension("res://%s/Scripts/%s" % [mod_name, x])
