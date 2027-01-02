extends Node2D
var game
var stick=Vector2.ZERO
var action=false
var finger=-1
var address
var hint=""
var confirm=false
const GREEN=Color("00ff41")
const INK=Color("040804ee")
const PALE=Color("d4e5cf")
const ORANGE=Color("ff682e")
const JOY=Vector2(122,520)
const BUILD=Rect2(1022,524,228,76)
var font=SystemFont.new()

const MED=Rect2(1022,447,228,61)
const FEED=Rect2(1022,372,228,61)
var menu=-2
var selection=0
var ignore_until=-1
const STOCK_BUTTON=Rect2(1086,638,160,52)
const EXIT=Rect2(970,86,158,52)
const POINTS=[Vector2(374,326),Vector2(226,223),Vector2(375,208),Vector2(496,429),Vector2(251,435),Vector2(521,231),Vector2(367,483)]
const GOODS=["Vissza a műhelyekhez","Roncsok, motorok, csövek és gumik","Fa, deszka, ragasztó és szerszámok","Tégla, gépészet és fémhulladék","Festék, szerszám, ragasztó, alkatrész","Kútoszlopok, abroncsok és motorok","Bútorok, pultok, hűtők és medkitek"]
const CAR_HINTS=["+1 anyag külső gyűjtésenként","Egy ütéssel kevesebb a nagy tárgyakhoz","Nagyobb éjszakai fénykör az autónál"]

func close_panel():
	menu=-2
	selection=0
	action=false
	finger=-1
	stick=Vector2.ZERO
	ignore_until=game.tick+2

func open_panel(which):
	close_panel()
	menu=which

func options():
	if menu==-1:return game.destinations()+([7] if game.zone==0 else [])
	if menu==5:return game.garage_rows()
	return game.recipes(menu)

func choose_option(idx):
	var opts=options()
	if idx<0 or idx>=opts.size():return
	selection=idx
	if menu==-1 and opts[idx]==7:
		open_panel(5)
		return
	if menu>=0 and not game.affordable(opts[idx]):return
	var value=opts[idx] if menu==-1 else idx
	if game.server:game.choose(menu,value,game.transit)
	else:game.choose.rpc_id(1,menu,value,game.transit)
	if menu==-1:close_panel()
	ignore_until=game.tick+2

func card(i):
	if menu==-1:
		if i==6:return Rect2(633,514,491,54)
		return Rect2(633,151+i*60,491,56)
	return Rect2(160,166+i*132,640,119)

func panel_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:close_panel()
		elif e.keycode in [KEY_W,KEY_UP]:selection=posmod(selection-1,options().size())
		elif e.keycode in [KEY_S,KEY_DOWN]:selection=(selection+1)%options().size()
		elif e.keycode in [KEY_ENTER,KEY_E,KEY_SPACE]:choose_option(selection)
		elif e.keycode in [KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7]:choose_option(e.keycode-KEY_1)
	elif e is InputEventJoypadButton and e.pressed:
		match e.button_index:
			JOY_BUTTON_B,JOY_BUTTON_START:close_panel()
			JOY_BUTTON_A:choose_option(selection)
			JOY_BUTTON_DPAD_UP:selection=posmod(selection-1,options().size())
			JOY_BUTTON_DPAD_DOWN:selection=(selection+1)%options().size()
	elif (e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and e.device!=-1):
		if EXIT.has_point(e.position):
			close_panel()
			return
		var rows=options()
		for i in range(rows.size()):
			if card(i).has_point(e.position) or (menu==-1 and rows[i]<7 and e.position.distance_to(POINTS[rows[i]])<41):
				choose_option(i)
				return

func tag(pos,t,c):
	var w=12+t.length()*9.8
	panel(Rect2(pos.x-w*.5,pos.y-22,w,32),INK,c)
	label(pos.x-w*.5,pos.y,t,c,15,w,true)

