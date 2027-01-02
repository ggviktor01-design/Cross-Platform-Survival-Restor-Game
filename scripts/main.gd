extends Node3D
const Art = preload("res://scripts/art.gd")
const Interface = preload("res://scripts/interface.gd")
const PORT = 24567
var SAVE = "user://save_campaign_005.json"
const PHASE = ["Biztosítás", "Bontás", "Gépészet", "Burkolás", "Átadás"]
const ROOMS = ["Műhely","Konyha","Fürdő","Nappali","Háló","Előtér","Kamra","Iroda"]
var houses = []
var house = 0
var plan: Dictionary
var rooms = []
var depots = []
var loot = []
var barrier = false
var bag = [0,0,0,48,0,0,0,0,0,0,0,0,0,0]
var progress = []

var noise = 0.0
var wave = false
var done = false
var quick = false
var report = "Gyűjts a kupacoknál és a ládáknál"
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

var host_ping = 0
var next_id = 100
var shots = []

var changed = false
var net_seq=0
var net_buffer=PackedByteArray()
var frame_seq=-1
var expected_index=0

const SITES=["Főház","Roncstelep","Fatelep","Építőanyag-telep","Barkácsáruház","Benzinkút","Étterem"]
const SHOPS=["Gépműhely","Asztalosműhely","Fegyverműhely","Szerelőműhely"]
const MATERIALS=["Fa","Gépészet","Burkolat","Lőszer","Műanyag","Hulladékfa","Ragasztó","Motor","Vashulladék","Gumi","Pozdorjalap","Rothadt hús","Medkit","Festék"]
const SUPPLY=[[],[4,5,7,8,9,6,3,8,5,4,9,7],[0,5,0,6,0,5,0,6,5,0,6,0],[1,2,1,2,6,1,2,4,8,3,2,1],[13,13,13,13,8,13,13,4,0,13,13,6]]
const YIELD=[5,6,6,18,4,6,3,1,4,3,1,1,1,2]
const DAY=900*60
const CYCLE=1200*60
var sun_tick=0
var day_num=1
var zone=0
var visits=[0,0,0,0,0,0,0]
var stock=[[],[],[],[],[],[],[]]
var machines=[false,false]
var gun=0
var melee=0
var car=Vector3.ZERO
var route=-1
var loading=0
var transit=0
var loot_bodies=[]

const MEAT=11
const KIT=12
const TRUST=50
const HEALTH=270
const BASE=1000
var backpack=0
var save_due=false
var save_wait=0.0
var grid_dirty=false

func empty_pack():
	return [0,0,0,48,0,0,0,0,0,0,0,0,0,0]

func pocket(a):
	return a.items if a.has("items") else bag

func level(a,key):
	if a.has("items"):return a[key]
	return gun if key=="gun" else (melee if key=="melee" else backpack)

func capacity(a=null):
	return BASE+250*(backpack if a==null else level(a,"pack"))

func fit(a,kind,count):
	return maxi(0,mini(count,capacity(a)-pocket(a)[kind]))

func award(a,kind,count):
	var accepted=fit(a,kind,count)
	pocket(a)[kind]+=accepted
	return accepted

func pack_up(a):
	var materials=pocket(a)
	if level(a,"pack")>=4 or materials[4]<8 or materials[9]<4:return false
	materials[4]-=8
	materials[9]-=4
	if a.has("items"):a.pack+=1
	else:backpack+=1
	save_game()
	return true

func mark_save():
	if not save_due:save_wait=.55
	save_due=true

const PAINT=13
const SIDES=["Utcai fal","Bal fal","Hátsó fal","Jobb fal"]
const DROP=Vector3(0,0,-3.4)
const DROP_ODDS=5000
var walls=[0,0,0,0]
var air_ticks=-1
var entered=false
var profiles={}
var sound
var saved_pick=0

@rpc("any_peer","call_remote","reliable",2)
func identify(signature:String):
	var id=multiplayer.get_remote_sender_id()
	if not server or not nonces.has(id):return
	var entry=nonces[id]
	nonces.erase(id)
	var code=entry[2]
	var allowed=lan.friends.has(code) and lan.peers.has(code)
	for a in actors.values():
		if a.get("profile","")==code:allowed=false
	if not allowed or not lan.authentic(lan.peers[code].pub,"guest|"+entry[0]+"|"+lan.identity,signature):
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	add_player(id)
	print("JOINED ",lan.friends[code])
	var v=profiles.get(code,[100,0])
	actors[id].profile=code
	actors[id].hp=int(v[0])
	actors[id].pick=int(v[1])
	if v.size()>=6:
		actors[id].items=v[2].map(func(i):return int(i))
		actors[id].gun=int(v[3])
		actors[id].melee=int(v[4])
		actors[id].pack=int(v[5])

func record(a):
	if a.has("profile"):profiles[a.profile]=[a.hp,a.pick,a.items.duplicate(),a.gun,a.melee,a.pack]

func wall_at(p):
	if zone!=0:return -1
	if p.z>=depth and p.z<depth+2.35 and absf(p.x)>1.65 and absf(p.x)<width*.5+.2:return 0
	if p.z<=-depth and p.z> -depth-2.35 and absf(p.x)<width*.5+.2:return 2
	if absf(p.z)<depth and absf(p.x)>=width*.5 and absf(p.x)<width*.5+2.1:return 1 if p.x<0 else 3
	return -1

func facade_cost(i):
	var mult=1 if quick else 1+int(house/3)
	if walls[i]==0:return {0:2*mult,2:mult}
	if walls[i]==1:return {PAINT:mult}
	return {}

func facade_task(i,user=null):
	var materials=bag if user==null else pocket(user)
	var ready=walls[i]<2
	var price=facade_cost(i)
	for k in price:
		if materials[k]<price[k]:ready=false
	return [["Faljavítás","Festés","Kész"][walls[i]],ready]

func finish_check():
	if percent()==100 and not wave:
		wave=true
		if night():
			report="Végső roham! Védd meg a házat!"
			raid(5+house)
		else:report="A ház elkészült • átadható"

func drop_test(ticket):
	if zone!=1 or entered or air_ticks>=0:return
	entered=true
	if ticket==0:
		air_ticks=300
		report="Segélycsomag érkezik!"
		shots.append([DROP,DROP,7])
	else:report="Jelzés elküldve • nincs válasz"
	save_game()

func drop_tick():
	if zone!=1:return
	var dist=INF
	var nearest=null
	for a in actors.values():
		if a.p.distance_to(DROP)<dist:
			nearest=a
			dist=a.p.distance_to(DROP)
	if air_ticks>0:
		air_ticks-=1
		if air_ticks==0:
			report="A csomag földet ért!"
			shots.append([DROP,DROP,8])
			save_game()
	elif air_ticks==0:
		if dist<1.6:
			if fit(nearest,KIT,4)<4 or fit(nearest,3,60)<60 or fit(nearest,8,12)<12:
				report="A csomaghoz több hely kell"
				return
			award(nearest,KIT,4)
			award(nearest,3,60)
			award(nearest,8,12)
			air_ticks=-1
			entered=true
			report="+4 medkit  +60 lőszer  +12 vashulladék"
			shots.append([DROP,DROP,5])
			save_game()
	elif dist>2.65:entered=false
	elif dist<1.45 and not entered:drop_test(rng_loot.randi_range(0,DROP_ODDS-1))

func warehouse_loot():
	var spots=[[-7,1],[-4.5,1],[4.5,1],[7,1],[-7,-4],[-4,-4],[4,-4],[7,-4],[-6,-8],[-2,-8],[2,-8],[6,-8]]
	for i in range(spots.size()):
		loot.append([Vector3(spots[i][0],0,spots[i][1]),SUPPLY[4][i],0,0])


var fed=0
# Health stores the number of meat portions above the 1% safety floor.
var vitality=HEALTH
var dog={}
var saved_hp=100
var rng_loot=RandomNumberGenerator.new()

func dog_percent():
	return 1+int(99.0*vitality/HEALTH)

func clear_dog():
	if dog.has("body"):dog.body.queue_free()
	dog={}

