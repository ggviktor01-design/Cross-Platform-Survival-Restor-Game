extends SceneTree
# Run from tests/lan.sh with separate, temporary user paths.
var game
var bought=false
var invited=false
var joined=false
var started=false
var disconnected_once=false
var restored=false
var mode=""

func _initialize():
	mode=OS.get_cmdline_user_args()[-1]
	game=load("res://Main.tscn").instantiate()
	root.add_child(game)

func _process(_dt):
	if not game.is_node_ready():return false
	if mode=="host":
		for key in game.lan.requests.keys():game.lan.invite(key)
		if started and game.actors.size()==1:disconnected_once=true
		for id in game.actors:
			if id==1:continue
			var a=game.actors[id]
			if not started:
				a.items[0]=555
				a.items[8]=10
				a.items[5]=4
				a.items[4]=3
				a.p=game.car-Vector3(2.85,0,0)
				a.body.position=a.p
				a.pick=2
				a.hp=75
				a.gun=3
				a.pack=1
				started=true
			elif disconnected_once and not restored and a.items[0]==555 and game.bag[0]==0:
				print("RESTORED GUEST")
				restored=true
		return false
	game.lan.start()
	for id in game.lan.peers:
		if not game.lan.peers[id].hosting:continue
		if not invited and not game.lan.friends.has(id):
			game.join(id)
			if game.online or mode=="return":
				quit(1)
				return false
			game.lan.invite(id)
			invited=true
		if game.lan.friends.has(id) and not joined:
			game.join(id)
			joined=true
	if joined and not game.server and game.actors.has(game.local_id):
		var g=game
		if not bought and mode=="first" and g.bag[8]==10 and g.at_car(g.my().p):
			g.ui.open_panel(-1)
			g.ui.choose_option(6)
			g.ui.choose_option(0)
			bought=true
		if g.vehicle_levels==[1,0,0] and g.bag[8]==4 and g.my().pick==2 and g.my().hp==75 and g.gun==3 and g.capacity()==1250 and g.bag[0]==555 and g.actors.has(1) and not g.actors[1].has("hp") and not g.actors[1].has("pick"):
			game.go_home()
			if game.bag[0]!=0 or not game.front or game.online:
				quit(1)
				return false
			print("LAN PASS ",mode)
			quit()
	return false
