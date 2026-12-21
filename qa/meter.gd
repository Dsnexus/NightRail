extends SceneTree
const Duel=preload("res://duel.gd")
var g=Duel.new()
var fails=0
var count=0
func test(val,label):
	count+=1
	if not val:
		fails+=1
		push_error(label)
func step(i,k):
	var keys=[[Vector2.ZERO,0],[Vector2.ZERO,0]]
	keys[i][1]=k
	g.advance(keys)
func _initialize():
	for i in 2:
		for h in 5:
			for k in [1,2,4,8]:
				g.reset(h,h)
				var p=g.f[i]
				var q=g.f[1-i]
				p.pos.x=q.pos.x-88*p.dir
				p.power=4 if k==8 else 2
				q.power=2
				var ok=true
				for t in 198:
					step(i,k if t==0 else 0)
					if q.power!=2:ok=false
				var tag="%s %s %s"%[i,h,k]
				test(ok and q.hp<10000,"defense "+tag)
				test((p.power=={1:2,2:3,4:3,8:0}[k]),"offense "+tag)
				if k==8 and h==4:test(q.last_combo==5,"five cuts")
				if k==8 and h==0:test(q.last_combo==4,"four strikes")
				if k==2 and h==0:test(q.last_combo==2,"delayed jab")
	g.reset(3,4)
	g.f[0].power=4
	for t in 97:step(0,72 if t==0 else 0)
	test(g.f[0].void_cast and g.f[0].power==0 and g.f[1].time>60 and g.f[1].power==2,"domain")
	g.reset(0,3)
	g.f[0].pos.x=795
	for t in 49:step(0,4 if t in [0,21] else 0)
	test(g.f[1].last_combo==2 and g.f[0].power==3 and g.f[1].power==2,"black flash")
	g.reset(2,0)
	for t in 41:step(0,2 if t==0 else 0)
	test(g.f[0].buff>0,"mark applied")
	for t in 55:step(0,4 if t==0 else 0)
	test(g.f[0].buff==0 and g.f[1].hp<7900 and g.f[0].power==4 and g.f[1].power==2,"mark consumed")
	g.reset(1,3)
	for t in 63:step(0,2 if t==0 else 0)
	test(g.f[0].buff>0,"wolf")
	for t in 24:step(0,4 if t==0 else 0)
	test(g.f[0].buff==0 and g.f[1].hp<7900 and g.f[0].power==4 and g.f[1].power==2,"Nue")
	g.reset(0,3)
	for t in 60:step(0,2 if t==0 else 0)
	test(g.f[0].power==2 and g.f[1].power==2,"whiff")
	g.reset(2,4)
	test(g.f[0].power==2 and g.f[1].power==2,"opening")
	for t in 40:step(0,4 if t==0 else 0)
	test(g.has_mine(0) and g.f[0].power==2,"plant is free, no meter")
	g.f[1].pos.x=537
	step(0,4)
	test(g.f[0].power==3 and g.f[1].power==2,"manual mine")
	g.reset(2,4)
	for t in 40:step(0,4 if t==0 else 0)
	g.f[1].pos.x=604
	for t in 61:step(0,2 if t==0 else 0)
	test(g.f[1].last_combo==2 and g.f[0].power==4 and g.f[1].power==2,"two delayed casts, two credits")
	g.reset(4,0)
	for t in 90:step(0,66 if t==0 else 0)
	test(g.f[0].power==2 and g.f[1].last_combo==2,"boost and dual cut credit")
	g.reset(4,0)
	g.f[0].power=4
	for t in 90:step(0,2 if t==0 else 0)
	test(g.f[0].power==4,"no overflow")
	g.reset(3,2)
	step(0,16)
	test(g.f[0].power==2 and g.f[0].cd[2]==0,"no spend without hurt")
	g.f[1].pos.x=463
	g.f[0].cd[2]=46
	for t in 16:step(1,1)
	step(0,16)
	test(g.f[0].power==2 and g.f[0].state=="hurt","no spend on cooldown")
	print("METER AND MOVES ",count-fails," / ",count)
	quit(1 if fails else 0)