func map_draw():
	var g=game
	panel(Rect2(155,164,450,392),Color("142b24"),Color("31604a"))
	for i in range(10):
		draw_line(Vector2(162+i*48,170),Vector2(162+i*48,550),Color("234035"))
	for i in range(8):
		draw_line(Vector2(162,185+i*48),Vector2(600,185+i*48),Color("234035"))
	draw_polyline(PackedVector2Array([Vector2(160,472),Vector2(224,421),Vector2(278,431),Vector2(324,370),Vector2(423,349),Vector2(525,302),Vector2(603,308)]),Color("28525d"),19,true)
	var choice=options()[selection]
	for i in range(1,7):
		var focus=i==choice or (choice==0 and i==g.zone)
		var dest=POINTS[i]
		var bend=POINTS[0].lerp(dest,.5)+Vector2(15 if i%2 else -16,5)
		draw_polyline(PackedVector2Array([POINTS[0],bend,dest]),GREEN if focus else Color("77917d"),5,true)
	for i in range(7):
		var col=Color.WHITE if i==g.zone else (GREEN if i==choice else PALE)
		draw_circle(POINTS[i],12,col)
		draw_circle(POINTS[i],6,INK)
		tag(POINTS[i]+Vector2(0,35),g.SITES[i],col)

func dialog():
	var g=game
	draw_rect(Rect2(0,0,1280,720),Color(0,0,0,.61))
	panel(Rect2(120,58,1040,604),Color("07100dfc"))
	label(158,123,"ÚTVONALTERVEZŐ" if menu==-1 else ("AUTÓFEJLESZTÉS" if menu==5 else g.SHOPS[menu].to_upper()),GREEN,30,800)
	button(EXIT,"Vissza",false)
	if menu==-1:map_draw()
	else:
		panel(Rect2(831,174,291,389),Color("15241e"))
		label(853,207,"SAJÁT KÉSZLET",GREEN,17)
		for j in range(g.bag.size()):
			label(855,230+j*24,g.MATERIALS[j],PALE,17,185)
			label(1042,230+j*24,g.bag[j],Color.WHITE,17,78)
	var rows=options()
	for i in range(rows.size()):
		var r=card(i)
		var x=r.position.x+20
		var y=r.position.y
		var row=rows[i]
		var col=GREEN if i==selection else Color("48604e")
		panel(r,Color("193327") if i==selection else INK,col)
		if menu==-1:
			if row==7:
				label(x,y+34,"7   AUTÓFEJLESZTÉS",GOLD,20)
				label(x+329,y+34,"%d / 9   ›"%g.vehicle_levels.reduce(func(a,b):return a+b,0),GOLD,17,134,true)
			else:
				label(x,y+24,"%d   %s"%[i+1,g.SITES[row]],Color.WHITE,19)
				label(x,y+45,GOODS[row],PALE,14)
		else:
			var can=g.affordable(row)
			label(x,y+38,"%d   %s"%[i+1,row[0]],Color.WHITE,21)
			var parts=[]
			for k in row[1]:parts.append("%d %s"%[row[1][k],g.MATERIALS[k]])
			label(x,y+70,"  +  ".join(parts),PALE,16,599)
			if menu==5:label(x,y+99,CAR_HINTS[i],GOLD,15,594)
			var status="Elkészít" if can else "Hiány"
			if not row[2]:status="Fűrész kell" if menu==1 else "Kész"
			label(x+440,y+38,status,GREEN if can else ORANGE,18,170,true)
	var note="A csapat együtt utazik  •  A külső helyek új látogatáskor feltöltődnek."
	if menu==5:note="A közös autót a saját anyagaidból fejleszted. Áganként 3 szint érhető el."
	elif menu!=-1:
		note=["Csákány  •  szintenként +40% anyag. A fűrészek az asztalosműhelyhez kellenek.","A pozdorjalaphoz szalagfűrész vagy körfűrész kell.","Szintenként nő a sebzés és a hatótáv. Saját felszerelés.","A pozdorjalapból burkolat, a műanyagból ragasztó készülhet."][menu]
	label(159,588,note,PALE,17,955)
	label(159,628,"W / S   •   D-pad   •   E / A  választás   •   Esc / B  vissza",GREEN,16,955)

func loading_screen():
	var g=game
	draw_rect(Rect2(0,0,1280,720),Color("07110e"))
	label(0,275,"ÚTON  /  BETÖLTÉS",GREEN,18,1280,true)
	label(0,346,g.SITES[g.route],Color.WHITE,38,1280,true)
	draw_rect(Rect2(391,390,498,6),Color("31503b"))
	draw_rect(Rect2(391,390,498*(1-g.loading/60.0),6),GREEN)
	label(0,449,"A csapat és a készletek együtt utaznak.",PALE,17,1280,true)

