extends RefCounted
# One tick = 1/60 s. Input bits map to strike, A, B, super, escape, dash, empower.
const NAMES = ["虎杖悠仁","伏黑惠","钉崎野蔷薇","五条悟","两面宿傩"]
const ROLES = ["体术追击","十种影法术","刍灵咒法","无下限术式","御厨子"]
const COLORS = ["ff533b","49e1ae","ffd15e","70caff","ff4663"]
const MARKS = ["闪","影","钉","茈","斩"]
const MOVES = [
	["径庭拳","黑闪","黑闪四连"],
	["玉犬·浑","鵺","嵌合暗翳庭"],
	["飞钉","簪","共鸣"],
	["苍","赫","虚式·茈"],
	["解","捌","伏魔御厨子"]]
const TIPS = [
	["突进出拳，命中后咒力延迟再击一次。","先打近身拳。命中后再按一次触发黑闪。","冲向对手，连续打出四次黑闪。"],
	["召唤玉犬追咬目标，命中留下黑羽。","鵺俯冲落雷。目标有黑羽时俯冲更快。","张开影域，玉犬夹攻后鵺从空中降下。"],
	["射出飞钉，命中附着六秒钉印。","有印时远程引爆。无印时布钉，再按引爆。","借草偶隔空攻击，消耗钉印追加伤害。"],
	["术式顺转。将对手拉到身前。","术式反转。刚用苍引来对手时伤害提高。","苍与赫融合为茈。按住强化放无量空处。"],
	["两次远程斩击，覆盖相邻两路。","擦身而过斩击对手，命中后再斩。","展开领域，范围内连续五段斩击。"]]
const SPEED = [5.9,5.45,5.35,5.15,5.7]
const CD = [420,600,900,150]
const Normals=preload("res://normals.gd")
const DAMAGE_SCALE=0.85
const CHAIN_LIMIT=10
const MAX_METER=4
const INITIAL_METER=2
const HEALTH = 10000
const LENGTH = 5400
# [windup, pass, active, follow, settle] per character for skill0, skill1, super
const SKILL_SEQ = [
	[[4,18,6,19,1],[4,17,9,16,1],[4,18,6,19,1]],
	[[21,20,9,20,1],[1,20,8,16,1],[20,21,8,9,1]],
	[[4,9,20,9,1],[8,21,6,18,1],[4,8,21,6,18]],
	[[16,17,6,21,16],[16,17,9,21,16],[16,8,9,20,16]],
	[[4,17,9,18,1],[16,6,18,19,1],[1,8,8,21,1]]]
class Unit:
	var id = 0
	var pos = Vector2.ZERO
	var dir = 1
	var h = 0.0
	var vz = 0.0
	var vx = 0.0
	var hp = 10000
	var laghp = 10000.0
	var power = 2
	var credit = {}
	var hit_notice = 0
	var start_pos = Vector2.ZERO
	var glide = 0.0
	var step_distance = 0.0
	var normal_hit = false
	var buff = 0
	var second = 0
	var void_cast = false
	var last_skill = -1
	var power_blink = 0
	var cd = [0,0,0,0]
	var state = "idle"
	var step = 0
	var time = 0
	var stun = 0
	var safe = 0
	var combo = 0
	var last_combo = 0
	var total = 0
	var keep = 0
	var chain = 0
	var boost = false
	var dash = Vector2.ZERO
	var buffer = 0
	var life = 0
	var look = 1
	var moved = 0
	var active = false
	var show = ""
	var showtime = 0
	func enter(s,duration):
		state=s
		time=duration
		step=0
	func say(s):
		show=s
		showtime=45

var f = []
var fx = []
var zones = []
var sounds = []
var tick = 0
var clock = LENGTH
var train = false
var unlimited = false
var freeze = 0
var shake = 0
var hit_kick = Vector2.ZERO
var flash_t = 0
var flash_col = Color.WHITE

var domain = -1
var domain_left = 0
var focal = Vector2.ZERO
var impact = 0
var impact_id = -1
var ult_finish = -1
var ult_void = false
var cut = -1
var cut_left = 0
var winner = -2
var brain = RandomNumberGenerator.new()

var ai_walk = Vector2.ZERO
var ai_action = 0
var ai_timer = 0

func reset(a,b,practice=false):
	train=practice
	tick=0
	clock=LENGTH
	freeze=0
	shake=0
	hit_kick=Vector2.ZERO
	flash_t=0
	flash_col=Color.WHITE

	domain=-1
	domain_left=0
	impact=0
	impact_id=-1
	ult_finish=-1
	ult_void=false
	cut=-1
	cut_left=0
	winner=-2
	fx.clear()
	zones.clear()
	sounds.clear()
	ai_timer=0
	ai_action=0
	f=[Unit.new(),Unit.new()]
	for i in 2:
		var p=f[i]
		p.id=[a,b][i]
		p.power=INITIAL_METER
		p.pos=Vector2([365,915][i],515)
		p.dir=1-2*i
		p.look=p.dir
		if train:
			if i==0 and unlimited:p.power=MAX_METER
			p.pos.x=[471,809][i]

