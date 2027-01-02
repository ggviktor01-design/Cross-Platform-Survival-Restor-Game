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
const POINTS=[Vector2(350,414),Vector2(232,250),Vector2(487,205),Vector2(510,501)]
const GOODS=["Vissza a műhelyekhez","Műanyag, hulladékfa, vas, motor, gumi","Fa, hulladékfa és ragasztó","Gépészet, burkolat, műanyag, lőszer"]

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
	return game.destinations() if menu==-1 else game.recipes(menu)

func choose_option(idx):
	var opts=options()
	if idx<0 or idx>=opts.size():return
	selection=idx
	if menu>=0 and not game.affordable(opts[idx]):return
	var value=opts[idx] if menu==-1 else idx
	if game.server:game.choose(menu,value,game.transit)
	else:game.choose.rpc_id(1,menu,value,game.transit)
	if menu==-1:close_panel()
	ignore_until=game.tick+2

func card(i):
	return Rect2(633,184+i*120,491,100) if menu==-1 else Rect2(160,184+i*120,640,101)

func panel_input(e):
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE:close_panel()
		elif e.keycode in [KEY_W,KEY_UP]:selection=posmod(selection-1,options().size())
		elif e.keycode in [KEY_S,KEY_DOWN]:selection=(selection+1)%options().size()
		elif e.keycode in [KEY_ENTER,KEY_E,KEY_SPACE]:choose_option(selection)
		elif e.keycode in [KEY_1,KEY_2,KEY_3]:choose_option(e.keycode-KEY_1)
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
			if card(i).has_point(e.position) or (menu==-1 and e.position.distance_to(POINTS[rows[i]])<42):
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
	var roads=[[POINTS[0],Vector2(308,364),Vector2(308,287),POINTS[1]],[POINTS[0],Vector2(413,348),Vector2(418,255),POINTS[2]],[POINTS[0],Vector2(421,462),POINTS[3]]]
	var choice=options()[selection]
	for i in range(3):
		var focus=i+1==choice or (choice==0 and i+1==g.zone)
		draw_polyline(PackedVector2Array(roads[i]),GREEN if focus else Color("77917d"),5,true)
	for i in range(4):
		var col=Color.WHITE if i==g.zone else (GREEN if i==choice else PALE)
		draw_circle(POINTS[i],13,col)
		draw_circle(POINTS[i],7,INK)
		tag(POINTS[i]+Vector2(0,39),g.SITES[i],col)