var page=0
var cursor=0
var start_picture
var title_font=SystemFont.new()
var names=[]
var offset=0
const GOLD=Color("f9bb59")
const MINT=Color("73efaf")
const UPGRADE=Rect2(151,507,332,58)
const LEAVE=Rect2(970,86,158,52)
var backshade=GradientTexture2D.new()

func prepare_front():
	title_font.font_names=["DejaVu Sans","Roboto","sans-serif"]
	title_font.font_weight=900
	backshade.width=256
	backshade.height=4
	backshade.gradient=Gradient.new()
	backshade.gradient.offsets=PackedFloat32Array([0,.27,.54,.8,1])
	backshade.gradient.colors=PackedColorArray([Color("051013fc"),Color("08191ced"),Color("0b161a65"),Color("080f1612"),Color("09141224")])
	backshade.fill_from=Vector2.ZERO
	backshade.fill_to=Vector2.RIGHT
	if ResourceLoader.exists("res://title.jpg"):start_picture=load("res://title.jpg")

func show_page(index):
	page=index
	cursor=0
	offset=0
	address.visible=index==2
	if index==1 or index==2:game.lan.start()
	if index==2:
		address.text=game.lan.nickname
		address.grab_focus()
	else:address.release_focus()
	if game.front:
		if start_picture:get_viewport().disable_3d=true
		else:game.cover_camera()
	queue_redraw()

func headline(x,y,t,col=Color.WHITE,px=28,width=1050):
	draw_string(title_font,Vector2(x,y),t,HORIZONTAL_ALIGNMENT_LEFT,width,px,col)

func menu_rect(i):
	if page==0:return Rect2(76,306+i*64,382,54)
	if page==2:return Rect2(76,386+i*69,420,56)
	if i<2:return Rect2(76,288+i*69,358,56)
	return Rect2(496,168+(i-2)*72,670,62)

func front_rows():
	var l=game.lan
	names=[]
	for list in [l.requests,l.friends,l.peers]:
		for id in list:
			if id not in names:names.append(id)
	offset=clampi(offset,0,maxi(0,names.size()-6))
	return names.slice(offset,offset+6)

func item(r,t,i):
	var on=cursor==i
	var col=MINT if on else Color("f6f7ed")
	panel(r,MINT if on else Color("0d1d1ee8"),MINT if on else Color("39504c"))
	headline(r.position.x+22,r.position.y+35,t,Color("071f17") if on else col,21,r.size.x-56)
	label(r.end.x-40,r.position.y+36,"›",Color("071f17") if on else col,28,32)

func activate(i):
	var l=game.lan
	if page==0:
		match i:
			0:game.begin_play()
			1:show_page(1 if l.nickname!="" else 2)
			2:show_page(2)
			3:game.performance(not game.low)
			4:get_tree().quit()
	elif page==2:
		if i==1:show_page(0)
		elif l.register_name(address.text):show_page(1)
	else:
		if i==0:
			game.host()
			if game.online:game.begin_play()
		elif i==1:show_page(0)
		else:
			var rows=front_rows()
			if i-2>=rows.size():return
			var id=rows[i-2]
			if l.friends.has(id):
				if l.peers.has(id) and l.peers[id].hosting:game.join(id)
				else:l.note="A barátod még nem indított játékot."
			elif l.peers.has(id):l.invite(id)
	queue_redraw()

func front_input(e):
	var l=game.lan
	var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else -1
	var pad=e.button_index if e is InputEventJoypadButton and e.pressed else -1
	var tap=(e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and e.device!=-1)
	if key==KEY_ESCAPE or pad==JOY_BUTTON_B:
		if game.online and not game.server:game.disconnected()
		else:show_page(0)
		return
	if game.online:return
	var rows=front_rows() if page==1 else []
	var n=[5,2+rows.size(),2][page]
	if tap:
		if page==1 and e.position.y>602 and e.position.y<660 and e.position.x>500:
			offset=clampi(offset+(-6 if e.position.x<830 else 6),0,maxi(0,names.size()-6))
		for i in range(n):
			if menu_rect(i).has_point(e.position):
				cursor=i
				if page==1 and i>=2 and e.position.x>1100:l.remove(rows[i-2])
				else:activate(i)
				return
	if key==KEY_UP or pad==JOY_BUTTON_DPAD_UP:cursor=posmod(cursor-1,n)
	if key==KEY_DOWN or pad==JOY_BUTTON_DPAD_DOWN:cursor=(cursor+1)%n
	if page==1:
		if pad==JOY_BUTTON_RIGHT_SHOULDER or key==KEY_PAGEDOWN:offset+=6
		if pad==JOY_BUTTON_LEFT_SHOULDER or key==KEY_PAGEUP:offset-=6
		if (pad==JOY_BUTTON_X or key==KEY_DELETE) and cursor>=2 and cursor<n:l.remove(rows[cursor-2])
	if key in [KEY_ENTER,KEY_KP_ENTER] or pad==JOY_BUTTON_A:activate(cursor)
	queue_redraw()