func ai_input():
	var p=f[1]
	var q=f[0]
	var v=q.pos-p.pos
	var hit=0
	if p.state=="hurt" and p.combo>=2 and p.cd[2]==0 and p.power>0 and brain.randf()<0.12:
		return [Vector2(-p.dir,0),16]
	if ai_timer<=0:
		ai_timer=brain.randi_range(9,19)
		ai_walk=Vector2(sign(v.x) if abs(v.x)>82 else 0,sign(v.y) if abs(v.y)>18 else 0)
		ai_action=0
		var roll=brain.randf()
		if abs(v.y)<52:
			if abs(v.x)<108:
				ai_action=1
				if roll<0.16: ai_walk=Vector2(-p.dir,1)
			elif abs(v.x)>380 and roll<0.19: hit=32
			if p.power>=MAX_METER and abs(v.x)<310 and roll>0.32:
				hit=8
			elif p.cd[1]<=0 and roll>0.60 and (p.id==1 or abs(v.x)<[119,800,183,165,270][p.id]):
				hit=4
			elif p.cd[0]<=0 and roll>0.35 and (p.id!=0 or abs(v.x)<338):
				hit=2
			if hit in [2,4] and p.power>1 and roll>0.85: hit|=64
		if abs(v.x)<235 and q.state=="super":
			ai_walk=Vector2(0,1 if p.pos.y<512 else -1)
			hit=32
		if p.id==2 and ((has_mine(1) and roll<0.16) or (p.buff>0 and p.cd[1]==0)):hit=4
	if p.id==0 and p.second>0 and p.second<15:hit=4
	ai_timer-=1
	return [ai_walk,hit|ai_action]

func has_mine(i):
	for z in zones:
		if z.owner==i and z.kind=="mine":return true
	return false

func detonate(i):
	for z in zones:
		if z.owner==i and z.kind=="mine":
			z.wait=0
			z.life=1
			z.radius=175
			z.depth=85
			z.kind="spark"
			sounds.append("heavy")

func effect(k,o,c,r,d=1,n=16,e=0):
	fx.append({"k":k,"o":o,"c":c,"r":r,"d":d,"t":n,"n":n,"e":e})

func bounds(p):
	p.pos=p.pos.clamp(Vector2(66,438),Vector2(1214,598))

func zone(i,kind,origin,vel,r,depth,damage,stun,push,lift,delay=0,life=1):
	var p=f[i]
	var b=p.boost and p.state!="super" and kind not in ["follow","thunder"]
	zones.append({"owner":i,"kind":kind,"o":origin,"v":vel,"radius":r*(1.16 if b else 1.0),
		"depth":depth+(13 if b else 0),"damage":int(damage*(1.28 if b else 1.0)),
		"stun":stun,"push":push,"lift":lift,"wait":delay,"life":life,"age":0,"dir":p.dir,
		"boost":b,"color":Color(COLORS[p.id]),"ult":p.state=="super",
		"credit":p.credit if p.state in ["skill0","skill1"] else {}})

func begin_normal(i,n):
	var p=f[i]
	var q=f[1-i]
	p.chain=n
	p.dir=1 if q.pos.x>p.pos.x else -1
	p.boost=false
	var b=Normals.beat(p)
	p.enter("basic",b[1])
	var gap=absf(q.pos.x-p.pos.x)
	# A confirmed previous hit permits a follow step, never chase a dodge or a whiff.
	var confirmed=q.state=="hurt" and q.combo>0 and q.safe==0 and absf(q.pos.y-p.pos.y)<=52
	# Keep space for the hand, knee or weapon at contact. Settle closer after a pull.
	var goal=mini(b[2]-3,[129,137,146,137,145][p.id])
	if p.id==3 and n==2:goal=111
	var step_cap=b[3]+(76 if confirmed else 0)
	p.step_distance=clampf(gap-goal,0.0,step_cap)
	p.start_pos=p.pos
	if p.buffer==1:p.buffer=0

func strike(i):
	var p=f[i]
	var b=Normals.beat(p)
	var d=p.dir
	var r=b[2]
	var col=Color(COLORS[p.id])
	var pos=p.pos
	# Contact to next contact, plus 9 actionable ticks of advantage.
	var stun=maxi(31,Normals.next_gap(p)+9)
	zone(i,"hand",pos+Vector2(d*(r/2.0-5),0),Vector2.ZERO,r/2.0+6,52,b[4],stun,b[5],b[6])
	zones.back().style=b[7]
	var note=["swing","swing","bellmetal","swing","steel"][p.id]
	if p.id==1 and p.chain>=3:note="wings"
	if p.id==3 and p.chain in [1,4]:note="space"
	sounds.append(note)
	if b[7] in ["upper","knee"]:
		effect("rise_gust",pos+Vector2(d*56,-70),col,r*.88,d,13,1 if b[7]=="upper" else 0)
	elif b[7] in ["drive","shove","smash"]:
		effect("shock_cone",pos+Vector2(d*46,-96),Color("ff3b6b") if b[7]=="shove" else col,r*.92,d,13,p.id)
		effect("dust",pos+Vector2(-12*d,0),col,48,d,13,0)
	elif b[7]=="sweep":
		effect("floor_wave",pos+Vector2(d*42,-16),col,r*.95,d,13,0)
		effect("dust",pos+Vector2(d*20,0),col,44,d,12,0)
	elif b[7] in ["jab","cross","palm","shade","kick","hammer","backhand"]:
		effect("arc",pos+Vector2(d*31,-93),col,r*.78,d,11,p.chain)
	if b[7] in ["low","cross","xcut"]:
		effect("streak",pos+Vector2(-20*d,-84),col,r*.84,d,10,p.chain)
		effect("dust",pos+Vector2(-12*d,0),col,42,d,12,0)