func place_dog():
	clear_dog()
	if not server or house<1 or (fed<TRUST and zone!=0):return
	var p=spawn+Vector3(-1.32,0,.2)
	dog={"p":p,"rot":0.0,"body":unit(p),"attack":0.0,"walk":0.0,"cool":0.0,"next":0.0,"path":[]}

func close_to_dog(p):
	return not dog.is_empty() and p.distance_to(dog.p)<2.65 and visible_line(p,dog.p)

func care_for(id,which):
	if loading or not actors.has(id):return false
	var a=actors[id]
	if which==0:
		if pocket(a)[KIT]<1 or a.hp>=100:return false
		pocket(a)[KIT]-=1
		var amount=mini(40,100-a.hp)
		a.hp+=amount
		shots.append([a.p,a.p,6])
		report="Medkit  +%d HP"%amount
	elif which==1:
		if house<1 or pocket(a)[MEAT]<1 or not close_to_dog(a.p):return false
		if fed<TRUST:
			var n=mini(TRUST-fed,pocket(a)[MEAT])
			pocket(a)[MEAT]-=n
			fed+=n
			report="A kutya csatlakozott!" if fed==TRUST else "Etetés  %d/50"%fed
		else:
			var n=mini(HEALTH-vitality,pocket(a)[MEAT])
			if n==0:return false
			pocket(a)[MEAT]-=n
			vitality+=n
			report="Kutya  %d%%  •  −%d hús"%[dog_percent(),n]
	else:return false
	save_game()
	return true

func roll_drop(roll):
	if roll<70:return [MEAT,rng_loot.randi_range(2,5)]
	if roll<90:return [KIT,1]
	return [3,12]

func hit_zombie(id,damage,owner):
	var z=enemies[id]
	z.hp-=damage
	if z.hp>0:return
	var prize=roll_drop(rng_loot.randi_range(0,99))
	var gained=award(owner,prize[0],prize[1])
	var msg="+%d %s"%[gained,MATERIALS[prize[0]]] if gained else "Megtelt a zseb"
	owner.notice=msg
	owner.until=clock+1.6
	shots.append([z.p,z.p+Vector3.UP*1.35,2,msg])
	mark_save()
	z.body.queue_free()
	enemies.erase(id)

func dog_tick(dt):
	if dog.is_empty() or actors.is_empty() or fed<TRUST or vitality<=0:return
	dog.cool-=dt
	dog.next-=dt
	var friend=null
	for a in actors.values():
		if friend==null or dog.p.distance_squared_to(a.p)<dog.p.distance_squared_to(friend.p):friend=a
	var goal=friend.p
	var best=9.0
	var prey=-1
	for id in enemies:
		var distance=dog.p.distance_to(enemies[id].p)
		if distance<best and enemies[id].p.distance_to(friend.p)<11:
			best=distance
			prey=id
			goal=enemies[id].p
	var delta=goal-dog.p
	if delta.length()<(1.28 if prey!=-1 else 1.65) and visible_line(dog.p,goal):
		dog.body.velocity=Vector3.ZERO
		dog.walk=0
		dog.attack=maxf(0,dog.attack-dt)
		if prey!=-1:
			dog.rot=atan2(delta.x,delta.z)
			if dog.cool<=0:
				dog.attack=.32
				dog.cool=.76
				shots.append([dog.p,dog.p,11])
				hit_zombie(prey,2,friend)
		return
	if dog.next<=0:
		dog.next=.22
		dog.path=grid.get_point_path(walkable(dog.p),walkable(goal),true)
	while dog.path.size()>0 and dog.path[0].distance_to(Vector2(dog.p.x,dog.p.z))<.39:dog.path.remove_at(0)
	if dog.path.size()>0:delta=Vector3(dog.path[0].x-dog.p.x,0,dog.path[0].y-dog.p.z)
	move(dog,Vector2(delta.x,delta.z).normalized(),5.9,dt)

func dog_packet():
	if dog.is_empty():return {}
	return {"p":dog.p,"rot":dog.rot,"walk":dog.walk,"attack":dog.attack}

func harvest_amount(kind,near,a=null):
	var pick=(my() if a==null else a).get("pick",0)
	var amount=YIELD[kind] if zone>0 else ((18 if kind==3 else 3) if near<4 else 1)
	return amount if kind==3 else amount+ceili(amount*pick*.4)

func migrate_progress():
	if quick:return
	var count=2*int(houses[house].cols)
	var old=maxi(4,roundi(108000.0/(65.0*count*5.0)))
	for j in range(progress.size()):
		var amount=int(progress[j])
		progress[j]=mini(5*batches(),ceili(float(amount)*batches()/old))

func night():
	return sun_tick>=DAY

func minute_of_day():
	return (240+int(sun_tick/50))%1440

func clock_text():
	var minute=minute_of_day()
	return "%02d:%02d"%[int(minute/60),minute%60]

func calendar_day():
	return day_num+(1 if minute_of_day()<240 else 0)

func remaining_loot():
	var total=0
	for n in loot:
		if not n[3]:total+=1
	return total

const TRASH=174

func scatter():
	var rng=RandomNumberGenerator.new()
	rng.seed=1804+house
	var kinds=[4,5,4,8,2,0,5,9,1,4,8,5,6,7,3]
	var start=loot.size()
	for attempt in range(6000):
		if loot.size()==start+TRASH:break
		var p=Vector3(rng.randf_range(-width*.5-13,width*.5+13),0,rng.randf_range(-depth-10,depth+13))
		if absf(p.x)<width*.5+1.4 and absf(p.z)<depth+1.35:continue
		if (absf(p.x)<1.45 and p.z<depth+5) or p.distance_to(car)<3.15 or p.distance_to(spawn)<2.35:continue
		if absf(p.z-depth-1)<2 and absf(p.x)<width*.5+4:continue
		if depots.any(func(d):return absf(p.x-d.x)<3.86 and absf(p.z-d.z)<2.86):continue
		if loot.size()>=start+94:
			if absf(absf(p.x)-width*.5-5)<1.86:continue
			if absf(p.z-depth-4)<1.66:continue
			if loot.any(func(n):return p.distance_squared_to(n[0])<3.6):continue
		elif loot.any(func(n):return p.distance_to(n[0])<2.32):continue
		loot.append([p,kinds[(loot.size()-start)%kinds.size()],0,0])

func make_site():
	loot_bodies.clear()
	if zone==0:
		car=spawn+Vector3(3.9,0,0)
		for i in range(4):
			var side=-1 if i%2==0 else 1
			depots.append(Vector3(side*(width*.5+5),0,depth+3.1 if i<2 else -depth+1))
		for i in range(4):
			var off=[Vector3(-3,0,-1),Vector3(-4.6,0,1),Vector3(-2,0,2.4),Vector3(6,0,2.5)][i]
			loot.append([spawn+off,i,0,0])
		scatter()
	elif zone>=4:
		spawn=Vector3(0,0,8)
		car=spawn+Vector3(3.9,0,0)
		if zone==4:warehouse_loot()
	else:
		spawn=Vector3(0,0,8)
		car=spawn+Vector3(3.9,0,0)
		var rng=RandomNumberGenerator.new()
		rng.seed=1234*zone+visits[zone]
		for i in range(SUPPLY[zone].size()):
			var x=(i%4-1.5)*4.2+rng.randf_range(-.7,.7)
			var z=4-floor(i/4.0)*5+rng.randf_range(-.65,.65)
			loot.append([Vector3(x,0,z),SUPPLY[zone][(i+visits[zone]-1)%SUPPLY[zone].size()],0,0])
	preload("res://scripts/salvage.gd").populate(self)

func restore_stock():
	if stock[zone].size()<=loot.size():
		for i in range(stock[zone].size()):
			loot[i][2]=int(stock[zone][i][0])
			loot[i][3]=int(stock[zone][i][1])

func remember():
	stock[zone]=loot.map(func(n):return [n[2],n[3]])

func bounds_for(n):
	return n[5] if n.size()>4 else Vector3(1.09,.76,.87)

func gap_squared(n,p):
	var h=bounds_for(n)*.5
	var dx=maxf(0,absf(n[0].x-p.x)-h.x)
	var dz=maxf(0,absf(n[0].z-p.z)-h.z)
	return dx*dx+dz*dz

