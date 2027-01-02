extends Node3D
const Art = preload("res://scripts/art.gd")
const Interface = preload("res://scripts/interface.gd")
const PORT = 24567
var SAVE = "user://save_campaign.json"
const MATERIALS = ["Fa", "Gépészet", "Burkolat", "Lőszer"]
const PHASE = ["Biztosítás", "Bontás", "Gépészet", "Burkolás", "Átadás"]
const ROOMS = ["Műhely","Konyha","Fürdő","Nappali","Háló","Előtér","Kamra","Iroda"]
var houses = []
var house = 0
var plan: Dictionary
var rooms = []
var depots = []
var loot = []
var barrier = false
var bag = [0,0,0,48]
var progress = []
var gates = [false,false,false,false]
var noise = 0.0
var wave = false
var done = false
var quick = false
var report = "Menj a ládákhoz • az anyaggyűjtés automatikus"
var actors = {}
var commands = {}
var enemies = {}
var map: Node3D
var avatars = {}
var view: Camera3D
var ui
var art = Art.new()
var blockers = []
var grid = AStarGrid2D.new()
var server = true
var dedicated = false
var testing = false
var checking_save=false
var paused = false
var online = false
var clock = 0.0
var tick = 0
var local_id = 1
var save_clock = 0.0
var width: float
var depth: float
var entry: Vector3
var spawn: Vector3
var pending_action = {}
var restored = []
var host_ping = 0
var next_id = 100
var shots = []
var audio_pool=[]
var changed = false
var net_seq=0
var net_buffer=PackedByteArray()
var frame_seq=-1
var expected_index=0

func _ready():
	var args = OS.get_cmdline_user_args()
	testing = "--check" in args or "--photos" in args or "--net-test" in args
	dedicated = "--server" in args
	for i in range(1,11):
		houses.append(JSON.parse_string(FileAccess.get_file_as_string("res://data/houses/house_%02d.json"%i)))
	for i in range(5):
		var action = ["left","right","up","down","build"][i]
		InputMap.add_action(action)
		var k = InputEventKey.new()
		k.physical_keycode = [KEY_A,KEY_D,KEY_W,KEY_S,KEY_E][i]
		InputMap.action_add_event(action,k)
		var b = InputEventJoypadButton.new()
		b.button_index = [JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_UP,JOY_BUTTON_DPAD_DOWN,JOY_BUTTON_A][i]
		InputMap.action_add_event(action,b)
	for i in range(4):
		var axis = InputEventJoypadMotion.new()
		axis.axis = JOY_AXIS_LEFT_X if i<2 else JOY_AXIS_LEFT_Y
		axis.axis_value = [-1,1,-1,1][i]
		InputMap.action_add_event(["left","right","up","down"][i],axis)
	if not testing:
		read_save()
	if DisplayServer.get_name()!="headless":
		for n in range(3):
			var player=AudioStreamPlayer.new()
			add_child(player)
			var snd=AudioStreamWAV.new()
			snd.format=AudioStreamWAV.FORMAT_16_BITS
			snd.mix_rate=22050
			var data=PackedByteArray()
			data.resize(7400)
			for i in range(3700):
				var t=i/22050.0
				var env=pow(1-i/3700.0,3)
				var wavelet=sin(TAU*t*[170,75,425][n])+randf_range(-1,1)*[.5,2,.19][n]
				data.encode_s16(i*2,int(5400*wavelet*env))
			snd.data=data
			player.stream=snd
			audio_pool.append(player)
	art.setup(self)
	view = Camera3D.new()
	add_child(view)
	view.fov = 37
	view.current = true
	ui = Interface.new()
	ui.game = self
	add_child(ui)
	multiplayer.peer_connected.connect(peer_join)
	multiplayer.peer_disconnected.connect(peer_left)
	multiplayer.connected_to_server.connect(connected)
	multiplayer.connection_failed.connect(disconnected)
	multiplayer.server_disconnected.connect(disconnected)
	rebuild()
	add_player(1)
	if dedicated or "--host" in args:
		host()
	elif "--join" in args and args.find("--join")+1<args.size():
		join(args[args.find("--join")+1])
	if "--check" in args:
		call_deferred("check")
	if "--photos" in args:
		call_deferred("photos")