func prepare_skill(p,q,slot):
	p.start_pos=p.pos
	p.glide=0.0
	if p.id==0 and slot in [0,2]:
		var cap=471 if slot==2 else (339 if p.boost else 277)
		p.glide=clampf((q.pos.x-p.pos.x)*p.dir-83,0,cap)
	elif p.id==4 and slot==1:
		p.glide=357 if p.boost else 295


func cast(i,slot):
	var p=f[i]
	var q=f[1-i]
	var d=p.dir
	var o=p.pos
	var a=Vector2(d,0)
	var c=Color(COLORS[p.id])
	var plus=p.boost
	var zero=Vector2.ZERO
	var target=q.pos
	p.last_skill=slot
	# All hitboxes from this cast retain the same one-use token, even delayed traps.
	p.credit={"used":false} if slot in [0,1] else {}
	if p.glide>0:o=p.start_pos
	sounds.append(["fist","wings","bellmetal","space","steel"][p.id])
	effect("cast_burst",o+Vector2(d*39,-83),c,96 if slot<2 else 168,d,18,slot+(10 if plus else 0))
	if plus and slot<2:
		effect("ring",o+Vector2(d*24,-83),Color("ffcf56"),124,d,18,1)
	if slot==2:
		shake=8
		domain=p.id
		domain_left=[49,77,64,67,85][p.id]
		focal=target
		match p.id:
			0:
				var dist=p.glide
				bounds(p)
				zone(i,"starter",o+a*280,zero,342,87,712,32,1,3)
				for j in range(1,4):
					zone(i,"quake" if j==3 else "starter",p.pos+a*106,zero,183,105,1320 if j==3 else 735,36,23 if j==3 else 1,12 if j==3 else 3,12*j)
				p.time=49
				domain_left=64
				effect("divergent_dash",o+Vector2(0,-95),c,dist+170,d,22,2)
				effect("dust",o,c,68,d,16,1)
			1:
				effect("shadow_pool",o,c,104,d,30,1)
				for j in 2:
					var offset=Vector2(237*(1-2*j),0)
					zone(i,"wolf",target-offset,offset/15.0,66,65,834,24,1,3,6+j*12,24)
					zones.back().dir=1-2*j
					effect("shadow_pool",target-offset,c,112,1-2*j,34+j*12,1)
				zone(i,"talon",target,zero,179,109,1740,35,13,11,43)
			2:
				zone(i,"bind",target,zero,230,104,940,30,1,3,17)
				zone(i,"anvil",target,zero,230,104,2200+int(p.buff>0)*360,35,14,12,33)
				effect("thread_bind",target-Vector2(0,88),c,230,d,34,1 if p.buff>0 else 0)
				p.buff=0
			3:
				if p.void_cast:
					domain_left=116
					zone(i,"limit",target,zero,402,132,1840,87,0,0,20)
					effect("void_burst",o-Vector2(0,95),c,310,d,34,1)
				else:
					zone(i,"nova",o+a*48,a*18,109,130,3050,40,18,11,13,71)
					effect("cast_burst",o+Vector2(d*48,-92),Color("b84dff"),148,d,20,2)
			4:
				focal=(o+a*211).clamp(Vector2(224,438),Vector2(1056,590))
				for j in 5:
					zone(i,"barrage" if j<4 else "sever",focal,zero,297,107,584 if j<4 else 1340,23 if j<4 else 36,1 if j<4 else 14,3 if j<4 else 11,8+j*11)
					zones.back().seq=j
		return
	match p.id*2+slot:
		0:
			var dist=p.glide
			bounds(p)
			zone(i,"burstpunch",o+a*(dist/2+50),zero,dist/2+93,58,719,28,1,0)
			effect("divergent_dash",o+Vector2(0,-84),c,dist+148,d,18,1 if plus else 0)
			effect("dust",o,c,58,d,14,0)
		1:
			zone(i,"primer",o+a*65,zero,108,69,1020,31,1,4)
			effect("arc",o+Vector2(d*55,-91),c,142 if plus else 128,d,15,4 if plus else 3)
		2:
			zone(i,"wolf",o+a*46,a*13,60,53,1150,28,3,5,0,97)
			effect("shadow_pool",o+Vector2(d*36,0),c,104 if plus else 88,d,26,1 if plus else 0)
		3:
			var marked=p.buff>0
			zone(i,"talon",target,zero,121,73,1670 if marked else 1300,33,4,9,9 if marked else 27)
			effect("shadow_pool",o,c,82,d,20,0)
			p.buff=0
		4:
			zone(i,"needle",o+a*51,a*19,46,48,945,21,4,4,0,69)
			effect("nail_flash",o+Vector2(d*48,-96),c,78 if plus else 64,d,14,1 if plus else 0)
		5:
			if p.buff>0:
				zone(i,"chime",target,zero,132,80,1690,29,6,10,11)
				effect("nail_flash",o+Vector2(d*44,-92),c,88,d,16,1)
				p.buff=0
			else:
				zone(i,"mine",(o+a*119).clamp(Vector2(59,438),Vector2(1221,598)),zero,88,51,1280,31,6,10,10,369)
				effect("nail_flash",o+Vector2(d*56,-76),c,72,d,14,0)
		6:
			zone(i,"gravity",target,zero,130,79,1020,39,-1,5,20)
			effect("cast_burst",o+Vector2(d*46,-116),Color("4db8ff"),76,d,16,10 if plus else 0)
		7:
			zone(i,"repel",o,zero,224 if p.buff>0 else 184,105,1720 if p.buff>0 else 1350,31,20,9)
			zones.back().color=Color("ff2343")
			effect("red_blast",o-Vector2(0,92),Color("ff2343"),(246 if p.buff>0 else 202)*(1.15 if plus else 1.0),d,24,1 if (plus or p.buff>0) else 0)
			p.buff=0
		8:
			for j in 2:
				zone(i,"crescent",o+a*40+Vector2(0,19*(1-j*2)),a*15,52,50,650,20,3,3+j*2,7*j,83)
			effect("slash_cast",o+Vector2(d*46,-92),c,124 if plus else 104,d,15,1 if plus else 0)
		9:
			var dist=p.glide
			bounds(p)
			zone(i,"cross",o+a*(dist/2),zero,dist/2+45,62,901,29,2,5)
			effect("streak",o+Vector2(0,-91),c,dist,d,16,4)
			effect("dismantle",o+Vector2(d*dist*.52,-92),c,maxf(140,dist*.55),d,16,1)
			effect("dust",o,c,60,d,14,0)
			p.safe=maxi(p.safe,9)

