extends RefCounted
# Small local models. A salvage node owns all its detail and one collision box.
var art
var root
const steel="35434a"
const cream="f6e2b9"
const rust="ae522c"
const pine="9b683f"
const teal="1e8885"
const red="bc362a"
const yellow="ffbc39"

func part(x,y,z,w,h,d,c,shape="box",rot=Vector3.ZERO):
	art.part(root,Vector3(x,y,z),Vector3(w,h,d),c,shape,rot)

func pipes():
	for j in range(5):
		var length=1.48-.12*j
		var z=(j%3-1)*.27+(.14 if j>2 else 0.0)
		var y=.145+.24*int(j/3)
		var rot=Vector3(0,0,PI*.5)
		part(0,y,z,.265,length,.265,["9b4930","a05127","d37b3c","914329","9d6142"][j],"pole",rot)
		for s in [-1,1]:
			part(s*length*.5,y,z,.188,.012,.188,"2f211e","pole",rot)
			part(s*length*.34,y,z,.279,.066,.279,"633d2c","pole",rot)

func rack(s,arch):
	if arch:
		root.position.x+=s*.4
		root.rotation.z=s*.725
		for i in [-1,1]:
			for j in [-1,1]:part(i*.48,2.29,j*.53,.115,4.63,.105,steel)
		for j in range(7):part(0,j*.73+.18,0,1.16,.104,1.18,"d86b2e")
		return
	for i in [-1,1]:
		for j in [-1,1]:part(i*2.17,1.14,j*.39,.12,2.27,.12,"375970")
	for j in range(4):
		part(0,.21+j*.64,0,4.54,.12,.97,"b95226")
		part(0,.28+j*.64,0,4.22,.045,.88,"b4a78c")
		for i in range(6):
			if (i+j*2)%4==0:continue
			part(i*.65-1.6,.49+j*.64,.02,.47,.39,.62,[teal,cream,red,"396398",yellow][(i+j)%5])
			part(i*.65-1.6,.48+j*.64,.34,.23,.106,.013,cream)

func pump():
	part(0,.09,0,1.62,.18,1.12,"777571")
	part(0,.65,0,1.15,1.15,.82,red)
	part(0,1.51,0,1.28,.92,.89,cream)
	part(0,2.02,0,1.39,.14,.95,red)
	for s in [-1,1]:
		part(0,1.62,s*.45,1.03,.39,.055,"13242d")
		for i in range(5):part(i*.17-.34,1.61,s*.486,.092,.14,.019,"acf7cb")
		for i in range(3):part(i*.28-.28,1.21,s*.46,.2,.13,.06,[yellow,teal,red][i])
		part(0,.68,s*.42,.63,.54,.04,cream)
		part(0,.68,s*.45,.37,.37,.05,red,"pole",Vector3(PI/2,0,0))
	for x in [.69,1.02]:part(x,.96,0,.074,1.23,.074,"181d20","pole")
	part(.855,.342,0,.407,.08,.08,"181d20")
	part(.956,1.59,0,.17,.48,.21,teal,"box",Vector3(0,0,.34))

func seating(booth):
	for s in [-1,1]:
		var x=s*(1.28 if booth else 1.05)
		var width=2.47 if booth else .74
		part(x,.225,0,.63,.45,width,steel if booth else pine)
		part(x,.499,0,.78,.175,width,red if booth else teal)
		part(x+s*.313,.86,0,.16,.82,width,red if booth else pine)
		part(x+s*.31,1.255,0,.18,.063,width,cream)
		if booth:
			for j in range(6):part(x+s*.22,.91,j*.41-1,.04,.635,.034,"ed7052")
	part(0,.43,0,.19,.86,.27,steel,"pole")
	part(0,.84,0,1.4,.15,1.93 if booth else 1.36,cream)
	part(0,.78,0,1.42,.066,1.95 if booth else 1.38,"ab5735")
	for s in [-1,1]:
		part(.25*s,.93,.35*s,.43,.051,.43,"f3f5ef","pole")
		part(-.28*s,1.055,.33*s,.125,.307,.125,red if s==1 else yellow,"pole")
		part(-.28*s,1.248,.33*s,.08,.095,.08,cream,"tip")