func rebuild():
	if map:
		remove_child(map)
		map.queue_free()
	map = Node3D.new()
	add_child(map)
	rooms.clear()
	depots.clear()
	loot.clear()
	blockers.clear()
	art.reset(map)
	plan = houses[house]
	width = plan.cols*plan.width
	depth = plan.depth+1.35
	entry = Vector3(0,0,depth)
	spawn = entry+Vector3(0,0,3.8)
	for row in range(2):
		for col in range(int(plan.cols)):
			rooms.append(Vector3((col+.5)*plan.width-width*.5,0,(row*2-1)*(1.35+plan.depth*.5)))
	if progress.size()!=rooms.size():
		progress = []
		for p in rooms:
			progress.append(0)
	for i in range(4):
		var p = [Vector3(-plan.radius,0,6), Vector3(0,0,-plan.radius),Vector3(plan.radius,0,-3),Vector3(6,0,plan.radius)][i]
		depots.append(p)
		for j in range(5):
			loot.append([p+Vector3((j%3-1)*2.1,0,2.1*(floor(j/3.0)-.5)),i,0,0.0])
	for i in range(4):
		loot.append([spawn+Vector3((-1 if i%2==0 else 1)*(3+i*.55),0,1.1*(i-1)),i,0,0.0])
	art.world(self)
	if restored.size()==loot.size():
		for i in range(loot.size()):
			loot[i][2]=int(restored[i][0])
			loot[i][3]=restored[i][1]
		restored=[]
	create_grid()
	changed = false

func block(p:Vector3, size:Vector3):
	var body = StaticBody3D.new()
	map.add_child(body)
	body.position=p
	var shape = CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	body.add_child(shape)
	if p.y>0:
		blockers.append(Rect2(p.x-size.x*.5,p.z-size.z*.5,size.x,size.z))

func create_grid():
	grid.region = Rect2i(-84,-84,169,169)
	grid.cell_size = Vector2(.5,.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region,false)
	for b in blockers:
		var r = b.grow(.35)
		for x in range(ceili(r.position.x*2),floori(r.end.x*2)+1):
			for y in range(ceili(r.position.y*2),floori(r.end.y*2)+1):
				if grid.is_in_bounds(x,y):
					grid.set_point_solid(Vector2i(x,y))

func unit(p:Vector3):
	var a = CharacterBody3D.new()
	a.collision_layer = 2
	a.collision_mask = 1
	add_child(a)
	var c = CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = .32
	c.shape.height = 1.77
	a.add_child(c)
	c.position.y=.89
	a.position=p
	a.floor_snap_length=.25
	return a

func add_player(id):
	if actors.has(id):return
	actors[id]={"p":spawn+Vector3(.34*actors.size(),.03,0),"rot":0.0,"hp":100,"walk":0.0,"harvest":0.0,"shot":0.0,"truck":-1,"body":unit(spawn),"last":0,"attack":0.0}
	actors[id].body.position=actors[id].p
	commands[id]=Vector2.ZERO

func enemy(p:Vector3,follow:bool,source:int,hp=3):
	if enemies.size()>=36:return
	next_id+=1
	enemies[next_id]={"p":p,"rot":0.0,"hp":hp,"walk":0.0,"body":unit(p),"follow":follow,"source":source,"hit":0.0,"path":[],"next":0.0,"attack":0.0}

func clear_units():
	for table in [actors,enemies]:
		for u in table.values():u.body.queue_free()
		table.clear()
	commands.clear()
	pending_action.clear()

func my():
	return actors.get(local_id,{"p":spawn,"hp":100})

