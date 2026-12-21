extends SceneTree
const Duel=preload("res://duel.gd")
const Normals=preload("res://normals.gd")
var g=Duel.new()
var count=0
var failed=0
func verify(ok,why):
	count+=1
	if not ok:
		failed+=1
		if failed<8:push_error(why)

func combo(i,h,gap,edge,dodge):
	g.reset(h,h)
	var p=g.f[i]
	var q=g.f[1-i]
	q.pos.x=(1214 if i==0 else 66) if edge else 642
	p.pos.x=q.pos.x-p.dir*gap
	q.pos.y+=42
	q.power=0 if dodge==1 else 2
	var first=-1
	var opened=false
	var prior=0
	var beats=[]
	var total=[]
	var saw_credit=false
	var protected=false
	for t in 359:
		var inputs=[[Vector2.ZERO,0],[Vector2.ZERO,0]]
		inputs[i][1]=1
		if first!=-1:
			inputs[1-i]=[Vector2(-1 if i==1 else 1,1),[32,16,1,2,4][dodge]]
		g.advance(inputs)
		if q.combo>prior:
			if first<0:first=t
			beats.append(t)
			total.append(q.total)
		prior=q.combo
		saw_credit=saw_credit or p.power!=2 or q.power!=(0 if dodge==1 else 2)
		if q.combo==10:
			protected=q.safe>0
			break
		if first!=-1 and (q.state!="hurt" or q.safe>0):
			opened=true
			break
	var desc="side %d hero %d gap %d edge %s attempt %d hits %s"%[i,h,gap,edge,dodge,str(beats)]
	verify(not opened and protected and beats.size()==10,desc)
	verify(not saw_credit and q.cd[2]==0,"meter "+desc)
	if gap==95 and not edge and i==0 and dodge==0:
		print(Duel.NAMES[h]," hits=",beats," dmg=",total)
		if beats.size()>4:verify(beats[4]>90 and total[4]<1950,desc)
	if protected:
		for t in 60:
			var inp=[[Vector2.ZERO,0],[Vector2.ZERO,0]]
			inp[i][1]=1
			inp[1-i][0]=Vector2.UP
			g.advance(inp)
		verify(q.combo==0 and q.pos.y<515,"no recovery "+desc)

func escape_case(i,h,edge,hit):
	g.reset(h,h)
	var p=g.f[i]
	var q=g.f[1-i]
	q.pos.x=(1214 if i==0 else 66) if edge else 640
	p.pos.x=q.pos.x-p.dir*86
	q.power=1
	var freed=false
	var next=0
	var old_hp=0
	for t in 317:
		var inp=[[Vector2.ZERO,0],[Vector2.ZERO,0]]
		inp[i][1]=1
		if q.combo==hit and not freed:inp[1-i]=[Vector2(p.dir,0),16]
		g.advance(inp)
		if q.cd[2]>0 and not freed:
			freed=true
			old_hp=q.hp
			verify(q.power==0 and q.combo==0 and q.safe>0 and absf(q.pos.x-p.pos.x)>=198,"escape landing")
		if freed:
			next+=1
			if next==40:break
	verify(freed and q.hp==old_hp and q.power==0 and p.power==2,"escape cost/re-capture "+str([i,h,edge,hit]))

func _initialize():
	for h in 5:
		var max_range=Normals.SETS[h][0][2]+Normals.SETS[h][0][3]
		for i in 2:
			for edge in [false,true]:
				for gap in [68,95,max_range]:
					for key in 5:combo(i,h,gap,edge,key)
				for hit in [1,4,5,8]:escape_case(i,h,edge,hit)
	print("HOLD ",count-failed," / ",count)
	quit(1 if failed else 0)