func set_crate(i):
	var active=loot[i][3]==0
	loot_bodies[i].collision_layer=1 if active else 0
	art.loot_nodes[i].visible=active
	if low:art.visibility_dirty=true

func at_car(p):
	return absf(p.x-car.x)<3.15 and absf(p.z-car.z)<2.1

func workshop(p):
	if zone!=0:return -1
	for i in range(4):
		var d=p-depots[i]
		if absf(d.x)<3.1 and d.z> -1.65 and d.z<2.1:return i
	return -1

func destinations():
	return [1,2,3,4,5,6] if zone==0 else [0]

func travel(id,to):
	if loading or not actors.has(id) or not at_car(actors[id].p) or to not in destinations():return false
	route=to
	loading=60
	pending_action.clear()
	return true

func arrive():
	remember()
	zone=route
	air_ticks=-1
	entered=false
	route=-1
	transit+=1
	if zone>0:
		visits[zone]+=1
		stock[zone]=[]
	enemies_clear()
	noise=0
	shots=[]
	clear_dog()
	rebuild()
	for id in actors:
		var u=actors[id]
		u.p=spawn
		u.body.position=u.p
		u.body.velocity=Vector3.ZERO
		commands[id]=Vector2.ZERO
		u.harvest=0
	report=site_name()
	if night():raid(3)
	save_game()

func site_name():
	return plan.name if zone==0 else "%s  /  %02d"%[SITES[zone],visits[zone]]

var vehicle_levels=[0,0,0]

func hit_count(n):
	return 6-vehicle_levels[1] if n.size()>4 else 3

func garage_rows():
	var rows=[]
	for i in range(3):
		var lv=vehicle_levels[i]
		var cost=[{8:6+4*lv,5:4+3*lv,4:3+lv},{7:1+lv,8:8+4*lv,9:4+lv},{1:4+2*lv,8:3+2*lv,4:3+2*lv}][i]
		rows.append([["Tetőkosár","Csörlő","Fényszórósor"][i]+"  •  %d/3"%lv,cost,lv<3])
	return rows

func upgrade_vehicle(id,index):
	if loading or not actors.has(id) or zone!=0 or index<0 or index>=3:return false
	var a=actors[id]
	var row=garage_rows()[index]
	if not at_car(a.p) or not affordable(row,a):return false
	for k in row[1]:pocket(a)[k]-=row[1][k]
	vehicle_levels[index]+=1
	shots.append([car,car+Vector3.UP,2])
	report="Az autó elkészült • "+garage_rows()[index][0]
	changed=true
	save_game()
	return true

func recipes(shop,id=0):
	var user=actors.get(id if id!=0 else local_id,{})
	var pick=user.get("pick",0)
	var gun=level(user,"gun")
	var melee=level(user,"melee")
	match shop:
		0:return [["Szalagfűrész",{7:1,8:4,9:2},not machines[0]],["Körfűrész",{7:1,8:5,4:2},not machines[1]],["Csákány  •  %d/5"%pick,{8:3+pick*2,0:2+pick,9:1+pick},pick<5]]
		1:return [["2 × pozdorjalap",{5:3,6:1},machines.has(true)],["6 × épületfa",{10:2},true]]
		2:return [["Lőfegyver  •  %d/5"%gun,{8:2+gun,4:2+gun},gun<5],["Közelharc  •  %d/5"%melee,{8:2+melee,9:1+melee},melee<5],["24 × lőszer",{8:2,4:1},true]]
		3:return [["5 × gépészet",{4:2,8:2},true],["6 × burkolat",{10:1,4:1},true],["3 × ragasztó",{4:3},true]]
	return []

func affordable(row,user=null):
	var materials=bag if user==null else pocket(user)
	if not row[2]:return false
	for k in row[1]:
		if materials[k]<row[1][k]:return false
	return true

func craft(id,shop,index):
	if loading or not actors.has(id) or workshop(actors[id].p)!=shop:return false
	var rows=recipes(shop,id)
	if index<0 or index>=rows.size() or not affordable(rows[index],actors[id]):return false
	var row=rows[index]
	var a=actors[id]
	var materials=pocket(a)
	var output={10:[10,2],11:[0,6],22:[3,24],30:[1,5],31:[2,6],32:[6,3]}.get(10*shop+index,[])
	if not output.is_empty() and fit(a,output[0],output[1])<output[1]:
		a.notice="Nincs elég szabad hely"
		a.until=clock+2
		return false
	for k in row[1]:materials[k]-=row[1][k]
	match shop:
		0:
			if index==2:actors[id].pick+=1
			else:
				machines[index]=true
				changed=true
		1:
			if index==0:materials[10]+=2
			else:materials[0]+=6
		2:
			if index==0:
				if a.has("items"):a.gun+=1
				else:gun+=1
			elif index==1:
				if a.has("items"):a.melee+=1
				else:melee+=1
			else:materials[3]+=24
		3:materials[[1,2,6][index]]+=[5,6,3][index]
	shots.append([actors[id].p,actors[id].p+Vector3.UP,2])
	report="Elkészült • "+row[0].split("  •")[0]
	noise=minf(100,noise+12)
	save_game()
	return true

@rpc("any_peer","call_remote","reliable",2)
func choose(shop:int,index:int,stamp:int):
	if not server or stamp!=transit:return
	var id=multiplayer.get_remote_sender_id()
	if id==0:id=1
	if shop==5:upgrade_vehicle(id,index)
	elif shop==-4 and actors.has(id):pack_up(actors[id])
	elif shop==-3:care_for(id,index)
	elif shop==-1:travel(id,index)
	elif shop>=0:craft(id,shop,index)

func raid(count):
	if not night() or done:return
	for i in range(count):
		var a=TAU*(i/float(count)+sun_tick*.0001)
		var centre=spawn if zone==0 else Vector3.ZERO
		var p=centre+Vector3(cos(a),0,sin(a))*(24 if zone==0 else 15)
		for j in range(12):
			if not grid.is_point_solid(grid_point(p)):break
			p.x+=.6
		if not grid.is_point_solid(grid_point(p)):enemy(p,true,-1)

func time_step():
	sun_tick+=1
	if sun_tick>=CYCLE:
		sun_tick=0
		day_num+=1
		enemies_clear()
		report="Hajnal • a környék biztonságos"
	elif sun_tick==DAY:
		report="Besötétedett • közelednek a zombik!"
		raid(4+house)
	elif night() and (sun_tick-DAY)%(45*60)==0:raid(3+int(house/2))

func _ready():
	var args = OS.get_cmdline_user_args()
	testing = "--check" in args or "--photos" in args or "--net-test" in args
	dedicated = "--server" in args
	if "--approve" in args:
		var index=args.find("--approve")+1
		if index<args.size() and args[index].length()==12 and args[index].is_valid_hex_number(false):
			var file=FileAccess.open("user://approve_"+args[index].to_lower(),FileAccess.WRITE)
			if file:file.close()
			print("Kérelem engedélyezése • ",args[index])
		get_tree().quit()
		return
	if dedicated:SAVE="user://dedicated_005.json"
	lan.setup(dedicated)
	var cfg=ConfigFile.new()
	cfg.load("user://display.cfg")
	low=cfg.get_value("video","compact",OS.has_feature("android")) or "--compact" in args
	if not testing and not dedicated:performance(low)
	if "--name" in args and args.find("--name")+1<args.size():lan.register_name(args[args.find("--name")+1])
	if dedicated and lan.nickname=="":lan.register_name("DeadContract")
	front=not testing and not dedicated and not "--host" in args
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
	sound=preload("res://scripts/foley.gd").new()
	if DisplayServer.get_name()!="headless":sound.setup(self)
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
	actors[1].hp=saved_hp
	actors[1].pick=saved_pick
	if dedicated or "--host" in args:
		host()
	elif front:ui.show_page(0)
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
	make_site()
	art.world(self)
	restore_stock()
	for i in range(loot.size()):set_crate(i)
	create_grid()
	changed = false
	if server and dog.is_empty():place_dog()

