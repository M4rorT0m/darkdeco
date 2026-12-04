extends RefCounted
## Three rounded tiers. Broad uninterrupted masonry, narrow dark channels and only
## two irregular lit groups per face. Public portal and east dock keep-outs stay plain.
const Plan = preload("res://bank/plan.gd")
const Kit = preload("res://bank/kit.gd")
func build(b) -> void:
	b.fog = 1.0
	var tiers := Plan.tiers()
	for i in tiers.size():
		var t: Array = tiers[i]
		var y0: float = t[0]
		var y1: float = t[1]
		var hx: float = t[2]
		var hz: float = t[3]
		Kit.rounded(b,hx,hz,t[4],y0,y1)
		Kit.solid_prism(b,Kit.outline(hx,hz,t[4]),y0,y1)
		Kit.rounded(b,hx+0.25,hz+0.25,t[4]+0.25,y1-2.3,y1,Kit.pier)
		for side in [-1.0,1.0]:
			# Paired ribs at the ends of the broad flat face, never a dense office grid.
			for x in [-hx+16,hx-16]:
				Kit.box(b,x-1.6,x+1.6,y0+2,y1-3,side*hz-0.65,side*hz+0.65,Kit.pier)
				Kit.box(b,x+1.2,x+1.5,y0+3,y1-4,side*hz-0.72,side*hz+0.72,Kit.edge)
			var n := Vector3(0,0,side)
			for j in 4:
				var x := (-1.5+float(j))*(15.0 if i == 2 else 18.0)
				if i == 1 and side > 0 and absf(x)<20:
					continue
				var start := y0+12.0
				var length := y1-y0-26.0
				Kit.window(b,Vector3(x,start,side*(hz+0.035)),n,2.4,length,false)
				if (i+j+(1 if side<0 else 0))%4 == 0:
					var low := start + length*(0.16 if j%2==0 else 0.54)
					Kit.window(b,Vector3(x,low,side*(hz+0.075)),n,2.4,minf(18,length*0.32),true,3)
			# East and west use fewer runs, with an opening reserved for the air dock.
			for j in 3:
				var z := (float(j)-1.0)*17.0
				if i == 2 and side > 0 and j == 1:
					continue
				var length := y1-y0-28.0
				Kit.window(b,Vector3(side*(hx+0.035),y0+13,z),Vector3(side,0,0),2.6,length,false)
				if (j+i)%3 == 0:
					Kit.window(b,Vector3(side*(hx+0.075),y0+22,z),Vector3(side,0,0),2.6,minf(15,length*0.3),true,2)
