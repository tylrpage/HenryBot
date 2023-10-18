extends Node

##initialize mod loader and loads scripts
func _init(modLoader = ModLoader):
	print("Henry AI Mod Initializing")
	modLoader.installScriptExtension("res://_HenryAI/AIBaseChar.gd")
	modLoader.installScriptExtension("res://_HenryAI/AIActionButtons.gd")
	modLoader.installScriptExtension("res://_HenryAI/FastCopyObjectState.gd")
