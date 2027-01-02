extends RefCounted
var world_root
var batch = {}
var mat_cache = {}
var geo = {}
var loot_nodes=[]
var sun
var env
var lamps=[]
var roof
var fronts
var rng=RandomNumberGenerator.new()
var is_batch=false
var surface_texture
var team=["e49131","4289a5","a5503b","75a35b","8875ab"]
const IRON="303d42"
const WOOD="976136"
const LIGHT="f4c078"
const CREAM="efddb4"

func setup(g):
	var image=Image.create(192,192,false,Image.FORMAT_RGBA8)
	var random=RandomNumberGenerator.new()
	random.seed=848
	for y in range(192):
		for x in range(192):
			var u=x*TAU/192
			var v=y*TAU/192
			var value=clampf(.87+.042*sin(3*u+sin(7*v))+.035*sin(11*v+3*sin(6*u))+.045*cos(15*u+14*v)+random.randf_range(-.10,.10),.57,1)
			image.set_pixel(x,y,Color(value,value,value))
	image.generate_mipmaps()
	surface_texture=ImageTexture.create_from_image(image)
	env=WorldEnvironment.new()
	env.environment=Environment.new()
	env.environment.background_mode=Environment.BG_COLOR
	env.environment.background_color=Color("dfb988")
	env.environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color=Color("dee7ff")
	env.environment.ambient_light_energy=.51
	g.add_child(env)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-46,-48,0)
	sun.light_color=Color("ffdda3")
	sun.light_energy=1.19
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=45
	sun.shadow_bias=.046
	g.add_child(sun)
	var cube=BoxMesh.new()
	var ball=SphereMesh.new()
	ball.radial_segments=9
	ball.rings=5
	var pole=CylinderMesh.new()
	pole.radial_segments=10
	var tip=CylinderMesh.new()
	tip.top_radius=0
	tip.radial_segments=8
	geo={"box":cube,"ball":ball,"pole":pole,"tip":tip}

func reset(root):
	world_root=root
	batch.clear()
	loot_nodes.clear()
	lamps.clear()
	rng.seed=401
	is_batch=true

func material(tint):
	if not mat_cache.has(tint):
		var m=StandardMaterial3D.new()
		m.roughness=.83
		if tint=="batch":
			m.vertex_color_use_as_albedo=true
			m.vertex_color_is_srgb=true
			m.uv1_triplanar=true
			m.uv1_world_triplanar=true
			m.uv1_scale=Vector3.ONE*.32
			m.albedo_texture=surface_texture
		else:
			m.albedo_color=Color(tint)
			if tint=="00ff41" or tint=="ffcd69":
				m.emission_enabled=true
				m.emission=Color(tint)
		mat_cache[tint]=m
	return mat_cache[tint]

func group(parent,pos=Vector3.ZERO):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=pos
	return n

func part(parent,pos,size,c,shape="box",rot=Vector3.ZERO):
	var scale=size if shape=="box" else size*Vector3(1,.5,1)
	var tr=Transform3D(Basis.from_euler(rot).scaled_local(scale),pos)
	if is_batch and parent==world_root:
		if not batch.has(shape):batch[shape]=[]
		batch[shape].append([tr,Color(c).srgb_to_linear()])
		return
	var n=MeshInstance3D.new()
	n.mesh=geo[shape]
	n.material_override=material(c)
	n.transform=tr
	parent.add_child(n)

func flush():
	for key in batch:
		var inst=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=geo[key]
		mm.instance_count=batch[key].size()
		for i in range(mm.instance_count):
			mm.set_instance_transform(i,batch[key][i][0])
			mm.set_instance_color(i,batch[key][i][1])
		inst.multimesh=mm
		inst.material_override=material("batch")
		world_root.add_child(inst)
	batch.clear()
	is_batch=false

func box(x,y,z,w,h,d,c,rot=Vector3.ZERO):
	part(world_root,Vector3(x,y,z),Vector3(w,h,d),c,"box",rot)

func wall(g,x,z,w,d,h,c):
	g.block(Vector3(x,1.3,z),Vector3(w,2.6,d))
	box(x,h/2,z,w,h,d,c)
	box(x,h+.035,z,w+.02,.07,d+.02,"64503e")
	box(x,.09,z,w+.03,.18,d+.03,"69543e")

func window_at(x,z):
	box(x,1.62,z,1.82,1.53,.1,"43392d")
	box(x,1.62,z+.062,1.65,1.36,.06,"6497a2")
	for j in [-1,0,1]:
		box(x+.81*j,1.62,z+.12,.078,1.43,.09,CREAM)
		box(x,1.62+.68*j,z+.12,1.67,.07,.09,CREAM)
	box(x,.91,z+.17,1.94,.09,.28,WOOD)