func draw(a,parent,node,i):
	art=a
	root=parent
	var k=node[1]
	var model=node[4] if node.size()>4 else ""
	var side=signf(node[0].x)
	match model:
		"tree":
			var h=3.45+(i%6)*.32
			part(0,h*.35,0,.47,h*.7,.47,"65462d","pole")
			for j in range(7):
				part(cos(j*2.4)*1.03,h*(.58+j*.052),sin(j*2.4)*1.04,2.6,2.65,2.57,["69803d","929343","a99b46","81963c","c48b37"][(j+i)%5],"ball")
		"fence":
			for j in range(9):part((j-4)*.3,.59,0,.25,1.19,.12,"c09662")
			for y in [.3,.87]:part(0,y,-.09,2.7,.12,.095,pine)
		"drum":
			part(0,.51,0,.78,1.02,.78,teal if side==1 else rust,"pole")
			for y in [.07,.35,.74,1.03]:part(0,y,0,.82,.055,.82,steel,"pole")
			part(.16,1.13,0,.12,.06,.12,"667477","pole")
		"pots":
			for j in range(3):
				var x=(j-1)*.63
				part(x,.31,0,.54,.55,.49,"8b472c","pole")
				part(x,.57,0,.59,.12,.55,"d27c49","pole")
				for m in range(4):
					part(x+cos(m*2)*.18,.74+.1*m,sin(m*2)*.16,.32,.45,.28,"497340","ball")
					part(x+cos(m*2)*.18,.93+.1*m,sin(m*2)*.16,.19,.2,.17,yellow if m%2 else red,"ball")
		"tyres":
			for j in range(4):
				part(0,.14+j*.26,0,.97,.26,.97,"29292b","pole")
				part(0,.145+j*.26,0,.59,.27,.59,"141619","pole")
		"logs":
			for j in range(9):
				var y=.38+int(j/3)*.68
				var z=(j%3-1)*.74
				part(0,y,z,.7,5,.7,pine,"pole",Vector3(0,0,PI/2))
				for s in [-1,1]:part(s*2.51,y,z,.55,.032,.55,cream,"pole",Vector3(0,0,PI/2))
		"bricks":
			for j in range(28):part(j%4-1.5,.17+int(j/4)*.34,0,.96,.32,1.49,"b45b35" if j%3 else "c57646")
		"container":
			part(0,1.3,0,6.2,2.6,2.5,[rust,teal,"537391"][i%3])
			for j in range(20):part(-2.85+j*.3,1.32,1.29,.085,2.49,.1,steel)
			part(0,2.67,0,6.37,.19,2.84,"514d40")
			part(0,2.3,1.38,1.17,.23,.11,yellow)
		"arch","rack":rack(side,model=="arch")
		"pump":pump()
		"booth","table":seating(model=="booth")
		"counter":
			part(0,.55,0,2.21,1.1,1.03,teal)
			part(0,1.14,0,2.3,.15,1.14,cream)
			for x in [-.54,.54]:
				part(x,.55,.52,.97,.9,.047,"358f8a")
				part(x,.85,.58,.33,.06,.06,steel)
			if i%2:
				part(0,1.37,0,.76,.35,.68,steel)
				part(0,1.65,0,.69,.32,.36,cream)
				part(0,1.66,.19,.51,.18,.03,"2b4e49")
			else:
				for j in range(5):part(0,1.24+.064*j,0,.68,.055,.68,cream,"pole")
		"fridge":
			part(0,1.1,0,1.32,2.2,.9,red)
			part(0,1.12,.46,1.09,1.79,.04,"173741")
			part(0,2.05,.48,.83,.117,.04,cream)
			for j in range(4):
				part(0,.34+.415*j,.55,1.09,.046,.2,cream)
				for m in range(4):part(m*.25-.375,.52+.415*j,.55,.153,.31,.16,[teal,yellow,red,cream][(m+j)%4],"pole")
		_:
			match k:
				8:pipes()
				7:
					part(0,.31,0,.79,.58,.76,"53646a")
					for j in range(4):part(.21*j-.32,.66,0,.17,.18,.75,rust)
					for s in [-1,1]:
						part(.43*s,.34,.38,.35,.19,.35,steel,"pole",Vector3(PI/2,0,0))
						part(.43*s,.34,.49,.18,.043,.18,cream,"pole",Vector3(PI/2,0,0))
				12:
					part(0,.245,0,.95,.48,.71,red)
					part(0,.41,0,.98,.088,.74,cream)
					for d in [Vector3(.51,.037,.14),Vector3(.14,.037,.51)]:art.part(root,Vector3(0,.5,0),d,"fff8e4")
				6:
					for j in range(3):
						var x=.36*j-.36
						part(x,.248,0,.316,.48,.32,cream,"pole")
						part(x,.222,0,.319,.205,.327,["ef9921","468aca","c34a31"][j],"pole")
						part(x,.551,0,.184,.16,.184,red,"tip")
				1:
					part(0,.24,0,.98,.44,.74,"336e8a")
					part(0,.5,0,1.04,.15,.78,yellow)
					part(0,.627,0,.45,.115,.15,steel)
					for x in [-.32,.32]:part(x,.41,.4,.113,.23,.052,cream)
				2:
					for j in range(5):part(.018*j,.075+.115*j,0,.96,.098,.84,[cream,teal,"bc6545"][j%3],"box",Vector3(0,.12*j,0))
				_:return false
	return true
