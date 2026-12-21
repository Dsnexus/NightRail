extends SceneTree
const Duel=preload("res://duel.gd")
var game=Duel.new()
var checks=0
var failures=0
func check(test,label):
	checks+=1
	if not test:
		push_error("FAIL "+label)
		failures+=1
func pair(a=0,b=0):
	game.advance([[Vector2.ZERO,a],[Vector2.ZERO,b]])
func _initialize():
	for i in 5:
		for j in 3:
			game.reset(i,0)
			game.f[0].pos.x=800
			game.f[0].power=4
			pair(2<<j)
			for t in 125:pair()
			print("Move ",i,".",j," deals ",10000-game.f[1].hp)
			check(game.f[1].hp<10000,"move %s: %s"%[i,j])
	game.reset(0,2)
	game.f[0].pos.x=817
	for t in 115:pair(1)
	print("chain ",game.f[1].combo," / ",game.f[1].total)
	check(game.f[1].combo>=5,"5 hits")
	game.reset(1,2)
	game.f[0].pos.x=815
	for t in 11:pair(1)
	pair(0,16)
	for t in 8:pair()
	check(game.f[1].safe>0 and game.f[1].cd[2]>0 and game.f[1].combo==0,"escape")
	game.reset(1,3)
	pair(32)
	for t in 13:pair()
	check(game.f[0].pos.x>520 and game.f[0].cd[3]>0,"dash")
	game.reset(3,4)
	pair(2|64)
	check(game.f[0].boost and game.f[0].power==1 and game.f[0].cd[0]>0,"power")
	game.reset(3,4)
	game.clock=1
	pair()
	check(game.winner==-1,"draw")
	game.reset(3,4,true)
	for t in 6000:pair(1)
	check(game.winner==-2 and game.clock==5400,"training")
	for a in 5:
		for b in 5:
			game.reset(a,b)
			game.brain.seed=a*15+b
			for t in 9000:
				var ai=game.ai_input()
				game.advance([[Vector2.RIGHT,1 if t%240!=0 else 2],ai])
				if game.winner!=-2:break
			check(game.winner!=-2 and game.f[0].hp<10000,"match %s %s"%[a,b])
	print("PASS COUNT ",checks-failures," / ",checks)
	quit(1 if failures else 0)
