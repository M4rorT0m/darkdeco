extends "res://cornertest_b/tools/capture.gd"
## A static minimized scene may stop producing frame_post_draw on macOS.
## Pump the offscreen render explicitly; original capture/sweep ownership is unchanged.

var _capture_frames := 0

func _initialize() -> void:
	Engine.max_fps = 60
	process_frame.connect(_draw_offscreen)
	super._initialize()


func _draw_offscreen() -> void:
	_capture_frames += 1
	if _capture_frames == 1 or _capture_frames == 16:
		print("[junction_capture] forced draw frame=", _capture_frames)
	RenderingServer.force_draw(false)
