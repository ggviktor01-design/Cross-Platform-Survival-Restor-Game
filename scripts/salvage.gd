extends RefCounted

# The first 4 entries are shared with the original pickups. Keep the existing
# order and append the extra objects before restoring a saved depletion mask.
static func add(g,x,z,kind,model,size,bonus=-1):
	g.loot.append([Vector3(x,0,z),kind,0,0,model,size,bonus])

static func supply(g,x,z,kind):
	g.loot.append([Vector3(x,0,z),kind,0,0])

static func populate(g):
	match g.zone:
		0:
			for s in [-1,1]:
				add(g,s*(g.width*.5+1.4),g.depth+2,5,"fence",Vector3(2.7,1.14,.16),8)
				add(g,s*(g.width*.5-.72),g.depth+.68,8,"drum",Vector3(.85,1.06,.85),4)
				add(g,s*2.52,g.depth+.41,2,"pots",Vector3(1.86,.94,.54))
				add(g,s*12, g.depth+16,8,"wreck",Vector3(4.4,1.43,2),9)
		1,2,3:
			for s in [-1,1]:
				for i in range(2):
					var x=s*11.5
					var z=i*8-5.8
					if g.zone==1:
						add(g,x,z,8,"wreck",Vector3(4.4,1.43,2),7 if i==0 else 9)
						add(g,x+.65,z+1.84,9,"tyres",Vector3(.94,1.08,.94))
					elif g.zone==2:add(g,x,z+.74,0,"logs",Vector3(5,2,2.2),5)
					else:add(g,x+.55,z,2,"bricks",Vector3(4,2.38,1.5),5)
			for i in range(3):
				add(g,i*6.4-6.4,-11,8,"container",Vector3(6.2,2.63,2.5),[7,0,1][i])
		4:
			for s in [-1,1]:
				add(g,s*2.86,4.48,8,"arch",Vector3(1.5,2,1.2),4)
				for z in [-6,-1.45]:add(g,s*5.6,z,8,"rack",Vector3(4.5,2,1.18),1)
				for j in range(6):supply(g,s*8.92,-9+j*2.22,[6,9,1,7,2,5][j])
			for j in range(6):
				for s in [-1,1]:
					supply(g,s*1.35,-9+j*2.32,[4,6,12,8,2,13,7,1,3,9,0,5][j+(6 if s==1 else 0)])
			for s in [-1,1]:
				for i in range(5):supply(g,s*(4+i*1.76),6.42,[4,8,6,1,13][i])
				add(g,s*13,1,8,"wreck",Vector3(4.4,1.43,2),7)
		5:
			for s in [-1,1]:
				for z in [-2.7,2.4]:
					add(g,s*4.4,z,1,"pump",Vector3(1.48,2.03,1),8)
					add(g,s*7.7,z,9,"tyres",Vector3(1,1.08,1),4)
				add(g,s*12,1,8,"wreck",Vector3(4.4,1.43,2),7)
				add(g,s*11,-5.2,8,"drum",Vector3(.85,1.06,.85),1)
				add(g,s*5.4,-10.65,8,"rack",Vector3(4.5,2,1.18),4)
				for i in range(4):supply(g,s*(1.4+2*i),-8.29,[6,7,12,4,8,3,9,2][i+(4 if s==1 else 0)])
			add(g,-1.55,-10.65,1,"fridge",Vector3(1.32,2.2,.9),8)
		6:
			for s in [-1,1]:
				for z in [-6.6,-2.36,1.86]:
					add(g,s*7.45,z,0,"booth",Vector3(3.38,1.21,2.55),4)
					add(g,s*3.1,z,5,"table",Vector3(2.7,1.04,1.65),8)
				for j in range(3):add(g,s*(1.5+2.4*j),-9.78,2,"counter",Vector3(2.28,1.12,1.1),1)
				add(g,s*8.49,-10.18,7,"fridge",Vector3(1.32,2.2,.9),8)
				add(g,s*13,2,8,"wreck",Vector3(4.4,1.43,2),9)
				for j in range(5):supply(g,s*(3.48+1.72*j),5.99,[5,6,1,12,2][j])
	if g.zone==0:return
	var pools=[[],[8,9,7,8,4,1,5,6,3,8,0,12],[0,5,0,6,5,4,8,0,7,2,0,5],[2,1,8,5,0,4,6,13,2,9,3,1],[4,2,13,9,1,0,3,5,7,8,12,6],[9,7,8,1,4,6,3,8,9,12,0,13],[12,4,2,0,1,8,6,5,4,2,0,12]]
	var rng=RandomNumberGenerator.new()
	rng.seed=373*int(g.zone)+21*g.visits[g.zone]
	var extra=0
	for attempt in range(3500):
		if extra>=50:break
		var p=Vector3(rng.randf_range(-15,15),0,rng.randf_range(-9,13))
		if p.distance_to(g.spawn)<2.6 or (absf(p.x-3.9)<3.45 and absf(p.z-8)<2.54):continue
		if absf(p.x)<1.64 and p.z<8:continue
		if g.zone>=4 and absf(p.x)<11 and p.z<6.2:
			if g.zone!=5 or p.z< -4.7:continue
		if g.zone==5:
			if absf(absf(p.x)-5.64)<1.04 and absf(p.z)<1.06:continue
			if absf(p.x+9.74)<1.1 and absf(p.z-4)<1.14:continue
		if g.zone==1 and p.distance_to(g.DROP)<2.56:continue
		if g.loot.any(func(n):return g.gap_squared(n,p)<2.38):continue
		supply(g,p.x,p.z,pools[g.zone][(extra+g.visits[g.zone])%12])
		extra+=1
