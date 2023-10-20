class_name CodeTimer

var start_time
var end_time
var name

func _init(name: String):
	self.name = name

func start():
	start_time = Time.get_ticks_usec()
	
func end():
	end_time = Time.get_ticks_usec()

func get_elapsed() -> int:
	return (end_time - start_time) / 1000.0
	
func get_elapsed_str() -> String:
	return "elapsed (%s): %f ms" % [name, get_elapsed()]
