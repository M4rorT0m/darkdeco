# Seat: notes

Files: `casino/actors/seat.gd` (the detective's chair, the click, the sit sequence),
`casino/actors/players.gd` (the five seated players), this file. No other file was edited.
Last posted frames: `screenshots/casino/seat_06.png` (end of the live run, table stage),
`seat_04` (the sequence, six moments), `seat_03` (the whole run from the rail's end),
`seat_07` (entry frame + hover light), `seat_08` (side check), `seat_09` (standing up),
`seat_10` (walking round the table).

## How to trigger it
- **In the game:** walk toward the table. Within 12 m of the table's axis, in the open floor
  between the staircase and the slot machines (`CLICK_R`, `CLICK_X`), the detective's chair
  answers the mouse: a thin amber rim around its outline and a soft warm lift. Left click: he
  walks to the chair and sits. Right click, or hold a move key for 0.3 s: he stands up again.
  A move key during his walk to the chair cancels it.
- **In a shot:**
  - `python tools/shot.py OUT.png --scene casino --extra=--rail=1 --extra=--sit --frames N`:
    the live run. Frame N is the moment N / 60 s after the start: his walk to the chair takes
    about 3.3 s from `--rail=1`, the sequence 5 s, the camera's glide about 3 s more (frame
    640 is the final picture).
  - `--extra=--sit-at=T`: the sequence held at T seconds (0..5), no walk, any camera
    (`--pose=...`, `--stage=table`). `--sit-at=5 --stage=table` is the last frame.
  - `--extra=--seat-hover`: the hover light on.
  - Checks: `--sit-from=X,Z` (start him elsewhere, e.g. `2.6,-52.6` beyond the table),
    `--sit-up=S` (stand up S seconds after sitting), `--seat-debug` (prints the states and the
    chair's click outline in pixels).

## How the sequence is driven
- `seat.gd` owns a small state machine: `FREE` (the keyboard has him) -> `APPROACH` (walk to
  the chair's side) -> `SEQ` (the timed sequence) -> `SEATED`; standing up is `SEQ` backward.
- From the click until he stands beside the chair again, **this script moves him, without
  physics**: it sets `player._active = false` (the controller's `_physics_process` then
  returns at once), writes `player.global_position / yaw / phase / gait` and calls
  `player._apply_pose()`, so the walk is the game's own gait. Giving back: velocities and
  springs zeroed, `_active` restored. The table and chairs are one collider block in `nav.gd`;
  he is never run against it. He is handed back 0.26 m outside that block.
- The walk: a straight line, or round the table along an oval 0.45 m outside the collider
  block if the line would cut through it (the short way round, corners rounded), height from
  the dais cone of `nav.gd`.
- The sequence is a pure function of its time `tau` (`_apply`), 5 s: hand to the chair's back
  (0.05-0.6), the chair slides out 0.35 m with the hand on it (0.5-1.3), he lets go and steps
  round the seat's corner (1.35-2.75, the walk cycle at 0.7), lowers himself with planted feet
  (leg IK, the body bows, 2.7-3.65), the chair slides in under him with his hands on the seat
  (3.65-4.5), hands up onto the rail (4.3-5.0). All stretches are smoothstep-eased and overlap.
  Seated he is the rig's `pose_sit`, like the other players.
- He takes the chair's OPEN side (the sitter's right): the lady sits on the other side.
- `set_stage("table")` is called at `T_STAGE` = 3.65 s, the moment he is down, not at the very
  end, so the camera's glide overlaps the chair sliding in. Move it to `T_END` if the camera
  should wait. `set_stage("walk")` is called when he starts to stand up.
- **Shot mode:** `Sim.frozen` does not stop it. With `--sit` the script counts 1/60 s per
  rendered frame, and sets `Engine.max_fps = 60` for that shot, because the camera rig runs
  live with `--sit` (real time): so frame N is N / 60 s for both. `--sit-at` needs none of this.

## The players (`players.gd`)
- Five figures of the game's rig at true scale, `pose_sit`, on the chairs `CP.HANDS`
  (0, 3, 5, 7, 8): dinner jacket, lady, silver, trench, specs. Seen from the hall the order
  is the second concept's.
- No hats: `brim_scale` 0.5 draws the rig's brim inside the head, the crown gets the hair's
  color and is pressed to 45 % of its height in the figure's own mesh instance (`relight`,
  `hair`). The lady: hairline lower (`hair_y`), slim build, slim legs, a V of skin at the neck
  (the rig's sweater / shirt panels in skin tone). Glasses are skipped.
- Light without lights: `relight` repaints each rig's meshes once in two flat tones per part
  (cfg = shadow tone, `lit` = warm tone); a face is lit when it looks to the figure's front
  and up, where the chandelier is. The coat's skirt (re-lofted by the rig every frame) stays
  in the shadow tone.
- Idle from `Sim.t`: breathing, a head turn about every 7-11 s, and a gesture per figure:
  silver and trench bring a hand to the chin (both at t = 0, as in the concept), the lady and
  specs reach out to their whisky glass (`CP.GLASSES`; t 19-24 and t 7-11). The glasses are the
  centerpiece's static props, so a hand goes to the glass and rests on it; nothing is lifted.
- Sitting fit: hips 9 cm above the seat top and 6 cm behind its middle, thighs 78 deg, feet
  flat; forearms on the rail's crown (`RAIL_TOP` from the centerpiece's constants) with the
  elbows swung out (`reach(..., elbow_out)`); the coat's hem is laid on the seat (`seat_hem`:
  the rig's own `pose_sit` hangs it 0.4 m down, through a chair's seat).