func land_hit(z):
	var i=z.owner
	var p=f[i]
	var q=f[1-i]
	if q.safe>0 or q.state=="fall" or q.hp<=0:return
	var d=z.dir
	if z.kind in ["mine","spark","gravity","repel"]:d=1 if q.pos.x>=z.o.x else -1
	q.second=0
	q.normal_hit=z.kind=="hand"
	if q.normal_hit:q.dir=-z.dir
	match z.kind:
		"burstpunch":
			zone(i,"aftershock",q.pos,Vector2.ZERO,106,64,527,25,2,4,9)
			zones.back().credit=z.credit
			effect("divergent_mark",q.pos-Vector2(0,88+q.h),z.color,94,d,11,0)
		"limit":
			q.say("无量空处")
			q.vz=0
			q.h=0
			impact=12
			impact_id=3
		"starter":
			impact=9
			impact_id=0
			sounds.append("fist")
		"primer":
			p.second=22
			p.say("再按技二")
		"thunder","quake":
			impact=15
			impact_id=0
			sounds.append("fist")
		"wolf":
			if not z.ult:p.buff=248
		"needle":
			p.buff=360
			if has_mine(i):detonate(i)
		"gravity":p.buff=83
		"cross":
			zone(i,"follow",q.pos,Vector2.ZERO,90,56,660,22,5,8,10)
			zones.back().credit=z.credit
			effect("cleave_web",q.pos-Vector2(0,88+q.h),z.color,96,d,12,0)
		"sever","anvil","nova","talon":
			if z.ult:
				impact=12
				impact_id=p.id
	var amount=mini(q.hp,roundi(DAMAGE_SCALE*z.damage*maxf(0.54,1.0-q.combo*0.067)))
	q.hp=maxi(0,q.hp-amount)
	if q.hp==0 and z.ult and ult_finish<0:
		ult_finish=i
		ult_void=(p.id==3 and z.kind=="limit")
	if q.combo==0:q.total=0
	q.combo+=1
	q.last_combo=q.combo
	q.total+=amount
	q.keep=64
	q.enter("hurt",z.stun)
	q.buffer=0
	q.life=0
	q.vx=d*z.push
	if z.get("style","")=="draw":q.vx=-d*clampf((absf(q.pos.x-p.pos.x)-82)/6.6,0,12)
	if z.push<0:
		q.pos=p.pos+Vector2(p.dir*94,0)
		q.vx=0
	q.vz=z.lift
	q.stun=z.stun
	if z.lift>0:q.h=maxf(q.h,2)
	if q.combo>=CHAIN_LIMIT or q.total>=4750:
		q.vz=9
		q.vx=d*13
		q.safe=51
		q.say("连击保护")
	# Normal attacks, being hit, ultimates and whiffs never pay.
	# A token is consumed even on overflow, so late hits cannot refill after spending.
	if not z.credit.is_empty() and not z.credit.used:
		z.credit.used=true
		if p.power<MAX_METER:
			p.power+=1
			p.power_blink=21
	var big=amount>=950 or z.lift>=8
	var weight=3 if q.normal_hit and p.chain<4 else (9 if big else 5)
	shake=maxi(shake,weight)
	hit_kick=Vector2(d*(13.0 if big else (5.5 if q.normal_hit else 8.5)),-4.5 if z.lift>=5 else 1.5)
	freeze=maxi(freeze,(3 if p.chain==4 else 1) if q.normal_hit else (5 if big else 3))
	if z.kind in ["thunder","quake","starter"]:
		flash_t=6
		flash_col=Color("ff1630")
	elif z.kind in ["nova","sever","anvil","limit"] or (z.kind=="talon" and z.ult):
		flash_t=7
		flash_col=Color("c86bff") if z.kind=="nova" else (Color("a8ecff") if z.kind=="limit" else z.color)
	var point=q.pos-Vector2(d*13,88+q.h)
	if q.normal_hit:
		var style=z.get("style","")
		if style=="sweep":point.y+=46
		if style in ["upper","tap","kick","rise"]:point.y-=28
		match style:
			"jab":effect("punch_hit",point,z.color,74,d,11,0)
			"cross":effect("punch_hit",point,Color("ff8c42"),96,d,13,1)
			"knee":effect("rise_gust",point+Vector2(0,22),z.color,96,d,13,0)
			"upper":effect("rise_gust",point+Vector2(0,30),Color("ff7a3b"),122,d,15,1)
			"drive":effect("divergent_pop",point,z.color,116,d,16,0)
			"palm":effect("ink_hit",point,z.color,82,d,12,0)
			"shade":effect("ink_hit",point,z.color,96,d,13,1)
			"sweep":effect("floor_wave",q.pos+Vector2(0,-14),z.color,104,d,14,1)
			"hound":effect("shadow_claw",point,z.color,96,d,14,0)
			"raven":effect("nue_bolt",q.pos,z.color,124,d,16,0)
			"pin":effect("nail_pierce",point,z.color,78,d,12,0)
			"twin":effect("nail_pierce",point,Color("ff3254"),96,d,14,1)
			"hammer":effect("bell_hit",point,Color("ffd15e"),96,d,13,0)
			"backhand":effect("bell_hit",point,Color("ff9e44"),112,d,14,1)
			"smash":effect("hairpin",point,z.color,122,d,16,0)
			"tap":effect("space_hit",point,Color("66c8ff"),78,d,12,0)
			"draw":effect("blue_pull",point,Color("4db8ff"),94,d,15,0)
			"kick":effect("shock_cone",point,Color("8ae2ff"),102,d,13,3)
			"pulse":effect("space_hit",point,Color("70caff"),112,d,14,1)
			"shove":effect("red_blast",point,Color("ff3b6b"),122,d,16,0)
			"right":effect("dismantle",point,z.color,94,d,12,0)
			"left":effect("dismantle",point,z.color,102,-d,12,1)
			"low":effect("dismantle",point+Vector2(0,22),z.color,112,d,13,2)
			"rise":effect("dismantle",point,z.color,116,-d,13,3)
			"xcut":effect("cleave_pop",point,z.color,152,d,16,0)
		effect("hit",point,z.color,96 if big else 62,d,13 if big else 9,p.chain+1)
	else:
		effect("hit",point,z.color,116 if big else 74,d,15 if big else 11,10 if z.boost else 4)
	if z.kind!="hand":
		match z.kind:
			"aftershock":effect("divergent_pop",point,z.color,138 if z.boost else 120,d,20,1 if z.boost else 0)
			"burstpunch","primer":effect("bolt",point,z.color,128 if z.boost else 108,d,16,0)
			"starter":effect("blackflash",point,z.color,162,d,20,1)
			"thunder","quake":effect("blackflash",point,z.color,204 if z.kind=="quake" else 178,d,24,2 if z.kind=="quake" else 1)
			"wolf":effect("shadow_claw",point,z.color,136 if z.boost else 116,d,18,1 if z.boost else 0)
			"talon":effect("nue_bolt",q.pos,z.color,188 if z.ult else (154 if z.boost else 136),d,22,1 if z.ult else 0)
			"needle":effect("nail_pierce",point,z.color,108 if z.boost else 92,d,16,1 if z.boost else 0)
			"chime","spark","mine":effect("hairpin",point,z.color,152 if z.boost else 132,d,20,1 if z.boost else 0)
			"bind":effect("thread_bind",point,z.color,184,d,20,1)
			"anvil":effect("resonance",q.pos,z.color,218,d,24,1)
			"gravity":effect("blue_pull",point,Color("4db8ff"),146 if z.boost else 126,d,22,1 if z.boost else 0)
			"repel":effect("red_blast",point,Color("ff2343"),172 if z.boost else 146,d,22,1 if z.boost else 0)
			"nova":effect("purple_boom",point,Color("b44cff"),236,d,26,1)
			"limit":effect("void_burst",point,Color("8ae2ff"),268,d,28,1)
			"crescent":effect("dismantle",point,z.color,126 if z.boost else 108,d,16,1 if z.boost else 0)
			"cross":effect("dismantle",point,z.color,136 if z.boost else 118,d,16,2)
			"follow":effect("cleave_pop",point,z.color,148 if z.boost else 128,d,19,1 if z.boost else 0)
			"barrage":effect("shrine_slash",point,z.color,188,d,18,z.get("seq",0))
			"sever":effect("shrine_sever",point,z.color,260,d,24,1)
			_:effect(["bolt","shadow_claw","hairpin","blue_pull","dismantle"][p.id],point,z.color,172 if big else 107,d,21 if big else 14,0)
	if z.kind in ["thunder","quake","sever","anvil","nova"]:
		freeze=8
		shake=12
	sounds.append("heavy" if big else "hit")
	bounds(q)

