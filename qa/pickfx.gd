extends SceneTree
# 选人界面 · 五人入场特效三阶段渲染
var app
var errors=0

func _initialize():
	run.call_deferred()

func snap(n):
	app.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	if img==null:
		push_error("no image "+n);errors+=1;return
	var path=ProjectSettings.globalize_path("res://../qa/"+n+".png")
	var ok=img.save_png(path)
	print("snap ",n," ",img.get_size()," ",ok)
	if not ok:errors+=1

func run():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_physics_process(false)
	app.layout=0
	app.mode=0
	app.pads=[-1,-1]
	app.screen="choose"
	app.paused=false
	app.help=false
	app.vol=2
	var phases=[10,16,25,52]
	for k in 5:
		app.picked=[k,k]
		app.pick_fx=[{"t":0,"id":k},{"t":0,"id":k}]
		for z in 3:
			var want=phases[z]
			var guard=0
			while app.pick_fx[0].t<want and guard<400:
				app._physics_process(1.0/60.0)
				guard+=1
			await snap("fx%d-%d"%[k,z])
	app.music.stop()
	for player in app.channels:player.stop()
	await create_timer(.2).timeout
	print("FX RENDER ERRORS ",errors)
	quit(1 if errors else 0)