func dialog():
	var g=game
	draw_rect(Rect2(0,0,1280,720),Color(0,0,0,.61))
	panel(Rect2(120,58,1040,604),Color("07100dfc"))
	label(158,123,"ÚTVONALTERVEZŐ" if menu==-1 else ("KÉSZLET" if menu==4 else g.SHOPS[menu].to_upper()),GREEN,30,800)
	button(EXIT,"Vissza",false)
	if menu==-1:map_draw()
	else:
		panel(Rect2(831,174,291,389),Color("15241e"))
		label(853,207,"KÖZÖS KÉSZLET",GREEN,17)
		for j in range(g.bag.size()):
			label(855,234+j*26,g.MATERIALS[j],PALE,17,185)
			label(1042,234+j*26,g.bag[j],Color.WHITE,17,78)
	if menu==4:
		label(160,220,"FELSZERELÉS",GREEN,20)
		for j in range(2):
			label(161,272+j*47,["Szalagfűrész","Körfűrész"][j],PALE,20)
			label(511,272+j*47,"Elkészült" if g.machines[j] else "Hiányzik",GREEN if g.machines[j] else ORANGE,20)
		label(161,385,"Lőfegyver    %d / 5"%g.gun,PALE,20)
		label(161,432,"Közelharc    %d / 5"%g.melee,PALE,20)
		label(161,481,"Csákány      %d / 5"%g.pick,PALE,20)
		var dog_line="Kutya  •  a második háztól etethető"
		if g.house>=1:
			dog_line="Kutya  •  %d/50 hús"%g.fed if g.fed<50 else "Kutya  %d%%  •  a teljes gyógyuláshoz %d hús kell"%[g.dog_percent(),g.HEALTH-g.vitality]
		label(161,532,dog_line,GREEN,17,645)
		label(161,603,"H / X   Medkit     •     A kutya mellett F / B   Etetés",PALE,16,930)
		return
	var rows=options()
	for i in range(rows.size()):
		var r=card(i)
		var x=r.position.x+20
		var y=r.position.y
		var row=rows[i]
		var col=GREEN if i==selection else Color("48604e")
		panel(r,Color("193327") if i==selection else INK,col)
		if menu==-1:
			label(x,y+39,"%d   %s"%[i+1,g.SITES[row]],Color.WHITE,24)
			label(x,y+75,GOODS[row],PALE,16)
		else:
			var can=g.affordable(row)
			label(x,y+38,"%d   %s"%[i+1,row[0]],Color.WHITE,21)
			var parts=[]
			for k in row[1]:parts.append("%d %s"%[row[1][k],g.MATERIALS[k]])
			label(x,y+74,"  +  ".join(parts),PALE,16,590)
			var status="Elkészít" if can else "Hiány"
			if not row[2]:status="Fűrész kell" if menu==1 else "Kész"
			label(x+440,y+38,status,GREEN if can else ORANGE,18,170,true)
	var note="A csapat együtt utazik  •  A külső helyek új látogatáskor feltöltődnek."
	if menu!=-1:
		note=["Csákány  •  szintenként +40% anyag. A fűrészek az asztalosműhelyhez kellenek.","A pozdorjalaphoz szalagfűrész vagy körfűrész kell.","Szintenként nő a sebzés és a hatótáv. A fejlesztés az egész csapaté.","A pozdorjalapból burkolat, a műanyagból ragasztó készülhet."][menu]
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

func _ready():
	font.font_names=["JetBrains Mono","DejaVu Sans Mono","monospace"]
	font.font_weight=600
	address=LineEdit.new()
	address.placeholder_text="A gazda IP-címe"
	address.position=Vector2(449,314)
	address.size=Vector2(380,49)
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
	address.visible=game.paused and not game.online
	if not address.visible:address.release_focus()
	stick=Vector2.ZERO
	finger=-1
	confirm=false
	if game.paused:game.save_game()

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and game:toggle()