func resolve():
	# Attacks are queued for both players before damage resolves, allowing trades.
	var pending=[]
	for z in zones.duplicate():
		var enemy=f[1-z.owner]
		z.age+=1
		if z.wait>0:
			z.wait-=1
			continue
		if z.kind=="wolf" and z.age<44 and not z.ult:
			z.v.y=clampf((enemy.pos.y-z.o.y)*.13,-3.8,3.8)
		z.o+=z.v
		z.life-=1
		if z.life<=0 and z.kind not in ["mine","hand","wolf","needle","crescent","nova"]:
			var center=z.o-Vector2(0,83)
			match z.kind:
				"barrage":effect("shrine_slash",center,z.color,z.radius,z.dir,18,z.get("seq",0))
				"sever":effect("shrine_sever",center,z.color,z.radius,z.dir,24,1)
				"follow":effect("cleave_pop",center,z.color,z.radius,z.dir,18,0)
				"cross":effect("dismantle",center,z.color,z.radius,z.dir,16,2)
				"gravity":effect("blue_pull",center,Color("4db8ff"),z.radius,z.dir,22,1 if z.boost else 0)
				"repel":effect("red_blast",center,Color("ff2343"),z.radius,z.dir,22,1 if z.boost else 0)
				"limit":effect("void_burst",center,Color("8ae2ff"),z.radius*.75,z.dir,26,1)
				"chime","spark":effect("hairpin",center,z.color,z.radius,z.dir,20,1 if z.boost else 0)
				"bind":effect("thread_bind",center,z.color,z.radius,z.dir,20,0)
				"anvil":effect("resonance",z.o,z.color,z.radius,z.dir,24,1)
				"talon":effect("nue_bolt",z.o,z.color,176 if z.ult else 148,z.dir,22,1 if z.ult else 0)
				"aftershock":effect("divergent_pop",center,z.color,z.radius,z.dir,18,0)
				"starter":effect("blackflash",center,z.color,152,z.dir,18,1)
				"thunder","quake":effect("blackflash",center,z.color,188,z.dir,22,2 if z.kind=="quake" else 1)
				_:effect("burst",center,z.color,minf(z.radius,180),z.dir,16)
		var dx=abs(enemy.pos.x-z.o.x)
		var dy=abs(enemy.pos.y-z.o.y)
		if dx<=z.radius and dy<=z.depth and enemy.h<145 and enemy.safe<=0 and enemy.state!="fall":
			pending.append(z)
			z.life=0
			if z.kind=="mine":effect("hairpin",z.o-Vector2(0,42),z.color,152,z.dir,20,1)
		if z.life<=0 or z.o.x< -210 or z.o.x>1490:
			zones.erase(z)
	for z in pending:land_hit(z)

