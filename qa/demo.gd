extends SceneTree
var app
var section=-1
var age=0
var note=Node2D.new()
func caption():
	if section<0:return
	var titles=["虎杖悠仁   /   贴身拳膝","伏黑惠   /   影袭扫腿","钉崎野蔷薇   /   钉锤交替","五条悟   /   牵引掌击","两面宿傩   /   交错斩击","技能回能   /   受击脱身"]
	var lines=["按住 J 连打两轮，普攻不回咒力","扫腿后接玉犬追咬，鵺从空中俯冲","飞钉接横锤，最后一击重砸","指击牵引，侧踢后推开对手","左右斜切，低身突进后十字收尾","1P 按 U 接普攻，径庭拳两段只回一格"]
	var hint=lines[section]
	if section==0 and app.game.f[1].last_combo==10:hint="十段连击触发保护，对手可以起身"
	if section==5 and age>=76:hint="2P 按 → 和小键盘 3 脱身，消耗一格"
	var col=Color("ffcf56")
	note.draw_rect(Rect2(400,549,480,72),Color("0a0c20ef"))
	note.draw_rect(Rect2(400,549,4,72),col)
	note.draw_string(app.font,Vector2(410,578),titles[section],HORIZONTAL_ALIGNMENT_CENTER,460,21,col)
	note.draw_string(app.font,Vector2(410,606),hint,HORIZONTAL_ALIGNMENT_CENTER,460,18,Color.WHITE)
# Each input is simulated and rendered at 60 fps. All clips use normal meter.
func _initialize():setup.call_deferred()
func present():
	app.frame+=1
	app.queue_redraw()
	note.queue_redraw()
	await process_frame
func setup():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_physics_process(false)
	root.add_child(note)
	note.draw.connect(caption)
	app.frame=65
	app.layout=0
	app.mode=0
	app.pads=[-1,-1]
	app.vol=0
	app.music.volume_db=-13
	app.stage=0
	for t in 88:await present()
	for seq in 6:
		section=seq
		var a=seq%5
		var b=[4,0,1,2,3,4][seq]
		app.picked=[a,b]
		app.game.reset(a,b)
		app.screen="fight"
		app.game.tick=200
		var p=app.game.f[0]
		var q=app.game.f[1]
		p.pos.x=415 if seq==5 else 452
		q.pos.x=696
		var frames=[310,187,189,189,186,208][seq]
		var stop=[242,133,138,139,134,185][seq]
		var close=[105,120,167,145,128,310][seq]
		var attack=false
		var escape_at=-1
		var peak=0
		for t in frames:
			age=t
			var keys=0
			var move=Vector2.ZERO
			var reply=0
			if seq<5:
				if t>=9 and q.pos.x-p.pos.x<=close:attack=true
				if not attack and t>=9:move=Vector2.RIGHT
				if attack and t<stop:keys=1
			else:
				if t==16:keys=2
				if t>=39 and escape_at==-1:keys=1
				if q.combo>=4 and escape_at==-1:escape_at=t+7
				if t==escape_at:reply=16
			var dodge=Vector2.RIGHT if reply else Vector2.ZERO
			if seq==5 and t>=110 and t<128:dodge=Vector2.UP
			if seq==5 and t>=132 and t<158:dodge=Vector2.LEFT
			app.game.advance([[move,keys],[dodge,reply]])
			for key in app.game.sounds:app.sfx(key)
			peak=maxi(peak,q.combo)
			if seq==5 and t>=frames-32:app.music.volume_db-=.85
			await present()
		print("clip ",seq," hits ",peak," damage ",10000-q.hp," energy ",p.power," vs ",q.power," escape ",escape_at)
	app.music.stop()
	for player in app.channels:player.stop()
	quit()
