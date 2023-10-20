extends "res://characters/BaseChar.gd"

var is_ai = false;

func init(pos = null):
	.init(pos)
	
	is_ai = id == 2 and not is_ghost