func draw_front():
	var l=game.lan
	var area=Rect2(0,0,1280,720)
	if start_picture:draw_texture_rect(start_picture,area,false)
	draw_texture_rect(backshade,area,false)
	draw_rect(Rect2(0,0,1280,5),GOLD)
	for i in range(3):draw_line(Vector2(80+9*i,65),Vector2(88+9*i,43),GOLD,5,true)
	label(122,62,"HATÁRVIDÉK    /    0.0.5",GOLD,16)
	if page==0:
		headline(71,161,"DEAD",Color("f7f1df"),88)
		headline(72,235,"CONTRACT",Color("f7f1df"),71)
		label(78,269,"FELÚJÍTÁS    •    TÚLÉLÉS    •    KOOPERÁCIÓ",MINT,14)
		var resume=FileAccess.file_exists(game.SAVE) or FileAccess.file_exists("user://save_campaign_004.json") or FileAccess.file_exists("user://save_campaign.json")
		var labels=["Folytatás" if resume else "Kampány indítása","Barátok és közös játék","Profil  /  "+(l.nickname if l.nickname!="" else "Regisztráció"),"Grafika  /  "+("Takarékos" if game.low else "Részletes"),"Kilépés"]
		for i in range(labels.size()):item(menu_rect(i),labels[i],i)
		panel(Rect2(848,582,372,89),Color("0a161ae9"),Color("586761"))
		label(871,612,"KAMPÁNY    /    %02d   •   %d%%"%[game.house+1,game.percent()],GOLD,15)
		headline(871,650,game.site_name(),Color.WHITE,23,330)
		label(77,672,"WASD    /    ÉRINTÉS    /    KONTROLLER",Color("c2d4d0"),15)
	elif page==2:
		headline(73,170,"Játékosprofil",Color.WHITE,46)
		label(77,220,"A helyi hálózaton ezen a néven látnak.",PALE,17,640)
		label(77,257,"JÁTÉKOSNÉV    /    3–18 KARAKTER",MINT,15)
		item(menu_rect(0),"Profil mentése",0)
		item(menu_rect(1),"Vissza",1)
		label(77,571,l.note,GOLD,16,650)
	else:
		headline(73,151,"Barátok",Color.WHITE,49)
		label(77,199,l.nickname+"   /   "+l.identity.left(8),MINT,18)
		label(77,244,"HELYI HÁLÓZAT   •   LAN",GOLD,15)
		item(menu_rect(0),"Baráti játék indítása",0)
		item(menu_rect(1),"Vissza a főmenübe",1)
		label(77,480,"Jelöléshez koppints a névre.",PALE,16,402)
		label(77,511,"Törlés   ×  /  Del  /  X",PALE,16)
		panel(Rect2(471,76,724,572),Color("08161bf7"),Color("3b514c"))
		headline(501,132,"Játékosok a közelben",Color.WHITE,27)
		var rows=front_rows()
		if rows.is_empty():
			label(505,242,"Játékosok keresése…",MINT,20)
			label(505,289,"Nyissátok meg a Barátok menüt ugyanazon a Wi-Fi-n.",PALE,16,648)
		for j in range(rows.size()):
			var id=rows[j]
			var info=l.peers.get(id,{"nick":l.friends.get(id,"Ismeretlen"),"hosting":false})
			var status="Jelölés"
			if l.friends.has(id):status="Csatlakozás" if info.hosting else ("Barát" if l.peers.has(id) else "Offline")
			elif l.requests.has(id):status="Elfogadás"
			elif l.pending.has(id):status="Elküldve"
			var r=menu_rect(j+2)
			panel(r,Color("16332b"),MINT if cursor==j+2 else Color("2c5042"))
			headline(515,r.position.y+28,info.nick,Color.WHITE,19,321)
			label(516,r.position.y+49,id.left(10),PALE,13)
			label(872,r.position.y+38,status,GOLD if info.hosting else MINT,18,221)
			label(1120,r.position.y+39,"×",PALE,22,32)
		if names.size()>6:label(502,628,"‹  Előző                    Következő  ›",MINT,17,650,true)
		label(77,683,l.note,GOLD,17,1020)