func furniture(g,p,i):
	var layer=g.phase(i)
	var x=p.x
	var z=p.z
	var w=g.plan.width
	var d=g.plan.depth
	var rear=z-d*.5
	var c=["876b50","997b58","ab8e64","c2a679","d9ad7d","e1b688"][layer]
	for k in range(16):
		var tint=Color(c).darkened(rng.randf()*.12).to_html(false)
		box(x,.007,z+(k-7.5)*d/16,w-.03,.025,d/16-.013,tint)
		for j in range(4):
			box(x-w*.5+rng.randf()*w,.022,z+(k-7.5)*d/16,.24,.005,.012,"785538")
	# Layer changes affect fixtures and the walls as well as floors.
	var side_x=x+(.5*w-.23 if x>0 else -.5*w+.23)
	var units=int(10*float(g.progress[i])/(5*g.batches()))
	for j in range(10):
		var t=z+(j-4.5)*(d-.3)/10
		var tint="d9ceb2" if j<units else "9c6443"
		if absf(side_x)>g.width*.5-.5:
			box(side_x,.59,t,.15,1.16,(d-.36)/10,tint)
			if j>=units:box(side_x,.6,t,.16,.044,(d-.35)/10,"624937")
	if layer==0:
		for j in range(4):box(x-.75+j*.49,.083,z+.48,.24,.1,1.39,"68432c",Vector3(0,.35+j*.13,0))
	if layer<2:
		for j in range(19):
			var q=p+Vector3(rng.randf_range(-1.6,1.6),.04,rng.randf_range(-1.65,1.62))
			part(world_root,q,Vector3(.1+rng.randf()*.32,.05+rng.randf()*.09,.18),["704334","a19075","51443a"][j%3],"box",Vector3(0,j,0))
	if layer>=2:
		for j in range(2):
			box(x-w*.36+j*.18,.07,z,.087,.07,d-.2,"ac4f23" if layer<4 else c)
	if layer>=3:
		box(x+w*.33,.79,rear+.6,.08,1.58,.08,"c46638")
		box(x+w*.33,1.53,rear+.6,.43,.57,.15,IRON)
		box(x+w*.33,1.55,rear+.693,.23,.18,.04,"32db72")
	var fx=x-w*.24
	var fz=rear+.93
	if z>0:fz=z+d*.5-.9
	if absf(fx)<1.9:fx=-1.55 if x==0 else signf(x)*2.78
	g.block(Vector3(fx,.55,fz),Vector3(1.7,1.1,.84))
	if layer<4:
		for a in [-.73,.73]:
			for b in [-.32,.32]:box(fx+a,.43,fz+b,.095,.85,.095,IRON)
		box(fx,.9,fz,1.8,.14,.9,WOOD)
		box(fx-.39,1,fz,.75,.03,.56,"b9d1c4")
		box(fx+.54,1.12,fz,.45,.28,.36,"cb531c")
		box(fx+.54,1.27,fz,.48,.05,.38,IRON)
		box(fx+.54,1.34,fz,.25,.074,.08,WOOD)
		for j in range(4):box(fx-.51+j*.08,1.025,fz,.024,.016,.41,"478c80")
		box(fx+.12,1.024,fz,.069,.061,.55,WOOD,Vector3(0,.39,0))
		box(fx+.19,1.054,fz+.19,.28,.096,.12,IRON)
	else:
		box(fx,.39,fz,1.75,.74,.91,"376765" if i%2 else "754740")
		box(fx,.79,fz-.38,1.78,.76,.19,"537977" if i%2 else "945f49")
		for j in [-1,1]:
			box(fx+j*.44,.77,fz+.04,.86,.12,.59,"ddbe87")
		box(x,.044,z,w*.5,.02,d*.4,"954731" if i%2 else "38605b")
		for j in [-1,1]:box(x,.058,z+j*d*.17,w*.48,.01,.055,"efbc69")
	if layer>=4:
		if i%3==0:
			box(fx,.96,fz,.84,.21,.45,"406052")
			for j in range(4):box(fx-.33+j*.23,1.12,fz,.09,.19,.18,"e2a04b")
		if i%3==1:
			box(fx,.93,fz,1.79,.16,.92,"dfc699")
			box(fx,.96,fz,.75,.19,.48,"607c80")
			box(fx,1.18,fz-.22,.06,.48,.06,IRON)
		if i%3==2:
			box(fx,.87,fz,1.81,.16,.84,"e8e3cc")
			box(fx,.99,fz,.96,.16,.61,"acbdba")
	if layer>=5:
		var light=OmniLight3D.new()
		light.position=Vector3(x,2,z)
		light.light_color=Color("ffcf89")
		light.light_energy=1.65
		light.omni_range=5
		world_root.add_child(light)
		part(world_root,Vector3(fx+.5,1.2,fz),Vector3(.32,.44,.32),LIGHT,"tip")

