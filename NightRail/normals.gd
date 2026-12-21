extends RefCounted
# Startup, full duration, reach, step-in, base damage, knockback, launch,
# visual cue and five cels: anticipate, pass, contact, follow through, settle.
# Cels 0-11 live on the original atlas, 12-23 on the in-between atlas.
const STYLE=["贴身拳膝","影袭扫腿","钉锤交替","牵引掌击","交错斩击"]
const NOTES=[
	"两记短拳起手，膝撞接上勾拳，最后突进重击。",
	"以掌、腿扫击，第四段唤出影犬，第五段掠空。",
	"远钉起手，横锤钉住对手，最后用重锤砸下。",
	"指击牵引对手，侧踢接双掌，收尾推开。",
	"交替斜切，低身突进，最后交叉斩击。"]
const SETS = [
	[
		[6,18,108,18,365,1.7,0,"jab",[1,4,5,16,1]],
		[7,19,119,17,410,2.2,0,"cross",[4,17,6,19,18]],
		[9,22,114,26,461,2.1,3,"knee",[18,1,20,18,1]],
		[10,24,124,20,547,2.2,6,"upper",[18,4,8,8,1]],
		[12,28,142,35,705,4.2,5,"drive",[4,18,21,19,1]]
	],
	[
		[7,21,125,16,376,1.4,0,"palm",[1,4,6,17,1]],
		[8,21,131,18,414,2,0,"shade",[4,1,5,17,18]],
		[10,24,149,24,470,2.7,4,"sweep",[18,18,19,21,1]],
		[10,25,179,13,546,2.4,3,"hound",[21,20,9,20,1]],
		[12,27,192,22,662,3.2,6,"raven",[20,21,8,8,20]]
	],
	[
		[9,22,188,11,330,1.2,0,"pin",[1,4,20,9,1]],
		[9,23,151,30,461,2.0,0,"hammer",[16,17,5,18,19]],
		[8,22,195,12,387,1.4,2,"twin",[4,1,20,9,19]],
		[10,25,164,23,558,2.1,5,"backhand",[19,17,8,4,1]],
		[14,30,168,30,764,3.5,4,"smash",[8,21,6,18,1]]
	],
	[
		[8,21,141,12,356,1,0,"tap",[16,17,6,17,16]],
		[9,23,172,9,419,0,0,"draw",[16,17,6,21,18]],
		[9,24,144,17,483,2.2,3,"kick",[18,18,19,18,16]],
		[10,24,153,13,520,1.8,4,"pulse",[16,4,5,17,16]],
		[12,28,175,14,688,6.1,4,"shove",[4,5,20,21,16]]
	],
	[
		[7,19,143,14,356,1.8,0,"right",[1,16,5,18,4]],
		[8,20,146,15,414,2,0,"left",[4,17,18,19,16]],
		[9,23,154,19,467,2.3,2,"low",[16,17,6,19,19]],
		[10,24,158,17,539,2.7,5,"rise",[19,17,20,4,1]],
		[12,29,180,30,708,4,4,"xcut",[4,17,21,18,9]]
	]]

static func beat(p):
	return SETS[p.id][p.chain]

static func next_gap(p):
	var b=beat(p)
	return b[1]-b[0]+SETS[p.id][(p.chain+1)%5][0]

static func pose(p):
	var b=beat(p)
	var cel=b[8]
	if p.step<b[0]:
		var pre=float(p.step)/float(b[0])
		if pre<.15 and p.chain==0:return 16 if p.id==3 else 1
		return cel[0] if pre<.56 else cel[1]
	var post=float(p.step-b[0])/float(b[1]-b[0])
	if post<.38:return cel[2]
	if post<.72:return cel[3]
	return cel[4]

static func motion(p):
	# Returns smooth foot-anchored offset, squash-stretch scale, and torso lean
	# timed directly to the startup/impact/follow-through cadence of each beat.
	var b=beat(p)
	var wind=float(b[0])
	var rec=float(b[1]-b[0])
	var a=clampf(float(p.step)/wind,0.0,1.0)
	var back=clampf(float(p.step-b[0])/rec,0.0,1.0)
	var cue=b[7]
	var heavy=p.chain>=3
	var coil=sin(a*PI)
	var snap=smoothstep(.44,1.0,a)*(1.0-smoothstep(.12,.94,back))
	var impact_pulse=exp(-absf(float(p.step-b[0]))*0.55)
	var lunge=10.0 if p.chain<2 else (13.0 if p.chain==2 else (16.0 if p.chain==3 else 21.0))
	var pullback=5.5 if heavy else 3.8
	var x=-pullback*coil+lunge*snap
	var y=2.2*coil*(1.0-smoothstep(.55,1.0,a))
	var sx=1.0+0.032*coil*(1.0-snap)+impact_pulse*(0.085 if heavy else 0.055)
	var sy=1.0-0.036*coil*(1.0-snap)-impact_pulse*(0.055 if heavy else 0.035)
	var lean=-0.055*coil*(1.0-snap)+snap*(0.095 if heavy else 0.06)
	match cue:
		"knee","upper","backhand","rise":
			y-=13.0*sin(PI*clampf(float(p.step)/float(b[1]),0.0,1.0))
			sx=1.0-impact_pulse*0.055
			sy=1.0+impact_pulse*0.085
			lean=-0.04*coil+snap*0.045
		"kick":
			y-=7.0*sin(PI*clampf(float(p.step)/float(b[1]),0.0,1.0))
			lean=-0.06*snap
			sx=1.0+impact_pulse*0.075
			sy=1.0-impact_pulse*0.035
		"sweep","low":
			y+=4.0*snap
			lean=0.05*coil+0.12*snap
			sx=1.0+impact_pulse*0.09
			sy=1.0-impact_pulse*0.07
		"smash":
			y-=16.0*sin(a*PI)+(-5.0)*impact_pulse
			sx=1.0+impact_pulse*0.12
			sy=1.0-impact_pulse*0.095
			lean=-0.08*coil+0.13*snap
		"draw":
			# Gojo extends then casually leans back while pulling opponent in
			var pull_back=smoothstep(.25,.75,back)*(1.0-smoothstep(.78,1.0,back))
			x-=10.0*pull_back
			lean=0.04*snap-0.11*pull_back
		"pin","twin","hound","raven":
			x=-3.5*coil+7.0*snap
			if cue=="raven":y-=11.0*sin(PI*clampf(float(p.step)/float(b[1]),0.0,1.0))
			lean=-0.04*coil+0.045*snap
		"drive","shove","xcut":
			sx=1.0+impact_pulse*0.11
			sy=1.0-impact_pulse*0.07
			lean=-0.07*coil+0.12*snap
	return {"offset":Vector2(x*p.dir,y),"scale":Vector2(sx,sy),"lean":lean}

static func offset(p):
	return motion(p).offset
