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
	var a=g.my()
	var p=a.p
	var room=g.room_at(p)
	panel(Rect2(20,18,415,110))
	label(39,46,"HÁZ %02d / 10   •   %d%%   •   %d/5"%[g.house+1,g.percent(),g.actors.size()],GREEN,17)
	label(39,79,g.plan.name,Color.WHITE,24)
	var line="Gyors próba" if g.quick else "Kampány"
	if room>=0:line=g.ROOMS[room]+"  /  "+str(g.phase(room))+" / 5"
	label(39,110,line+"    "+str(a.hp)+" HP    "+str(g.host_ping)+" ms",PALE,15,382)
	button(Rect2(902,20,68,56),"II",false)
	panel(Rect2(986,18,274,144))
	label(1004,46,"LERAKATOK",GREEN,16)
	for i in range(4):
		var q=Vector2(1045,103)
		var d=g.depots[i]-p
		var b=q+Vector2(d.x,d.z).limit_length(36)
		draw_circle(b,6,GREEN if g.gates[i] else ORANGE)
		label(b.x+7,b.y+5,str(i+1),PALE,13)
	var home=Vector2(1045,103)+Vector2(-p.x,-p.z).limit_length(36)
	draw_rect(Rect2(home-Vector2(4,4),Vector2(8,8)),GREEN,false,2)
	draw_circle(Vector2(1045,103),3,Color.WHITE)
	label(1110,81,"ZAJ  "+str(int(g.noise)),PALE,16)
	draw_rect(Rect2(1111,92,120,7),Color("38523a"))
	draw_rect(Rect2(1111,92,g.noise*1.2,7),ORANGE)
	label(1110,130,"ÜLDÖZŐ  "+str(g.count_follow()),ORANGE,16)
	var task=g.task(p)
	var guide="Lépj be egy szobába a felújításhoz"
	if p.z>g.depth:guide="A főbejárat északra van • lépj be a szobákba"
	if room>=0:
		var v=g.cost(room)
		guide="Kész" if g.phase(room)==5 else "%s  %d/%d  •  Fa %d  Gép. %d  Burk. %d"%[g.job(room),int(g.progress[room])%g.batches()+1,g.batches(),v[0],v[1],v[2]]
	elif p.distance_to(g.entry)<1.65:guide="Bejárat   /   Barikád • 3 fa"
	elif g.depot_at(p)>=0:guide="Zárd le a kaput, mielőtt elindulsz!"
	elif g.percent()==100:guide="Térj vissza a ház elé az átadáshoz"
	elif p.distance_to(g.entry)>6:guide="1 Fa    2 Gépészet    3 Burkolat    4 Lőszer"
	if g.done:guide="Mind a tíz házat átadtad!"
	panel(Rect2(276,559,719,54))
	label(285,593,guide,PALE,18,701,true)
	button(BUILD,("A  " if Input.get_connected_joypads().size() else "E  ")+task[0],task[1])
	panel(Rect2(20,630,1240,70))
	for i in range(4):
		var x=[41,182,375,561][i]
		label(x,655,g.MATERIALS[i].to_upper(),GREEN,14)
		label(x,684,str(g.bag[i]),Color.WHITE,23)
	label(710,672,g.report,PALE,16,532)
	if not game.paused:
		for i in range(g.loot.size()):
			var n=g.loot[i]
			if n[3]>0 or n[0].distance_to(p)>2.1:continue
			var screen=g.view.unproject_position(n[0]+Vector3.UP*1.14)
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
