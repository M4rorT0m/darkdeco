extends RefCounted
## Corner test: the shared PLAN of the city. Every region builds closed solids inside its own
## territory; these lines are the seams between territories. Units: meters; x = east (scene 1's
## screen right), d = depth north of the scene 1 camera (world z = -d), y up. The scene 1 camera
## stands at (0, 5.2, 0) and looks north (-Z).
##
## Territories in plan view (who builds what; solids may reach 0.3 m into a neighbour so no
## crack opens at a seam, but never share a coplanar face with it):
##   west      x <= X_CANYON_W: the left building and all land west of the canyon;
##             plus the left bridge: x X_CANYON_W .. X_CANYON_E, d D_BRIDGE_N .. D_BRIDGE_F,
##             with everything under its deck (arch, corbel, piers down into the haze)
##   canyon    the open canyon between the banks (x X_CANYON_W .. X_CANYON_E, any d, except the
##             bridge), the train viaduct (it runs diagonally north-east, see frame() in the old
##             regions/train_bridge.gd), and the mid-distance towers out to D_FAR
##   sky       everything beyond D_FAR in every direction: far skyline ring, sky dome, fog floor
##   bank      the east bank south of D_BANK_N: walkway deck with its understructure (the deck
##             and plaza floor run on north to D_PLAZA_F), shop, the right building proper, the
##             near right-edge block
##   junction  the east bank north of D_BANK_N and west of X_STREET_W: podium and terrace,
##             stairs, landing, gallery, the tower with the lit doorway, the recess wall, and
##             the cantilever tower above them (wherever it overhangs)
##   street    the east bank north of D_BANK_N and east of X_STREET_W: the street behind the
##             right building and the buildings along it
const X_CANYON_W := -14.4     ## west wall of the canyon = the left building's canyon wall (faces +X)
const X_CANYON_E := 14.8      ## east edge of the canyon at the plaza = the walkway slab's chasm edge
const X_WALK_WALL := 22.9     ## the right building's walkway wall (faces -X)
const D_BRIDGE_N := 57.42     ## left bridge deck, near face
const D_BRIDGE_F := 62.55     ## left bridge deck, far edge
const D_BANK_N := 61.0        ## north face of the right building proper (seam bank | junction, street)
const D_PLAZA_F := 77.0       ## the walkway / plaza floor (y 0) runs north to here
const X_STREET_W := 36.0      ## seam junction | street: the landing ends here, the street begins
const X_BANK_E := 96.0        ## east end of the right building proper
const D_FAR := 260.0          ## beyond this the world belongs to the sky / far skyline region

## Levels
const Y_WALK := 0.0           ## walkway, plaza, bridge deck
const Y_LANDING := 5.85       ## landing and street (regions/junction.gd: 5.77 at d 75.9 .. 5.92 at d 90)
const Y_DEEP := -600.0        ## everything that falls into the canyon ends in the fog down here

## The camera rail (cornertest/camera_rail.gd): keep this corridor free of solids, 4 m to every
## side of the line through these points (x, y, z).
const RAIL_CORRIDOR := [
	Vector3(0.0, 5.2, 0.0), Vector3(4.0, 5.2, -24.0), Vector3(1.0, 6.2, -52.0),
	Vector3(-3.0, 9.0, -72.0), Vector3(-6.0, 11.05, -84.5), Vector3(32.0, 11.05, -84.5),
]