func house_model(g):
	var w=g.width
	var d=g.depth
	var rw=g.plan.width
	var c=g.plan.accent
	box(0,-.045,0,w+.55,.1,d*2+.55,"686655")
	wall(g,0,-d,w,.22,2.95,"d5be96")
	for s in [-1,1]:
		wall(g,s*w*.5,0,.2,d*2,1.14,c)
		wall(g,s*(w+2.35)*.25,d,(w-2.35)*.5,.25,.48,c)
		for j in range(2):
			var x=s*(w/2+.24)
			var z=d*(j-.5)
			box(x,1.46,z,.18,2.9,.18,WOOD)
		for i in range(1,int(g.plan.cols)):
			var x=i*rw-w*.5
			if absf(x)<.1:
				for side in [-1,1]:
					wall(g,1.12*side,s*(1.4+g.plan.depth*.55),.14,g.plan.depth*.72,.87,"c9a771")
				continue
			wall(g,x,s*(1.35+g.plan.depth*.5),.17,g.plan.depth,.86,"c4aa7f")
		for i in range(int(g.plan.cols)):
			var x=(i+.5)*rw-w*.5
			for side in [-1,1]:
				var seg=(rw-2.35)*.5
				var xx=x+side*(rw*.5-seg*.5)
				if absf(xx)>seg*.5+.7:wall(g,xx,s*1.35,seg,.15,.54,"c2966a")
	if g.barrier:
		g.block(g.entry+Vector3.UP*.8,Vector3(2.42,1.66,.25))
		for k in range(5):box(0,.19+.29*k,d,2.56,.23,.21,WOOD,Vector3(0,0,.025*k))
	for i in range(g.rooms.size()):
		var p=g.rooms[i]
		furniture(g,p,i)
		if p.z<0:window_at(p.x,-d+.15)
		if p.z<0 and g.phase(i)<3:
			for j in [-1,1]:box(p.x,1.6,-d+.44,2.23,.14,.075,"896040",Vector3(0,0,j*.57))
	for i in range(int(w/.36)):box(-w/2+.2+.36*i,.017,0,.349,.026,2.54,"b58d60" if i%2 else "bd9463")
	fronts=group(world_root)
	for s in [-1,1]:
		var x=s*(w+2.35)*.25
		part(fronts,Vector3(x,1.52,d),Vector3((w-2.35)*.5,2.86,.24),c)
		for k in range(10):part(fronts,Vector3(x,.26+k*.28,d+.129),Vector3((w-2.35)*.5,.018,.02),"783e29")
		part(fronts,Vector3(x,1.54,d+.2),Vector3(2.34,1.64,.18),"422f22")
		part(fronts,Vector3(x,1.54,d+.32),Vector3(2.12,1.45,.09),"88a8ac")
		for k in [-1,0,1]:
			part(fronts,Vector3(x+k,1.54,d+.39),Vector3(.084,1.46,.06),CREAM)
			part(fronts,Vector3(x,1.54+k*.71,d+.39),Vector3(2.12,.08,.065),CREAM)
		part(fronts,Vector3(x,.79,d+.42),Vector3(2.48,.13,.33),WOOD)
		part(fronts,Vector3(s*1.17,1.5,d+.13),Vector3(.19,3,.32),WOOD)
		part(fronts,Vector3(s*1.58,2.1,d+.32),Vector3(.21,.41,.21),"ffcd69")
		for j in range(3):box(s*1.52,.07+j*.12,d+.76,.43,.11,.44,"96633f")
	part(fronts,Vector3(0,2.78,d),Vector3(2.55,.47,.29),WOOD)
	roof=group(world_root)
	for s in [-1,1]:
		var pitch=s*.28
		var length=(d+.55)/cos(.28)
		var rot=Vector3(pitch,0,0)
		var pos=Vector3(0,3.04+(d+.55)*.144,s*(d+.55)*.5)
		part(roof,pos,Vector3(w+1,.22,length),"774232","box",rot)
		for i in range(20):
			var offset=Vector3(0,.15,(i-9.5)*length/20).rotated(Vector3.RIGHT,pitch)
			part(roof,pos+offset,Vector3(w+1,.063,length/20-.008),["984931","a24f36","9f4b2f"][i%3],"box",rot)
		for i in range(16):
			var offset=Vector3((i-7.5)*(w+.86)/16,.21,0).rotated(Vector3.RIGHT,pitch)
			part(roof,pos+offset,Vector3(.06,.046,length),"6d3727","box",rot)
		part(roof,Vector3(0,3.01,s*(d+.58)),Vector3(w+1.1,.23,.19),IRON)
	part(roof,Vector3(w*.3,4.76,-.7),Vector3(.92,2.3,.8),"90503b")
	part(roof,Vector3(w*.3,5.97,-.7),Vector3(1.06,.22,.93),IRON)