func block(p:Vector3, size:Vector3, temporary=false):
	var body = StaticBody3D.new()
	map.add_child(body)
	body.position=p
	var shape = CollisionShape3D.new()
	shape.shape=BoxShape3D.new()
	shape.shape.size=size
	body.add_child(shape)
	if p.y>0 and not temporary:
		blockers.append(Rect2(p.x-size.x*.5,p.z-size.z*.5,size.x,size.z))

	return body

func create_grid():
	grid_dirty=false
	grid.region = Rect2i(-84,-84,169,169)
	grid.cell_size = Vector2(.5,.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	grid.fill_solid_region(grid.region,false)
	var obstacles=blockers.duplicate()
	for n in loot:
		if not n[3]:
			var sz=bounds_for(n)
			obstacles.append(Rect2(n[0].x-sz.x*.5,n[0].z-sz.z*.5,sz.x,sz.z))
	for b in obstacles:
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
	actors[id]={"p":spawn+Vector3(.34*actors.size(),.03,0),"rot":0.0,"hp":100,"pick":0,"walk":0.0,"harvest":0.0,"shot":0.0,"body":unit(spawn),"last":0,"attack":0.0}
	if id!=1:
		actors[id].items=empty_pack()
		actors[id].gun=0
		actors[id].melee=0
		actors[id].pack=0
	actors[id].body.position=actors[id].p
	commands[id]=Vector2.ZERO

func enemy(p:Vector3,follow:bool,source:int,hp=3):
	if not night() or enemies.size()>=36:return
	next_id+=1
	enemies[next_id]={"p":p,"rot":0.0,"hp":hp,"walk":0.0,"body":unit(p),"follow":follow,"source":source,"hit":0.0,"path":[],"next":0.0,"attack":0.0}

func clear_units():
	clear_dog()
	for table in [actors,enemies]:
		for u in table.values():
			if u.has("body"):u.body.queue_free()
		table.clear()
	commands.clear()
	pending_action.clear()

func my():
	return actors.get(local_id,{"p":spawn,"hp":100,"pick":0})

func room_at(p):
	if zone!=0:return -1
	if absf(p.x)>width*.5 or absf(p.z)>depth or absf(p.z)<1.32 or (int(plan.cols)%2==0 and absf(p.x)<1.03):return -1
	return clampi(int((p.x+width*.5)/plan.width),0,int(plan.cols)-1)+(int(plan.cols) if p.z>0 else 0)

func depot_at(p):
	for i in range(depots.size()):
		if p.distance_to(depots[i])<5.4:return i
	return -1

func count_follow():
	var count=0
	for z in enemies.values():
		if z.follow:count+=1
	return count

func batches():
	return 1 if quick else roundi((120.0+house*170)/(10*int(houses[house].cols)))

func phase(i):
	return mini(5,int(progress[i]/batches()))

func percent():
	return int(90.0*progress.reduce(func(a,b):return a+b,0)/(rooms.size()*5*batches())+1.25*walls.reduce(func(a,b):return a+b,0))

func cost(i):
	var layer=phase(i)
	var part=int(progress[i])%batches()
	if layer==5:return [0,0,0]
	if i==0 and layer==0 and part==0:return [3+house,0,0]
	var q=1.0+.65*house
	# The fourth quick contract has two fewer rooms than the third.
	if quick and house==3:q*=1.5
	var v=[[3,1,0],[4,0,1],[1,4,1],[1,1,4],[2,2,2]][layer].duplicate()
	for j in range(3):v[j]=ceili(v[j]*q)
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

func can_pay(c,user=null):
	var materials=bag if user==null else pocket(user)
	for i in range(c.size()):
		if materials[i]<c[i]:return false
	return true

func task(p,user=null):
	var materials=bag if user==null else pocket(user)
	if at_car(p):return ["Térkép" if zone==0 else "Hazautazás",true]
	if workshop(p)>=0:return ["Barkácsolás",true]
	if zone!=0:return ["Gyűjtés",false]
	var face=wall_at(p)
	if face>=0:return facade_task(face,user)
	var r=room_at(p)
	if r>=0:
		if phase(r)>=5:return ["Felújítva",false]
		return [PHASE[phase(r)],can_pay(cost(r),user)]
	if p.distance_to(entry)<1.65:return ["Bontás" if barrier else "Barikád",barrier or materials[0]>=3]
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
	if zone!=0 or at_car(p) or workshop(p)>=0 or not task(p,a)[1]:return
	var r=room_at(p)
	shots.append([p,p+Vector3.UP*.15,2])
	var face=wall_at(p)
	if face>=0:
		for k in facade_cost(face):pocket(a)[k]-=facade_cost(face)[k]
		if walls[face]==1:shots[-1][2]=4
		walls[face]+=1
		report=SIDES[face]+(" • javítva" if walls[face]==1 else " • lefestve")
		changed=true
		finish_check()
	elif r>=0:
		var c=cost(r)
		for j in range(3):pocket(a)[j]-=c[j]
		var before=phase(r)
		progress[r]+=1
		noise=minf(100,noise+18)
		report=ROOMS[r]+"  /  "+PHASE[before]+"  +1"
		art.update_room(self,r,true)
		finish_check()
	elif p.distance_to(entry)<1.65:
		if barrier:award(a,0,2)
		else:pocket(a)[0]-=3
		barrier=not barrier
		if barrier:
			for u in actors.values()+enemies.values():
				if u.p.distance_to(entry)<.8:
					u.p.z=depth+(.94 if u.p.z>=depth else -.94)
					u.body.position=u.p
		report="Bejárat lezárva" if barrier else "Bejárat szabad"
		changed=true
	elif percent()==100:
		if house==9:
			done=true
			report="Mind a tíz ház elkészült!"
		else:
			clear_dog()
			house+=1
			transit+=1
			walls=[0,0,0,0]
			stock[0]=[]
			progress=[]
			barrier=false
			wave=false
			noise=0
			rebuild()
			for u in actors.values():
				u.p=spawn
				u.body.position=spawn
			report="A kutya 50 húst kér • F / B" if house==1 else plan.name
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
	var materials=pocket(a)
	var gun=level(a,"gun")
	var melee=level(a,"melee")
	a.harvest-=dt
	a.shot-=dt
	var near=-1
	var reach=1.58*1.58
	for i in range(loot.size() if a.harvest<=0 else 0):
		var n=loot[i]
		if n[3] or a.p.distance_squared_to(n[0])>26 or materials[n[1]]>=capacity(a):continue
		var d=gap_squared(n,a.p)
		if d>=reach:continue
		var h=bounds_for(n)*.5
		var edge=Vector3(clampf(a.p.x,n[0].x-h.x,n[0].x+h.x),0,clampf(a.p.z,n[0].z-h.z,n[0].z+h.z))
		var query=PhysicsRayQueryParameters3D.create(a.p+Vector3.UP*1.15,edge+Vector3.UP*1.15,1,[loot_bodies[i].get_rid()])
		if d<.0001 or get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			near=i
			reach=d
	if near>=0 and a.harvest<=0:
		var node=loot[near]
		a.harvest=.41
		a.attack=.33
		var toward=node[0]-a.p
		a.rot=atan2(toward.x,toward.z)
		noise=minf(100,noise+4.0/sqrt(actors.size()))
		node[2]+=1
		if node[2]>=hit_count(node):
			var kind=node[1]
			var gain=harvest_amount(kind,near,a)
			if node.size()>4:gain+=3
			if zone>0 and kind not in [3,KIT]:gain+=vehicle_levels[0]
			gain=award(a,kind,gain)
			var extra=""
			if node.size()>4 and node[6]>=0:
				var count=award(a,node[6],1 if node[6]==7 else 2)
				if count:extra="  +%d %s"%[count,MATERIALS[node[6]]]
			node[2]=0
			node[3]=1
			set_crate(near)
			grid_dirty=true
			shots.append([a.p,a.p,5])
			a.notice="+%d %s"%[gain,MATERIALS[kind]]+extra
			a.until=clock+1.4
			mark_save()
		shots.append([a.p+Vector3.UP,node[0]+Vector3.UP*.4,3 if node[1] in [0,5] else 0])
	if a.shot>0:return
	var target=-1
	var best=10.4+.7*gun if materials[3]>0 else 1.85+.11*melee
	for k in enemies:
		var d=enemies[k].p.distance_to(a.p)
		if d<best and visible_line(a.p,enemies[k].p):
			best=d
			target=k
	if target!=-1:
		var z=enemies[target]
		a.shot=.24 if materials[3]>0 else .58
		a.attack=.18
		var v=z.p-a.p
		a.rot=atan2(v.x,v.z)
		shots.append([a.p+Vector3.UP*1.24,z.p+Vector3.UP*1.2,1 if materials[3]>0 else 12])
		var power=1+(gun if materials[3]>0 else melee)
		if materials[3]>0:materials[3]-=1
		hit_zombie(target,power,a)

func grid_point(p):
	return Vector2i(roundi(p.x*2),roundi(p.z*2))

func walkable(p):
	var cell=grid_point(p)
	if not grid.is_point_solid(cell):return cell
	var best=INF
	var closest=cell
	for y in range(cell.y-2,cell.y+3):
		for x in range(cell.x-2,cell.x+3):
			if not grid.is_in_bounds(x,y) or grid.is_point_solid(Vector2i(x,y)):continue
			var distance=Vector2(p.x,p.z).distance_squared_to(Vector2(x,y)*.5)
			if distance<best:
				best=distance
				closest=Vector2i(x,y)
	return closest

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
	if not dog.is_empty() and fed==TRUST and vitality>0:
		var distance=z.p.distance_to(dog.p)
		if distance<best:
			target=dog
			best=distance
	if target==null:return
	if best>11 and not z.follow:return
	var dir=target.p-z.p
	if best<1.17 and visible_line(z.p,target.p):
		if z.hit<=0:
			z.hit=1
			z.attack=.3
			if not target.has("hp"):
				vitality=maxi(0,vitality-9)
				if vitality==0:report="A kutya pihen • etesd meg"
				return
			target.hp-=15
			if target.hp<=0:
				target.hp=100
				target.p=spawn
				target.body.position=spawn
				target.body.velocity=Vector3.ZERO
				pocket(target)[3]=maxi(0,pocket(target)[3]-5)
				report="Mentés a táborban • elveszett 5 lőszer"
		return
	if z.next<=0:
		z.next=.52
		z.path=grid.get_point_path(walkable(z.p),walkable(target.p),true)
	while z.path.size()>0 and z.path[0].distance_to(Vector2(z.p.x,z.p.z))<.38:z.path.remove_at(0)
	if z.path.size()>0:dir=Vector3(z.path[0].x-z.p.x,0,z.path[0].y-z.p.z)
	move(z,Vector2(dir.x,dir.z).normalized(),2.1+.26*plan.danger,dt)

func simulate(dt):
	if loading:
		loading-=1
		if loading==0:arrive()
		return
	if actors.is_empty():return
	time_step()
	clock+=dt
	save_clock+=dt
	if save_due:
		save_wait-=dt
		if save_wait<=0:save_game()
	if save_clock>7:save_game()
	if grid_dirty and (night() or not dog.is_empty()):create_grid()
	noise=maxf(0,noise-dt*.72)
	if noise>60 and night():
		noise=24
		raid(4)
	for id in actors:
		var a=actors[id]
		if id!=1 and clock-a.get("received",clock)>.4:commands[id]=Vector2.ZERO
		move(a,commands.get(id,Vector2.ZERO),4.8,dt)
		player_tick(a,dt)
		if pending_action.get(id,false):build(id)
	pending_action.clear()
	if changed:rebuild_keep_loot()
	drop_tick()
	dog_tick(dt)
	for z in enemies.values():enemy_tick(z,dt)

func rebuild_keep_loot():
	remember()
	rebuild()
	for z in enemies.values():z.next=0

var lan=preload("res://scripts/lan.gd").new()
var nonces={}
var requested=""
var front=false
var low=false
var elapsed_ui=0.0
var cover_mode=false

func performance(compact):
	low=compact
	Engine.max_fps=40 if low else 60
	get_viewport().msaa_3d=Viewport.MSAA_DISABLED if low else Viewport.MSAA_2X
	get_viewport().scaling_3d_scale=.75 if low else 1.0
	if art.sun:
		art.sun.shadow_enabled=not low
		if map:
			if server:rebuild_keep_loot()
			else:rebuild()
	if not testing:
		var cfg=ConfigFile.new()
		cfg.set_value("video","compact",low)
		cfg.save("user://display.cfg")

func begin_play():
	view.fov=37
	front=false
	paused=false
	get_viewport().disable_3d=false
	ui.close_panel()
	ui.address.hide()
	ui.address.release_focus()
	ui.queue_redraw()

func go_home():
	if server:save_game()
	if online:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
		lan.hosting=false
		online=false
		if not server:disconnected()
		else:
			for id in actors.keys():
				if id!=1:peer_left(id)
	nonces.clear()
	front=true
	paused=false
	ui.close_panel()
	ui.show_page(0)

func host():
	if online:return
	if lan.nickname=="":
		lan.note="Előbb válassz játékosnevet."
		return
	lan.start()
	var peer=ENetMultiplayerPeer.new()
	if peer.create_server(PORT,5 if dedicated else 4)!=OK:
		lan.note="A 24567-es port foglalt."
		return
	if dedicated:
		actors[1].body.queue_free()
		actors.erase(1)
		commands.erase(1)
	multiplayer.server_relay=false
	multiplayer.multiplayer_peer=peer
	online=true
	lan.hosting=true
	lan.timer=0
	paused=false
	report="Baráti játék • "+lan.nickname
	print("HOST READY ",lan.nickname," ",lan.identity.left(12))

func join(friend):
	if online or not lan.friends.has(friend) or not lan.peers.has(friend) or not lan.peers[friend].hosting:return
	save_game()
	var peer=ENetMultiplayerPeer.new()
	if peer.create_client(lan.peers[friend].ip,PORT)!=OK:
		lan.note="Sikertelen kapcsolódás"
		return
	lan.expected=friend
	server=false
	online=true
	clear_units()
	multiplayer.multiplayer_peer=peer
	local_id=0
	lan.note="Kapcsolódás…"

func connected():
	local_id=multiplayer.get_unique_id()
	requested=lan.challenge()
	greet.rpc_id(1,lan.identity,requested)

@rpc("any_peer","call_remote","reliable",2)
func greet(code:String,challenge:String):
	var id=multiplayer.get_remote_sender_id()
	if not server or not nonces.has(id):return
	if challenge.length()!=48 or not lan.friends.has(code) or not lan.peers.has(code):
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	var nonce=nonces[id][0]
	nonces[id][2]=code
	prove.rpc_id(id,nonce,lan.sign_value("host|"+challenge+"|"+nonce+"|"+code))

@rpc("authority","call_remote","reliable",2)
func prove(nonce:String,signature:String):
	if server or nonce.length()!=48 or not lan.peers.has(lan.expected):return
	if not lan.authentic(lan.peers[lan.expected].pub,"host|"+requested+"|"+nonce+"|"+lan.identity,signature):
		disconnected()
		return
	identify.rpc_id(1,lan.sign_value("guest|"+nonce+"|"+lan.expected))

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
	actors[1].hp=saved_hp
	actors[1].pick=saved_pick
	lan.note="A kapcsolat megszakadt."
	front=not testing
	if front:ui.show_page(1)

func peer_join(id):
	if server:nonces[id]=[lan.challenge(),Time.get_ticks_msec()+6500,""]


func peer_left(id):
	nonces.erase(id)
	if not server or not actors.has(id):return
	var a=actors[id]
	record(a)
	a.body.queue_free()
	actors.erase(id)
	commands.erase(id)
	save_game()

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
		out[k]={"p":a.p,"rot":a.rot,"walk":a.walk,"attack":a.attack,"harvest":a.get("harvest",0),"follow":a.get("follow",false)}
	return out

func notice(a):
	return a.get("notice","") if a.get("until",0)>clock else report

func snapshot(viewer=1):
	var timers=PackedByteArray()
	for n in loot:timers.append(n[3])
	var personal=actors.get(viewer,{"hp":100,"pick":0})
	return [house,progress,pocket(personal),level(personal,"pack"),barrier,noise,wave,done,quick,notice(personal),compact_units(actors),compact_units(enemies),timers,shots,sun_tick,day_num,zone,visits,machines,level(personal,"gun"),level(personal,"melee"),route,loading,transit,personal.pick,fed,vitality,dog_packet(),personal.hp,walls,air_ticks,vehicle_levels]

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
	if not s is Array or s.size()!=32:return
	var refresh=visits!=s[17] or vehicle_levels!=s[31] or walls!=s[29] or zone!=s[16] or machines!=s[18] or transit!=s[23] or house!=s[0] or barrier!=s[4] or quick!=s[8]
	var prior=progress
	house=s[0]
	progress=s[1]
	bag=s[2]
	backpack=s[3]
	barrier=s[4]
	noise=s[5]
	wave=s[6]
	done=s[7]
	quick=s[8]
	report=s[9]
	sun_tick=s[14]
	day_num=s[15]
	zone=s[16]
	visits=s[17]
	machines=s[18]
	gun=s[19]
	melee=s[20]
	route=s[21]
	loading=s[22]
	transit=s[23]
	walls=s[29]
	air_ticks=s[30]
	vehicle_levels=s[31]
	fed=s[25]
	vitality=s[26]
	dog=s[27]
	actors=s[10]
	if actors.has(local_id):
		if front:begin_play()
		actors[local_id].hp=s[28]
		actors[local_id].pick=s[24]
	enemies=s[11]
	if refresh:rebuild()
	elif zone==0:
		for i in range(progress.size()):
			if progress[i]!=prior[i]:art.update_room(self,i,true)
	if loot.size()!=s[12].size():
		disconnected()
		return
	for i in range(loot.size()):
		if loot[i][3]!=s[12][i]:
			loot[i][3]=s[12][i]
			set_crate(i)
	for shot in s[13]:art.effect(self,shot)
	host_ping=multiplayer.multiplayer_peer.get_peer(1).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)
	if testing and tick%45==0:print("SYNC ",actors.size())

