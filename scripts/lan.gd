extends RefCounted
# Signed LAN presence and two-way invitations. The private key never leaves user://.
const PORT=24568
var udp=PacketPeerUDP.new()
var crypto=Crypto.new()
var key=CryptoKey.new()
var nickname=""
var identity=""
var pub=""
var hosting=false
var peers={}
var friends={}
var requests={}
var pending={}
var note=""
var expected=""
var root="user://dc_player"
var timer=0.0
var dedicated=false
var enabled=false

func valid(s):
	if s.length()<3 or s.length()>18:return false
	for c in s:
		if not c in "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_-áéíóöőúüűÁÉÍÓÖŐÚÜŰ":return false
	return true

func setup(is_server):
	dedicated=is_server
	if dedicated:root="user://dc_server"
	if FileAccess.file_exists(root+".key") and key.load(root+".key")==OK:
		pub=key.save_to_string(true)
		identity=pub.sha256_text()
		var cfg=ConfigFile.new()
		if cfg.load(root+".cfg")==OK:
			nickname=cfg.get_value("profile","name","")
			friends=cfg.get_value("profile","friends",{})
			pending=cfg.get_value("profile","pending",{})

func persist():
	var cfg=ConfigFile.new()
	cfg.set_value("profile","name",nickname)
	cfg.set_value("profile","friends",friends)
	cfg.set_value("profile","pending",pending)
	cfg.save(root+".cfg")

func register_name(s):
	s=s.strip_edges()
	if not valid(s):
		note="3–18 betű, szám, kötőjel vagy aláhúzás kell."
		return false
	for p in peers.values():
		if p.nick.to_lower()==s.to_lower():
			note="Ezt a nevet már használják a hálózaton."
			return false
	if identity=="":
		key=crypto.generate_rsa(2048)
		if key.save(root+".key")!=OK:
			note="Nem sikerült menteni a profilt."
			return false
		pub=key.save_to_string(true)
		identity=pub.sha256_text()
	nickname=s
	persist()
	note="Profil mentve • "+nickname
	timer=0
	return true

func start():
	if enabled:return
	for i in range(6):
		if udp.bind(PORT+i,"0.0.0.0")==OK:
			enabled=true
			udp.set_broadcast_enabled(true)
			timer=0
			return
	note="A helyi hálózat nem elérhető."

func sign_value(message):
	return Marshalls.raw_to_base64(crypto.sign(HashingContext.HASH_SHA256,message.sha256_buffer(),key))

func authentic(pem,message,sig):
	if pem.length()>550 or not pem.begins_with("-----BEGIN PUBLIC KEY-----") or sig.length()>360:return false
	var other=CryptoKey.new()
	if other.load_from_string(pem,true)!=OK:return false
	return crypto.verify(HashingContext.HASH_SHA256,message.sha256_buffer(),Marshalls.base64_to_raw(sig),other)

func packet(op,target=""):
	var body=JSON.stringify(["DC005",nickname,op,target,hosting,int(Time.get_unix_time_from_system()),pub])
	return JSON.stringify([body,sign_value(body)]).to_utf8_buffer()

func send_to(id,op):
	if not peers.has(id):return
	var p=peers[id]
	udp.set_dest_address(p.ip,p.port)
	udp.put_packet(packet(op,id))

func invite(id):
	if not peers.has(id):return
	if requests.has(id):
		friends[id]=peers[id].nick
		requests.erase(id)
		pending.erase(id)
		send_to(id,"accept")
		note="Barátok lettetek."
	elif not friends.has(id):
		pending[id]=peers[id].nick
		send_to(id,"request")
		note="Jelölés elküldve."
	persist()

func remove(id):
	send_to(id,"remove")
	pending.erase(id)
	requests.erase(id)
	friends.erase(id)
	persist()

func parse_packet(bytes,ip,port):
	if bytes.size()>1700:return
	var obj=JSON.parse_string(bytes.get_string_from_utf8())
	if not obj is Array or obj.size()!=2 or not obj[0] is String or not obj[1] is String:return
	var val=JSON.parse_string(obj[0])
	if not val is Array or val.size()!=7 or val[0]!="DC005":return
	if not val[1] is String or not valid(val[1]) or not val[6] is String or not val[5] is float:return
	var id=val[6].sha256_text()
	if id==identity or absf(Time.get_unix_time_from_system()-val[5])>120:return
	if val[3]!="" and val[3]!=identity:return
	if not authentic(val[6],obj[0],obj[1]):return
	peers[id]={"nick":val[1],"hosting":val[4]==true,"ip":ip,"port":port,"seen":Time.get_ticks_msec(),"pub":val[6]}
	if val[3]!=identity:return
	match val[2]:
		"request":
			if friends.has(id):send_to(id,"accept")
			elif pending.has(id):
				friends[id]=val[1]
				pending.erase(id)
				persist()
				send_to(id,"accept")
			elif not requests.has(id):
				requests[id]=val[1]
				note=val[1]+" barátnak jelölt."
				if dedicated:print("Kérelem ",val[1],"  --approve ",id.left(12))
		"accept":
			if pending.has(id):
				pending.erase(id)
				friends[id]=val[1]
				persist()
				note=val[1]+" elfogadta."
		"remove":
			friends.erase(id)
			pending.erase(id)
			requests.erase(id)
			persist()

func poll(dt):
	if not enabled:return
	timer-=dt
	if timer<=0:
		timer=2.2
		for id in peers.keys():
			if Time.get_ticks_msec()-peers[id].seen>8200:peers.erase(id)
		if nickname!="":
			var msg=packet("presence")
			if not "--net-test" in OS.get_cmdline_user_args():
				udp.set_dest_address("255.255.255.255",PORT)
				udp.put_packet(msg)
			for i in range(6):
				if udp.get_local_port()!=PORT+i:
					udp.set_dest_address("127.0.0.1",PORT+i)
					udp.put_packet(msg)
			for id in pending:send_to(id,"request")
		if dedicated:
			for id in requests.keys():
				var path="user://approve_"+id.left(12)
				if peers.has(id) and FileAccess.file_exists(path):
					DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
					invite(id)
					print("Engedélyezve ",friends[id])
	for i in range(mini(10,udp.get_available_packet_count())):
		var b=udp.get_packet()
		parse_packet(b,udp.get_packet_ip(),udp.get_packet_port())

func challenge():
	return crypto.generate_random_bytes(24).hex_encode()
