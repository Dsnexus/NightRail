extends SceneTree
var app
func _initialize():
	run.call_deferred()
func snap(n):
	app.queue_redraw()
	await process_frame
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	print("snap ",n," ",image.get_size()," ",image.save_png(ProjectSettings.globalize_path("res://../qa/"+n+".png")))
func run():
	app=load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_physics_process(false)
	app.frame=66
	app.layout=0
	app.mode=0
	app.pads=[-1,-1]
	await snap("choose")
	app.help=true
	await snap("help")
	app.help=false
	app.start_round()
	app.screen="fight"
	app.game.tick=200
	await snap("city")
	app.game.f[0].pos.x=546
	app.game.f[1].pos.x=666
	for i in 101:app.game.advance([[Vector2.ZERO,1],[Vector2.ZERO,0]])
	await snap("attack")
	app.stage=1
	app.picked=[1,2]
	app.start_round()
	app.screen="fight"
	app.game.tick=1500
	app.game.f[0].power=4
	for i in 21:app.game.advance([[Vector2.ZERO,8],[Vector2.ZERO,0]])
	await snap("super")
	for i in 61:app.game.advance([[Vector2.ZERO,0],[Vector2.ZERO,0]])
	await snap("sun")
	app.paused=true
	await snap("pause")
	app.paused=false
	app.stage=0
	for k in 5:
		app.picked=[k,(k+1)%5]
		for z in 3:
			app.start_round()
			app.screen="fight"
			app.game.tick=171
			app.game.f[0].power=4
			app.game.f[0].pos.x=516 if k!=0 else 574
			app.game.f[1].pos.x=844 if k!=0 else 710
			var frames=[[10,13,93],[21,23,91],[18,29,82],[20,17,81],[21,15,104]][k][z]
			for step in frames:
				app.game.advance([[Vector2.ZERO,2<<z if step==0 else 0],[Vector2.ZERO,0]])
			await snap("play%d-%d"%[k,z])
	app.music.stop()
	for player in app.channels:player.stop()
	await create_timer(.25).timeout
	quit()
