extends Node3D
## The printing hall's people (press/regions/hall.gd): static figures from the game's own rig
## (scripts/actors/person_rig.gd), never a new character. Two dock hands on the loading dock
## (east face, hall.gd MEN: one by the paper stacks at the open door, one near the open edge,
## looking out). The dock's wall plane is HALF_HALL + hall.gd PIER_OUT.
## The rig has no work clothes: the plain coat with the hat off, in dark work colours (as the
## casino tower's dock worker). Painted shadows: hall.gd _shadows() at the same feet.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips it.

const Plan = preload("res://press/plan.gd")
const Hall = preload("res://press/regions/hall.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

const WORKER := {"coat": "#1a2226", "trousers": "#161c20", "shoes": "#0c0b0a", "skin": "#5a4232",
	"hand": "#5a4232", "hair": "#120e0c", "hat_on": false}


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var y := Plan.dock_y()
	var i := 0
	for m in Hall.MEN:
		var rig: Node3D = PersonRig.new()
		rig.name = "dock_hand_%d" % i
		rig.setup(world, WORKER.duplicate())
		rig.position = Vector3(Plan.HALF_HALL + Hall.PIER_OUT + float(m[0]), y, -float(m[1]))
		rig.rotation.y = float(m[2])
		add_child(rig)
		i += 1
	print("[hall_people] %d dock hands" % Hall.MEN.size())
