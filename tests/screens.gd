extends SceneTree
## Moves between screens the way players do, and looks at what is left behind. Run: tools/check.sh

var failed := 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = load("res://game/main.tscn").instantiate()
	main.opens_at_home = false
	root.add_child(main)
	await _one_island(main, "the menu")
	await _type_a_wrong_code(main)
	await _one_island(main, "the menu after a wrong code")
	await _type_a_wrong_code(main)
	await _one_island(main, "the menu after a second wrong code")
	main._start().session.play_alone("Ann", 7)
	await _one_island(main, "a quick game")
	main._leave_match()
	await _one_island(main, "the menu after a game")
	quit(1 if failed > 0 else 0)


func _type_a_wrong_code(main: Node) -> void:
	var net := Meetpoint.new()
	main._join(net, "NOGAME")
	net.refused.emit("no-room")
	await process_frame


## Every island brings its own sun, so a second one washes out the picture.
func _one_island(main: Node, where: String) -> void:
	await process_frame
	await process_frame
	var islands := main.find_children("*", "WorldView", true, false).size()
	if islands == 1:
		print("ok: one island in ", where)
	else:
		failed += 1
		printerr("FAILED: %d islands in %s" % [islands, where])