func tree(g,x,z,h):
	g.block(Vector3(x,1,z),Vector3(.62,2,.62))
	part(world_root,Vector3(x,h*.35,z),Vector3(.47,h*.7,.47),"65462d","pole")
	for i in range(7):
		var p=Vector3(x+cos(i*2.4)*1.03,h*(.58+i*.052),z+sin(i*2.4)*1.04)
		part(world_root,p,Vector3(2.6,2.65,2.57),["69803d","929343","a99b46","81963c","c48b37"][rng.randi()%5],"ball")

func world(g):
	g.block(Vector3(0,-.22,0),Vector3(90,.44,90))
	box(0,-.09,0,100,.15,100,"8b944e")
	for side in [-1,1]:
		g.block(Vector3(40*side,1,0),Vector3(.5,3,80))
		g.block(Vector3(0,1,40*side),Vector3(80,3,.5))
	if g.zone>0:
		field(g)
		return
	box(0,-.018,g.depth+4,84,.05,4.38,"b18e67")
	for i in range(240):
		var x=rng.randf_range(-32,32)
		var z=g.depth+4+rng.randf_range(-2.2,2.2)
		part(world_root,Vector3(x,.007,z),Vector3(rng.randf_range(.15,.64),.018,.14),"957551" if i%2 else "b99b6f","ball")
	for side in [-1,1]:
		for i in range(42):
			box((i-21)*.83,.012,g.depth+4+side*.78,.76,.006,.12,"907655")
	box(1.5,-.02,0,4,.048,82,"b69c70")
	for i in range(3300):
		var x=rng.randf_range(-39,39)
		var z=rng.randf_range(-39,39)
		if absf(x)<g.width*.5+.5 and absf(z)<g.depth+.6:continue
		if absf(z-g.depth-4)<2.15 or absf(x-1.5)<2 or g.depot_at(Vector3(x,0,z))>=0:
			part(world_root,Vector3(x,.011,z),Vector3(.13,.027,.09),"705e4c","ball")
			continue
		var tint=["bd9d51","787d38","c6ad5b","707c3d"][i%4]
		part(world_root,Vector3(x,-.036,z),Vector3(rng.randf_range(.3,1.7),.09,1.18),tint,"ball")
		for j in range(4):
			part(world_root,Vector3(x+j*.052,.1,z),Vector3(.061,.19+rng.randf()*.31,.078),tint,"tip",Vector3(0,0,j*.29-.48))
	for i in range(90):
		var x=rng.randf_range(-38,38)
		var z=rng.randf_range(-38,38)
		if absf(x)<g.width*.5+14.5 and absf(z)<g.depth+14.5:continue
		if g.depot_at(Vector3(x,0,z))==-1 and absf(z-g.depth-4)>2.6:tree(g,x,z,rng.randf_range(3.2,6))
	for s in [-1,1]:
		tree(g,s*(g.width*.5+1.85),g.depth+.45,4.5)
		for i in range(9):
			var x=s*(g.width*.5+1.3+i*.3)
			box(x,.59,g.depth+2,.25,1.19,.12,"c09662")
			box(x,.78,g.depth+2.07,.08,.08,.05,IRON)
		g.block(Vector3(s*(g.width*.5+2.5),.6,g.depth+2),Vector3(2.7,1.3,.16))
	for i in range(4):station(g,i)
	vehicle(g,g.car,"2b8894")
	for side in [-1,1]:lamp(g.entry+Vector3(side*1.41,2.1,.48))
	house_model(g)
	for side in [-1,1]:
		for i in range(27):
			var x=side*rng.randf_range(1.87,g.width*.5)
			var z=g.depth+rng.randf_range(.18,.93)
			for j in range(3):
				part(world_root,Vector3(x,.19,z+j*.09),Vector3(.16,.29+rng.randf()*.46,.18),"687d2e" if j%2 else "98973c","tip",Vector3(0,0,.44*j-.4))
		for k in range(6):
			var x=side*(g.width*.5+1.5+k*.37)
			part(world_root,Vector3(x,.27,g.depth+1.38),Vector3(.71,.74,.72),"53803b" if k%2 else "818e36","ball")
	for side in [-1,1]:
		var x=side*(g.width*.5-.72)
		var z=g.depth+.68
		g.block(Vector3(x,.48,z),Vector3(.85,.96,.85))
		# Steel rain barrels, bands and a raised bung.
		part(world_root,Vector3(x,.51,z),Vector3(.78,1.02,.78),"3b676a" if side==1 else "a24e27","pole")
		for height in [.07,.35,.74,1.03]:
			part(world_root,Vector3(x,height,z),Vector3(.82,.055,.82),IRON,"pole")
		part(world_root,Vector3(x,1.08,z),Vector3(.67,.04,.67),"667477","pole")
		part(world_root,Vector3(x+.16,1.13,z),Vector3(.12,.06,.12),IRON,"pole")
		for j in range(3):
			var pot_x=side*(1.9+j*.63)
			part(world_root,Vector3(pot_x,.31,z-.27),Vector3(.54,.55,.49),"8b472c","pole")
			part(world_root,Vector3(pot_x,.57,z-.27),Vector3(.59,.12,.55),"d27c49","pole")
			for k in range(4):
				var t=Vector3(pot_x+cos(k*2)*.18,.74+.1*k,z-.27+sin(k*2)*.16)
				part(world_root,t,Vector3(.32,.45,.28),"437032" if k%2 else "6d8b38","ball")
				part(world_root,t+Vector3.UP*.19,Vector3(.19,.2,.17),"f5ae32" if k%2 else "d6482b","ball")
		g.block(Vector3(side*2.52,.47,z-.27),Vector3(1.86,.94,.54))
	for i in range(5):box(0,.015,g.depth+.33+i*.55,1.87,.024,.52,"968775" if i%2 else "ac9985")
	flush()
	crates(g)