func save_game():
	save_due=false
	save_clock=0
	if not server or (testing and not checking_save):return
	var mobs=[]
	for z in enemies.values():mobs.append([z.p.x,z.p.z,z.hp,z.follow,z.source])
	remember()
	for a in actors.values():record(a)
	var data=[house,progress,bag,backpack,barrier,noise,wave,done,quick,mobs,stock,sun_tick,day_num,zone,visits,machines,gun,melee,actors[1].pick if actors.has(1) else saved_pick,fed,vitality,actors[1].hp if actors.has(1) else saved_hp,walls,air_ticks,entered,profiles,vehicle_levels]
	var f=FileAccess.open(SAVE+".tmp",FileAccess.WRITE)
	if not f:
		report="Mentési hiba"
		return
	f.store_string(JSON.stringify(data))
	f.close()
	if DirAccess.rename_absolute(ProjectSettings.globalize_path(SAVE+".tmp"),ProjectSettings.globalize_path(SAVE))!=OK:
		report="Mentési hiba"

func read_save():
	var src=SAVE
	if not FileAccess.file_exists(src) and not testing:src="user://dedicated_004.json" if dedicated else "user://save_campaign_004.json"
	if not FileAccess.file_exists(src) and not testing and not dedicated:src="user://save_campaign.json"
	if not FileAccess.file_exists(src):return
	var s=JSON.parse_string(FileAccess.get_file_as_string(src))
	if not s is Array or s.size() not in [11,18,22,26,27] or int(s[0]) not in range(10):return
	house=int(s[0])
	progress=s[1].map(func(i):return int(i))
	bag=s[2].map(func(i):return int(i))
	backpack=clampi(int(s[3]),0,4) if s.size()>=26 else 0
	barrier=s[4]
	noise=s[5]
	wave=s[6]
	done=s[7]
	quick=s[8]
	if s.size()<22:
		migrate_progress()
		bag.append_array([0,0])
	else:
		saved_pick=int(s[18])
		fed=int(s[19])
		vitality=int(s[20])
		saved_hp=int(s[21])
	if s.size()>=26:
		walls=s[22].map(func(i):return int(i))
		air_ticks=int(s[23])
		entered=s[24]
		profiles=s[25]
		if s.size()==27:vehicle_levels=s[26].map(func(i):return clampi(int(i),0,3))
	else:
		bag.append(0)
		if done or wave:walls=[2,2,2,2]
	if s.size()==11:
		bag.append_array([0,0,0,0,0,0,0])
		# Legacy saves only tracked the most recent cooldown, not lifetime collections.
		if s[10].size()==24:
			for n in s[10].slice(20):stock[0].append([int(n[0]),1 if n[1]>0 else 0])
		return
	stock=s[10]
	sun_tick=int(s[11])
	day_num=int(s[12])
	zone=int(s[13])
	visits=s[14].map(func(i):return int(i))
	while visits.size()<SITES.size():
		visits.append(0)
		stock.append([])
	machines=s[15]
	gun=int(s[16])
	melee=int(s[17])
	for v in s[9]:enemy(Vector3(v[0],0,v[1]),v[3],int(v[4]),int(v[2]))