func draw_pack():
	var g=game
	var a=g.my()
	var cap=g.capacity()
	draw_rect(Rect2(0,0,1280,720),Color("010506b0"))
	panel(Rect2(108,53,1064,619),Color("081316fb"),Color("3b574e"))
	headline(149,122,"Hátizsák",Color.WHITE,39)
	label(414,116,"SAJÁT KÉSZLET     /     %d DB TÍPUSONKÉNT"%cap,GOLD,16,545)
	button(EXIT,"Vissza",false)
	panel(Rect2(137,165,359,449),Color("122322"),Color("314740"))
	label(158,203,"FELSZERELÉS",MINT,18)
	for i in range(3):
		var y=247+i*69
		var amount=[a.pick,g.gun,g.melee][i]
		headline(158,y,["Csákány","Lőfegyver","Közelharc"][i],Color.WHITE,20,225)
		label(417,y,"%d/5"%amount,GOLD,17,70)
		for j in range(5):draw_rect(Rect2(159+j*60,y+13,54,6),MINT if amount>j else Color("344a45"))
	label(158,437,"Életerő  %d/100"%a.hp,PALE,16)
	label(158,466,"Hátizsák  %d/4"%g.backpack,PALE,16)
	var can=g.backpack<4 and g.bag[4]>=8 and g.bag[9]>=4
	button(UPGRADE,"+250 hely  /  U • A" if g.backpack<4 else "Maximális méret",can)
	label(153,591,"8 műanyag  +  4 gumi",PALE,16,330,true)
	for j in range(14):
		var x=520+int(j/7)*311
		var y=165+(j%7)*65
		var qty=g.bag[j]
		panel(Rect2(x,y,295,58),Color("142722") if qty else Color("0e1a1b"),Color("233931"))
		var col=[GOLD,Color("94bac4"),Color("dd8969"),GOLD,Color("729ccc"),Color("c49a6c"),Color("efddb4"),Color("bdd4d7"),Color("96acbc"),PALE,GOLD,ORANGE,MINT,Color("91cff2")][j]
		draw_rect(Rect2(x+11,y+12,4,30),col)
		label(x+26,y+32,g.MATERIALS[j],Color.WHITE if qty else Color("84968d"),16,180)
		label(x+213,y+32,qty,col,18,71,true)
		draw_rect(Rect2(x+26,y+44,249,4),Color("2b3d3c"))
		if qty:draw_rect(Rect2(x+26,y+44,maxf(3.0,249.0*mini(cap,qty)/cap),4),col)
	var note="A kutya a második háztól etethető." if g.house<1 else ("Etetés  %d/50 hús"%g.fed if g.fed<50 else "Kutya  %d%%  •  Teljes gyógyulás  %d hús"%[g.dog_percent(),g.HEALTH-g.vitality])
	label(151,646,note,MINT,16,680)
	label(833,646,"I / Y   •   Bezárás",PALE,16,300,true)

func _ready():
	prepare_front()
	font.font_names=["JetBrains Mono","DejaVu Sans Mono","monospace"]
	font.font_weight=600
	address=LineEdit.new()
	address.placeholder_text="Játékosnév"
	address.position=Vector2(76,278)
	address.size=Vector2(420,65)
	address.add_theme_font_size_override("font_size",22)
	address.hide()
	add_child(address)

func panel(rect,c=INK,line=Color("275536")):
	var style=StyleBoxFlat.new()
	style.bg_color=c
	style.set_corner_radius_all(10)
	style.border_color=line
	style.set_border_width_all(2)
	draw_style_box(style,rect)

func label(x,y,t,col=PALE,size=18,w=450,cent=false):
	draw_string(font,Vector2(x,y),str(t),HORIZONTAL_ALIGNMENT_CENTER if cent else HORIZONTAL_ALIGNMENT_LEFT,w,size,col)

func button(r,text,on=true):
	panel(r,GREEN if on else INK,GREEN if on else Color("467252"))
	label(r.position.x,r.get_center().y+7,text,Color("030503") if on else PALE,20,r.size.x,true)