func wheel(p,r,rot=Vector3(PI/2,0,0)):
	part(world_root,p,Vector3(r,.25,r),"242929","pole",rot)
	for s in [-1,1]:
		var d=Basis.from_euler(rot)*Vector3.UP*.13*s
		part(world_root,p+d,Vector3(r*.61,.035,r*.61),"98a1a1","pole",rot)
		part(world_root,p+d*1.14,Vector3(r*.27,.043,r*.27),IRON,"pole",rot)

func vehicle(g,p,paint,damaged=false):
	var x=p.x
	var z=p.z
	g.block(p+Vector3.UP*.73,Vector3(4.38,1.46,1.98))
	box(x,.49,z,4.4,.37,1.91,IRON)
	box(x,.81,z,4.31,.53,1.94,paint)
	box(x+1.52,1.1,z,1.1,.14,1.8,"723e2a" if damaged else paint)
	box(x-.32,1.35,z,2.52,.62,1.78,"284451")
	box(x-.32,1.72,z,2.57,.14,1.9,paint)
	box(x+1.04,1.36,z,.09,.75,1.76,"58818b",Vector3(0,0,.4))
	for s in [-1,1]:
		box(x+2.18,.52,z+s*.55,.16,.22,.85,"8c948c")
		box(x+2.17,.92,z+s*.68,.1,.24,.42,CREAM)
		box(x-2.16,.83,z+s*.68,.06,.36,.33,"a52216")
		for i in [-1.52,-.65,.17,.88]:box(x+i,1.37,z+.91*s,.077,.59,.071,paint)
		for j in [-1.36,1.37]:wheel(Vector3(x+j,.43,z+.95*s),.86)
		for j in [-1.35,-.43,.34]:box(x+j,.96,z+.98*s,.21,.057,.046,IRON)
		box(x+.74,1.2,z+1.04*s,.16,.18,.27,IRON)
		box(x-.32,1.84,z+s*.72,2.2,.085,.081,IRON)
	for i in range(4):box(x+2.17,.72+i*.065,z,.09,.04,.79,IRON)
	for i in [-1,1]:box(x+i*.79-.32,1.89,z,.093,.083,1.63,IRON)
	if not damaged:
		box(x-.8,2.07,z,.92,.35,1.36,"825638")
		for s in [-1,1]:box(x-.8,2.08,z+.45*s,.94,.39,.081,"e8ae43")

func lamp(p):
	var l=OmniLight3D.new()
	world_root.add_child(l)
	l.position=p
	l.light_color=Color("ffb760")
	l.omni_range=7
	lamps.append(l)
	part(world_root,p,Vector3(.32,.23,.32),"ffcd69","ball")