func reset_campaign(fast):
	vehicle_levels=[0,0,0]
	clear_dog()
	backpack=0
	saved_pick=0
	if actors.has(1):actors[1].pick=0
	profiles={}
	walls=[0,0,0,0]
	air_ticks=-1
	entered=false
	fed=0
	vitality=HEALTH
	saved_hp=100
	house=0
	progress=[]
	bag=[0,0,0,48,0,0,0,0,0,0,0,0,0,0]
	noise=0
	wave=false
	done=false
	quick=fast
	barrier=false
	sun_tick=0
	day_num=1
	zone=0
	visits=[0,0,0,0,0,0,0]
	stock=[[],[],[],[],[],[],[]]
	machines=[false,false]
	gun=0
	melee=0
	route=-1
	loading=0
	transit=0
	ui.close_panel()

func _notification(what):
	if is_instance_valid(map) and (what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_APPLICATION_PAUSED):save_game()

func _physics_process(dt):
	if front or not is_instance_valid(map):return
	if paused and not online:return
	tick+=1
	var d=Input.get_vector("left","right","up","down",.17)
	if ui.stick.length()>.1:d=ui.stick
	if paused or ui.menu!=-2 or loading:d=Vector2.ZERO
	var pressed=(Input.is_action_just_pressed("build") or ui.action) and not paused
	ui.action=false
	if ui.menu!=-2 or loading or tick<=ui.ignore_until:pressed=false
	if pressed and (at_car(my().p) or workshop(my().p)>=0):
		ui.open_panel(workshop(my().p))
		pressed=false
		d=Vector2.ZERO
	if server:
		if actors.has(1):
			commands[1]=d
			if pressed:pending_action[1]=true
		simulate(dt)
		if tick%4==0:
			if online and multiplayer.get_peers().size():
				net_seq+=1
				for peer in multiplayer.get_peers():
					if not actors.has(peer):continue
					var raw=var_to_bytes(snapshot(peer))
					var packed=raw.compress()
					var count=ceili(packed.size()/1080.0)
					for i in range(count):
						receive.rpc_id(peer,net_seq,i,count,raw.size(),packed.slice(i*1080,(i+1)*1080))
			for shot in shots:art.effect(self,shot)
			shots=[]
	elif local_id!=0 and multiplayer.multiplayer_peer.get_connection_status()==MultiplayerPeer.CONNECTION_CONNECTED:
		if tick%2==0:steer.rpc_id(1,d)
		if pressed:request_build.rpc_id(1)

func _process(dt):
	if cover_mode or not is_instance_valid(map):return
	lan.poll(dt)
	for id in nonces.keys():
		if nonces[id][1]<Time.get_ticks_msec():
			nonces.erase(id)
			if online:multiplayer.multiplayer_peer.disconnect_peer(id)
	if dedicated:return
	elapsed_ui+=dt
	if front:
		if elapsed_ui>.115:
			ui.queue_redraw()
			elapsed_ui=0
		return
	var p=my().p
	sound.steps(self,p)
	var overhead=0.0
	if zone==0:
		overhead=smoothstep(depth-1,depth+.38,-p.z)*(1.0-smoothstep(depth+1.4,depth+6,-p.z))*(1.0-smoothstep(width*.5+.5,width*.5+4,absf(p.x)))
	var focus=p+Vector3(0,.35,-.65*(1-overhead))
	view.global_position=focus+Vector3(0,lerpf(12.6,16.2,overhead),lerpf(10.8,.22,overhead))
	view.look_at(focus)
	art.sync(self,dt)
	if not low or elapsed_ui>=.049:
		ui.queue_redraw()
		elapsed_ui=0