func toggle():
	if menu!=-2:
		close_panel()
		return
	ignore_until=game.tick+2
	game.paused=not game.paused
	address.visible=false
	if not address.visible:address.release_focus()
	stick=Vector2.ZERO
	finger=-1
	confirm=false
	if game.paused:game.save_game()

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and game:
		if game.front:show_page(0)
		else:toggle()

func _input(e):
	if game.front:
		front_input(e)
		return
	if game.loading:return
	var inventory=(e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_I) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_Y)
	var tap=(e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT and e.device!=-1)
	if menu in [-2,4] and not game.paused and not game.loading:
		var key=e.keycode if e is InputEventKey and e.pressed and not e.echo else -1
		var pad=e.button_index if e is InputEventJoypadButton and e.pressed else -1
		var med=key==KEY_H or pad==JOY_BUTTON_X or (tap and menu==-2 and MED.has_point(e.position))
		var feed=key==KEY_F or (pad==JOY_BUTTON_B and menu==-2) or (tap and menu==-2 and FEED.has_point(e.position))
		if med or feed:
			var mode=0 if med else 1
			if game.server:game.choose(-3,mode,game.transit)
			else:game.choose.rpc_id(1,-3,mode,game.transit)
			return
	if menu==4:
		if (tap and UPGRADE.has_point(e.position)) or (e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_U) or (e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_A):
			if game.server:game.choose(-4,0,game.transit)
			else:game.choose.rpc_id(1,-4,0,game.transit)
			return
		if inventory or (tap and EXIT.has_point(e.position)) or (e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE) or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_B,JOY_BUTTON_START]):close_panel()
		return
	if menu==-2 and not game.paused and (inventory or (tap and STOCK_BUTTON.has_point(e.position))):
		open_panel(4)
		return
	if menu!=-2:
		panel_input(e)
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_ESCAPE or e is InputEventJoypadButton and e.pressed and e.button_index==JOY_BUTTON_START:
		toggle()
	if game.paused and e is InputEventJoypadButton and e.pressed:
		if e.button_index in [JOY_BUTTON_A,JOY_BUTTON_B]:toggle()
		elif e.button_index==JOY_BUTTON_X:game.go_home()
	if e is InputEventScreenTouch:
		if e.pressed and not game.paused and BUILD.has_point(e.position):
			action=true
		elif not e.pressed and e.index==finger:
			stick=Vector2.ZERO
			finger=-1
		elif e.pressed and not game.paused and e.position.distance_to(JOY)<148:
			finger=e.index
			stick=((e.position-JOY)/70).limit_length()
	if e is InputEventScreenDrag and e.index==finger:
		stick=((e.position-JOY)/70).limit_length()
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		var p=e.position
		if game.paused:
			if p.x<449 or p.x>829:return
			if p.y>=169 and p.y<222:toggle()
			elif p.y>=242 and p.y<297:game.go_home()
			elif p.y>=305 and p.y<364:game.performance(not game.low)
			elif p.y>=450 and p.y<504 and not game.online:
				if not confirm:
					confirm=true
				else:
					game.clear_units()
					game.reset_campaign(not game.quick)
					game.rebuild()
					game.add_player(1)
					game.save_game()
					toggle()
			elif p.y>=530 and p.y<=588:
				game.save_game()
				get_tree().quit()
		elif BUILD.has_point(p) and e.device!=-1:action=true
		elif Rect2(902,20,68,59).has_point(p):toggle()

