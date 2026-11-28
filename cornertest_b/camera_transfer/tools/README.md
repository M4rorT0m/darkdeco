# Local camera QA on macOS

This runner opens the real main scene directly under the root and assigns `current_scene`
through Godot's normal scene lifecycle. The root window stays minimized and `NO_FOCUS`;
forced rendering and fixed viewport scaling produce exactly 1672 × 941 pixels even when
Cocoa rounds the native window dimensions. No shared framework or actor is replaced.

From the repository root:

```sh
python3 cornertest_b/camera_transfer/tools/capture.py cornertest_b/captures/camera_transfer/start.png --scene cornertest --extra=--par=0,0 --extra=--no-hud
python3 cornertest_b/camera_transfer/tools/capture.py cornertest_b/captures/camera_transfer/turn.png --extra=--rail=58 --extra=--orbit=45 --extra=--no-hud
python3 cornertest_b/camera_transfer/tools/capture.py cornertest_b/captures/camera_transfer/controls --controls --timeout=60
python3 cornertest_b/camera_transfer/tools/capture.py cornertest_b/captures/camera_transfer/sweep --sweep=121 --timeout=600
python3 cornertest_b/tools/verify.py --existing --out cornertest_b/captures/camera_transfer/sweep
```

`--rail` retains the active camera's meter-based contract. The dense sweep requires the
transferred rig's normalized `set_debug_progress(0..1)` hook. It saves nine normal frames,
121 magenta/green pairs, and a manifest compatible with the existing verifier. Each pair
settles for two completed draws per color. The single-frame runner also supports the
unchanged GitHub camera or `--scene=city`.

`--controls` first keeps the original player still and checks physical Q/E state plus
the existing mouse/Tab/R event handler. Three short real Input walks on the start walkway
then verify meter progress during manual orbit, during overview, and while walking back.
The test checks that wheel zoom preserves automatic following, overview drag/Q preserve
automatic walking-camera mode after Tab, and R preserves the player's current position.
It writes `controls.json` and ten screenshots. This is a camera-control
check, not a full route traversal or operating-system mouse-delivery test. It never writes
a player pose or velocity; movement uses the untouched player controller and collisions.

The verified pre-transfer baseline is `cornertest_b/captures/camera_transfer/baseline/original_root.png`, with no parallax or
HUD. The first successful root-lifecycle validation reported no errors and saved 1672×941.
The sweep and control modes should be run against the final camera adapter before their
results are reported as passed.
