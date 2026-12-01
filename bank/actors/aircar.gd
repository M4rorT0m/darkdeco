extends Node3D
## One restrained armored streamliner hovering in the L4 value-transport bay.
## Body and cockpit are closed solids. Only a small idle rise, no traffic simulation.
const Plan = preload("res://bank/plan.gd")
const Kit = preload("res://bank/kit.gd")
const Sim = preload("res://scripts/sim.gd")
var home_y := 0.0
func setup(world,opts: Dictionary) -> void:
	if opts.has("no-aircar"):
		return
	position = Vector3(57.5,Plan.dock_y()+1.2,-1)
	home_y = position.y
	var b = world.new_builder(self,"bank_aircar")
	b.fog = 1.0
	# Nose to the east, low and long; no wheels in the airborne universe.
	var sections := [[-4.6,0.3,0.8,0.55],[-3.0,0.0,1.2,1.5],[2.5,0.1,1.1,1.5],[4.6,0.35,0.85,0.65]]
	for i in sections.size()-1:
		b.loft(_section(sections[i]),_section(sections[i+1]),Kit.pier)
	# Slanted windshield and a low roof are cut from one closed cabin prism.
	b.prism_z(PackedVector2Array([Vector2(-3,1.1),Vector2(-2,2.25),Vector2(0.7,2.25),Vector2(2,1.1)]),-1.22,1.22,Kit.stone)
	for side in [-1.0,1.0]:
		Kit.window(b,Vector3(-0.6,1.3,side*1.23),Vector3(0,0,side),2.3,0.75,true,1,0.25)
		Kit.box(b,-4.1,3.8,0.85,0.96,side*1.5-0.04,side*1.5+0.04,Kit.edge)
		Kit.box(b,4.2,4.5,0.55,0.85,side*0.9-0.18,side*0.9+0.18,Plan.LIT_HOT)
	for x in [-2.7,2.7]:
		Kit.rounded(b,0.8,1.0,0.4,-0.35,0,Plan.DEEP,Vector2(x,0),1)
		Kit.box(b,x-0.5,x+0.5,-0.38,-0.34,-0.65,0.65,Plan.LIT)
	b.commit()
	set_process(true)

func _process(_delta: float) -> void:
	position.y = home_y + sin(Sim.t*1.3)*0.10

func _section(values: Array) -> PackedVector3Array:
	var x: float = values[0]
	var low: float = values[1]
	var high: float = values[2]
	var w: float = values[3]
	return PackedVector3Array([Vector3(x,low,-w*0.7),Vector3(x,low,w*0.7),
		Vector3(x,low+0.3,w),Vector3(x,high,w*0.8),Vector3(x,high,-w*0.8),Vector3(x,low+0.3,-w)])