func station(g,i):
	var a=g.depots[i]
	var x=a.x
	var z=a.z
	var col=["b6532d","b08947","365269","487a62"][i]
	box(x,.01,z,6.6,.062,4.5,"8c8370")
	wall(g,x,z-2.2,6.55,.18,2.45,col)
	for j in range(23):box(x-3.1+j*.28,1.24,z-2.09,.07,2.36,.1,"594337")
	box(x,2.55,z-2.06,6.97,.2,1.15,IRON)
	for side in [-1,1]:
		box(x+side*3.16,1.17,z-1.42,.19,2.43,.2,WOOD)
		for j in range(4):box(x+side*1.89,.16+j*.21,z-1.09,.2,.17,.73,IRON)
	box(x,.92,z-1.09,4.17,.16,1,WOOD)
	g.block(Vector3(x,.52,z-1.09),Vector3(4.24,1.04,1.02))
	for j in range(6):
		box(x-1.8+j*.66,1.67,z-1.96,.07,.45,.08,"e3ac43")
		box(x-1.8+j*.66,1.89,z-1.96,.35,.12,.1,IRON)
	lamp(Vector3(x,2.25,z-1.44))
	if i<2:
		for j in range(3):box(x-1.21,1.08+j*.11,z-1.08,1.38,.096,.76,LIGHT)
		if g.machines[0]:
			box(x+.96,1.58,z-1.24,.19,1.19,.41,col)
			for y in [1.23,2.03]:wheel(Vector3(x+.67,y,z-1.04),.46)
			box(x+.46,1.62,z-1.02,.04,.79,.055,IRON)
			box(x+.65,1.48,z-1.05,1.1,.071,.66,"919998")
		if g.machines[1]:wheel(Vector3(x,1.14,z-.98),.59)
	else:
		for j in range(3):
			box(x-1.5+j*.7,1.24,z-1.07,.6,.48,.65,col)
			box(x-1.5+j*.7,1.49,z-1.07,.62,.06,.69,IRON)
		if i==2:
			box(x+1,1.12,z-1.1,1.32,.19,.2,IRON)
			box(x+.48,1.12,z-.98,.53,.2,.34,WOOD)
		else:
			wheel(Vector3(x+1.05,1.28,z-1.15),.62)
	for j in range(8):box(x-2.8+j*.79,.058,z+1.85,.49,.024,.15,"f3b344")

func field(g):
	var area=g.zone
	rng.seed=500*area+g.visits[area]
	box(0,-.08,0,90,.14,90,["","807568","909554","9b9686"][area])
	for s in [-1,1]:
		for i in range(13):
			tree(g,s*rng.randf_range(19,24),i*3-18,rng.randf_range(3.5,6.2))
		for j in range(10):tree(g,j*3.9-18,s*18,5)
		for i in range(2):
			var x=s*11.5
			var z=i*8-5.8
			if area==1:
				vehicle(g,Vector3(x,0,z),"9b492d" if i else "58635c",true)
				for k in range(4):wheel(Vector3(x+.65,.14+k*.26,z+1.84),.97,Vector3.ZERO)
				g.block(Vector3(x+.65,.55,z+1.84),Vector3(.94,1.1,.94))
			elif area==2:
				for k in range(9):
					part(world_root,Vector3(x,.38+floor(k/3.0)*.68,z+(k%3)*.74),Vector3(.7,5,.7),WOOD,"pole",Vector3(0,0,PI/2))
				g.block(Vector3(x,1,z+.74),Vector3(5,2,2.2))
			else:
				for k in range(28):
					box(x+k%4-.95,.17+floor(k/4.0)*.34,z,.96,.32,1.49,"b45b35" if k%3 else "c57646")
				g.block(Vector3(x+.55,1.19,z),Vector3(4,2.38,1.5))
	for i in range(3):
		var x=i*6.4-6.4
		var c=["","9a442c","645636","447586"][area]
		wall(g,x,-11,6.2,2.5,2.6,c)
		for k in range(20):box(x-2.85+k*.3,1.32,-9.69,.085,2.49,.1,IRON)
		box(x,2.73,-11,6.37,.19,2.84,"514d40")
		lamp(Vector3(x,2.46,-9.35))
	for i in range(190):
		var x=rng.randf_range(-15,15)
		var z=rng.randf_range(-13,14)
		box(x,.005,z,rng.randf_range(.1,.73),.026,.17,"6e624d",Vector3(0,x,0))
	for j in range(14):box(j*1.22-7.9,.017,6.1,.73,.027,.1,"e6b153")
	vehicle(g,g.car,"2b8894")
	lamp(g.car+Vector3(2.6,1,0))
	flush()
	crates(g)