func update_unit(i,move,keys):
	var p=f[i]
	var q=f[1-i]
	var col=Color(COLORS[p.id])
	var b=p.buffer
	var held=keys&1
	var dir=1 if q.pos.x>p.pos.x else -1
	p.look=dir
	p.time=maxi(p.time-1,0)
	p.step+=1
	p.showtime=maxi(0,p.showtime-1)
	p.hit_notice=maxi(0,p.hit_notice-1)
	p.power_blink=maxi(0,p.power_blink-1)
	p.buff=maxi(0,p.buff-1)
	p.second=maxi(0,p.second-1)
	if p.second>0 and b&4 and p.id==0 and p.state in ["idle","run","skill1"]:
		p.second=0
		p.buffer=0
		p.enter("reprise",21)
		p.say("黑闪")
		sounds.append("fist")
		return
	if p.state=="reprise" and p.step==4:
		zone(i,"thunder",p.pos+Vector2(p.dir*94,0),Vector2.ZERO,117,72,955,36,9,11)
		effect("blackflash",p.pos+Vector2(p.dir*82,-94),col,186,p.dir,24,1)
	p.safe=maxi(0,p.safe-1)
	p.keep=maxi(0,p.keep-1)
	if p.keep==0 and p.combo==0:p.total=0
	p.laghp=maxf(p.hp,p.laghp-74)
	for l in 4:p.cd[l]=maxi(0,p.cd[l]-1)
	if p.state=="hurt" and b&16 and p.cd[2]<=0 and p.hp>0 and p.power<=0:
		p.hit_notice=42
		p.buffer=0
	if p.state=="hurt" and b&16 and p.cd[2]<=0 and p.hp>0 and p.power>=1:
		p.power-=1
		p.hit_notice=0
		p.power_blink=0
		p.cd[2]=CD[2]
		effect("vanish",p.pos-Vector2(0,48+p.h),col,120,dir)
		p.pos+=(move.normalized() if move.length()>0 else Vector2(-dir,0))*235
		bounds(p)
		if abs(p.pos.x-q.pos.x)<198 and abs(p.pos.y-q.pos.y)<82:
			var prefer=-dir
			if q.pos.x+prefer*242<66 or q.pos.x+prefer*242>1214:prefer=dir
			p.pos.x=q.pos.x+prefer*242
		p.enter("idle",0)
		p.h=0
		p.vz=0
		p.vx=0
		p.safe=28
		p.combo=0
		p.buffer=0
		p.say("脱身  -1")
		sounds.append("dash")
		bounds(p)
		effect("ring",p.pos-Vector2(0,66),col,88)
		return
	if p.state=="hurt":
		p.pos.x+=p.vx
		p.vx*=0.86
		if p.h>0 or p.vz>0:
			p.h=maxf(0,p.h+p.vz)
			p.vz-=.84
			if p.h==0:
				p.vz=0
				effect("dust",p.pos,col,52,p.dir,14,1)
				if p.time<=4 or p.safe>0:
					p.enter("fall",17)
					p.safe=33
		if p.h<=0 and p.time<=0:
			p.enter("idle",0)
			p.combo=0
		bounds(p)
		return
	if p.state=="fall":
		if p.time<=0:
			p.enter("idle",0)
			p.combo=0
			p.safe=19
		return
	if p.time<=0 and p.state not in ["idle","run"]:
		if p.state=="basic" and (held or b&1) and (p.chain<4 or (q.combo>0 and q.safe==0)):
			begin_normal(i,(p.chain+1)%5)
		else:p.enter("idle",0)
	var free=p.state in ["idle","run"]
	var cancel=p.state=="basic" and p.step>=Normals.beat(p)[0]+1 and p.chain<4
	if free or cancel:
		if free:p.dir=dir
		var slot=-1
		if b&8 and p.power>=MAX_METER:slot=2
		elif b&4 and p.id==2 and has_mine(i):
			detonate(i)
			p.buffer=0
		elif b&4 and p.cd[1]==0:slot=1
		elif b&2 and p.cd[0]==0:slot=0
		if slot!=-1:
			p.dir=dir
			p.boost=bool(keys&64) and slot!=2 and p.power>=1
			p.void_cast=p.id==3 and slot==2 and bool(keys&64)
			if slot==2:
				p.power-=MAX_METER
				cut=i
				cut_left=50
				p.safe=24
				p.enter("super",45)
				sounds.append("ultimate")
			else:
				if p.boost:p.power-=1
				p.cd[slot]=CD[slot]
				p.enter("skill"+str(slot),[22,29][slot])
			prepare_skill(p,q,slot)
			p.say("无量空处" if p.void_cast else ("强化 · " if p.boost else "")+MOVES[p.id][slot])
			p.buffer=0
		elif b&32 and p.cd[3]==0:
			p.enter("dash",12)
			p.cd[3]=CD[3]
			p.dash=move.normalized() if move.length()>0 else Vector2(dir,0)
			if absf(p.dash.x)>0.1:p.dir=1 if p.dash.x>0 else -1
			p.safe=7
			effect("dust",p.pos,col,56,p.dir,14,0)
			sounds.append("dash")
			p.buffer=0
		elif free:
			if held or b&1:
				begin_normal(i,0)
			else:
				if move.length()>0:
					p.state="run"
					if absf(move.x)>0.1:p.dir=1 if move.x>0 else -1
					p.pos+=move.limit_length(1.0)*Vector2(SPEED[p.id],3.65)
					p.moved+=1
				else:
					p.state="idle"
					p.dir=dir
	match p.state:
		"dash":
			p.pos+=p.dash*Vector2(15.7,8.4)
			if p.step%2==0:effect("ghost",p.pos,col,p.id,p.dir,10,pose(p,tick))
		"basic":
			var wind=Normals.beat(p)[0]
			if p.step<=wind:
				var part=smoothstep(0.0,float(wind),float(p.step))-smoothstep(0.0,float(wind),float(p.step-1))
				p.pos.x+=p.dir*p.step_distance*part
			if p.step==wind:strike(i)
			# A small recoil keeps bodies readable in the corner. Give the ground back
			# during recovery, never during startup or after an escape.
			if p.step>wind and q.normal_hit and q.state=="hurt" and q.safe==0:
				var room=102 if p.id==0 else 113
				if p.id==3 and p.chain==1:room=87
				var recoil=clampf((room-(q.pos.x-p.pos.x)*p.dir)*.23,0,5)
				p.pos.x-=p.dir*recoil
		"skill0","skill1","super":
			var idx=["skill0","skill1","super"].find(p.state)
			var when=[7,10,12][idx]
			if p.glide>0 and p.step<=when:
				var a=smoothstep(0.0,float(when),float(p.step))
				p.pos.x=p.start_pos.x+p.dir*p.glide*a
				if p.step%2==0:effect("ghost",p.pos,col,p.id,p.dir,8,pose(p,tick))
			if p.step==when:cast(i,idx)
	bounds(p)