func _input(e):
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
		elif e.button_index==JOY_BUTTON_X and not game.online:
			game.host()
			address.hide()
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
			elif p.y>=242 and p.y<297 and not game.online:
				game.host()
				address.hide()
			elif p.y>=373 and p.y<427 and not game.online:
				game.join(address.text.strip_edges())
				address.visible=game.paused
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
	var g=game
	if g.loading:
		if menu!=-2:close_panel()
		loading_screen()
		return
	var a=g.my()
	var p=a.p
	if menu not in [-2,4] and ((menu==-1 and not g.at_car(p)) or (menu>=0 and g.workshop(p)!=menu)):close_panel()
	var room=g.room_at(p)
	panel(Rect2(20,18,415,110))
	label(39,46,"HÁZ %02d / 10   •   %d%%   •   %d/5"%[g.house+1,g.percent(),g.actors.size()],GREEN,17)
	label(39,79,g.site_name(),Color.WHITE,23)
	var line="Gyors próba" if g.quick else "Kampány"
	if room>=0:line=g.ROOMS[room]+"  /  "+str(g.phase(room))+" / 5"
	label(39,110,line+"    "+str(a.hp)+" HP    "+str(g.host_ping)+" ms",PALE,15,382)
	button(Rect2(902,20,68,56),"II",false)
	panel(Rect2(986,18,274,144))
	var tint=ORANGE if g.night() else GREEN
	panel(Rect2(477,20,335,57))
	label(478,56,"%d. nap   %s  %s"%[g.day_num,"ÉJSZAKA" if g.night() else "NAPPAL",g.remaining()],tint,19,333,true)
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
		if g.zone==0 and pos.length()>44:continue
		draw_circle(Vector2(1045,103)+pos.limit_length(44),3 if g.zone>0 else 1.15,PALE if g.zone>0 else Color("8ba58f"))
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
		panel(Rect2(20,133,310,46))
		label(33,162,status,PALE,16,289)
		if g.close_to_dog(p) and (g.fed<50 or g.vitality<g.HEALTH):
			button(FEED,("B  " if pad else "F  ")+("Etetés" if g.fed<50 else "Gyógyítás"),g.bag[g.MEAT]>0)
	var task=g.task(p)
	var guide="Lépj be egy szobába a felújításhoz"
	if p.z>g.depth:guide="A főbejárat északra van • lépj be a szobákba"
	if not g.paused and menu==-2:
		var positions=[g.car]+g.depots
		for i in range(positions.size()):
			var w=g.view.unproject_position(positions[i]+Vector3.UP*(2.3 if i==0 else 2.8))
			if w.x>88 and w.x<1175 and w.y>151 and w.y<488:
				tag(w,"AUTÓ" if i==0 else str(i)+"  "+g.SHOPS[i-1],Color("54dfff") if i==0 else GREEN)
	if g.at_car(p):guide="Autó  /  Válassz úti célt a térképen"
	elif g.zone!=0:guide="Gyűjts a jelölt pontokon • a kék négyzet az autó"
	elif g.workshop(p)>=0:guide=g.SHOPS[g.workshop(p)]+"  /  Receptek és fejlesztések"
	elif room>=0:
		var v=g.cost(room)
		guide="Kész" if g.phase(room)==5 else "%s  %d/%d  •  Fa %d  Gép. %d  Burk. %d"%[g.job(room),int(g.progress[room])%g.batches()+1,g.batches(),v[0],v[1],v[2]]
	elif p.distance_to(g.entry)<1.65:guide="Bejárat   /   Barikád • 3 fa"

	elif g.percent()==100:guide="Térj vissza a ház elé az átadáshoz"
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
	label(679,672,g.report,PALE,15,396)
	button(STOCK_BUTTON,("Y  " if Input.get_connected_joypads().size() else "I  ")+"Készlet",false)
	if not game.paused:
		for i in range(g.loot.size()):
			var n=g.loot[i]
			if n[3]>0 or n[0].distance_to(p)>2.1:continue
			var screen=g.view.unproject_position(n[0]+Vector3.UP*1.14)
			if absf(screen.x-640)<94:screen.y=minf(screen.y,248)
			if screen.y<175 or screen.y>506:continue
			panel(Rect2(screen.x-62,screen.y-28,124,39))
			label(screen.x-60,screen.y-7,g.MATERIALS[n[1]],PALE,15,120,true)
			draw_rect(Rect2(screen.x-54,screen.y+1,108,4),Color("28432e"))
			draw_rect(Rect2(screen.x-54,screen.y+1,n[2]*36,4),GREEN)
			break
	if DisplayServer.is_touchscreen_available() or finger>=0 or OS.has_feature("android"):
		draw_circle(JOY,82,INK)
		draw_arc(JOY,82,0,TAU,55,GREEN,2)
		draw_circle(JOY+stick*60,29,GREEN)
	if menu!=-2:dialog()
	if g.paused:
		draw_rect(Rect2(0,0,1280,720),Color(0,0,0,.65))
		panel(Rect2(379,68,522,565))
		label(390,128,"DEAD CONTRACT",GREEN,30,500,true)
		button(Rect2(449,169,380,53),"Folytatás")
		if not g.online:
			button(Rect2(449,242,380,53),"Közös játék indítása",false)
			button(Rect2(449,373,380,53),"Csatlakozás",false)
			button(Rect2(449,450,380,53),"Mentés felülírása?" if confirm else ("Új kampány" if g.quick else "Új gyors próba"),false)
		else:label(442,303,"Hálózati játék • UDP 24567",PALE,19)
		button(Rect2(449,530,380,53),"Mentés és kilépés",false)