func rubbish(root,kind,i):
	var tint=["bd9d65","758583","b67c5a","414f38","528ca2","997044","edcd78","62767c","a5502b","222628","ab8452"][kind]
	if kind in [0,5]:
		for j in range(6):
			part(root,Vector3(0,.1+.13*j,0),Vector3(1.34-j*.07,.117,.37),WOOD if j%2 else LIGHT,"box",Vector3(.05,j*.5+i,0))
	elif kind==9:
		for j in range(2):
			part(root,Vector3(.1*j,.16+j*.27,0),Vector3(.93,.26,.93),"262626","pole")
			part(root,Vector3(.1*j,.17+j*.27,0),Vector3(.54,.27,.54),"141719","pole")
	elif kind in [1,7,8]:
		for j in range(4):
			part(root,Vector3(.1*j-.24,.12+.17*j,0),Vector3(.95,.25,.49),IRON if j%2 else tint,"box",Vector3(0,j,-.21))
		part(root,Vector3(.34,.52,.24),Vector3(.45,.44,.45),tint,"pole",Vector3(1.43,0,.2))
	elif kind==4:
		for j in range(3):
			var a=Vector3(.3*j-.28,.26,j*.21-.18)
			part(root,a,Vector3(.61,.74,.58),["283336","465252","267784"][j],"ball")
			part(root,a+Vector3.UP*.39,Vector3(.18,.16,.19),"1d2426","tip")
	else:
		part(root,Vector3(0,.29,0),Vector3(.83,.58,.72),tint)
		for j in [-1,1]:
			part(root,Vector3(.52*j,.71,0),Vector3(.42,.052,.7),LIGHT,"box",Vector3(0,0,.78*j))
		part(root,Vector3(0,.62,0),Vector3(.71,.1,.67),"483522")
	for j in range(3):
		part(root,Vector3(cos(i+j)*.68,.04,sin(i+j)*.67),Vector3(.28,.071,.15),CREAM if j%2 else tint,"box",Vector3(0,i*j,0))

func crates(g):
	for n in g.loot:
		g.loot_bodies.append(g.block(n[0]+Vector3.UP*.38,Vector3(1.09,.76,.87),true))
		var root=group(world_root,n[0])
		loot_nodes.append(root)
		if n[1]>=4 or (g.zone==0 and loot_nodes.size()>4):
			rubbish(root,n[1],loot_nodes.size())
			continue
		var tint=["ad703d","56747a","bb805e","475737"][n[1]]
		part(root,Vector3(0,.34,0),Vector3(1.04,.68,.81),tint)
		for j in [-1,1]:
			part(root,Vector3(.38*j,.35,0),Vector3(.093,.76,.86),IRON)
			part(root,Vector3(0,.34+.25*j,0),Vector3(1.11,.085,.87),WOOD)
		part(root,Vector3(0,.4,.42),Vector3(.41,.19,.04),"f5d490")
		part(root,Vector3(0,.73,0),Vector3(.22,.04,.48),"effcd9")
		if n[1]==3:part(root,Vector3(0,.74,0),Vector3(.46,.04,.19),"effcd9")