func room_at(p):
	if absf(p.x)>width*.5 or absf(p.z)>depth or absf(p.z)<1.32 or (int(plan.cols)%2==0 and absf(p.x)<1.03):return -1
	return clampi(int((p.x+width*.5)/plan.width),0,int(plan.cols)-1)+(int(plan.cols) if p.z>0 else 0)

func depot_at(p):
	for i in range(4):
		if p.distance_to(depots[i])<5.4:return i
	return -1

func count_follow():
	var count=0
	for z in enemies.values():
		if z.follow:count+=1
	return count

func batches():
	# Long mode budgets ~30 h at 65 seconds per loaded return trip.
	return 1 if quick else maxi(4,roundi(108000.0/(65.0*rooms.size()*5.0)))

func phase(i):
	return mini(5,int(progress[i]/batches()))

func percent():
	return int(100.0*progress.reduce(func(a,b):return a+b,0)/(rooms.size()*5*batches()))

func cost(i):
	var layer=phase(i)
	var part=int(progress[i])%batches()
	if layer==5:return [0,0,0]
	if i==0 and layer==0 and part==0:return [3,0,0]
	var q=1 if quick or (layer==0 and part<3) else 3+int(part)%3
	var v=[[3,1,0],[4,0,1],[1,4,1],[1,1,4],[2,2,2]][layer].duplicate()
	for j in range(3):v[j]*=q
	if i%2==1:v[1]+=1
	if layer==2:v[house%3]+=1+int(house/3)
	return v

func job(r):
	var layer=phase(r)
	if layer==5:return "Kész"
	var tasks=[
		["Felmérés","Merevítés","Zárak","Védelem"],
		["Vakolat","Törmelék","Aljzat","Faljavítás"],
		["Vízcsövek","Kábelezés","Elosztó",plan.repair],
		["Szigetelés","Burkolat","Festés","Ablakok"],
		["Nyomáspróba","Világítás","Hálózat","Átadás"]]
	return tasks[layer][mini(3,int(4.0*(int(progress[r])%batches())/batches()))]

func can_pay(c):
	for i in range(c.size()):
		if bag[i]<c[i]:return false
	return true

func task(p):
	var r=room_at(p)
	if r>=0:
		if phase(r)>=5:return ["Felújítva",false]
		return [PHASE[phase(r)],can_pay(cost(r))]
	if p.distance_to(entry)<1.65:return ["Bontás" if barrier else "Barikád",barrier or bag[0]>=3]
	var d=depot_at(p)
	if d>=0:return ["Kapu nyitása" if gates[d] else "Kapu zárása",true]
	if p.distance_to(spawn)<2.1 and percent()==100:
		return ["Átadás",enemies.is_empty() and not done]
	return ["Építés",false]

func build(id):
	if not actors.has(id):return
	var a=actors[id]
	var now=Time.get_ticks_msec()
	if now-a.last<100:return
	a.last=now
	var p=a.p
	if not task(p)[1]:return
	var r=room_at(p)
	shots.append([p,p+Vector3.UP*.15,2])
	var d=depot_at(p)
	if r>=0:
		var c=cost(r)
		for j in range(3):bag[j]-=c[j]
		var before=phase(r)
		progress[r]+=1
		noise=minf(100,noise+18)
		report=ROOMS[r]+"  /  "+PHASE[before]+"  +1"
		if before!=phase(r) or progress[r]%maxi(1,int(batches()/2))==0:changed=true
		if percent()==100 and not wave:
			wave=true
			report="Végső roham! Védd meg a házat!"
			for i in range(5+house):
				enemy(depots[i%4]+Vector3(0,0,i%3),true,i%4)
	elif p.distance_to(entry)<1.65:
		bag[0]+=2 if barrier else -3
		barrier=not barrier
		if barrier:
			for u in actors.values()+enemies.values():
				if u.p.distance_to(entry)<.8:
					u.p.z=depth+(.94 if u.p.z>=depth else -.94)
					u.body.position=u.p
		report="Bejárat lezárva" if barrier else "Bejárat szabad"
		changed=true
	elif d>=0:
		gates[d]=not gates[d]
		if gates[d]:
			for u in actors.values():
				if u.truck==d:u.truck=-1
		changed=true
		report="Lerakat biztosítva" if gates[d] else "Lerakat nyitva"
	elif percent()==100:
		if house==9:
			done=true
			report="Mind a tíz ház elkészült!"
		else:
			house+=1
			progress=[]
			gates=[false,false,false,false]
			barrier=false
			wave=false
			noise=0
			rebuild()
			for u in actors.values():
				u.p=spawn
				u.body.position=spawn
				u.truck=-1
			report=plan.name
	save_game()

