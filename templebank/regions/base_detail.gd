extends RefCounted
## FORM: a few long piers, dark slit groups, broad stone chevrons and service risers.
## LIGHT: three short lit runs per face, staggered rather than repeated office floors.
## KEEP-OUTS: service_clear leaves the loading portals and bracket supports undressed.
const Plan = preload("res://templebank/plan.gd")
const Kit = preload("res://templebank/kit.gd")
const Base = preload("res://templebank/basekit.gd")

func build(b) -> void:
	b.fog=1.0
	for face in 4:
		var hw := Plan.base_half_width(face)
		# Broad structural edges keep the house legible beneath the temple's overhang.
		for t in [-hw+3.0,hw-3.0]:
			Base.box(b,face,t-1.6,t+1.6,Plan.base_y(0.035),Plan.base_y(0.99),0.02,0.9,Kit.pier)
			Base.box(b,face,t-0.18,t+0.18,Plan.base_y(0.04),Plan.base_y(0.98),0.9,0.98,Kit.edge)
		for t in [-hw*0.26,hw*0.26]:
			for span in _segments(face,t,2.4,Plan.base_y(0.12),Plan.base_y(0.94)):
				Base.box(b,face,t-1.2,t+1.2,span.x,span.y,0.02,0.48,Kit.pier)
		# Asymmetric groups: [t/halfwidth, bottom fraction, length fraction, lit start, lit length].
		var offset := float(face)*0.024
		var runs := [
			[-0.52,0.69-offset,0.19,0.04,0.045],
			[0.0,0.78-offset,0.145,-1.0,0.0],
			[0.52,0.53+offset,0.24,0.14,0.035],
			[-0.48,0.24+offset,0.20,-1.0,0.0],
			[0.50,0.12+offset,0.19,0.06,0.025],
		]
		for run in runs:
			_window_run(b,face,run)
		# Large unlit geometric appliques echo the temple fan without more signage.
		_crest(b,face,0.0,Plan.base_y(0.945),13.0,17.0)
		_crest(b,face,-4.0,Plan.base_y(0.48),8.0,24.0)
		for side in [-1.0,1.0]:
			_riser(b,face,side*(hw-9.0),side,0.16+0.05*face,0.86-0.045*face)

func _segments(face: int,t: float,width: float,y0: float,y1: float) -> Array:
	var clear := Plan.service_clear(face)
	if t+width*0.5<clear.position.x or t-width*0.5>clear.end.x or y1<clear.position.y or y0>clear.end.y:
		return [Vector2(y0,y1)]
	var spans: Array=[]
	if y0<clear.position.y:
		spans.append(Vector2(y0,clear.position.y))
	if y1>clear.end.y:
		spans.append(Vector2(clear.end.y,y1))
	return spans

func _window_run(b,face: int,run: Array) -> void:
	var t: float=run[0]*Plan.base_half_width(face)
	var y0 := Plan.base_y(run[1])
	var y1 := Plan.base_y(run[1]+run[2])
	var lit0 := Plan.base_y(run[1]+run[3])
	var lit1 := Plan.base_y(run[1]+run[3]+run[4])
	for span in _segments(face,t,6.0,y0,y1):
		if span.y-span.x<3:
			continue
		# A single deep channel, with two broad side edges and a head, not little frames.
		Base.box(b,face,t-2.7,t+2.7,span.x-1,span.y+1,0.02,0.14,Plan.DEEP)
		Base.window(b,face,t,span.x,3.2,span.y-span.x,false,1,0.20)
		for sign_side in [-1.0,1.0]:
			var x: float=t+sign_side*2.7
			Base.box(b,face,x-0.22,x+0.22,span.x-1,span.y+1,0.08,0.4,Kit.pier)
		Base.box(b,face,t-3,t+3,span.y+1,span.y+1.6,0.02,0.6,Kit.edge)
		if run[3]>=0:
			var lo := maxf(span.x+0.2,lit0)
			var hi := minf(span.y-0.2,lit1)
			if hi>lo+1:
				Base.window(b,face,t,lo,3.2,hi-lo,true,maxi(2,ceili((hi-lo)/6)),0.24)

func _crest(b,face: int,t: float,y: float,hw: float,h: float) -> void:
	# Two nested shield/chevron plates, both closed, entirely cool unlit stone.
	var pts := PackedVector2Array([Vector2(t-hw,y+h*0.5),Vector2(t,y),Vector2(t+hw,y+h*0.5),Vector2(t+hw,y+h),Vector2(t-hw,y+h)])
	Base.relief(b,face,pts,0.02,0.45,Kit.pier)
	var inner := PackedVector2Array([Vector2(t-hw*0.65,y+h*0.7),Vector2(t,y+h*0.36),Vector2(t+hw*0.65,y+h*0.7),Vector2(t+hw*0.65,y+h*0.81),Vector2(t,y+h*0.47),Vector2(t-hw*0.65,y+h*0.81)])
	Base.relief(b,face,inner,0.45,0.62,Kit.edge)

func _riser(b,face: int,t: float,side: float,bottom: float,top: float) -> void:
	var y0 := Plan.base_y(bottom)
	var y1 := Plan.base_y(top)
	var points := PackedVector3Array([Plan.base_point(face,t,y0,2.3),Plan.base_point(face,t,y1-3,2.3)])
	# The riser bends into the wall at its head; closed caps disappear inside the mass.
	for i in range(1,7):
		var angle := PI*0.5*float(i)/6
		points.append(Plan.base_point(face,t,y1-3+sin(angle)*3,-0.7+cos(angle)*3))
	Base.pipe(b,points,0.85 if side<0 else 1.15)
	for fraction in [0.18,0.57,0.9]:
		var y := lerpf(y0,y1-5,fraction)
		Base.box(b,face,t-1.6,t+1.6,y-0.7,y+0.7,0.1,2.8,Kit.pier)
	# One calm junction housing, not a row of modeled fittings.
	Base.box(b,face,t-2.1,t+2.1,y0-3,y0+3,0.05,3.4,Kit.stone)
