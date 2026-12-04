extends Node3D
## The deck crew of CENTRAL's four landing decks (police/regions/decks.gd): two or three static
## figures per deck from the game's own rig (scripts/actors/person_rig.gd), standing on the lit
## floor in front of the hangar mouth, seen as dark silhouettes against its glow.
## LIGHT: as press/actors/entry_people.gd: the rig's painted two-tone light used as a warm RIM,
## the key pointing at the hangar mouth behind each figure; each figure its own material copy.
## Actor module contract (scripts/actors/actors.gd): a Node with `setup(world, opts)`.
## --no-figures skips them.

const Plan = preload("res://police/plan.gd")
const Decks = preload("res://police/regions/decks.gd")
const PersonRig = preload("res://scripts/actors/person_rig.gd")

const MAN := {"coat": "#1b2125", "hat": "#121416", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#15191c", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const MAN_LIGHT := {"coat": "#2a2a26", "hat": "#1a1a18", "skin": "#4a382c", "hand": "#4a382c", "hair": "#0e0c0b",
	"trousers": "#1c1e1e", "shoes": "#0c0b0a", "hat_on": true, "detail": 1}
const RIM_MUL := Vector3(2.3, 1.7, 1.15)
const RIM_ADD := Vector3(0.26, 0.14, 0.04)
const SHADOW_MUL := Vector3(0.8, 0.82, 0.86)
const RIM_EDGE := 0.25

## Per deck: [a, o out from the hood's front (negative: inside the hood), facing] with facing as
## an angle in the deck's plane (0 = looking out over the deck, PI/2 = toward +a).
## They use the deck's gear (decks.gd _gear): one at the fuel pump (+a), one by the crates or the
## hoist (-a), one at the mouth.
const CREW := {
	"s": [[-3.5, -2.0, 0.0], [19.4, 5.1, 1.5708], [-19.1, 9.4, -1.5708]],
	"e": [[2.5, -1.5, 0.2], [19.4, 5.2, 1.4]],
	"n": [[-6.0, -2.2, -0.3], [19.4, 5.0, 1.7], [-17.6, 13.0, -1.5708]],
	"w": [[9.0, -1.8, 3.1], [-19.1, 9.6, -1.4]],
}


func setup(world, opts: Dictionary) -> void:
	if opts.has("no-figures"):
		return
	var i := 0
	for side in Plan.SIDES:
		var y := Plan.deck_y(side)
		var o0 := Plan.HALF_CORE + Decks.HOOD_OUT
		var nw := Plan.side_n(side)
		var rw := Decks._rw(side)
		var m: Vector2 = Decks.mouth(side)
		for f in CREW[side]:
			var a := float(f[0])
			var feet := Decks._p(side, a, o0 + float(f[1]), y)
			# the light: the hangar mouth behind the figure, a little above its chest
			var src := Decks._p(side, clampf(a, -m.x * 0.5, m.x * 0.5), Plan.HALF_CORE, y + 3.0)
			var key := (src - (feet + Vector3(0, 1.3, 0))).normalized()
			var t := float(f[2])
			var face := nw * cos(t) + rw * sin(t)
			var rig: Node3D = PersonRig.new()
			rig.name = "deck_crew_%d" % i
			rig.setup(world, (MAN_LIGHT if i % 3 == 1 else MAN).duplicate())
			rig.position = feet
			rig.rotation.y = atan2(face.x, face.z)
			add_child(rig)
			_own_material(rig, key)
			i += 1
	print("[deck_crew] %d figures on the four decks" % i)


func _own_material(rig: Node, key: Vector3) -> void:
	var shared = PersonRig.person_material(rig.world)
	var mine: ShaderMaterial = shared.duplicate()
	mine.set_shader_parameter("key_dir", key)
	mine.set_shader_parameter("key_edge", RIM_EDGE)
	mine.set_shader_parameter("lit_mul", RIM_MUL)
	mine.set_shader_parameter("lit_add", RIM_ADD)
	mine.set_shader_parameter("shadow_mul", SHADOW_MUL)
	var stack: Array = [rig]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and (n as MeshInstance3D).material_override == shared:
			(n as MeshInstance3D).material_override = mine
		for c in n.get_children():
			stack.append(c)