func visible_line(a,b):
	var query=PhysicsRayQueryParameters3D.create(a+Vector3.UP*1.1,b+Vector3.UP*1.1,1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func move(a,d,speed,dt):
	var body=a.body
	var v=body.velocity.move_toward(Vector3(d.x*speed,0,d.y*speed),dt*29)
	v.y=maxf(-12,body.velocity.y-24*dt)
	body.velocity=v
	body.move_and_slide()
	var travelled=body.position.distance_to(a.p)
	a.p=body.position
	a.walk=0 if travelled<.001 else a.walk+travelled*4.5
	if d.length()>.12:a.rot=atan2(d.x,d.y)
	a.attack=maxf(0,a.attack-dt)

func player_tick(a,dt):
	a.harvest-=dt
	a.shot-=dt
	var near=-1
	var reach=2.1
	for i in range(loot.size()):
		var d=a.p.distance_to(loot[i][0])
		if d<reach and loot[i][3]<=0 and visible_line(a.p,loot[i][0]):
			near=i
			reach=d
	if near>=0 and a.harvest<=0:
		var node=loot[near]
		a.harvest=.41
		a.attack=.33
		noise=minf(100,noise+4.0/sqrt(actors.size()))
		node[2]+=1
		if node[2]>=3:
			var kind=node[1]
			var gain=18 if kind==3 else 3
			bag[kind]+=gain
			node[2]=0
			node[3]=37
			report="+%d %s"%[gain,MATERIALS[kind]]
			var depot=depot_at(a.p)
			if depot>=0 and not gates[depot]:
				a.truck=depot
				enemy(depots[depot]+Vector3(3.2,0,3.1),false,depot)
		shots.append([a.p+Vector3.UP,node[0]+Vector3.UP*.4,0])
	if a.truck!=-1 and depot_at(a.p)!=a.truck:
		if not gates[a.truck]:
			for i in range(ceili(plan.danger)):
				enemy(depots[a.truck]+Vector3(i,0,0),true,a.truck)
			report="Követnek a lerakattól!"
		a.truck=-1
	if a.shot>0:return
	var target=-1
	var best=10.4 if bag[3]>0 else 1.85
	for k in enemies:
		var d=enemies[k].p.distance_to(a.p)
		if d<best and visible_line(a.p,enemies[k].p):
			best=d
			target=k
	if target!=-1:
		var z=enemies[target]
		a.shot=.24 if bag[3]>0 else .58
		a.attack=.18
		var v=z.p-a.p
		a.rot=atan2(v.x,v.z)
		shots.append([a.p+Vector3.UP*1.24,z.p+Vector3.UP*1.2,1])
		if bag[3]>0:bag[3]-=1
		z.hp-=1
		if z.hp<=0:
			z.body.queue_free()
			enemies.erase(target)

func grid_point(p):
	return Vector2i(roundi(p.x*2),roundi(p.z*2))

func enemy_tick(z,dt):
	z.hit-=dt
	z.next-=dt
	var target=null
	var best=999.0
	for a in actors.values():
		var d=a.p.distance_to(z.p)
		if d<best:
			target=a
			best=d
	if target==null:return
	if best>11 and not z.follow:return
	var dir=target.p-z.p
	if best<1.17 and visible_line(z.p,target.p):
		if z.hit<=0:
			z.hit=1
			z.attack=.3
			target.hp-=15
			if target.hp<=0:
				target.hp=100
				target.p=spawn
				target.body.position=spawn
				target.body.velocity=Vector3.ZERO
				bag[3]=maxi(0,bag[3]-5)
				report="Mentés a táborban • elveszett 5 lőszer"
		return
	if z.next<=0:
		z.next=.52
		z.path=grid.get_point_path(grid_point(z.p),grid_point(target.p),true)
	while z.path.size()>0 and z.path[0].distance_to(Vector2(z.p.x,z.p.z))<.38:z.path.remove_at(0)
	if z.path.size()>0:dir=Vector3(z.path[0].x-z.p.x,0,z.path[0].y-z.p.z)
	move(z,Vector2(dir.x,dir.z).normalized(),2.1+.26*plan.danger,dt)

func simulate(dt):
	clock+=dt
	save_clock+=dt
	if save_clock>7:save_game()
	noise=maxf(0,noise-dt*.72)
	if noise>60:
		noise=24
		for i in range(4):
			if not gates[i]:enemy(depots[i],true,i)
	for n in loot:n[3]=maxf(0,n[3]-dt)
	for id in actors:
		var a=actors[id]
		if id!=1 and clock-a.get("received",clock)>.4:commands[id]=Vector2.ZERO
		move(a,commands.get(id,Vector2.ZERO),4.8,dt)
		player_tick(a,dt)
		if pending_action.get(id,false):build(id)
	pending_action.clear()
	if changed:rebuild_keep_loot()
	for z in enemies.values():enemy_tick(z,dt)

func rebuild_keep_loot():
	var old=loot.duplicate(true)
	rebuild()
	loot=old
	for z in enemies.values():z.next=0

func host():
	if online:return
	var peer=ENetMultiplayerPeer.new()
	if peer.create_server(PORT,5 if dedicated else 4)!=OK:
		report="A szerver nem indult el"
		return
	if dedicated:clear_units()
	multiplayer.multiplayer_peer=peer
	online=true
	paused=false
	report="Szerver • UDP 24567"
	print("HOST READY")

func join(ip):
	if online or not ip.is_valid_ip_address():
		report="Adj meg érvényes IP-címet"
		return
	save_game()
	var peer=ENetMultiplayerPeer.new()
	if peer.create_client(ip,PORT)!=OK:
		report="Sikertelen kapcsolódás"
		return
	server=false
	online=true
	clear_units()
	multiplayer.multiplayer_peer=peer
	local_id=0
	paused=false
	report="Kapcsolódás…"

func connected():
	local_id=multiplayer.get_unique_id()
	print("CLIENT READY")

func disconnected():
	if server:return
	multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
	online=false
	server=true
	local_id=1
	clear_units()
	reset_campaign(false)
	read_save()
	rebuild()
	add_player(1)
	report="Kapcsolat megszakadt"

func peer_join(id):
	if server:add_player(id)

func peer_left(id):
	if not server or not actors.has(id):return
	var a=actors[id]
	if a.truck!=-1 and not gates[a.truck]:enemy(a.p,true,a.truck)
	a.body.queue_free()
	actors.erase(id)
	commands.erase(id)

@rpc("any_peer","call_remote","unreliable_ordered",1)
func steer(d:Vector2):
	var id=multiplayer.get_remote_sender_id()
	if server and actors.has(id) and d.is_finite():
		commands[id]=d.limit_length()
		actors[id]["received"]=clock

@rpc("any_peer","call_remote","reliable",2)
func request_build():
	if server and actors.has(multiplayer.get_remote_sender_id()):pending_action[multiplayer.get_remote_sender_id()]=true

func compact_units(table):
	var out={}
	for k in table:
		var a=table[k]
		out[k]={"p":a.p,"rot":a.rot,"walk":a.walk,"hp":a.hp,"attack":a.attack,"follow":a.get("follow",false)}
	return out

func snapshot():
	var timers=[]
	for n in loot:timers.append([n[2],n[3]])
	return [house,progress,bag,gates,barrier,noise,wave,done,quick,report,compact_units(actors),compact_units(enemies),timers,shots]

@rpc("authority","call_remote","unreliable_ordered",3)
func receive(seq:int,idx:int,total:int,raw_size:int,chunk:PackedByteArray):
	if server or total>40 or chunk.size()>1080 or raw_size>65536 or raw_size<1:return
	if idx==0:
		frame_seq=seq
		expected_index=0
		net_buffer=PackedByteArray()
	if seq!=frame_seq or idx!=expected_index:return
	net_buffer.append_array(chunk)
	expected_index+=1
	if expected_index<total:return
	var s=bytes_to_var(net_buffer.decompress(raw_size))
	if not s is Array or s.size()!=14:return
	var refresh=house!=s[0] or gates!=s[3] or barrier!=s[4] or quick!=s[8]
	if not refresh:
		for i in range(progress.size()):
			var size=maxi(1,int(batches()/2))
			if int(progress[i]/size)!=int(s[1][i]/size) or phase(i)!=int(s[1][i]/batches()):refresh=true
	house=s[0]
	progress=s[1]
	bag=s[2]
	gates=s[3]
	barrier=s[4]
	noise=s[5]
	wave=s[6]
	done=s[7]
	quick=s[8]
	report=s[9]
	actors=s[10]
	enemies=s[11]
	if refresh:rebuild()
	for i in range(loot.size()):
		loot[i][2]=s[12][i][0]
		loot[i][3]=s[12][i][1]
	for shot in s[13]:art.effect(self,shot)
	host_ping=multiplayer.multiplayer_peer.get_peer(1).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
	if testing and tick%45==0:print("SYNC ",actors.size())

func save_game():
	save_clock=0
	if not server or (testing and not checking_save):return
	var mobs=[]
	for z in enemies.values():mobs.append([z.p.x,z.p.z,z.hp,z.follow,z.source])
	for a in actors.values():
		if a.truck>=0 and not gates[a.truck]:mobs.append([a.p.x,a.p.z,3,true,a.truck])
	var data=[house,progress,bag,gates,barrier,noise,wave,done,quick,mobs,snapshot()[12]]
	var f=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if not f:
		report="Mentési hiba"
		return
	f.store_string(JSON.stringify(data))
	f.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".tmp"),ProjectSettings.globalize_path(SAVE))!=OK:
		report="Mentési hiba"