func advance(inputs):
	sounds.clear()
	if winner!=-2:return
	for i in 2:
		var p=f[i]
		var key=inputs[i][1]&62
		if key!=0:
			p.buffer=key
			p.life=12
		elif inputs[i][1]&1 and p.buffer==0:
			p.buffer=1
			p.life=7
	if cut_left>0:
		cut_left-=1
		return
	if freeze>0:
		freeze-=1
		return
	tick+=1
	shake=maxi(0,shake-1)
	hit_kick=hit_kick.lerp(Vector2.ZERO,0.28)
	flash_t=maxi(0,flash_t-1)
	impact=maxi(0,impact-1)
	domain_left=maxi(0,domain_left-1)
	for t in fx.duplicate():
		t.t-=1
		if t.t<=0:fx.erase(t)
	if not train:clock-=1
	for i in 2:
		var p=f[i]
		update_unit(i,inputs[i][0],inputs[i][1])
		p.life-=1
		if p.life<=0:p.buffer=0
	var v=f[1].pos-f[0].pos
	if abs(v.x)<64 and abs(v.y)<39 and f[0].state!="dash" and f[1].state!="dash":
		var diff=(64-abs(v.x))*.5*(1 if v.x>=0 else -1)
		f[0].pos.x-=diff
		f[1].pos.x+=diff
		for p in f:bounds(p)
	resolve()
	if train:
		for p in f:
			if unlimited and p==f[0]:p.power=MAX_METER
			for j in 4:p.cd[j]=mini(55,p.cd[j])
			if (p.keep==0 and p.combo==0) or p.hp==0:p.hp=HEALTH
	elif f[0].hp==0 or f[1].hp==0 or clock==0:
		winner=0 if f[0].hp>f[1].hp else 1 if f[1].hp>f[0].hp else -1
		if ult_finish<0:sounds.append("finish")