## Interfaces I rely on
- `centerpiece.gd`: `CHAIRS`, `PLAYER_CHAIR`, `HANDS`, `GLASSES`, `chair_xform(i)`,
  `build_chair(b)`, and the constants `CX, CD, PLAT, T_RX, T_RZ, CHAIR_OFF, CHAIR_W, CHAIR_H,
  FELT_Y, RAIL_H, RAIL_W`. The seat top (0.48) and the glass's place (0.17 past the felt's
  edge, 0.34 to the side away from the detective) are copied numbers: `players.gd` `SEAT_TOP`,
  `glass_at`. If the chair's seat height or the glass moves, change them there.
- `camera_rail.gd`: group `"casino_camera"`, `set_stage("table" / "walk")` (guarded: without it
  nothing happens). It reads `--sit` itself to run live in a shot.
- `nav.gd`: the oval block 2.8 x 2.25 around the table (`KEEP_OUT`, `AROUND` in `seat.gd` are
  that plus 0.2 / 0.45) and the dais cone (`ground_y`).
- `scripts/actors/player.gd`, read and written from outside, not edited: `_active`, `yaw`,
  `phase`, `gait`, `rig`, `stride_world`, `_apply_pose()`, and the spring state that is reset
  (`_vel_v`, `_prev_hv`, `_yaw_v`, `_lean`, `_bank`, `_arms`, `_hem`, `_hem_v`).
- `scripts/actors/person_rig.gd`, not edited: `pose_sit`, `leg_ik`, `_set_leg`,
  `_update_skirt`, the joint nodes, `cfg` (swapped between the walking cfg and a sitting copy).

## Shared-file edits
None.

## Open problems
- The click itself (mouse over the chair, left / right button, move key) could not be run
  here: shots have no pointer. What was checked in shots: the click outline (`--seat-debug`
  prints it; it matches the chair's pixels at the rail's end), the walk, the sequence, standing
  up and the hand-back (`--sit`, `--sit-from`, `--sit-up`). Please try the click in the game.
- Standing up is the sequence backward, so he steps out backward and pushes the chair in last.
- While he steps round the seat's corner the feet follow the walk cycle, not exact footfalls;
  from the game's cameras it is three small steps.
- His hand rests on the chair's back; fingers do not close (the rig has no fingers).
- The players' crowns are still a little high for hair when seen close from the side.
- During the hover the lift is additive; on the chair's lit top edge it is barely visible,
  the rim carries it there.
- No `.uid` files exist yet for the two new scripts (the editor writes them; it was not run).
