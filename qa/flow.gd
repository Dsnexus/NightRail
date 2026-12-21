extends SceneTree

var app
var count=0
var errors=0
func _initialize():run.call_deferred()
func verify(b,n):
	count+=1
	if not b:
		push_error(n)
		errors+=1
func press(code):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	app._input(e)
func next(n):
	for t in n:app._physics_process(1.0/60.0)
func run():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_physics_process(false)
	app.layout=1
	app.mode=0
	app.pads=[-1,-1]
	press(KEY_D)
	press(KEY_LEFT)
	verify(app.picked==[1,3],"select")
	press(KEY_W)
	verify(app.stage==1,"stage")
	press(KEY_F1)
	app.do_action("reset_keys")
	app.capture=0
	press(KEY_J)
	verify(app.binds[1][0][0]==KEY_J and app.binds[1][1][0]==KEY_F,"swap")
	app.capture=3
	press(KEY_W)
	verify(app.capture==3 and app.binds[1][0][3]!=KEY_W,"reserved")
	press(KEY_B)
	app.binds[1][0][3]=KEY_O
	app.read_options()
	verify(app.binds[1][0][3]==KEY_B,"saved")
	app.do_action("reset_keys")
	press(KEY_ESCAPE)
	press(KEY_ENTER)
	next(99)
	verify(app.screen=="fight","start")
	press(KEY_R)
	press(KEY_I)
	next(13)
	verify(app.game.f[0].cd[0]>0 and app.game.f[1].cd[0]>0,"both")
	press(KEY_ESCAPE)
	var tick=app.game.tick
	next(20)
	verify(app.paused and app.game.tick==tick,"paused")
	press(KEY_ESCAPE)
	press(KEY_BACKSPACE)
	next(100)
	verify(app.game.f[0].hp==10000 and app.screen=="fight","restart")
	for r in 2:
		app.game.f[1].hp=1
		app.game.f[0].pos.x=835
		press(KEY_F)
		next(13)
		verify(app.screen=="end","round")
		next(205)
	verify(app.screen=="over" and app.scores==[2,0],"win")
	press(KEY_TAB)
	verify(app.screen=="choose","menu")
	press(KEY_S)
	press(KEY_ENTER)
	next(880)
	verify(app.game.f[0].hp<10000 or app.scores[1]>0,"cpu")
	press(KEY_TAB)
	press(KEY_S)
	press(KEY_ENTER)
	next(90)
	verify(app.game.train and not app.game.unlimited and app.game.f[0].power==2 and app.game.f[1].power==2,"train")
	press(KEY_F2)
	next(3)
	verify(app.game.unlimited and app.game.f[0].power==4,"training meter mode")
	press(KEY_F2)
	verify(not app.game.unlimited and app.game.f[0].power==2,"return to normal")
	press(KEY_TAB)
	press(KEY_S)
	press(KEY_F4)
	app.do_action("reset_keys")
	press(KEY_ENTER)
	next(99)
	press(KEY_KP_4)
	press(KEY_U)
	next(10)
	verify(app.game.f[1].cd[0]>0 and app.game.f[0].cd[0]>0,"keypad")
	verify(app.binds[0][0]==[KEY_J,KEY_U,KEY_I,KEY_O,KEY_L,KEY_K,KEY_SPACE],"Player 1")
	verify(app.binds[0][1]==[KEY_KP_1,KEY_KP_4,KEY_KP_5,KEY_KP_6,KEY_KP_3,KEY_KP_2,KEY_KP_0],"Player 2")
	var g=app.game
	g.reset(0,4)
	g.f[0].pos.x=828
	for i in 50:g.advance([[Vector2.ZERO,1 if i==0 else 0],[Vector2.ZERO,0]])
	verify(g.f[1].combo==0 and g.f[1].last_combo==1,"after hit")
	for i in 8:g.advance([[Vector2.ZERO,1 if i==0 else 0],[Vector2.ZERO,0]])
	verify(g.f[1].total==310 and g.f[1].hp==9380,"true combo damage")
	g.reset(2,1)
	for i in 35:g.advance([[Vector2.ZERO,4 if i==0 else 0],[Vector2.ZERO,0]])
	verify(g.has_mine(0),"placed")
	g.f[1].pos=Vector2(607,515)
	g.advance([[Vector2.ZERO,4],[Vector2.ZERO,0]])
	verify(not g.has_mine(0) and g.f[1].hp<10000,"detonation")
	g.reset(0,4)
	g.f[0].pos=Vector2(850,438)
	g.f[1].pos.y=560
	for i in 8:g.advance([[Vector2.ZERO,1],[Vector2.ZERO,0]])
	verify(g.f[1].hp==10000,"lane")
	print("FLOW CHECKS ",count-errors," / ",count)
	quit(1 if errors else 0)