# Each sheet contains 12 deliberately different poses (0-11 hero, 12-23 extra, 24-31 run, 32-35 victory).
# Footwork, hit reactions, and per-skill choreography are timed to 60 Hz steps.
const RUN_SEQ=[
	[24,25,26,31,29,27],
	[24,25,26,31,29,27],
	[24,25,26,27,28,29,30,31],
	[24,25,26,27],
	[24,25,26,27,28,29,30,31]]
func pose(p,_t):
	match p.state:
		"run":
			var rs=RUN_SEQ[p.id]
			var rate=5.0 if rs.size()==4 else 4.2
			return rs[int(p.moved/rate)%rs.size()]
		"dash":return [26,27,27,25][mini(3,int(p.step/3.0))]
		"hurt":
			if p.h>8 or p.vz>5:return 10
			if p.last_combo%2==0:return 22
			return 10 if p.step<7 else 23
		"fall":return 11
		"reprise":
			if p.step<2:return 18
			if p.step<4:return 4
			if p.step<12:return 21
			if p.step<17:return 19
			return 1
		"basic":return Normals.pose(p)
		"skill0","skill1","super":
			var slot=["skill0","skill1","super"].find(p.state)
			var start=[7,10,12][slot]
			var seq=SKILL_SEQ[p.id][slot]
			if p.step<start-3:return seq[0]
			if p.step<start:return seq[1]
			if p.state=="super":
				if p.id==0:
					var rel=p.step-start
					var beat_idx=mini(3,int(rel/12))
					var in_beat=rel%12
					if beat_idx==3:
						if in_beat<2:return 18
						return 21 if in_beat<9 else 19
					if in_beat<2:return [4,18,4][beat_idx]
					if in_beat<9:return [6,8,7][beat_idx]
					return [19,4,18][beat_idx]
				if p.id==1:
					if p.step<start+13:return 21
					if p.time<=5:return 1
					return 8 if p.step<start+31 else 9
				if p.id==2:
					if p.step<start+10:return 8
					if p.step<start+18:return 21
					if p.step<start+29:return 6
					return 18 if p.time>5 else 1
				if p.id==3:
					if p.void_cast:return 16 if p.time<=5 else 8
					if p.step<start+12:return 9
					if p.step<start+26:return 20
					return 16
				if p.id==4:
					if p.time<=5:return 1
					return 21 if p.time<=14 else 8
			if p.time<=4:return seq[4]
			if p.time<=9:return seq[3]
			return seq[2]
	return 0