func test_vehicle():
	var a=actors[1]
	var original=bag.duplicate()
	sun_tick=59999
	if clock_text()!="23:59" or calendar_day()!=1:return false
	sun_tick+=1
	if clock_text()!="00:00" or calendar_day()!=2 or not night():return false
	sun_tick=0
	if not test_trip(5):return false
	a.p=car-Vector3(2.85,0,0)
	bag.fill(180)
	if upgrade_vehicle(1,1) or not test_trip(0):return false
	if upgrade_vehicle(1,0):return false
	a.p=car-Vector3(2.85,0,0)
	ui.open_panel(-1)
	var touch=InputEventScreenTouch.new()
	touch.pressed=true
	touch.position=ui.card(6).get_center()
	ui._input(touch)
	if ui.menu!=5:return false
	var pad=InputEventJoypadButton.new()
	pad.button_index=JOY_BUTTON_A
	pad.pressed=true
	ui._input(pad)
	if vehicle_levels!=[1,0,0] or bag[8]!=174 or bag[5]!=176 or bag[4]!=177:return false
	ui.close_panel()
	add_player(7)
	var guest=actors[7]
	guest.p=a.p
	if upgrade_vehicle(7,1):return false
	guest.items.fill(180)
	var before=bag.duplicate()
	for index in range(3):
		for step in range(vehicle_levels[index],3):
			if not upgrade_vehicle(7,index):return false
		if upgrade_vehicle(7,index):return false
	if bag!=before or snapshot(7)[31]!=[3,3,3]:return false
	peer_left(7)
	rebuild_keep_loot()
	if not test_trip(1):return false
	var broke_wreck=false
	for i in range(loot.size()):
		var n=loot[i]
		if n.size()<=4 or n[4]!="wreck":continue
		a.p=n[0]+Vector3(0,0,-1.40)
		var prev=bag[8]
		var secondary=bag[n[6]]
		for j in range(3):player_tick(a,.42)
		if not n[3] or bag[8]!=prev+YIELD[8]+6 or bag[n[6]]<=secondary:return false
		if loot_bodies[i].collision_layer!=0 or art.loot_nodes[i].visible:return false
		broke_wreck=true
		break
	if not broke_wreck or not test_trip(0):return false
	checking_save=true
	SAVE="user://dc_vehicle_%d.json"%OS.get_process_id()
	save_game()
	reset_campaign(false)
	read_save()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	checking_save=false
	if vehicle_levels!=[3,3,3]:return false
	reset_campaign(false)
	bag=original
	rebuild()
	a.p=spawn
	a.body.position=spawn
	print("CLOCK + CAR PASS")
	return true

func test_pack():
	add_player(7)
	var guest=actors[7]
	var mine=bag.duplicate()
	guest.hp=41
	guest.pick=2
	guest.items[0]=999
	if award(guest,0,20)!=1 or award(guest,0,1)!=0 or capacity(guest)!=1000:return false
	guest.items[4]=34
	guest.items[9]=16
	guest.items[8]=2
	guest.p=depots[2]
	if not craft(7,2,0) or guest.gun!=1 or gun!=0:return false
	for i in range(4):
		if not pack_up(guest) or capacity(guest)!=1250+250*i:return false
	if pack_up(guest) or guest.items[4]!=0 or guest.items[9]!=0:return false
	var state=snapshot(7)
	if state[2][0]!=1000 or state[28]!=41 or state[24]!=2 or state[19]!=1:return false
	if state[10][1].has("hp") or snapshot()[10][7].has("items") or snapshot()[10][7].has("pick"):return false
	if bag!=mine or capacity()!=1000:return false
	peer_left(7)
	route=1
	arrive()
	var a=actors[1]
	a.p=DROP
	drop_test(1)
	drop_test(0)
	if air_ticks!=-1:return false
	a.p=spawn
	drop_tick()
	a.p=DROP
	drop_test(0)
	for i in range(300):drop_tick()
	if air_ticks!=0 or bag!=mine:return false
	drop_tick()
	if air_ticks!=-1 or bag[KIT]!=4 or bag[3]!=mine[3]+60 or bag[8]!=12:return false
	drop_test(0)
	if air_ticks!=-1:return false
	route=0
	arrive()
	bag=mine
	print("PERSONAL PACK + AIRDROP PASS")
	return true

func check():
	if not OS.has_feature("editor") and not ui.start_picture:
		printerr("Missing in-game cover")
		get_tree().quit(1)
		return
	set_physics_process(false)
	var a=actors[1]
	var ok=test_vehicle() and test_pack() and test_sites() and test_companion()
	if not ok:
		printerr("SITES FAILED ", zone, " ", bag, " ", loot.size())
		get_tree().quit(1)
		return
	for i in range(10):
		house=i
		progress=[]
		rebuild()
		ok=ok and rooms.size()==2*plan.cols and loot.size()>=4+TRASH
		for r in range(rooms.size()):
			ok=ok and room_at(rooms[r])==r
			progress[r]=5*batches()
		ok=ok and percent()==90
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
	bag=[80,80,80,100,0,0,0,0,0,0,0,0,0,0]
	a.last=-1000
	build(1)
	build(1)
	ok=ok and progress[0]==1 and bag[0]==77
	a.p=loot[0][0]
	for i in range(4):player_tick(a,.42)
	a.p=spawn
	player_tick(a,.42)
	ok=ok and bag[0]>77 and enemies.is_empty() and loot[0][3]==1
	# Verify all ten handovers in quick mode through the same authoritative actions.
	enemies_clear()
	for h in range(10):
		bag=[10000,10000,10000,500,0,0,0,0,0,0,0,0,0,0]
		for i in range(rooms.size()):
			a.p=rooms[i]
			for j in range(5-phase(i)):
				a.last=-1000
				build(1)
		ok=ok and percent()==90 and not task(spawn)[1]
		bag[PAINT]=4
		for point in [entry+Vector3(-3,0,1.8),Vector3(-width*.5-1,0,0),Vector3(0,0,-depth-1),Vector3(width*.5+1,0,0)]:
			a.p=point
			for step in range(2):
				a.last=-1000
				build(1)
		print("FACE ",h, " ",walls, " ",bag[PAINT]," ",percent())
		ok=ok and percent()==100 and wave and enemies.is_empty() and bag[PAINT]==0
		enemies_clear()
		a.last=-1000
		a.p=spawn
		build(1)
	ok=ok and done
	checking_save=true
	SAVE="user://dc_test_%d.json"%OS.get_process_id()
	bag[0]=121
	machines[1]=true
	save_game()
	reset_campaign(false)
	read_save()
	ok=ok and done and house==9 and bag[0]==121 and machines[1]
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

func test_trip(to):
	var a=actors[1]
	a.p=car-Vector3(2.85,0,0)
	if not travel(1,to):return false
	for i in range(60):simulate(1.0/60)
	return zone==to and loading==0 and at_car(a.p)==false