func read_save():
	if not FileAccess.file_exists(SAVE):return
	var s=JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not s is Array or s.size()!=11 or int(s[0]) not in range(10):return
	house=int(s[0])
	progress=s[1].map(func(i):return int(i))
	bag=s[2].map(func(i):return int(i))
	gates=s[3]
	barrier=s[4]
	noise=s[5]
	wave=s[6]
	done=s[7]
	quick=s[8]
	restored=s[10]
	for v in s[9]:enemy(Vector3(v[0],0,v[1]),v[3],int(v[4]),int(v[2]))

func reset_campaign(fast):
	house=0
	progress=[]
	bag=[0,0,0,48]
	noise=0
	wave=false
	done=false
	quick=fast
	barrier=false
	gates=[false,false,false,false]
	restored=[]

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_APPLICATION_PAUSED:save_game()

func _physics_process(dt):
	if paused and not online:return
	tick+=1
	var d=Input.get_vector("left","right","up","down",.17)
	if ui.stick.length()>.1:d=ui.stick
	if paused:d=Vector2.ZERO
	var pressed=(Input.is_action_just_pressed("build") or ui.action) and not paused
	ui.action=false
	if server:
		if actors.has(1):
			commands[1]=d
			if pressed:pending_action[1]=true
		simulate(dt)
		if tick%4==0:
			if online and multiplayer.get_peers().size():
				var raw=var_to_bytes(snapshot())
				var packed=raw.compress()
				var count=ceili(packed.size()/1080.0)
				net_seq+=1
				for i in range(count):
					receive.rpc(net_seq,i,count,raw.size(),packed.slice(i*1080,(i+1)*1080))
			for shot in shots:art.effect(self,shot)
			shots=[]
	elif local_id!=0 and multiplayer.multiplayer_peer.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
		if tick%2==0:steer.rpc_id(1,d)
		if pressed:request_build.rpc_id(1)