func model(g,zombie,id):
	var root=group(g)
	var coat="615641" if zombie else team[id%5]
	var skin="92a268" if zombie else "b97851"
	var pants="493f39" if zombie else "263945"
	var chest=group(root)
	part(chest,Vector3(0,1.1,0),Vector3(.61,.79,.43),coat,"ball")
	part(chest,Vector3(0,.91,0),Vector3(.47,.35,.34),coat)
	part(chest,Vector3(0,.83,0),Vector3(.52,.095,.39),"422f23")
	part(chest,Vector3(0,1.52,0),Vector3(.43,.48,.415),skin,"ball")
	part(chest,Vector3(0,1.51,.114),Vector3(.33,.31,.234),skin)
	part(chest,Vector3(0,1.72,-.025),Vector3(.48,.26,.45),"443127" if zombie else "f1a224","ball")
	if not zombie:
		part(chest,Vector3(0,1.67,.04),Vector3(.5,.074,.54),"ffc04e","pole")
		part(chest,Vector3(0,1.27,-.23),Vector3(.46,.59,.22),"344640")
		part(chest,Vector3(0,1.26,-.37),Vector3(.36,.34,.08),"536962")
		for strap in [-1,1]:
			part(chest,Vector3(strap*.17,1.26,-.394),Vector3(.05,.4,.04),"ccb077")
			part(chest,Vector3(strap*.17,1.22,-.428),Vector3(.068,.076,.05),IRON)
		part(chest,Vector3(0,1.5,.25),Vector3(.32,.107,.04),"34291e")
		part(chest,Vector3(0,1.445,.244),Vector3(.088,.09,.076),skin)
		part(chest,Vector3(0,1.38,.175),Vector3(.33,.13,.14),"553629")
	for side in [-1,1]:
		part(chest,Vector3(.103*side,1.53,.252),Vector3(.078,.053,.04),"e84616" if zombie else "80b6bc")
		if not zombie:part(chest,Vector3(side*.151,1.145,.187),Vector3(.061,.48,.06),"f8d885")
		var leg=group(root,Vector3(.134*side,.815,0))
		part(leg,Vector3(0,-.331,0),Vector3(.22,.72,.23),pants,"pole")
		part(leg,Vector3(0,-.448,.095),Vector3(.18,.18,.07),"574938")
		part(leg,Vector3(0,-.695,.055),Vector3(.232,.211,.365),"33261e")
		var arm=group(chest,Vector3(.31*side,1.306,0))
		part(arm,Vector3(0,-.15,0),Vector3(.21,.41,.22),coat,"pole")
		part(arm,Vector3(0,-.404,.06),Vector3(.158,.33,.173),skin,"pole",Vector3(-.41,0,0))
		part(arm,Vector3(0,-.548,.14),Vector3(.19,.22,.21),skin if zombie else IRON,"ball")
		if side==1 and not zombie:
			part(arm,Vector3(0,-.74,.19),Vector3(.11,.61,.16),IRON)
			part(arm,Vector3(0,-1.05,.2),Vector3(.076,.18,.079),"1d252a","pole")
	return root

func sync(g,dt):
	var p=g.my().p
	var show_inside=absf(p.x)<g.width*.5+.9 and p.z<g.depth+1.27
	if g.zone==0:
		roof.visible=not show_inside and p.z>0
		fronts.visible=roof.visible
	var fade=smoothstep(g.DAY-20*60,g.DAY,g.sun_tick)*(1.0-smoothstep(g.CYCLE-15*60,g.CYCLE,g.sun_tick))
	sun.light_energy=lerpf(1.19,.46,fade)
	sun.light_color=Color("ffdda3").lerp(Color("7ba8ed"),fade)
	env.environment.ambient_light_color=Color("dee7ff").lerp(Color("829ecd"),fade)
	env.environment.ambient_light_energy=lerpf(.51,.28,fade)
	for l in lamps:l.light_energy=fade*2.15
	for i in range(loot_nodes.size()):
		loot_nodes[i].visible=g.loot[i][3]<=0
		loot_nodes[i].rotation.z=g.loot[i][2]*.08
	var seen={}
	for mob in [false,true]:
		var data=g.enemies if mob else g.actors
		for id in data:
			var a=data[id]
			var key=str(mob)+str(id)
			seen[key]=true
			if not g.avatars.has(key):
				g.avatars[key]=model(g,mob,id)
				g.avatars[key].position=a.p
			var root=g.avatars[key]
			root.position=a.p if g.server or root.position.distance_to(a.p)>2 else root.position.lerp(a.p,minf(1,dt*22))
			root.rotation.y=lerp_angle(root.rotation.y,a.rot,minf(1,dt*18))
			var chest=root.get_child(0)
			chest.position.y=.052*absf(sin(a.walk))
			chest.rotation.x=.22 if mob else .03
			for i in range(2):
				var s=sin(a.walk+i*PI)
				root.get_child(i+1).rotation.x=.64*s
				var arm=chest.get_child(chest.get_child_count()-1-i* (2 if mob else 3))
				arm.rotation.x=-1.24+.17*s if mob else (-1.52+sin(a.attack*17)*.2 if a.attack>0 else -.28+s*.35)
	for key in g.avatars.keys():
		if not seen.has(key):
			g.avatars[key].queue_free()
			g.avatars.erase(key)

func effect(g,s):
	if g.dedicated or DisplayServer.get_name()=="headless":return
	var n=group(g,s[1])
	if g.audio_pool.size()==3 and g.my().p.distance_to(s[1])<14:g.audio_pool[int(s[2])].play()
	if s[2]==1:
		var b=group(n,(s[0]-s[1])*.5)
		b.look_at(s[0])
		part(b,Vector3.ZERO,Vector3(.022,.022,s[0].distance_to(s[1])),"00ff41")
	for j in range(5):
		var bit=group(n)
		part(bit,Vector3.ZERO,Vector3(.06,.08,.06),"ffcd69")
		bit.create_tween().tween_property(bit,"position",Vector3(randf()-.5,randf(),randf()-.5),.136)
	n.create_tween().tween_callback(n.queue_free).set_delay(.135)