func test_sites():
	var a=actors[1]
	print("Home pickups ",loot.size())
	if loot.size()<TRASH+4 or not grid.is_point_solid(grid_point(loot[5][0])):return false
	for site in depots+[car-Vector3(2.85,0,0)]:
		if grid.get_point_path(grid_point(spawn),grid_point(site)).is_empty():return false
	if travel(1,1):return false
	noise=99
	sun_tick=DAY-2
	simulate(1.0/60)
	if not enemies.is_empty() or night() or clock_text()!="21:59":return false
	time_step()
	if not night() or enemies.is_empty() or clock_text()!="22:00":return false
	sun_tick=CYCLE-1
	time_step()
	if night() or day_num!=2 or not enemies.is_empty() or clock_text()!="04:00":return false
	a.p=loot[5][0]+Vector3(0,0,1.15)
	for i in range(3):player_tick(a,.42)
	create_grid()
	if loot[5][3]!=1 or loot_bodies[5].collision_layer!=0:return false
	if grid.is_point_solid(grid_point(loot[5][0])):return false
	for i in range(3000):time_step()
	rebuild_keep_loot()
	if loot[5][3]!=1:return false
	for to in [1,2,3,4,5,6,1]:
		if not test_trip(to):return false
		bag=empty_pack()
		print("SALVAGE ",zone," ",remaining_loot())
		if remaining_loot()<55:return false
		for i in range(loot.size()):
			a.p=loot[i][0]
			for j in range(hit_count(loot[i])):player_tick(a,.42)
		if remaining_loot()>0:
			print("NOT HARVESTED ",loot.filter(func(n):return not n[3]).slice(0,3))
			return false
		bag[3]=48
		if not test_trip(0) or loot[5][3]!=1:return false
	print("Round trips OK")
	a.p=depots[1]
	if craft(1,1,0) or craft(1,0,0):return false
	a.p=depots[0]
	var before=bag.duplicate()
	if not craft(1,0,0) or craft(1,0,0):return false
	if before[7]-bag[7]!=1 or before[8]-bag[8]!=4 or before[9]-bag[9]!=2:return false
	a.p=depots[1]
	if not craft(1,1,0) or bag[10]!=2:return false
	a.p=depots[3]
	if not craft(1,3,1) or bag[10]!=1:return false
	a.p=depots[2]
	if not craft(1,2,0) or gun!=1:return false
	if not craft(1,2,1) or melee!=1:return false
	checking_save=true
	SAVE="user://trip_test_%d.json"%OS.get_process_id()
	sun_tick=2345
	save_game()
	reset_campaign(false)
	read_save()
	rebuild()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	checking_save=false
	if loot[5][3]!=1 or sun_tick!=2345 or gun!=1 or melee!=1 or not machines[0] or bag[10]!=1:return false
	a.p=car-Vector3(2.85,0,0)
	ui.open_panel(-1)
	var ev=InputEventJoypadButton.new()
	ev.button_index=JOY_BUTTON_DPAD_DOWN
	ev.pressed=true
	ui._input(ev)
	if ui.selection!=1:return false
	var touch=InputEventScreenTouch.new()
	touch.pressed=true
	touch.position=ui.card(2).get_center()
	ui._input(touch)
	if route!=3 or ui.menu!=-2:return false
	reset_campaign(false)
	rebuild()
	print("SITES PASS")
	return true

func test_companion():
	var a=actors[1]
	if house!=0 or not dog.is_empty():return false
	bag[MEAT]=50
	if care_for(1,1):return false
	bag[MEAT]=0
	var last=0
	var last_quick=0
	for i in range(10):
		house=i
		progress=[]
		rebuild()
		var total=0
		for j in range(rooms.size()):
			for k in range(5*batches()):
				progress[j]=k
				for v in cost(j):total+=v
		if total<=last:return false
		last=total
		print("HOUSE ",i+1," COST ",total)
		quick=true
		var quick_cost=0
		for j in range(rooms.size()):
			for k in range(5):
				progress[j]=k
				for v in cost(j):quick_cost+=v
		quick=false
		if quick_cost<=last_quick:return false
		last_quick=quick_cost
		if i==0:
			for k in range(5*batches()+1):
				progress[0]=k
				art.update_room(self,0)
	house=1
	progress=[]
	clear_dog()
	rebuild()
	a.p=spawn
	a.body.position=spawn
	if not close_to_dog(a.p):return false
	bag[MEAT]=49
	if not care_for(1,1) or fed!=49:return false
	bag[MEAT]=271
	if not care_for(1,1) or fed!=50 or bag[MEAT]!=270:return false
	sun_tick=DAY+1
	enemy(dog.p+Vector3(0,0,.81),true,1)
	var z=enemies.values()[0]
	enemy_tick(z,.1)
	if vitality!=261 or a.hp!=100:return false
	dog_tick(.02)
	if z.hp!=1:return false
	dog_tick(.9)
	if not enemies.is_empty():return false
	vitality=0
	if dog_percent()!=1:return false
	bag[MEAT]=269
	if not care_for(1,1) or vitality!=269 or dog_percent()>=100:return false
	bag[MEAT]=8
	if not care_for(1,1) or dog_percent()!=100 or bag[MEAT]!=7 or care_for(1,1):return false
	if roll_drop(69)[0]!=MEAT or roll_drop(70)[0]!=KIT or roll_drop(89)[0]!=KIT or roll_drop(90)[0]!=3:return false
	a.hp=36
	bag[KIT]=2
	if not care_for(1,0) or a.hp!=76 or bag[KIT]!=1:return false
	if not care_for(1,0) or a.hp!=100:return false
	a.p=depots[0]
	bag[8]=100
	bag[0]=100
	bag[9]=100
	var gain=harvest_amount(0,0)
	for j in range(5):
		if not craft(1,0,2):return false
		if harvest_amount(0,0)<=gain:return false
		gain=harvest_amount(0,0)
	if craft(1,0,2):return false
	vitality=176
	checking_save=true
	SAVE="user://dog_test_%d.json"%OS.get_process_id()
	save_game()
	reset_campaign(false)
	read_save()
	rebuild()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	checking_save=false
	if vitality!=176 or saved_pick!=5 or fed!=50 or dog.is_empty() or bag[MEAT]!=7:return false
	if not test_trip(1) or dog.is_empty():return false
	enemies_clear()
	reset_campaign(false)
	rebuild()
	a.p=spawn
	a.body.position=spawn
	print("COMPANION PASS")
	return true

func cover_camera():
	art.sync(self,.1)
	view.fov=49
	view.global_position=Vector3(8,7.6,depth+13)
	view.look_at(Vector3(-3.6,1.33,depth+2.7))

func picture(i):
	ui.queue_redraw()
	for j in range(3):await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/photos/scene%d.png"%i)

func photos():
	set_physics_process(false)
	var a=actors[1]
	cover_mode=true
	ui.hide()
	sun_tick=DAY-720
	cover_camera()
	for j in range(4):await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var cover=get_viewport().get_texture().get_image()
	if OS.has_feature("editor"):cover.save_jpg("res://title.jpg",.964)
	ui.start_picture=ImageTexture.create_from_image(cover)
	ui.show()
	front=true
	ui.show_page(0)
	await picture(0)
	begin_play()
	cover_mode=false
	sun_tick=6400
	a.pick=3
	a.hp=73
	gun=2
	melee=1
	bag=[41,20,36,48,15,6,2,1,6,7,0,59,2,3]
	report="Felszerelés"
	ui.open_panel(4)
	await picture(1)
	ui.close_panel()
	a.p=spawn
	await picture(2)
	ui.open_panel(-1)
	a.p=car-Vector3(2.85,0,0)
	ui.selection=3
	await picture(3)
	ui.close_panel()
	route=4
	arrive()
	a.p=Vector3(0,0,7)
	await picture(4)
	a.p=Vector3(0,0,-4.3)
	await picture(5)
	route=1
	arrive()
	a.p=Vector3(-1,0,-.8)
	air_ticks=53
	await picture(6)
	route=0
	arrive()
	walls=[2,2,2,2]
	rebuild_keep_loot()
	a.p=spawn
	await picture(7)
	a.p=rooms[0]+Vector3(0,0,1.1)
	await picture(8)
	a.p=car-Vector3(2.85,0,0)
	bag[8]=42
	bag[7]=3
	bag[5]=12
	ui.open_panel(5)
	await picture(9)
	ui.close_panel()
	vehicle_levels=[3,3,3]
	route=5
	arrive()
	a.p=Vector3(-2,0,2.1)
	await picture(10)
	route=6
	arrive()
	a.p=Vector3(0,0,-5.65)
	await picture(11)
	route=1
	arrive()
	a.p=Vector3(-9,0,-4)
	await picture(12)
	sun_tick=DAY+2400
	a.p=car-Vector3(2.85,0,0)
	await picture(13)
	route=5
	arrive()
	sun_tick=21000
	a.p=Vector3(0,0,-4)
	await picture(14)
	get_tree().quit()