func _draw():
	if game.front:
		draw_front()
		return
	var g=game
	if g.loading:
		if menu!=-2:close_panel()
		loading_screen()
		return
	var a=g.my()
	var p=a.p
	if menu in [-1,5] and (not g.at_car(p) or (menu==5 and g.zone!=0)):close_panel()
	if menu in [0,1,2,3] and g.workshop(p)!=menu:close_panel()
	var room=g.room_at(p)
	panel(Rect2(20,18,415,142))
	label(39,46,"HÁZ %02d / 10   •   %d%%   •   %d/5"%[g.house+1,g.percent(),g.actors.size()],GREEN,17)
	label(39,79,g.site_name(),Color.WHITE,23)
	var line="Gyors próba" if g.quick else "Kampány"
	if room>=0:line=g.ROOMS[room]+"  /  "+str(g.phase(room))+" / 5"
	label(39,105,line+"    "+str(g.host_ping)+" ms",PALE,14,360)
	var hc=GREEN if a.hp>55 else (Color("ffc456") if a.hp>25 else Color("ff5348"))
	draw_rect(Rect2(39,121,13,5),hc)
	draw_rect(Rect2(43,117,5,13),hc)
	draw_rect(Rect2(60,119,124,11),Color("3d4c43"))
	draw_rect(Rect2(60,119,a.hp*1.24,11),hc)
	label(190,131,"%d"%a.hp,Color.WHITE,16,42)
	label(255,131,"CSÁKÁNY  %d/5"%a.pick,Color("ffcd69"),16,165)
	for j in range(5):draw_rect(Rect2(256+j*29,139,25,5),Color("ffcd69") if j<a.pick else Color("3d4c43"))
	button(Rect2(902,20,68,56),"II",false)
	panel(Rect2(986,18,274,144))
	var tint=ORANGE if g.night() else GREEN
	panel(Rect2(477,20,335,57))
	label(478,56,"%d. nap   %s  %s"%[g.calendar_day(),"ÉJSZAKA" if g.night() else "NAPPAL",g.clock_text()],tint,19,333,true)
	label(1004,46,"MŰHELYEK" if g.zone==0 else "GYŰJTÉS",GREEN,16)
	for i in range(g.depots.size()):
		var q=Vector2(1045,103)
		var d=g.depots[i]-p
		var b=q+(Vector2(d.x,d.z)*2.6).limit_length(42)
		draw_circle(b,6,GREEN)
		label(b.x+7,b.y+5,str(i+1),PALE,13)
	for n in g.loot:
		if n[3]>0:continue
		var d=n[0]-p
		var pos=Vector2(d.x,d.z)*2.6
		if pos.length()>44:continue
		draw_circle(Vector2(1045,103)+pos.limit_length(44),1.75 if g.zone>0 else 1.15,PALE if g.zone>0 else Color("8ba58f"))
	var home=Vector2(1045,103)+(Vector2(g.car.x-p.x,g.car.z-p.z)*2.6).limit_length(43)
	draw_rect(Rect2(home-Vector2(4,4),Vector2(8,8)),Color("54dfff"),false,2)
	draw_circle(Vector2(1045,103),3,Color.WHITE)
	label(1110,81,"MARADT "+str(g.remaining_loot()),PALE,16)
	draw_rect(Rect2(1111,92,120,7),Color("38523a"))
	draw_rect(Rect2(1111,92,g.noise*1.2,7),ORANGE)
	label(1110,130,"ÜLDÖZŐ  "+str(g.count_follow()),ORANGE,16)
	var pad=Input.get_connected_joypads().size()>0
	if g.bag[g.KIT]>0 or a.hp<100:
		button(MED,("X  " if pad else "H  ")+"Medkit  ×%d"%g.bag[g.KIT],a.hp<100 and g.bag[g.KIT]>0)
	if g.house>=1:
		var status="Kutya  %d/50  •  Hús %d"%[g.fed,g.bag[g.MEAT]] if g.fed<50 else "Kutya  %d%%  •  Hús %d"%[g.dog_percent(),g.bag[g.MEAT]]
		panel(Rect2(20,166,310,42))
		label(33,193,status,PALE,16,289)
		if g.close_to_dog(p) and (g.fed<50 or g.vitality<g.HEALTH):
			button(FEED,("B  " if pad else "F  ")+("Etetés" if g.fed<50 else "Gyógyítás"),g.bag[g.MEAT]>0)
	var task=g.task(p)
	var face=g.wall_at(p)
	if g.zone==0:
		panel(Rect2(986,167,274,45))
		label(1004,196,"KÜLSŐ  %d/4  •  FESTÉK %d"%[g.walls.count(2),g.bag[g.PAINT]],PALE,15,247)
	elif g.zone==4:
		panel(Rect2(986,167,274,45))
		label(1004,196,"FESTÉK   %d"%g.bag[g.PAINT],GREEN,16)
	elif g.zone==1:
		var r=g.DROP-p
		draw_circle(Vector2(1045,103)+(Vector2(r.x,r.z)*2.6).limit_length(44),5,Color("ffcd69"))
		var loc=g.view.unproject_position(g.DROP+Vector3.UP*.6)
		loc.x=clampf(loc.x,156,1110)
		loc.y=clampf(loc.y,205,490)
		tag(loc,"SEGÉLYCSOMAG" if g.air_ticks>=0 else "JELZŐPONT",Color("ffcd69"))
	var guide="Lépj be egy szobába a felújításhoz"
	if p.z>g.depth:guide="A főbejárat északra van • lépj be a szobákba"
	if not g.paused and menu==-2:
		var positions=[g.car]+g.depots
		for i in range(positions.size()):
			var w=g.view.unproject_position(positions[i]+Vector3.UP*(2.3 if i==0 else 2.8))
			if w.x>88 and w.x<1175 and w.y>151 and w.y<488:
				tag(w,"AUTÓ" if i==0 else str(i)+"  "+g.SHOPS[i-1],Color("54dfff") if i==0 else GREEN)
	if g.at_car(p):guide="Autó  /  Utazás és fejlesztés" if g.zone==0 else "Autó  /  Vissza a főházhoz"
	elif g.zone==1:guide="Sárga kör • belépésenként 0,02% esély segélycsomagra"
	elif g.zone==4:guide="A polcok alatt menj be • keresd a festékes vödröket!"
	elif g.zone==5:guide="A kútoszlopokat, roncsokat és bolti állványokat is bonthatod."
	elif g.zone==6:guide="A bútorok és a konyhai gépek is szétszedhetők."
	elif g.zone!=0:guide="Gyűjts a jelölt pontokon • a kék négyzet az autó"
	elif face>=0:
		guide=g.SIDES[face]+"  /  "
		if g.walls[face]==2:guide+="kész"
		else:
			var parts=[]
			for k in g.facade_cost(face):parts.append("%d %s"%[g.facade_cost(face)[k],g.MATERIALS[k]])
			guide+=task[0]+"  •  "+" + ".join(parts)
	elif g.workshop(p)>=0:guide=g.SHOPS[g.workshop(p)]+"  /  Receptek és fejlesztések"
	elif room>=0:
		var v=g.cost(room)
		guide="Kész" if g.phase(room)==5 else "%s  %d/%d  •  Fa %d  Gép. %d  Burk. %d"%[g.job(room),int(g.progress[room])%g.batches()+1,g.batches(),v[0],v[1],v[2]]
	elif p.distance_to(g.entry)<1.65:guide="Bejárat   /   Barikád • 3 fa"

	elif g.percent()==100:guide="Térj vissza a ház elé az átadáshoz"
	elif g.walls.count(2)<4 and g.progress.all(func(t):return t>=g.batches()*5):guide="Javítsd és fesd le a négy külső falat!"
	elif p.distance_to(g.entry)>2:guide="1 Gépek   2 Asztalos   3 Fegyver   4 Szerelés"
	if g.done:guide="Mind a tíz házat átadtad!"
	panel(Rect2(276,559,719,54))
	label(285,593,guide,PALE,18,701,true)
	button(BUILD,("A  " if Input.get_connected_joypads().size() else "E  ")+task[0],task[1])
	panel(Rect2(20,630,1240,70))
	for i in range(4):
		var x=[41,182,375,561][i]
		label(x,655,g.MATERIALS[i].to_upper(),GREEN,14)
		label(x,684,str(g.bag[i]),Color.WHITE,23)
	label(679,672,g.notice(a) if g.server else g.report,PALE,15,396)
	button(STOCK_BUTTON,("Y  " if Input.get_connected_joypads().size() else "I  ")+"Készlet",false)
	if DisplayServer.is_touchscreen_available() or finger>=0 or OS.has_feature("android"):
		draw_circle(JOY,82,INK)
		draw_arc(JOY,82,0,TAU,55,GREEN,2)
		draw_circle(JOY+stick*60,29,GREEN)
	if menu==4:draw_pack()
	elif menu!=-2:dialog()
	if g.paused:
		draw_rect(Rect2(0,0,1280,720),Color(0,0,0,.65))
		panel(Rect2(379,68,522,565))
		label(390,128,"DEAD CONTRACT",GREEN,30,500,true)
		button(Rect2(449,169,380,53),"Folytatás")
		button(Rect2(449,242,380,53),"Főmenü   •   X",false)
		button(Rect2(449,307,380,53),"Grafika / "+("Takarékos" if g.low else "Részletes"),false)
		if not g.online:button(Rect2(449,450,380,53),"Mentés felülírása?" if confirm else ("Új kampány" if g.quick else "Új gyors próba"),false)
		else:label(454,410,"Baráti hálózat  •  %d/5"%g.actors.size(),PALE,19)
		button(Rect2(449,530,380,53),"Mentés és kilépés",false)