func _process(dt):
	if dedicated:return
	var p=my().p
	var focus=p+Vector3(0,.35,-.65)
	view.global_position=focus+Vector3(0,12.6,10.8)
	view.look_at(focus)
	art.sync(self,dt)
	ui.queue_redraw()

func check():
	set_physics_process(false)
	var a=actors[1]
	var ok=true
	for i in range(10):
		house=i
		progress=[]
		rebuild()
		ok=ok and rooms.size()==2*plan.cols
		for r in range(rooms.size()):
			ok=ok and room_at(rooms[r])==r
			progress[r]=5*batches()
		ok=ok and percent()==100
	reset_campaign(true)
	rebuild()
	a.body.position=spawn
	a.p=spawn
	for j in range(90):
		await get_tree().physics_frame
		move(a,Vector2.UP,4.8,1.0/60)
	ok=ok and a.p.z<depth and a.p.y>-.1
	a.body.position=Vector3(2,0,depth+1)
	a.p=a.body.position
	for j in range(36):
		await get_tree().physics_frame
		move(a,Vector2.UP,4.8,1.0/60)
	ok=ok and a.p.z>depth
	a.p=rooms[0]
	bag=[80,80,80,100]
	a.last=-1000
	build(1)
	build(1)
	ok=ok and progress[0]==1 and bag[0]==77
	a.p=loot[0][0]
	for i in range(4):player_tick(a,.42)
	a.p=spawn
	player_tick(a,.42)
	ok=ok and bag[0]>77 and count_follow()>0
	# Verify all ten handovers in quick mode through the same authoritative actions.
	enemies_clear()
	for h in range(10):
		bag=[10000,10000,10000,500]
		for i in range(rooms.size()):
			a.p=rooms[i]
			for j in range(5-phase(i)):
				a.last=-1000
				build(1)
		ok=ok and percent()==100 and wave and not enemies.is_empty()
		enemies_clear()
		a.last=-1000
		a.p=spawn
		build(1)
	ok=ok and done
	checking_save=true
	SAVE="user://dc_test_%d.json"%OS.get_process_id()
	bag[0]=121
	gates[1]=true
	save_game()
	reset_campaign(false)
	read_save()
	ok=ok and done and house==9 and bag[0]==121 and gates[1]
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	checking_save=false
	# Input path checks for simultaneous movement and construction.
	var press=InputEventScreenTouch.new()
	press.index=1
	press.pressed=true
	press.position=Vector2(191,520)
	ui._input(press)
	press.index=2
	press.position=Vector2(1150,551)
	ui._input(press)
	ok=ok and ui.action and ui.stick.x>.8
	var pad=InputEventJoypadButton.new()
	pad.button_index=JOY_BUTTON_A
	pad.pressed=true
	ok=ok and pad.is_action_pressed("build")
	if ok:print("CONTRACT PASS")
	else:print("FAILED ",a.p," ",progress," ",bag," ",count_follow())
	get_tree().quit(0 if ok else 1)

func enemies_clear():
	for z in enemies.values():z.body.queue_free()
	enemies.clear()

func photos():
	set_physics_process(false)
	for i in range(4):
		if i==1:actors[1].p=rooms[0]+Vector3(0,0,1.3)
		if i==2:
			progress=[5*batches(),3*batches(),4*batches(),2*batches()]
			rebuild()
			actors[1].p=Vector3(0,0,1)
		if i==3:
			actors[1].p=depots[0]+Vector3(0,0,4)
			for j in range(4):enemy(depots[0]+Vector3(j*1.6-2,0,-2.35),true,0)
		for j in range(5):await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/photos/scene%d.png"%i)
	get_tree().quit()
