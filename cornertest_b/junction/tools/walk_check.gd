extends "res://cornertest_b/junction/tools/capture.gd"
## Explicit QA entrypoint only. Does not alter the normal scene or actor registry.
const Driver = preload("res://cornertest_b/junction/tools/walk_driver.gd")
const Sim = preload("res://scripts/sim.gd")

var _qa_viewport: SubViewport

func _start() -> void:
	super._start()
	_qa_viewport = root.get_node("CaptureViewport") as SubViewport
	var main := _qa_viewport.get_child(0)
	var player := get_first_node_in_group("player") as CharacterBody3D
	var rig: Node = main.get("rig")
	if player == null or rig == null:
		push_error("[walk_check] missing original player or camera rig")
		quit(2)
		return
	# Screenshot setup freezes actors/camera. Resume their existing live code paths.
	player.set("_active", true)
	rig.set("_frozen", false)
	Sim.shot_mode = false
	Sim.frozen = false
	var driver := Driver.new()
	driver.name = "InputWalkQA"
	_qa_viewport.add_child(driver)
	driver.setup(player, (main.get("look") as Node).get("camera"), main, float(args.get("walk-check-timeout", "45")))
	driver.finished.connect(func(report: Dictionary): _finish_qa.call_deferred(report))


func _finish_qa(report: Dictionary) -> void:
	await _settle()
	var shot_path: String = args["shot"]
	var error := _qa_viewport.get_texture().get_image().save_png(shot_path)
	report["screenshot_error"] = error
	var report_path: String = args["walk-check-report"]
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "\t"))
	file.close()
	print("[walk_check] REPORT_SAVED ", report_path)
	print("SHOT_SAVED ", shot_path)
	quit(0 if report["passed"] and error == OK else 1)
