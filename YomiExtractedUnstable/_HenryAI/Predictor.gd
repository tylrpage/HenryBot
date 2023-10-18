extends Node2D

var prediction_game

func init(match_data: Dictionary):
	prediction_game = preload("res://Game.tscn").instance()
	prediction_game.is_ghost = true
	prediction_game.ghost_hidden = true
	prediction_game.ghost_freeze = false
	add_child(prediction_game)
	prediction_game.start_game(true, match_data)

func copy_from(game:Game):
	game.copy_to(prediction_game)
	print("pred copy")
