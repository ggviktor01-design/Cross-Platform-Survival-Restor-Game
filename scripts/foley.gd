extends RefCounted
# Small offline sound bank. Resonant impacts, filtered noise and envelopes.
const RATE=24000
const DURATION=[.46,.78,.42,.29,.45,.37,.31,1.3,.77,.24,.31,.52,.62]
const LEVEL=[-9,-6,-10,-14,-9,-11,-13,-10,-7,-17,-17,-12,-12]
var voices=[]
var bank=[]
var cursor=0
var random=RandomNumberGenerator.new()
var stride=0.0
var last=Vector3.INF

func setup(g):
	for j in range(12):
		var player=AudioStreamPlayer.new()
		g.add_child(player)
		voices.append(player)
	random.seed=947
	for j in range(DURATION.size()):bank.append(render(j))
	random.randomize()

func ring(t,freq,decay):
	return sin(TAU*freq*t)*exp(-t*decay)

func burst(t,noise):
	return 1.15*noise*exp(-49*t)+ring(t,87,14)+.49*ring(t,145,16)

func render(kind):
	var snd=AudioStreamWAV.new()
	snd.format=AudioStreamWAV.FORMAT_16_BITS
	snd.mix_rate=RATE
	var data=PackedByteArray()
	var n=int(DURATION[kind]*RATE)
	data.resize(n*2)
	var warm=0.0
	var bass=0.0
	var peak=.001
	var samples=PackedFloat32Array()
	samples.resize(n)
	for i in range(n):
		var t=float(i)/RATE
		var u=float(i)/n
		var white=random.randf_range(-1,1)
		warm+=.22*(white-warm)
		bass+=.044*(warm-bass)
		var grain=warm-bass
		var s=0.0
		match kind:
			0: # pick against metal
				s=.48*ring(t,1126,11)+.24*ring(t,2095,14)+.25*ring(t,3591,19)+burst(t,white)*.48+grain*exp(-12*t)
			1: # short crack, low report and reflected tail
				s=burst(t,white)*1.44+3.1*warm*exp(-15*t)+1.2*bass*exp(-5*t)
				if t>.097:s+=.32*burst(t-.097,grain)
				if t>.196:s+=.14*burst(t-.196,warm)
			2: # hammer and bounce
				s=ring(t,218,23)+.58*ring(t,473,37)+1.6*grain*exp(-36*t)
				if t>.118:s+=.4*ring(t-.118,223,29)+grain*exp(-30*(t-.118))
			3: # broken board
				s=(1.9*grain+ring(t,181,20))*exp(-13*t)+.36*white*exp(-16*t)*pow(sin(t*97),4)
			4: # roller on plaster
				s=grain*pow(sin(PI*u),.65)*(.67+.32*cos(4*PI*u))+.3*bass
			5: # case latch
				s=ring(t,543,35)+white*exp(-109*t)
				if t>.086:s+=.77*ring(t-.086,1097,24)+grain*exp(-21*(t-.086))
			6: # fabric and bandage
				s=(white-warm)*pow(sin(PI*u),2)*(.48+.38*sin(u*9))+2*warm*exp(-13*t)
			7: # passing aircraft and canopy rush
				s=(2.8*bass+.57*grain+.14*sin(TAU*(105*t-27*t*t)))*sin(PI*u)
			8: # crate landing
				s=burst(t,warm)+.55*ring(t,51,7)+grain*exp(-8*t)
				if t>.161:s+=.5*burst(t-.161,warm)
			9,10: # boots on boards / gravel
				s=burst(t,grain)*.5+grain*exp(-14*t)
				if kind==9:s+=.47*ring(t,239,28)
				else:s+=.4*white*exp(-15*t)*abs(sin(t*88))
			11: # dog bark
				var ph=TAU*(298*t-223*t*t)
				s=(sin(ph)+.7*sin(2*ph)+.37*sin(3*ph)+1.6*grain)*sin(PI*minf(1,t/.31))*exp(-6*t)
			12: # blunt close-range impact
				s=1.6*ring(t,81,18)+.58*ring(t,201,30)+warm*exp(-13*t)
		s*=minf(1,t*1500)*minf(1,(1-u)*30)
		samples[i]=s
		peak=maxf(peak,absf(s))
	for i in range(n):data.encode_s16(i*2,int(samples[i]*23900/peak))
	snd.data=data
	return snd

func play(kind,distance=0.0):
	if voices.is_empty() or distance>=17:return
	var v=voices[cursor]
	cursor=(cursor+1)%voices.size()
	v.stream=bank[kind]
	v.volume_db=LEVEL[kind]-distance*1.1
	v.pitch_scale=random.randf_range(.91,1.09)
	v.play()

func steps(g,p):
	var d=last.distance_to(p)
	last=p
	if d>1 or g.loading or g.paused:return
	stride+=d
	if stride>=1.62:
		stride=0
		var indoors=g.zone==0 and absf(p.x)<g.width*.5 and absf(p.z)<g.depth
		play(9 if indoors else 10)
