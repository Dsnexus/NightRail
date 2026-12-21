extends Node2D
const Duel = preload("res://duel.gd")
const Normals=preload("res://normals.gd")
const ROSTER=preload("res://art/roster.png")
const ARTS=preload("res://art/arts.png")
const CAST=[preload("res://art/hero0.png"),preload("res://art/hero1.png"),preload("res://art/hero2.png"),preload("res://art/hero3.png"),preload("res://art/hero4.png")]
const BG = [preload("res://art/torii.png"),preload("res://art/rail.png"),preload("res://art/shrine.png")]
const SIDE = [Color("58edff"),Color("ff6096")]
const GOLD = Color("ffcf56")
const INK = Color("0c0d23")
const LIGHT = Color("f6f6ff")
const DIM = Color("b4bedf")
const MAPS = ["雨夜神门","月台夜线","暮色山门"]
const MODES = ["同机双人","挑战电脑","自由训练"]
const PAD_KEYS = [JOY_BUTTON_X,JOY_BUTTON_Y,JOY_BUTTON_B,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_A]
const PAD_LABEL = ["X","Y","B","RB","LB","A","LT"]
const BINDINGS = [
	[[KEY_J,KEY_U,KEY_I,KEY_O,KEY_L,KEY_K,KEY_SPACE],[KEY_KP_1,KEY_KP_4,KEY_KP_5,KEY_KP_6,KEY_KP_3,KEY_KP_2,KEY_KP_0]],
	[[KEY_F,KEY_R,KEY_T,KEY_Y,KEY_H,KEY_G,KEY_SPACE],[KEY_J,KEY_I,KEY_O,KEY_P,KEY_L,KEY_K,KEY_SLASH]]]
const LABELS = [
	[["J","U","I","O","L","K","空格"],["N1","N4","N5","N6","N3","N2","N0"]],
	[["F","R","T","Y","H","G","空格"],["J","I","O","P","L","K","/"]]]
const ACT = ["普攻","技一","技二","奥义","脱身","冲刺","强化"]
const DIRKEYS = [[KEY_A,KEY_D,KEY_W,KEY_S],[KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]]
const ULT_QUOTES = [
	"「这一下，把全部咒力都轰进去！」",
	"「沉入影底吧——嵌合暗翳庭。」",
	"「钉死了，这一击直穿要害！」",
	"「顺转与反转相撞，化为虚无吧。」",
	"「跪下吧，连骨灰都不会剩下。」"]
const ULT_VOID_QUOTE = "「在无尽的知觉里，什么都做不到哦。」"
const ULT_SUBS = ["黑闪四连 · 终焉","嵌合暗翳庭 · 影噬","共鸣 · 贯心","虚式·茈 · 湮灭","伏魔御厨子 · 伏诛"]
const WIN_QUOTES = [
	"「好嘞！赢下来了，下一场也放马过来吧！」",
	"「结束了。……影法术，收回。」",
	"「哼，就这点本事还想赢本小姐？」",
	"「哎呀呀，没办法，毕竟我可是最强的嘛。」",
	"「就这种程度？真是无聊透顶的余兴。」"]
var game=Duel.new()
var font=SystemFont.new()
var ink_font=SystemFont.new()
var display_font=SystemFont.new()
var music=AudioStreamPlayer.new()
var bank={}
var channels=[]
var chan=0
var picked=[0,4]
var stage=0
var mode=0
var layout=0
var binds=BINDINGS.duplicate(true)
var labels=LABELS.duplicate(true)
var capture=-1
var notice=""
var notice_time=0
const PREFS="user://night_rail_v2.cfg"
var vol=0
var frame=0
var screen="choose"
var help=false
var paused=false
var scores=[0,0]
var count=0
var round_no=1
var edge=[0,0]
var pads=[-1,-1]

var hover=Vector2(-1,-1)
var buttons=[]

var menu_focus=0
var ult_fin_t=0
var win_t=0
var pick_fx=[{"t":0,"id":0},{"t":8,"id":4}]
var cam=Vector2.ZERO
var vis=[]

func reset_visuals():
	vis=[]
	for i in 2:
		var p=game.f[i] if game.f.size()>i else null
		vis.append({
			"id":p.id if p else -1,"tick":-1,
			"prev_state":"idle","prev_pose":0,"prev_dir":1-2*i,"prev_h":0.0,
			"prev_pos":p.pos if p else Vector2.ZERO,
			"lean":0.0,"sx":1.0,"sy":1.0,
			"settle_t":0,"turn_t":0,"land_t":0,"hit_t":0,
			"echo_t":0,"echo_pose":0,"echo_pos":Vector2.ZERO,"echo_dir":1,"echo_lean":0.0,
			"step_dust":[]
		})

func _ready():
	font.font_names=PackedStringArray(["Microsoft YaHei UI","Microsoft YaHei","SimHei","Noto Sans CJK SC","PingFang SC","Arial"])
	font.font_weight=700
	ink_font.font_names=PackedStringArray(["KaiTi","STKaiti","Microsoft YaHei","SimHei"])
	ink_font.font_weight=800
	var mat=ShaderMaterial.new()
	mat.shader=load("res://effects.gdshader")
	material=mat
	display_font.font_names=PackedStringArray(["Bahnschrift","Arial Black","Arial"])
	display_font.font_weight=800
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	for key in ["select","start","bell","dash","hit","heavy","swing","special","ultimate","finish","fist","wings","bellmetal","space","steel"]:
		bank[key]=load("res://sound/"+key+".wav")
	for i in 12:
		var player=AudioStreamPlayer.new()
		add_child(player)
		player.volume_db=-8
		channels.append(player)
	add_child(music)
	music.stream=preload("res://sound/night.wav")
	music.volume_db=-16
	music.finished.connect(music.play)
	if DisplayServer.get_name()!="headless":music.play()
	read_options()
	refresh_pads()
	Input.joy_connection_changed.connect(func(_device,_connected): refresh_pads())
	game.reset(picked[0],picked[1])
	reset_visuals()
	queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and screen=="fight" and not help:
		paused=true
		edge=[0,0]

func refresh_pads():
	var ids=Input.get_connected_joypads()
	pads=[-1,-1]
	if ids.size()>=2:pads=[ids[0],ids[1]]
	elif ids.size()==1:pads[1 if mode==0 else 0]=ids[0]


func sfx(key,db_off=0.0):
	if vol==2 or DisplayServer.get_name()=="headless":return
	var ch=channels[chan]
	ch.stream=bank[key]
	ch.volume_db=-8.0+db_off
	if key in ["hit","heavy","swing","fist","steel","bellmetal","wings","space","dash"]:
		ch.pitch_scale=randf_range(0.94,1.07)
	else:
		ch.pitch_scale=1.0
	ch.play()
	chan=(chan+1)%channels.size()

func trigger_pick_fx(side,hero_id):
	pick_fx[side]={"t":0,"id":hero_id}

func bind_text(i):
	return PAD_LABEL if pads[i]!=-1 else labels[layout][i]

func seat(i):
	if i==1 and mode!=0:return ["2P","CPU","木桩"][mode]
	return ["1P","2P"][i]

func device(i):
	if i==1 and mode!=0:return "自动对战" if mode==1 else "静止木桩"
	if pads[i]!=-1:return "手柄 "+str(pads[i]+1)
	return "WASD" if i==0 else ("方向键 + 小键盘" if layout==0 else "方向键")

func start_round():
	screen="count"
	menu_focus=0
	ult_fin_t=0
	win_t=0
	paused=false
	help=false
	count=98 if mode!=2 else 30
	game.reset(picked[0],picked[1],mode==2)
	reset_visuals()
	edge=[0,0]
	sfx("start")

func do_action(key):
	if key=="audio":
		vol=(vol+1)%3
		music.volume_db=-16 if vol==0 else -80
		save_options()
		sfx("select")
		return
	if key=="layout":
		layout=1-layout
		capture=-1
		save_options()
		sfx("select")
		return
	if key=="help":
		help=not help
		capture=-1
		sfx("select")
		return
	if key=="reset_keys":
		binds[layout]=BINDINGS[layout].duplicate(true)
		labels[layout]=LABELS[layout].duplicate(true)
		capture=-1
		save_options()
		sfx("select")
		return
	if key=="menu":
		help=false
		paused=false
		ult_fin_t=0
		win_t=0
		pick_fx=[{"t":0,"id":picked[0]},{"t":8,"id":picked[1]}]
		screen="choose"
		sfx("select")
		return
	if key=="back":
		capture=-1
		if help:help=false
		elif screen in ["fight","count"]:paused=not paused
		elif screen=="over":screen="choose"
		elif screen=="choose":help=true
		menu_focus=0
		edge=[0,0]
		sfx("select")
		return
	if key=="restart":
		scores=[0,0]
		round_no=1
		start_round()
		return
	if help:return
	if key=="go":
		if screen=="ult_fin":
			if ult_fin_t<165:ult_fin_t=1
			return
		if paused:
			if menu_focus==1:do_action("restart")
			elif menu_focus==2:do_action("menu")
			else:paused=false
		elif screen in ["choose","over"]:do_action("restart")
		return
	if paused or screen=="over":return
	if screen=="choose":
		match key:
			"mode":mode=(mode+1)%3;refresh_pads()
			"stage":stage=(stage+1)%MAPS.size()
			"p0+":picked[0]=(picked[0]+1)%5;trigger_pick_fx(0,picked[0])
			"p0-":picked[0]=(picked[0]+4)%5;trigger_pick_fx(0,picked[0])
			"p1+":picked[1]=(picked[1]+1)%5;trigger_pick_fx(1,picked[1])
			"p1-":picked[1]=(picked[1]+4)%5;trigger_pick_fx(1,picked[1])
		sfx("select")

func _input(ev):
	if ev is InputEventMouseMotion:
		hover=ev.position
	elif ev is InputEventMouseButton and ev.pressed:
		for button in buttons:
			if button[0].has_point(ev.position):
				var cmd=button[1]
				if cmd is int:
					if cmd>=10:
						capture=cmd-10
						notice_time=0
					else:
						var side_i=1 if ev.button_index==MOUSE_BUTTON_RIGHT else 0
						picked[side_i]=cmd
						trigger_pick_fx(side_i,cmd)
					sfx("select")
				else:do_action(cmd)
				break
	elif ev is InputEventJoypadButton and ev.pressed:
		var i=pads.find(ev.device)
		if i==-1:return
		var b=ev.button_index
		if b==JOY_BUTTON_START:
			if screen=="ult_fin" and ult_fin_t<165:ult_fin_t=1
			elif screen in ["choose","over"] and not help:do_action("go")
			else:do_action("back")
		elif screen=="ult_fin":
			if b==JOY_BUTTON_A and ult_fin_t<165:ult_fin_t=1
		elif screen=="choose" or paused or help or screen=="over":
			match b:
				JOY_BUTTON_A:
					if help:do_action("back")
					else:do_action("go")
				JOY_BUTTON_B:do_action("back")
				JOY_BUTTON_DPAD_LEFT:do_action("p%d-"%i)
				JOY_BUTTON_DPAD_RIGHT:do_action("p%d+"%i)
				JOY_BUTTON_DPAD_UP:menu_focus=(menu_focus+2)%3
				JOY_BUTTON_DPAD_DOWN:menu_focus=(menu_focus+1)%3
				JOY_BUTTON_X:do_action("mode")
				JOY_BUTTON_Y:do_action("stage")
				JOY_BUTTON_BACK:do_action("help")
				JOY_BUTTON_RIGHT_SHOULDER:do_action("p1+")
		elif screen=="fight":
			var k=PAD_KEYS.find(b)
			if k>=0:edge[i]|=(1<<k)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		var key=ev.keycode
		if help and capture!=-1:
			assign_key(key)
			return
		match key:
			KEY_F1:do_action("help")
			KEY_F4:do_action("layout")
			KEY_F2:
				if screen=="fight" and mode==2 and not help:
					game.unlimited=not game.unlimited
					game.f[0].power=4 if game.unlimited else 2
					sfx("select")
			KEY_M:do_action("audio")
			KEY_ESCAPE:do_action("back")
			KEY_F11:
				var win=get_window()
				win.mode=Window.MODE_WINDOWED if win.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			KEY_ENTER,KEY_KP_ENTER:
				if help:do_action("back")
				else:do_action("go")
			KEY_TAB:
				if screen!="choose":do_action("menu")
			KEY_BACKSPACE:
				if screen!="choose" and not help:do_action("restart")
			_:
				if help:return
				if screen=="ult_fin":
					if key==KEY_SPACE and ult_fin_t<165:ult_fin_t=1
					return
				if paused:
					if key in [KEY_W,KEY_UP]:menu_focus=(menu_focus+2)%3
					if key in [KEY_S,KEY_DOWN]:menu_focus=(menu_focus+1)%3
				elif screen=="choose":
					match key:
						KEY_D:do_action("p0+")
						KEY_A:do_action("p0-")
						KEY_RIGHT:do_action("p1+")
						KEY_LEFT:do_action("p1-")
						KEY_S,KEY_DOWN:do_action("mode")
						KEY_W,KEY_UP:do_action("stage")
				elif screen=="fight":
					for i in 2:
						var index=binds[layout][i].find(key)
						if index>=0:edge[i]|=(1<<index)

func read_player(i):
	var k=DIRKEYS[i]
	var v=Vector2(int(Input.is_key_pressed(k[1]))-int(Input.is_key_pressed(k[0])),int(Input.is_key_pressed(k[3]))-int(Input.is_key_pressed(k[2])))
	var keys=edge[i]
	edge[i]=0
	var b=binds[layout][i]
	if Input.is_key_pressed(b[0]):keys|=1
	if Input.is_key_pressed(b[6]):keys|=64
	var id=pads[i]
	if id!=-1:
		var stick=Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y))
		if stick.length()>.24:v=stick
		var hat=Vector2(int(Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_RIGHT))-int(Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_LEFT)),int(Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_DOWN))-int(Input.is_joy_button_pressed(id,JOY_BUTTON_DPAD_UP)))
		if not hat.is_zero_approx():v=hat
		if Input.is_joy_button_pressed(id,JOY_BUTTON_X):keys|=1
		if Input.get_joy_axis(id,JOY_AXIS_TRIGGER_LEFT)>.3:keys|=64
	return [v.limit_length(),keys]

func _physics_process(_dt):
	frame+=1
	notice_time=maxi(0,notice_time-1)
	queue_redraw()
	if paused or help:return
	match screen:
		"choose":
			for s in 2:
				if pick_fx[s].id!=picked[s]:
					pick_fx[s]={"t":0,"id":picked[s]}
				else:
					pick_fx[s].t=mini(pick_fx[s].t+1,9999)
					if pick_fx[s].t==14:
						sfx(["fist","wings","bellmetal","space","steel"][picked[s]],-6.0)
		"count":
			count-=1
			if count in [66,34]:sfx("bell")
			if count<=0:
				screen="fight"
				edge=[0,0]
				sfx("start")
		"fight":
			var b=read_player(1)
			if mode==1:b=game.ai_input()
			if mode==2:b=[Vector2.ZERO,0]
			game.advance([read_player(0),b])
			for key in game.sounds:sfx(key)
			if game.winner!=-2:
				if game.winner>=0:scores[game.winner]+=1
				if game.ult_finish>=0 and game.ult_finish==game.winner:
					screen="ult_fin"
					ult_fin_t=210
					sfx("ultimate")
				else:
					screen="end"
					win_t=0
					count=100
		"ult_fin":
			var uf_t=210-ult_fin_t
			var uf_id=picked[game.ult_finish] if game.ult_finish>=0 else 0
			match uf_id:
				0:
					if uf_t in [36,56,76]:sfx("fist")
					elif uf_t==98:sfx("heavy")
				1:
					if uf_t==40:sfx("wings")
					elif uf_t==82:sfx("heavy")
				2:
					if uf_t in [40,62]:sfx("bellmetal")
					elif uf_t==84:sfx("heavy")
				3:
					if uf_t==36:sfx("space")
					elif uf_t==(94 if game.ult_void else 74):sfx("heavy")
				4:
					if uf_t in [38,50,62,74]:sfx("steel")
					elif uf_t==94:sfx("heavy")
			if uf_t==118:sfx("finish")
			ult_fin_t-=1
			if ult_fin_t<=0:
				win_t=0
				if scores.max()>=2:screen="over"
				else:
					screen="end"
					count=58
		"end":
			win_t+=1
			count-=1
			if count<=0:
				if scores.max()>=2:screen="over"
				else:
					round_no+=1
					start_round()
		"over":
			win_t+=1

func txt(x,y,s,size=20,cl=LIGHT,align=0,num=false,stroke=0):
	var ft=display_font if num else font
	var width=ft.get_string_size(str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size).x if align!=0 else 0
	var pos=Vector2(round(x-width*align*.5),round(y))
	if stroke>0:draw_string_outline(ft,pos,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size,stroke,INK)
	draw_string(ft,pos,str(s),HORIZONTAL_ALIGNMENT_LEFT,-1,size,cl)

func box(x,y,w,h,col):
	if w>0 and h>0:draw_rect(Rect2(x,y,w,h),col)
func stripe(x,y,w,h,col,cut=12):
	if w>0:draw_colored_polygon(PackedVector2Array([Vector2(x+cut,y),Vector2(x+w+cut,y),Vector2(x+w,y+h),Vector2(x,y+h)]),col)
func alpha(col,a):
	return Color(col,clampf(a,0,1))
func outline(x,y,w,h,col,s=2):
	draw_rect(Rect2(x,y,w,h),col,false,s)
func over(r):
	return r.has_point(hover)
func button(x,y,w,h,label,cmd,cl=LIGHT,solid=false,fs=18):
	var r=Rect2(x,y,w,h)
	buttons.append([r,cmd])
	var hi=over(r)
	box(x,y,w,h,cl if solid or hi else Color("151936"))
	if not solid and not hi:outline(x,y,w,h,alpha(cl,.35),1)
	if solid:box(x,y+h-4,w,4,alpha(INK,.27))
	txt(x+w/2,y+h*.5+fs*.35,label,fs,INK if solid or hi else cl,1)
# Sprite pivot coordinates calibrated to each frame's center of mass & ground line.
const LINEUP=preload("res://art/lineup.png")
const DOMAINS=preload("res://art/domains.png")
const PIVOT=[
	[178,526,928,1279,178,530,893,1188,176,518,903,1273],
	[183,528,912,1265,177,525,879,1192,183,527,893,1255],
	[199,534,923,1263,195,529,880,1175,195,529,907,1256],
	[186,523,912,1248,178,502,860,1185,168,492,877,1245],
	[169,510,914,1260,167,489,866,1194,168,496,891,1260]]
const GROUND=[
	[335,333,324,332,695,695,692,700,1066,1066,1066,1062],
	[347,347,338,343,713,713,715,716,1078,1079,1079,1078],
	[343,342,337,349,699,698,696,701,1073,1073,1069,1066],
	[350,349,336,351,711,710,709,709,1075,1073,1072,1071],
	[343,343,340,343,696,696,695,695,1074,1071,1070,1073]]
const ROWS=[[0,354,711,1086],[0,360,723,1086],[0,354,706,1086],[0,357,715,1086],[0,360,709,1086]]
const HEIGHTS=[.605,.601,.553,.661,.631]
const BASE_HEIGHT=[.334,.326,.316,.316,.319]
const BASE_X=[0,400,786,1250,1590,2061]
const BASE_PIVOT=[194,607,1005,1416,1809]
const BASE_WAIST=[472,445,470,402,426]
func body_rect(id,pose):
	var row=int(pose/4)
	var u=pose%4
	var cuts=[0,355,720,1086,1448]
	if id==0 and row==0:cuts=[0,355,720,1120,1448]
	if id==4 and row==1:cuts=[0,332,661,1086,1448]
	if id==4 and row==0:cuts=[0,355,720,1120,1448]
	return Rect2(cuts[u],ROWS[id][row],cuts[u+1]-cuts[u],ROWS[id][row+1]-ROWS[id][row])

const INBETWEENS=[preload("res://art/extra0.png"),preload("res://art/extra1.png"),preload("res://art/extra2.png"),preload("res://art/extra3.png"),preload("res://art/extra4.png")]
const EXTRA_Y=[[0,361,714,1086],[0,360,721,1086],[0,356,717,1086],[0,357,720,1086],[0,359,713,1086]]
const ANCHOR=[
	[200,542,926,1292,168,521,885,1229,152,516,889,1271],
	[208,558,940,1288,171,536,855,1198,178,538,882,1272],
	[196,544,910,1274,199,534,886,1266,183,530,888,1269],
	[222,556,932,1294,194,523,864,1173,170,537,892,1247],
	[204,548,922,1285,177,511,873,1269,169,507,891,1271]]
const FLOOR_Y=[
	[351,332,337,349,700,700,699,700,1067,1066,1066,1065],
	[358,336,336,351,711,709,713,702,1069,1067,1069,1068],
	[352,328,329,339,700,700,700,700,1065,1065,1065,1065],
	[350,330,329,339,716,713,715,713,1074,1073,1072,1072],
	[353,320,326,347,698,697,698,698,1070,1069,1070,1070]]
const RUNS=[preload("res://art/run0.png"),preload("res://art/run1.png"),preload("res://art/run2.png"),preload("res://art/run3.png"),preload("res://art/run4.png")]
const RUN_HEIGHTS=[0.725,0.733,0.678,0.826,0.784]
const RUN_X=[
	[0,288,576,864,1152],
	[0,288,576,864,1152],
	[0,288,576,864,1152],
	[0,288,576,863,1152],
	[0,288,576,864,1152]]
const RUN_Y=[
	[0,288,576,864],
	[0,288,576,864],
	[0,288,576,864],
	[0,288,576,864],
	[0,288,576,864]]
const RUN_ANCHOR=[
	[156,441,733,1039,157,441,735,1032,141,430,721,1009],
	[159,437,734,1024,159,438,731,1016,144,428,718,1006],
	[139,423,741,1021,146,432,734,1021,136,429,718,1005],
	[156,444,737,1029,159,445,741,1028,131,421,714,1001],
	[155,438,730,1023,156,439,729,1023,134,432,721,1005]]
const RUN_FLOOR=[
	[273,273,275,282,566,563,564,568,857,857,857,857],
	[282,280,279,281,570,570,567,562,860,860,860,860],
	[276,277,277,274,564,565,566,561,856,856,856,856],
	[282,278,281,291,569,564,575,577,856,856,856,856],
	[281,279,282,285,570,566,571,572,858,858,858,858]]
func actor(id,pose,origin,scale_px,direction=1,tint=Color.WHITE,reflection=false,lean=0.0,squash=Vector2.ONE,breath=0.0):
	var r
	var pivot
	var zoom=scale_px*HEIGHTS[id]/2.74
	var tex=CAST[id]
	if pose==0:
		tex=LINEUP
		r=Rect2(BASE_X[id],0,BASE_X[id+1]-BASE_X[id],763)
		pivot=Vector2(BASE_PIVOT[id],743)
		zoom=scale_px*BASE_HEIGHT[id]/2.74
	elif pose>=24:
		var n=pose-24
		var row=int(n/4)
		var col=n%4
		tex=RUNS[id]
		r=Rect2(RUN_X[id][col],RUN_Y[id][row],RUN_X[id][col+1]-RUN_X[id][col],RUN_Y[id][row+1]-RUN_Y[id][row])
		pivot=Vector2(RUN_ANCHOR[id][n],RUN_FLOOR[id][n])
		zoom=scale_px*RUN_HEIGHTS[id]/2.74
	elif pose>=12:
		var n=pose-12
		var row=int(n/4)
		var col=n%4
		var cuts=[0,360,719,1084,1448]
		if row==0:cuts=[0,360,718,1112,1448]
		if id==0 and row==2:cuts[1]=342
		if id==4 and row==1:cuts[2]=704
		if id==4 and row==2:cuts[1]=336
		tex=INBETWEENS[id]
		r=Rect2(cuts[col],EXTRA_Y[id][row],cuts[col+1]-cuts[col],EXTRA_Y[id][row+1]-EXTRA_Y[id][row])
		pivot=Vector2(ANCHOR[id][n],FLOOR_Y[id][n])
	else:
		r=body_rect(id,pose)
		pivot=Vector2(PIVOT[id][pose],GROUND[id][pose])
	if pose==0 and not reflection and absf(breath)>0.0005:
		# Waist-anchored breathing: legs & boots stay bolted to the ground while chest/shoulders breathe visibly.
		var waist_y=float(BASE_WAIST[id])
		var lower_h=r.end.y-waist_y
		var upper_h=waist_y-r.position.y
		var lower_r=Rect2(r.position.x,waist_y,r.size.x,lower_h)
		var upper_r=Rect2(r.position.x,r.position.y,r.size.x,upper_h+2.0)
		draw_set_transform(origin+cam,0.0,Vector2(direction*zoom*squash.x,zoom*squash.y))
		draw_texture_rect_region(tex,Rect2(lower_r.position-pivot,lower_r.size),lower_r,tint)
		var waist_o=origin+cam+Vector2(0.0,(waist_y-pivot.y)*zoom*squash.y)
		var bsx=1.0+0.018*breath
		var bsy=1.0+0.036*breath
		var brot=0.015*(breath-0.5)*direction
		draw_set_transform(waist_o,brot,Vector2(direction*zoom*squash.x*bsx,zoom*squash.y*bsy))
		draw_texture_rect_region(tex,Rect2(r.position.x-pivot.x,-upper_h,r.size.x,upper_h+2.0),upper_r,tint)
		draw_set_transform(cam)
		return
	var rot=0.0 if reflection else lean*direction
	var sc=Vector2(direction*zoom*squash.x,-zoom*.30*squash.y if reflection else zoom*squash.y)
	draw_set_transform(origin+cam,rot,sc)
	draw_texture_rect_region(tex,Rect2(r.position-pivot,r.size),r,tint)
	draw_set_transform(cam)

func star_spark(o,rx,ry,col,rot=0.0):
	if rx<1.0 or ry<0.5:return
	var cr=cos(rot)
	var sr=sin(rot)
	var pts=PackedVector2Array()
	for j in 8:
		var ang=j*PI*.25
		var rad=rx if j%2==0 else ry
		var local=Vector2(cos(ang)*rad,sin(ang)*rad*(1.0 if j%4==0 else (0.72 if j%2==0 else 1.0)))
		pts.append(o+Vector2(local.x*cr-local.y*sr,local.x*sr+local.y*cr))
	draw_colored_polygon(pts,col)

func taper_arc(o,rad,a0,a1,w,col,segs=18):
	if w<0.8 or absf(a1-a0)<0.04 or rad<2.0:return
	var pts=PackedVector2Array()
	for j in range(segs+1):
		var u=float(j)/float(segs)
		var ang=lerpf(a0,a1,u)
		var thick=w*sin(u*PI)
		pts.append(o+Vector2(cos(ang),sin(ang))*(rad+thick*.55))
	for j in range(segs-1,0,-1):
		var u=float(j)/float(segs)
		var ang=lerpf(a0,a1,u)
		var thick=w*sin(u*PI)
		pts.append(o+Vector2(cos(ang),sin(ang))*maxf(1.0,rad-thick*.45))
	draw_colored_polygon(pts,col)

func taper_slash(p0,p1,w,col):
	var v=p1-p0
	if w<0.6 or v.length()<4.0:return
	var mid=(p0+p1)*.5
	var n=v.orthogonal().normalized()*(w*.5)
	draw_colored_polygon(PackedVector2Array([p0,mid+n,p1,mid-n]),col)

func lightning_bolt(p0,p1,col,core_col,width,seed_val,segs=6,amp=22.0):
	var last=p0
	var dir_v=(p1-p0)
	var perp=dir_v.orthogonal().normalized() if dir_v.length()>0.01 else Vector2.UP
	for l in range(1,segs+1):
		var u=float(l)/float(segs)
		var jitter=0.0 if l==segs else sin(seed_val*17.3+l*5.9)*amp*(1.0-absf(u-0.5)*1.2)
		var next=p0+dir_v*u+perp*jitter
		draw_line(last,next,col,width)
		draw_line(last,next,core_col,maxf(1.2,width*.44))
		last=next

func normal_trail(p,o):
	var b=Normals.beat(p)
	var cue=b[7]
	var d=p.dir
	var t=p.step-b[0]
	if t<-6 or t>11:return
	var k=smoothstep(-6.,2.,float(t))
	var glow=clampf(1.-maxf(float(t),0.0)*.095,0,1)
	var c=Color(Duel.COLORS[p.id])
	var pt=o+Vector2(d*lerpf(42.,b[2]*.92,k),-102)
	match cue:
		"jab":
			var start_p=o+Vector2(d*36,-106)
			taper_slash(start_p,pt+Vector2(d*14,0),13.0*glow,alpha(c,glow*.85))
			taper_slash(start_p+Vector2(d*8,0),pt+Vector2(d*12,0),5.0*glow,alpha(LIGHT,glow*.95))
			ellipse(pt,8.0+10.0*k,24.0*glow,alpha(c,glow*.65),2.0)
		"cross":
			var start_p=o+Vector2(d*28,-102)
			taper_slash(start_p,pt+Vector2(d*20,0),18.0*glow,alpha(Color("ff7a32"),glow*.85))
			taper_slash(start_p,pt+Vector2(d*16,0),6.5*glow,alpha(LIGHT,glow*.95))
			for j in 2:
				var rib=PackedVector2Array()
				for s in 9:
					var u=float(s)/8.0
					rib.append(start_p.lerp(pt,u)+Vector2(0,sin(u*PI*2.4+t*.6+j*PI)*14.0*glow))
				for s in 8:
					draw_line(rib[s],rib[s+1],alpha(GOLD if j==0 else c,glow*.78),2.4*glow)
		"knee":
			var cen=o+Vector2(d*30,-74)
			var a0=0.85;var a1=-1.25
			if d==-1:a0=PI-a0;a1=PI-a1
			taper_arc(cen,76.0,lerpf(a0,a1,0.2),lerpf(a0,a1,k),22.0*glow,alpha(c,glow*.82),14)
			taper_arc(cen,73.0,lerpf(a0,a1,0.25),lerpf(a0,a1,k),8.0*glow,alpha(LIGHT,glow*.92),12)
			taper_slash(o+Vector2(d*56,-28),o+Vector2(d*72,-128*k-32),12.0*glow,alpha(Color("ff9e44"),glow*.75))
		"upper":
			var base_p=o+Vector2(d*48,-30)
			var top_p=o+Vector2(d*68,-178*k-42)
			taper_slash(base_p,top_p,24.0*glow,alpha(c,glow*.82))
			taper_slash(base_p,top_p,8.5*glow,alpha(LIGHT,glow*.95))
			for j in 3:
				var hy=lerpf(-42.0,-168.0,float(j)/2.0)*k-28.0
				ellipse(o+Vector2(d*58,hy),28.0+j*12.0,9.0,alpha(GOLD if j==1 else c,glow*.72),2.2)
		"drive":
			var cyan=Color("3be6ff")
			var start_p=o+Vector2(d*22,-100)
			taper_slash(start_p,pt+Vector2(d*26,0),26.0*glow,alpha(cyan,glow*.78))
			taper_slash(start_p+Vector2(d*14,0),pt+Vector2(d*22,0),16.0*glow,alpha(c,glow*.9))
			taper_slash(start_p+Vector2(d*18,0),pt+Vector2(d*20,0),6.5*glow,alpha(LIGHT,glow*.95))
			ellipse(pt,14.0+16.0*k,44.0*glow,alpha(cyan,glow*.75),2.8)
			ellipse(pt-Vector2(d*18,0),10.0+12.0*k,32.0*glow,alpha(c,glow*.72),2.2)
		"palm":
			var cen=o+Vector2(d*24,-100)
			var a0=-0.9;var a1=0.75
			if d==-1:a0=PI-a0;a1=PI-a1
			taper_arc(cen,76.0,lerpf(a0,a1,0.2),lerpf(a0,a1,k),18.0*glow,alpha(Color("071512"),glow*.88),14)
			taper_arc(cen,74.0,lerpf(a0,a1,0.25),lerpf(a0,a1,k),9.0*glow,alpha(c,glow*.92),14)
			star_spark(pt,18.0*glow,5.0*glow,alpha(c,glow*.88),t*.3)
		"shade":
			var start_p=o+Vector2(d*30,-100)
			taper_slash(start_p,pt+Vector2(d*22,0),18.0*glow,alpha(Color("071412"),glow*.9))
			taper_slash(start_p,pt+Vector2(d*20,0),8.5*glow,alpha(c,glow*.92))
			taper_slash(start_p+Vector2(d*10,0),pt+Vector2(d*16,0),3.0*glow,alpha(LIGHT,glow*.9))
			for j in 4:
				var dp=pt+Vector2(-d*(16+j*14),sin(j*2.8+t)*18.0)
				draw_circle(dp,4.5*glow,alpha(Color("050d0c"),glow*.85))
		"sweep":
			var a0=-0.25;var a1=1.25
			if d==-1:a0=PI-a0;a1=PI-a1
			var cen=o+Vector2(d*18,-12)
			var pts_o=PackedVector2Array()
			var pts_i=PackedVector2Array()
			for j in 15:
				var u=float(j)/14.0
				var ang=lerpf(a0,lerpf(a0,a1,k),u)
				var w_s=18.0*glow*sin(u*PI)
				var rx_s=104.0
				var ry_s=28.0
				pts_o.append(cen+Vector2(cos(ang)*(rx_s+w_s*.6),sin(ang)*(ry_s+w_s*.28)))
				if j>0 and j<14:
					pts_i.append(cen+Vector2(cos(ang)*(rx_s-w_s*.45),sin(ang)*(ry_s-w_s*.22)))
			for j in range(pts_i.size()-1,-1,-1):
				pts_o.append(pts_i[j])
			if pts_o.size()>=3:
				draw_colored_polygon(pts_o,alpha(Color("061311"),glow*.86))
				draw_polyline(pts_o,alpha(c,glow*.94),3.0*glow,true)
				draw_polyline(pts_o,alpha(LIGHT,glow*.82),1.2*glow,true)
		"hound","raven":
			var center=pt+Vector2(-d*36,28 if cue=="hound" else -108+94*k)
			if cue=="hound":
				ellipse(o+Vector2(d*56,0),62*k,14*k,alpha(Color("050c0a"),glow*.62))
				ellipse(o+Vector2(d*56,0),62*k,14*k,alpha(c,glow*.75),2.0)
				for j in 4:
					var w0=center+Vector2(-d*(30+j*16),sin(t*.7+j)*14)
					taper_slash(w0,w0-Vector2(d*42,8*cos(j)),6.0*glow,alpha(c,glow*.62))
			else:
				lightning_bolt(center-Vector2(d*30,45),center+Vector2(d*18,35),alpha(c,glow*.85),alpha(LIGHT,glow*.9),4.0,t*.5,4,12.0)
			art(0 if cue=="hound" else 1,center,168,122,d,0.0 if cue=="hound" else d*.18,glow*.94)
		"pin","twin":
			var n_cnt=1 if cue=="pin" else 2
			var prev_a=Vector2.ZERO
			for n in n_cnt:
				var a_pos=pt+Vector2(-d*24*n,22*n-14)
				taper_slash(a_pos+Vector2(d*16,0),a_pos-Vector2(d*92,0),8.5*glow,alpha(GOLD,glow*.75))
				taper_slash(a_pos+Vector2(d*12,0),a_pos-Vector2(d*74,0),3.0*glow,alpha(LIGHT,glow*.95))
				star_spark(a_pos+Vector2(d*16,0),16*glow,4.5*glow,alpha(GOLD,glow*.9),t*.35)
				art(2,a_pos,45,78,1,-d*PI*.5,glow)
				if n==1:
					draw_line(prev_a,a_pos,alpha(Color("ff3254"),glow*.82),2.2)
				prev_a=a_pos
		"hammer","backhand","smash":
			var base_c=o+Vector2(d*16,-106)
			var a0=-1.68 if cue=="smash" else (0.95 if cue=="backhand" else -1.05)
			var a1=0.68 if cue=="smash" else (-1.28 if cue=="backhand" else 0.78)
			if d==-1:a0=PI-a0;a1=PI-a1
			taper_arc(base_c,b[2]*.76,lerpf(a0,a1,0.2),lerpf(a0,a1,k),(28.0 if cue=="smash" else 22.0)*glow,alpha(Color("ff9e44") if cue=="backhand" else GOLD,glow*.80),16)
			taper_arc(base_c,b[2]*.73,lerpf(a0,a1,0.26),lerpf(a0,a1,k),9.5*glow,alpha(LIGHT,glow*.95),14)
			if cue=="smash" and t>=0:
				ellipse(o+Vector2(d*104,0),68.0*k,16.0*k,alpha(GOLD,glow*.82),2.6)
				ellipse(o+Vector2(d*104,0),44.0*k,10.0*k,alpha(Color("ff3254"),glow*.72),1.8)
		"tap":
			var tip=o+Vector2(d*lerpf(52.,b[2]*.88,k),-116)
			for j in 3:
				draw_arc(tip,(14.0+j*12.0)*(0.6+0.5*k),0,TAU,24,alpha(Color("66c8ff"),glow*(.75-j*.2)),2.2-j*.4)
			star_spark(tip,24.0*glow,6.0*glow,alpha(LIGHT,glow*.95),t*.25)
		"draw":
			pt=o+Vector2(d*(148-k*72),-108)
			for j in 6:
				var ang=j*TAU/6.0-t*.28
				var v0=pt+Vector2.from_angle(ang)*(54*(1.0-k*.55))
				taper_slash(v0,pt,4.0*glow,alpha(Color("58c4ff"),glow*.8))
			draw_circle(pt,9*glow,alpha(Color("091a42"),glow*.85))
			draw_arc(pt,16+22*(1.0-k*.5),0,TAU,28,alpha(Color("66bfff"),glow*.9),2.6*glow)
		"kick":
			var cen=o+Vector2(d*18,-102)
			var a0=-0.75;var a1=0.68
			if d==-1:a0=PI-a0;a1=PI-a1
			taper_arc(cen,94.0,lerpf(a0,a1,0.25),lerpf(a0,a1,k),20.0*glow,alpha(Color("78d6ff"),glow*.82),16)
			taper_arc(cen,91.0,lerpf(a0,a1,0.3),lerpf(a0,a1,k),8.0*glow,alpha(LIGHT,glow*.95),14)
			ellipse(pt,10.0+12.0*k,30.0*glow,alpha(LIGHT,glow*.65),2.0)
		"pulse":
			for j in 3:
				var px=o+Vector2(d*(56.0+j*28.0+k*30.0),-104)
				ellipse(px,10.0+j*4.0,34.0+j*10.0,alpha(Color("66bfff") if j!=1 else LIGHT,glow*(.82-j*.18)),2.8-j*.5)
		"shove":
			var a0=-0.9;var a1=0.9
			if d==-1:a0=PI-a0;a1=PI-a1
			taper_arc(o+Vector2(d*26,-102),94+22*k,a0,a1,24.0*glow,alpha(Color("ff2b5e"),glow*.82),16)
			taper_arc(o+Vector2(d*26,-102),86+22*k,a0,a1,10.0*glow,alpha(LIGHT,glow*.94),14)
			taper_arc(o+Vector2(d*26,-102),68+18*k,a0,a1,10.0*glow,alpha(Color("58b4ff"),glow*.68),14)
		"right","left","low","rise","xcut":
			var base_c=o+Vector2(d*18,-96)
			var rad=b[2]*.78
			var a0=-1.18 if cue=="right" else (0.98 if cue=="left" else (-0.42 if cue=="low" else (1.18 if cue=="rise" else -1.12)))
			var a1=0.68 if cue=="right" else (-1.05 if cue=="left" else (0.55 if cue=="low" else (-1.28 if cue=="rise" else 0.72)))
			if d==-1:a0=PI-a0;a1=PI-a1
			var cur_a=lerpf(a0,a1,k)
			var tail_a=lerpf(a0,cur_a,0.32)
			taper_arc(base_c,rad,tail_a,cur_a,24.0*glow,alpha(c,glow*.78),16)
			taper_arc(base_c,rad-4.0,tail_a,cur_a,9.5*glow,alpha(LIGHT,glow*.95),14)
			if cue=="xcut":
				var b0=-a0 if d==1 else (TAU-a0)
				var b1=-a1 if d==1 else (TAU-a1)
				taper_arc(base_c,rad*1.06,lerpf(b0,b1,0.32),lerpf(b0,b1,k),26.0*glow,alpha(Color("ff1e42"),glow*.82),16)
				taper_arc(base_c,rad*1.02,lerpf(b0,b1,0.32),lerpf(b0,b1,k),10.0*glow,alpha(LIGHT,glow*.95),14)

func face(id,x,y,sz,flip=1):
	var pos=Rect2(x,y,sz,sz)
	draw_set_transform(pos.get_center(),0,Vector2(flip,1))
	draw_texture_rect_region(ROSTER,Rect2(-sz/2,-sz/2,sz,sz),Rect2(15+id*396.5,38,365,365))
	draw_set_transform(Vector2.ZERO)

func portrait(id,r,light=1.0,dy=0.0):
	var src_w=382.0
	var src_h=minf(787.0,src_w*r.size.y/r.size.x)
	var src=Rect2(198.0+id*396.5-src_w/2.0,maxf(0.0,dy),src_w,src_h)
	draw_texture_rect_region(ROSTER,r,src,Color(light,light,light))

func portrait_ex(id,r,zoom_in=1.0,pan_x=0.0,pan_y=0.0,tint=Color.WHITE,rot=0.0,base_h=0.0):
	var z=maxf(1.0,zoom_in)
	var col_l=id*396.6+6.0
	var col_r=(id+1)*396.6-6.0
	var max_w=col_r-col_l
	var src_w=max_w/z
	var src_h=minf(786.0,base_h/z) if base_h>0.0 else minf(786.0,src_w*r.size.y/maxf(1.0,r.size.x))
	if base_h<=0.0:src_w=minf(max_w,src_h*r.size.x/maxf(1.0,r.size.y))
	var cx=clampf((col_l+col_r)*.5+pan_x,col_l+src_w*.5,col_r-src_w*.5)
	var cy=clampf(src_h*.5+16.0+pan_y,src_h*.5,790.0-src_h*.5)
	var src=Rect2(cx-src_w*.5,cy-src_h*.5,src_w,src_h)
	if absf(rot)>0.0004:
		var rc=r.get_center()
		draw_set_transform(rc,rot,Vector2.ONE)
		draw_texture_rect_region(ROSTER,Rect2(-r.size*.5,r.size),src,tint)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_texture_rect_region(ROSTER,r,src,tint)
func fade(x,y,w,h,col,a,b,_lines=24):
	draw_polygon([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)],[alpha(col,a),alpha(col,a),alpha(col,b),alpha(col,b)])
func ellipse(o,rx,ry,col,line=0):
	draw_set_transform(o+cam,0,Vector2(1,ry/float(rx)))
	if line>0:draw_arc(Vector2.ZERO,rx,0,TAU,40,col,line*rx/ry)
	else:draw_circle(Vector2.ZERO,rx,col)
	draw_set_transform(cam)
func backdrop():
	draw_texture_rect(BG[stage],Rect2(0,0,1280,720),false)
	if stage==0:
		for j in 144:
			var x=fposmod(j*79.3-frame*1.7,1295)
			var y=fposmod(frame*(6.0+j%5)+sin(j*14.77)*510,765)
			draw_line(Vector2(x,y),Vector2(x-3,y+14),Color(.7,.85,1,.16),1)
			if y>457 and j%9==0:
				var phase=fposmod(frame+j*2,35)/35
				ellipse(Vector2(x,floorf(y/45)*45+15),2+phase*11,1+phase*2,alpha(DIM,(1-phase)*.25),.65)
	for i in 48:
		var t=frame+i*431
		var x=fposmod(i*119+sin(i*8)*35+t*(.16 if stage==1 else -.76),1280)
		var y=fposmod(i*111+t*(.4 if stage==1 else .63),460)+20
		var color=alpha(Color("85dfff") if stage==1 else Color("ffac66"),.38+.29*sin(frame*.038+i))
		if stage==1:box(x,y,2,4,color)
		else:stripe(x,y,6,3,color,2)

func brush(x,y,s,size,cl=LIGHT,align=0):
	var wt=ink_font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var pos=Vector2(round(x-wt*align*.5),y)+cam
	draw_set_transform_matrix(Transform2D(0,Vector2.ONE,.1,pos))
	draw_string_outline(ink_font,Vector2(2,3),s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,5,Color("95050a18"))
	draw_string_outline(ink_font,Vector2.ZERO,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,2,cl)
	draw_string(ink_font,Vector2.ZERO,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,cl)
	draw_set_transform(cam)

func draw_tilted_ring(o,rx,ry,rot_a,col,w=2.2):
	var pts=PackedVector2Array()
	var cr=cos(rot_a);var sr=sin(rot_a)
	for j in 41:
		var ang=TAU*float(j)/40.0
		var lx=cos(ang)*rx;var ly=sin(ang)*ry
		pts.append(o+Vector2(lx*cr-ly*sr,lx*sr+ly*cr))
	draw_polyline(pts,col,w,true)

func draw_pick_burst_fx(id,side_idx,r,t):
	var col=Color(Duel.COLORS[id])
	var sc=SIDE[side_idx]
	var cen=r.get_center()-Vector2(0,14)
	var lx=r.position.x;var rx=r.end.x;var ty=r.position.y;var by=r.end.y
	var top=ty+12.0 # 特效上边界：收在卡片内，避免压住界面标题与相邻卡面
	# Each of the 5 characters manifests a COMPLETELY UNIQUE 3-stage effect anchored to the character inside the card:
	# Phase 1 (0..13): 准备爆发  |  Phase 2 (14..35): 爆发  |  Phase 3 (36..63 -> steady): 爆发结束与常驻气场
	match id:
		0:
			# === 虎杖悠仁：径庭双色螺旋蓄力 -> 黑闪暗空碎镜+红黑雷弧+延迟青环 -> 双色余烬 ===
			var fist_p=Vector2(lx+r.size.x*0.42,ty+r.size.y*0.66)
			var eye_p=Vector2(lx+r.size.x*0.48,ty+r.size.y*0.36)
			if t<14:
				var u=float(t)/14.0
				var p=u*u
				# Dual Divergent Fist cyan + flame ribbons coiling up from his chest/fist
				for rib in 2:
					var pts=PackedVector2Array()
					for s in 14:
						var f=float(s)/13.0
						# 只在小腹到胸口之间缠绕，两端收窄，避免糊住脸和头发
						var sy=lerpf(by-16.0,cen.y+26.0,f*minf(1.0,u*1.5))
						var taper=sin(f*PI)
						var sw=(r.size.x*0.29)*(1.0-p*0.34)*taper
						var sx=cen.x+sin(f*PI*2.6-float(t)*0.62+float(rib)*PI)*sw
						pts.append(Vector2(sx,sy))
					var rc=Color("3be6ff") if rib==0 else Color("ff3428")
					for s in 13:
						var a_rib=(0.34+0.6*p)*sin(float(s)/13.0*PI)
						draw_line(pts[s],pts[s+1],alpha(rc,a_rib*0.28),7.0+7.0*p)
						draw_line(pts[s],pts[s+1],alpha(rc,a_rib),2.4+2.6*p)
				# Creeping dark-crimson spatial fracture cracks pulling inward
				for j in 6:
					var ang=TAU*j/6.0+0.4
					var dv=Vector2.from_angle(ang)
					if dv.y<-0.35:continue # 裂纹只向两侧与下方蔓延，不爬上脸
					var p0=fist_p+dv*(104.0*(1.0-p*0.52))
					var p1=fist_p+dv*(22.0+32.0*(1.0-p))
					lightning_bolt(p0,p1,alpha(Color("ff1630"),0.45+0.52*p),alpha(Color("08020c"),0.85*p),4.0+3.5*p,float(t)*0.3+j*3.7,4,14.0)
				# Fierce golden-red eye glint before Black Flash ignition
				if t>=7:
					var eg=float(t-7)/7.0
					star_spark(eye_p+Vector2(-24,0),26.0*eg,4.5*eg,alpha(GOLD,eg),0.1)
					star_spark(eye_p+Vector2(24,2),24.0*eg,4.0*eg,alpha(GOLD,eg),-0.1)
				if t>=11:
					var ig=float(t-10)/3.0
					draw_circle(fist_p,28.0*ig,alpha(Color("07020c"),ig*0.82))
					draw_arc(fist_p,32.0*ig,0,TAU,28,alpha(Color("ff1630"),ig),4.0)
			elif t<36:
				var dt=float(t-14)
				var u=dt/22.0
				var e_out=1.0-pow(1.0-u,3.0)
				var fa=pow(1.0-u,1.45)
				# Iconic 2-frame Black Flash inverted pitch-black impact snap!
				if dt<3.0:
					var snap_a=1.0-dt/3.0
					box(lx,ty,r.size.x,r.size.y,alpha(Color("06020d"),snap_a*0.72))
					outline(lx-3,ty-3,r.size.x+6,r.size.y+6,alpha(Color("ff1630"),snap_a),6.0)
				# Jagged shattered spatial glass shards (obsidian black with glowing scarlet edges!)
				for j in 14:
					var ang=TAU*j/14.0+0.22+sin(float(j)*4.1)*0.14
					var dv=Vector2.from_angle(ang)
					var dist=62.0+128.0*e_out+fmod(float(j)*19.0,26.0)
					var sp=cen+Vector2(dv.x*dist*0.86,maxf(top-cen.y,dv.y*dist*1.04))
					var perp=dv.orthogonal()
					var slen=(28.0+fmod(float(j)*13.0,18.0))*fa
					var swid=(11.0+float(j%3)*4.0)*fa
					if slen>2.0:
						var poly=PackedVector2Array([sp+dv*slen,sp+perp*swid,sp-dv*slen*0.55,sp-perp*swid*0.8])
						draw_colored_polygon(poly,alpha(Color("07020d"),fa*0.95))
						draw_polyline(poly,alpha(Color("ff1832"),fa),2.4,true)
				# Thick forked crimson-edge pitch-black Black Flash lightning tearing past card edges
				for j in 7:
					var ang=TAU*j/7.0-0.35
					var dv=Vector2.from_angle(ang)
					var p0=fist_p+dv*26.0
					var p1=cen+Vector2(dv.x*(138.0+72.0*e_out),maxf(top-cen.y,dv.y*(158.0+68.0*e_out)))
					lightning_bolt(p0,p1,alpha(Color("ff1630"),fa),alpha(Color("06020b"),fa),9.0*fa+1.8,dt*0.28+j*6.1,6,24.0*fa+6.0)
				# Delayed Divergent Fist cyan double-beat impact crescent (dt=4..20)!
				if dt>=4.0:
					var cu=(dt-4.0)/18.0
					var ca=pow(1.0-cu,1.4)
					var crad=72.0+96.0*(1.0-pow(1.0-cu,2.5))
					taper_arc(cen,crad,-2.35,-0.55,14.0*ca+1.5,alpha(Color("3be6ff"),ca*0.92),16)
					taper_arc(cen,crad,0.55,2.35,12.0*ca+1.2,alpha(Color("3be6ff"),ca*0.85),16)
					taper_arc(cen,crad-6.0,-2.2,-0.7,4.5*ca,alpha(LIGHT,ca*0.95),14)
				# Stamped calligraphy 「闪」
				if dt<16.0:
					brush(cen.x,ty+72.0,"闪",76,alpha(Color("ff1e38"),(1.0-dt/16.0)*0.72),1)
			elif t<64:
				var dt=float(t-36);var u=dt/28.0;var fk=pow(1.0-u,2.0)
				for j in 5:
					var ang=TAU*j/5.0+0.6
					var p0=fist_p+Vector2.from_angle(ang)*52.0
					var p1=p0+Vector2.from_angle(ang)*(54.0*fk)
					lightning_bolt(p0,p1,alpha(Color("ff1630"),fk*0.75),alpha(Color("07020c"),fk*0.85),3.2*fk,float(t)*0.2+j*4.0,3,8.0)
				outline(lx-3,ty-3,r.size.x+6,r.size.y+6,alpha(Color("ff2438"),fk*0.72),2.8)
			# Steady Yuji dual-color crimson + cyan sparks rising along shoulders
			var sa0=smoothstep(34.0,52.0,float(t))
			if sa0>0.01:
				for j in 8:
					var sx_s=-1.0 if j%2==0 else 1.0
					var ex=cen.x+sx_s*(r.size.x*0.49+sin(frame*0.09+j*2.1)*6.0)
					var ey=by-fposmod(float(frame)*(1.8+float(j%3)*0.6)+float(j)*46.0,r.size.y+10.0)
					var ea=sin(clampf((by-ey)/r.size.y,0.0,1.0)*PI)*0.78*sa0
					taper_slash(Vector2(ex,ey+8.0),Vector2(ex,ey-8.0),3.2,alpha(Color("3be6ff") if j%3==0 else Color("ff2e38"),ea))
				if frame%42<5:
					var lx0=lx+18.0+fmod(float(frame)*29.0,r.size.x-36.0)
					lightning_bolt(Vector2(lx0,by-38.0),Vector2(lx0+26.0,by-78.0),alpha(Color("ff1830"),0.7*sa0),alpha(Color("08020c"),0.85*sa0),3.0,float(frame)*0.2,3,8.0)

		1:
			# === 伏黑惠：结印墨海倒灌 -> 嵌合暗翳庭墨浪滔天+玉犬/鵺影兽现身+黑绿影羽 -> 浮羽影雾 ===
			var seal_p=Vector2(lx+r.size.x*0.50,ty+r.size.y*0.66)
			var jade=Color("2ef2aa")
			if t<14:
				var u=float(t)/14.0
				var p=u*u
				# Rising liquid black-ink shadow tide climbing up to his Ten Shadows hand seal!
				var tide_h=r.size.y*(0.16+0.34*p)
				var tide_y=by-tide_h
				var wpts=PackedVector2Array()
				for s in 11:
					var f=float(s)/10.0
					wpts.append(Vector2(lx+f*r.size.x,tide_y+sin(f*PI*3.0+float(t)*0.45)*6.0))
				var poly=wpts.duplicate()
				poly.append(Vector2(rx,by));poly.append(Vector2(lx,by))
				draw_colored_polygon(poly,alpha(Color("040c0a"),0.56+0.26*p))
				draw_polyline(wpts,alpha(jade,0.5+0.48*p),2.6+1.8*p,true)
				# Contracting emerald Ten Shadows hand-seal sigil directly on his clasped hands
				var sr=78.0*(1.0-p*0.62)+14.0
				sigil(seal_p,sr,sr*0.42,jade,float(t)*2.6,0.45+0.55*p)
				# Rising dark ink droplets floating upward out of the pool
				for j in 8:
					var ix=lx+20.0+fmod(float(j)*31.0+sin(float(t)*0.2+j)*10.0,r.size.x-40.0)
					var iy=tide_y-fposmod(float(t)*9.0+float(j)*28.0,150.0)
					draw_circle(Vector2(ix,iy),3.0+float(j%3)*1.5,alpha(Color("051210"),0.85))
					draw_arc(Vector2(ix,iy),3.5+float(j%3)*1.5,0,TAU,12,alpha(jade,0.8),1.4)
			elif t<36:
				var dt=float(t-14)
				var u=dt/22.0
				var e_out=1.0-pow(1.0-u,3.0)
				var fa=pow(1.0-u,1.4)
				# Dark shadow floodwave surging up the card sides
				var wave_h=r.size.y*(0.42*fa+0.12)
				fade(lx,by-wave_h,r.size.x,wave_h,Color("030a08"),0.0,0.82*fa,16)
				# 6 curling liquid-ink shadow tentacles surging upward along left & right flanks!
				for j in 6:
					var side_s=-1.0 if j<3 else 1.0
					var k_i=j%3
					var pts=PackedVector2Array()
					for s in 10:
						var f=float(s)/9.0
						var ty_t=lerpf(by-12.0,maxf(90.0,ty-34.0+float(k_i)*24.0),f*minf(1.0,0.45+0.75*e_out))
						var tx_t=cen.x+side_s*(r.size.x*0.42+float(k_i)*14.0*e_out+sin(f*PI*2.2+dt*0.25+float(j))*18.0*f)
						pts.append(Vector2(tx_t,ty_t))
					for s in 9:
						var ww=(13.0-float(s)*1.1)*fa
						if ww>0.8:
							draw_line(pts[s],pts[s+1],alpha(Color("051210"),fa*0.95),ww+3.0)
							draw_line(pts[s],pts[s+1],alpha(jade,fa*0.92),maxf(1.4,ww*0.42))
				# Shadow Shikigami silhouettes manifesting behind his shoulders! (Divine Dog left + Nue upper-right)
				var sh_a=sin(minf(1.0,u*1.25)*PI)*0.82
				if sh_a>0.03:
					var wolf_p=Vector2(lx-14.0-22.0*e_out,by-95.0-24.0*e_out)
					var nue_p=Vector2(rx+12.0+20.0*e_out,maxf(top+8.0,ty+36.0-18.0*e_out))
					art(0,wolf_p,152,110,-1,0.12,sh_a,Color(0.32,1.0,0.75,1.0))
					art(1,nue_p,154,132,1,-0.16,sh_a,Color(0.38,1.0,0.78,1.0))
				# 14 sharp black-emerald shadow feathers scattering upward into the night air
				for j in 14:
					var ang=-PI*0.92+float(j)*PI*0.84/13.0+sin(float(j)*3.1)*0.12
					var dv=Vector2.from_angle(ang)
					var dist=72.0+128.0*e_out+fmod(float(j)*23.0,34.0)
					var fp=cen+Vector2(dv.x*dist*0.92,maxf(90.0-cen.y,dv.y*dist*1.05))
					var rot_f=ang+dt*0.06
					var fdir=Vector2.from_angle(rot_f);var fperp=fdir.orthogonal()
					var fpoly=PackedVector2Array([fp+fdir*15.0*fa,fp+fperp*5.5*fa,fp-fdir*13.0*fa,fp-fperp*4.0*fa])
					draw_colored_polygon(fpoly,alpha(Color("051210"),fa*0.95))
					draw_line(fp+fdir*14.0*fa,fp-fdir*12.0*fa,alpha(jade,fa),2.0)
				# Expanding jade ripple rings at his hand seal + calligraphy 「影」
				ellipse(seal_p,(68.0+95.0*e_out),(26.0+36.0*e_out),alpha(jade,fa*0.82),3.5*fa+0.8)
				if dt<16.0:
					brush(cen.x,ty+72.0,"影",74,alpha(jade,(1.0-dt/16.0)*0.68),1)
			elif t<64:
				var dt=float(t-36);var u=dt/28.0;var fk=pow(1.0-u,2.0)
				fade(lx,by-68.0*fk,r.size.x,68.0*fk,Color("030a08"),0.0,0.72*fk,12)
				ellipse(seal_p,78.0+24.0*u,28.0+10.0*u,alpha(jade,fk*0.48),2.2*fk)
				outline(lx-3,ty-3,r.size.x+6,r.size.y+6,alpha(jade,fk*0.72),2.6)
			# Steady Megumi drifting shadow feathers & emerald wisps
			var sa1=smoothstep(34.0,52.0,float(t))
			if sa1>0.01:
				for j in 5:
					var sx_s=-1.0 if j%2==0 else 1.0
					var fx=cen.x+sx_s*(r.size.x*0.5+4.0+sin(frame*0.055+j*1.9)*8.0)
					var fy=by-fposmod(float(frame)*(1.1+float(j%3)*0.4)+float(j)*68.0,r.size.y+12.0)
					var fa1=sin(clampf((by-fy)/r.size.y,0.0,1.0)*PI)*0.82*sa1
					draw_colored_polygon([Vector2(fx-7,fy+9),Vector2(fx+5,fy-8),Vector2(fx+6,fy+2)],alpha(Color("051210"),fa1))
					draw_line(Vector2(fx-6,fy+8),Vector2(fx+5,fy-7),alpha(jade,fa1),1.6)

		2:
			# === 钉崎野蔷薇：红线锁阵+三钉蓄势 -> 双六芒金阵爆裂+六枚飞钉齐射+四芒金星 -> 金星红丝 ===
			var crimson=Color("ff284d")
			if t<14:
				var u=float(t)/14.0
				var p=u*u
				# 红线沿卡片四边渐次缝合，形成锁阵边框（贴边而不糊脸）
				var stitch_sides=[
					[Vector2(lx+14,ty+15),Vector2(rx-14,ty+15)],
					[Vector2(rx-15,ty+14),Vector2(rx-15,by-7)],
					[Vector2(rx-14,by-6),Vector2(lx+14,by-6)],
					[Vector2(lx+15,by-7),Vector2(lx+15,ty+14)]]
				var show_n=clampi(int(t/3)+1,1,stitch_sides.size())
				for ti in show_n:
					var pa=stitch_sides[ti][0];var pb=stitch_sides[ti][1]
					var prog=clampf((float(t)-float(ti)*3.0)/4.0,0.0,1.0)
					var dir=(pb-pa).normalized()
					var run=(pb-pa).length()*prog
					var d=0.0
					while d<run:
						var e=minf(d+11.0,run)
						draw_line(pa+dir*d,pa+dir*e,alpha(crimson,0.52+0.44*p),3.4)
						draw_line(pa+dir*d,pa+dir*e,alpha(Color("ffe0e6"),0.24+0.24*p),1.2)
						d=e+7.0
				# Shrinking rotating golden hexagram locking onto her portrait
				var hr=132.0*(1.0-p*0.42)
				var hpts=PackedVector2Array()
				for j in 6:hpts.append(cen+Vector2.from_angle(TAU*j/6.0+u*2.4)*hr)
				for j in 6:
					draw_line(hpts[j],hpts[(j+2)%6],alpha(GOLD,0.45+0.5*p),2.2+1.2*p)
				# 3 hovering steel nails drawing back cocked at 120° angles!
				for j in 3:
					var ang=TAU*j/3.0-PI*0.5+u*1.1
					var dv=Vector2.from_angle(ang)
					var np=cen+dv*(88.0+26.0*p)
					np.y=maxf(top+4.0,np.y)
					art(2,np,54,68,1,ang+PI*0.5,0.65+0.35*p)
					star_spark(np,16.0*p,4.0*p,alpha(GOLD,p),float(t)*0.2+j)
			elif t<36:
				var dt=float(t-14)
				var u=dt/22.0
				var e_out=1.0-pow(1.0-u,3.0)
				var fa=pow(1.0-u,1.4)
				# Golden hammer-impact chime flash on frames 0..4
				if dt<4.5:
					var gf=1.0-dt/4.5
					box(lx,ty,r.size.x,r.size.y,alpha(GOLD,gf*0.36))
				# Double counter-rotating expanding golden hexagrams with star-sparks at vertices!
				for layer in 2:
					var hr=(82.0 if layer==0 else 58.0)+(98.0 if layer==0 else 80.0)*e_out
					var rot_h=(dt*0.09 if layer==0 else -dt*0.12)+0.3
					var hpts=PackedVector2Array()
					for j in 6:
						var pt=cen+Vector2(cos(TAU*j/6.0+rot_h)*hr*0.86,maxf(top-cen.y,sin(TAU*j/6.0+rot_h)*hr*1.04))
						hpts.append(pt)
					for j in 6:
						draw_line(hpts[j],hpts[(j+2)%6],alpha(GOLD if layer==0 else crimson,fa*0.92),3.4*fa+0.8)
					if layer==0:
						for j in 6:
							star_spark(hpts[j],26.0*fa,6.2*fa,alpha(GOLD,fa),dt*0.18+j)
							star_spark(hpts[j],12.0*fa,3.0*fa,alpha(LIGHT,fa),dt*0.18+j)
				# 6 spinning steel nails (art 2) bursting outward past the card borders with gold+red ribbons!
				for j in 6:
					var ang=TAU*j/6.0+0.52
					var dv=Vector2.from_angle(ang)
					var dist=64.0+126.0*e_out
					var np=cen+Vector2(dv.x*dist*0.92,maxf(top-cen.y,dv.y*dist*1.02))
					var tail=cen+Vector2(dv.x*maxf(28.0,dist-66.0)*0.92,maxf(top-cen.y,dv.y*maxf(28.0,dist-66.0)*1.02))
					taper_slash(tail,np,6.5*fa+1.0,alpha(GOLD,fa*0.85))
					draw_line(tail,np,alpha(crimson,fa*0.9),2.0)
					art(2,np,62,78,1,ang+PI*0.5,fa)
				# Golden resonance ring + calligraphy 「钉」
				ellipse(cen,76.0+112.0*e_out,minf(92.0+120.0*e_out,cen.y-top),alpha(GOLD,fa*0.78),4.5*fa+1.0)
				if dt<16.0:
					brush(cen.x,ty+72.0,"钉",74,alpha(GOLD,(1.0-dt/16.0)*0.72),1)
			elif t<64:
				var dt=float(t-36);var u=dt/28.0;var fk=pow(1.0-u,2.0)
				for j in 4:
					var ang=j*PI*0.5+0.6+u*0.8
					var sp=cen+Vector2(cos(ang)*104.0,sin(ang)*132.0)
					star_spark(sp,20.0*fk,4.8*fk,alpha(GOLD,fk),u*2.5+j)
				# Crisp golden diagonal shine sweep clipped inside card
				var su=clampf((u-0.05)/0.6,0.0,1.0)
				if u>=0.05 and u<=0.65:
					var sa_sw=sin(su*PI)*0.36
					var bx=lerpf(lx-36.0,rx,su)
					var tl=clampf(bx+24.0,lx,rx);var tr=clampf(bx+64.0,lx,rx)
					var bl=clampf(bx,lx,rx);var br=clampf(bx+40.0,lx,rx)
					if tr>tl or br>bl:
						draw_colored_polygon(PackedVector2Array([Vector2(tl,ty),Vector2(tr,ty),Vector2(br,by),Vector2(bl,by)]),alpha(GOLD,sa_sw))
				outline(lx-3,ty-3,r.size.x+6,r.size.y+6,alpha(GOLD,fk*0.76),2.8)
			# Steady Nobara sparkling 4-point golden stars & delicate red thread glints
			var sa2=smoothstep(34.0,52.0,float(t))
			if sa2>0.01:
				for j in 5:
					var sx_s=-1.0 if j%2==0 else 1.0
					var gx=cen.x+sx_s*(r.size.x*0.49+sin(frame*0.06+j*2.5)*5.0)
					var gy=by-fposmod(float(frame)*(1.2+float(j%2)*0.5)+float(j)*64.0,r.size.y)
					var ga2=sin(clampf((by-gy)/r.size.y,0.0,1.0)*PI)*0.86*sa2
					star_spark(Vector2(gx,gy),9.0+4.0*sin(frame*0.14+j),2.4,alpha(GOLD if j%3!=0 else crimson,ga2),frame*0.05+j)

		3:
			# === 五条悟：苍赫双球旋合+六眼冷光 -> 无量空处超光速星流+3D无限星轨+茈涡+∞ -> 浮空星尘 ===
			var hand_p=Vector2(lx+r.size.x*0.51,ty+r.size.y*0.72)
			var eyes_p=Vector2(lx+r.size.x*0.50,ty+r.size.y*0.36)
			var cyan_g=Color("7be6ff")
			var violet_g=Color("c48cff")
			if t<14:
				var u=float(t)/14.0
				var p=u*u
				# Twin Lapse Blue & Reversal Red spheres spiralling inward around his two raised fingers!
				var sep=84.0*(1.0-p*0.86)+6.0
				var orb_a=u*PI*2.4
				var bp=hand_p+Vector2(cos(orb_a)*sep,sin(orb_a)*sep*0.58)
				var rp=hand_p-Vector2(cos(orb_a)*sep,sin(orb_a)*sep*0.58)
				lightning_bolt(bp,rp,alpha(violet_g,0.55+0.42*p),alpha(LIGHT,0.9),3.5+2.5*p,float(t)*0.5,4,12.0*(1.0-p*0.5))
				for k in 5:
					draw_circle(bp,22.0-float(k)*3.4,alpha(Color("1672ff"),0.28))
					draw_circle(rp,22.0-float(k)*3.4,alpha(Color("ff1846"),0.28))
				draw_circle(bp,6.0,LIGHT);draw_circle(rp,6.0,LIGHT)
				# Gravitational lensing arcs bending inward around his silhouette
				var lr=136.0*(1.0-p*0.35)
				draw_tilted_ring(cen,lr*0.82,lr*0.32,0.38+u*0.8,alpha(cyan_g,0.38+0.5*p),2.2)
				draw_tilted_ring(cen,lr*0.82,lr*0.32,-0.38-u*0.8,alpha(violet_g,0.35+0.48*p),2.0)
				# Cool Six-Eyes cyan horizontal lens-flare shining across his blindfold!
				var fl_w=24.0+86.0*p
				taper_slash(eyes_p-Vector2(fl_w,0),eyes_p+Vector2(fl_w,0),7.5*p+1.5,alpha(cyan_g,0.45+0.52*p))
				taper_slash(eyes_p-Vector2(fl_w*0.7,0),eyes_p+Vector2(fl_w*0.7,0),2.6*p+0.8,alpha(LIGHT,0.5+0.5*p))
			elif t<36:
				var dt=float(t-14)
				var u=dt/22.0
				var e_out=1.0-pow(1.0-u,3.0)
				var fa=pow(1.0-u,1.35)
				# Brief cosmic white-violet singularity flash on Blue+Red fusion
				if dt<4.0:
					var sf=1.0-dt/4.0
					box(lx,ty,r.size.x,r.size.y,alpha(Color("e6d4ff"),sf*0.55))
					star_spark(hand_p,118.0*sf,20.0*sf,alpha(LIGHT,sf),dt*0.2)
				# Translucent Hollow Purple cosmic vortex glowing subtly behind/around hand
				art(4,hand_p,165.0+72.0*e_out,165.0+72.0*e_out,1,dt*0.14,fa*0.52,Color(1.25,0.55,1.5,1.0))
				# 36 crisp thin Unlimited Void hyperspace warp star-streams radiating from outer halo!
				for j in 36:
					var ang=TAU*j/36.0+sin(float(j)*4.7)*0.06
					var dv=Vector2.from_angle(ang)
					var r0=76.0+54.0*e_out+fmod(float(j)*17.0,22.0)
					var r1=r0+38.0+58.0*fa
					var p0=cen+Vector2(dv.x*r0*0.86,maxf(top-cen.y,dv.y*r0*1.04))
					var p1=cen+Vector2(dv.x*r1*0.86,maxf(top-cen.y,dv.y*r1*1.04))
					var sc_s=LIGHT if j%3==0 else (cyan_g if j%3==1 else violet_g)
					draw_line(p0,p1,alpha(sc_s,fa*0.88),2.2 if j%3==0 else 1.5)
				# 3 tilted 3D gyroscope Infinity orbital rings expanding majestically around Gojo!
				var or_rx=92.0+68.0*e_out
				draw_tilted_ring(cen,or_rx,or_rx*0.36,0.42+dt*0.03,alpha(cyan_g,fa*0.92),3.4*fa+0.8)
				draw_tilted_ring(cen,or_rx*1.06,or_rx*0.34,-0.46-dt*0.025,alpha(violet_g,fa*0.88),2.8*fa+0.8)
				draw_tilted_ring(cen,or_rx*0.76,or_rx*0.96,0.12+dt*0.015,alpha(LIGHT,fa*0.78),2.0*fa+0.6)
				# Floating luminous 「∞」 glyph over his white hair!
				if dt<18.0:
					brush(cen.x,maxf(114.0,ty+46.0),"∞",66,alpha(cyan_g,(1.0-dt/18.0)*0.82),1)
				# Crisp Six-Eyes sparkle glint at outer corners
				for j in 4:
					var ang=j*PI*0.5+0.48
					var gp=cen+Vector2(cos(ang)*108.0,maxf(top-cen.y,sin(ang)*138.0))*(0.86+0.26*e_out)
					star_spark(gp,26.0*fa,5.2*fa,alpha(LIGHT if j%2==0 else cyan_g,fa),dt*0.09+j)
			elif t<64:
				var dt=float(t-36);var u=dt/28.0;var fk=pow(1.0-u,2.0)
				draw_tilted_ring(cen,128.0+16.0*u,46.0+6.0*u,0.42+u*0.4,alpha(cyan_g,fk*0.58),2.2*fk)
				draw_tilted_ring(cen,128.0+16.0*u,46.0+6.0*u,-0.42-u*0.4,alpha(violet_g,fk*0.48),1.8*fk)
				outline(lx-3,ty-3,r.size.x+6,r.size.y+6,alpha(cyan_g,fk*0.78),2.6)
			# Steady Gojo serene cosmic stardust & subtle orbiting infinity particles
			var sa3=smoothstep(34.0,52.0,float(t))
			if sa3>0.01:
				for j in 8:
					var ang=frame*0.032+TAU*float(j)/8.0
					var st=cen+Vector2(cos(ang)*(r.size.x*0.52),sin(ang)*(r.size.y*0.48))
					draw_circle(st,2.2+float(j%2),alpha(LIGHT if j%2==0 else (cyan_g if j%3==0 else violet_g),0.78*sa3))
				star_spark(Vector2(rx-12.0,ty+24.0),11.0+4.0*sin(frame*0.1),2.5,alpha(cyan_g,0.72*sa3),frame*0.04)

		4:
			# === 两面宿傩：血月威压+6道斩线描格+赤瞳闪光 -> 伏魔御厨子全斩线齐爆+双血月刃+血灰风暴 -> 焚灰幻斩 ===
			var blood=Color("ff1438")
			var eye_l=Vector2(lx+r.size.x*0.34,ty+r.size.y*0.38)
			var eye_r=Vector2(lx+r.size.x*0.66,ty+r.size.y*0.38)
			var slash_vecs=[
				[Vector2(-132,-135),Vector2(138,142)],
				[Vector2(136,-128),Vector2(-134,136)],
				[Vector2(-146,-46),Vector2(146,-74)],
				[Vector2(-142,84),Vector2(144,58)],
				[Vector2(-74,-162),Vector2(56,162)],
				[Vector2(82,-158),Vector2(-62,162)]]
			if t<14:
				var u=float(t)/14.0
				var p=u*u
				# Ominous crimson Malevolent Shrine shadow tightening around card edges
				outline(lx+4,ty+4,r.size.x-8,r.size.y-8,alpha(Color("28020c"),0.45+0.4*p),14.0)
				outline(lx-2,ty-2,r.size.x+4,r.size.y+4,alpha(blood,0.4+0.55*p),3.0)
				# 6 razor-thin Dismantle/Cleave targeting laser lines snapping sequentially across portrait!
				var show_c=clampi(int(t/2)+1,1,slash_vecs.size())
				for ci in show_c:
					var p0=cen+slash_vecs[ci][0]
					var p1=cen+slash_vecs[ci][1]
					p0.y=maxf(top-4.0,p0.y);p1.y=maxf(top-4.0,p1.y)
					var prog=clampf((float(t)-float(ci)*2.0)/2.5,0.0,1.0)
					draw_line(p0,p0.lerp(p1,prog),alpha(blood,0.72+0.28*p),1.8)
					draw_line(p0,p0.lerp(p1,prog),alpha(LIGHT,0.45+0.4*p),0.8)
				# Sinister glowing scarlet eyes igniting right before Malevolent Shrine cuts!
				if t>=6:
					var eg=float(t-6)/8.0
					taper_slash(eye_l-Vector2(28.0*eg,0),eye_l+Vector2(28.0*eg,0),5.5*eg+1.0,alpha(blood,eg))
					taper_slash(eye_r-Vector2(28.0*eg,0),eye_r+Vector2(28.0*eg,0),5.5*eg+1.0,alpha(blood,eg))
					star_spark(eye_l,18.0*eg,3.8*eg,alpha(LIGHT,eg),0.0)
					star_spark(eye_r,18.0*eg,3.8*eg,alpha(LIGHT,eg),0.0)
			elif t<36:
				var dt=float(t-14)
				var u=dt/22.0
				var e_out=1.0-pow(1.0-u,3.0)
				var fa=pow(1.0-u,1.4)
				# Brief pitch-black + scarlet slash-flash on frame 0..2
				if dt<3.0:
					box(lx,ty,r.size.x,r.size.y,alpha(Color("080105"),(1.0-dt/3.0)*0.68))
				# ALL 6 targeting lines DETONATE into violent wide crimson-white razor slashes past the card!
				for ci in slash_vecs.size():
					var scale_s=0.88+0.34*e_out
					var p0=cen+slash_vecs[ci][0]*scale_s
					var p1=cen+slash_vecs[ci][1]*scale_s
					p0.y=maxf(top-4.0,p0.y);p1.y=maxf(top-4.0,p1.y)
					taper_slash(p0,p1,(17.0 if ci<2 else 12.0)*fa+1.8,alpha(blood,fa*0.95))
					taper_slash(p0,p1,(5.5 if ci<2 else 3.8)*fa+0.8,alpha(LIGHT,fa*0.98))
				# Twin opposing cursed crescent blades (art 5) ripping across the outer flanks!
				var b_a=sin(minf(1.0,u*1.35)*PI)*0.88
				if b_a>0.03:
					art(5,Vector2(lx-14.0-18.0*e_out,cen.y),138,108,-1,-0.22,b_a)
					art(5,Vector2(rx+14.0+18.0*e_out,cen.y-12.0),138,108,1,0.22,b_a)
				# Storm of 24 rising blood-ash embers + calligraphy 「斩」
				for j in 24:
					var ex=cen.x+sin(float(j)*2.7+dt*0.14)*(r.size.x*0.58+28.0*e_out)
					var ey=maxf(top,by-fmod(float(j)*37.0+dt*(9.5+float(j%4)*2.5),r.size.y+58.0))
					draw_circle(Vector2(ex,ey),(2.2+float(j%3)*1.1)*fa,alpha(blood if j%3!=0 else Color("ff7854"),fa*0.92))
				if dt<16.0:
					brush(cen.x,ty+72.0,"斩",76,alpha(blood,(1.0-dt/16.0)*0.78),1)
			elif t<64:
				var dt=float(t-36);var u=dt/28.0;var fk=pow(1.0-u,2.0)
				# Cooling faint scarlet cut-scars fading cleanly out
				for ci in 2:
					var p0=cen+slash_vecs[ci][0]*1.06;var p1=cen+slash_vecs[ci][1]*1.06
					p0.y=maxf(top-4.0,p0.y);p1.y=maxf(top-4.0,p1.y)
					taper_slash(p0,p1,4.0*fk,alpha(blood,fk*0.62))
				outline(lx-3,ty-3,r.size.x+6,r.size.y+6,alpha(blood,fk*0.76),2.8)
			# Steady Sukuna menacing rising blood-ash embers & occasional phantom razor glint
			var sa4=smoothstep(34.0,52.0,float(t))
			if sa4>0.01:
				for j in 9:
					var sx_s=-1.0 if j%2==0 else 1.0
					var ex=cen.x+sx_s*(r.size.x*0.5+sin(frame*0.07+j*2.3)*7.0)
					var ey=by-fposmod(float(frame)*(1.5+float(j%3)*0.55)+float(j)*42.0,r.size.y+12.0)
					var ea4=sin(clampf((by-ey)/r.size.y,0.0,1.0)*PI)*0.84*sa4
					draw_circle(Vector2(ex,ey),2.0+float(j%2),alpha(blood if j%3!=0 else Color("ff6e4a"),ea4))
				if frame%48<5:
					var sl_y=ty+65.0+fmod(float(frame)*31.0,190.0)
					taper_slash(Vector2(lx-8.0,sl_y+26.0),Vector2(rx+8.0,sl_y-28.0),4.5*sa4,alpha(blood,0.75*sa4))
					taper_slash(Vector2(lx-4.0,sl_y+24.0),Vector2(rx+4.0,sl_y-26.0),1.6*sa4,alpha(LIGHT,0.85*sa4))
	# Clean subtle ongoing side-accent border breath in steady state
	if t>=36:
		var steady_a=smoothstep(36.0,54.0,float(t))
		var pulse_s=0.5+0.5*sin(frame*0.09+float(id))
		outline(lx-3,ty-3,r.size.x+6,r.size.y+6,alpha(sc,(0.22+0.24*pulse_s)*steady_a),2.0)

func select_ui():
	box(0,0,1280,720,Color("080917d9"))
	box(0,0,1280,85,Color("080916cc"))
	for n in 3:stripe(47+n*12,28,7,32,[SIDE[0],LIGHT,SIDE[1]][n],14)
	brush(107,61,"夜轨对决",46)
	box(313,24,2,41,Color("927143"))
	brush(331,59,"咒潮",38,GOLD)
	txt(435,55,"NIGHT RAIL    /    VOL. 03",16,DIM,0,true)
	button(748,24,144,40,"F4  "+("全键盘" if layout==0 else "紧凑键位"),"layout",DIM,false,16)
	button(905,24,124,40,["M  声音开","M  仅音效","M  静音"][vol],"audio",DIM,false,16)
	button(1042,24,187,40,"F1   招式与改键","help",GOLD,false,17)
	txt(55,119,"1P   A / D   鼠标左键",17,SIDE[0])
	txt(640,119,"选 择 出 战 角 色",19,LIGHT,1)
	txt(1225,119,"2P   ← / →   鼠标右键",17,SIDE[1],2)
	var burst_queue=[]
	for id in 5:
		var x=53+id*237
		var col=Color(Duel.COLORS[id])
		var a=picked[0]==id
		var b=picked[1]==id
		var sel=a or b
		var focus=SIDE[0] if a else SIDE[1]
		var area=Rect2(x,139,226,336)
		buttons.append([area,id])
		var hovered=over(area)
		var active_s=-1
		var bt=999
		if a and b:
			active_s=0 if pick_fx[0].t<=pick_fx[1].t else 1
			bt=pick_fx[active_s].t
		elif a:
			active_s=0;bt=pick_fx[0].t
		elif b:
			active_s=1;bt=pick_fx[1].t
		var base_y=136.0 if sel or hovered else 144.0
		var base_h=341.0 if sel or hovered else 325.0
		var base_w=226.0
		# Bespoke per-character kinetic card curves matching each hero's style!
		var card_sc=1.0
		var in_zoom=1.0
		var jit=Vector2.ZERO
		var lum=1.0 if sel or hovered else 0.82
		var pan_y=5.0+5.0*sin(frame*.018+id)
		var pan_x=0.0
		if sel and active_s>=0:
			if bt<14:
				var u=float(bt)/14.0
				var p=u*u
				match id:
					0: # Yuji: tight fist coil + escalating punch-charge tremor
						card_sc=1.0-0.048*p;in_zoom=1.0+0.11*p
						jit=Vector2(sin(float(bt)*4.2),cos(float(bt)*3.4))*4.8*p;lum=1.0+0.26*p
					1: # Megumi: sinks calmly downward into shadow tide
						card_sc=1.0-0.025*p;in_zoom=1.0+0.07*p
						jit=Vector2(0.0,7.5*p);lum=1.0-0.14*p
					2: # Nobara: sharp cock-back lean & bright glint focus
						card_sc=1.0-0.036*p;in_zoom=1.0+0.09*p
						jit=Vector2(-3.5*p,sin(float(bt)*3.2)*2.4*p);lum=1.0+0.32*p
					3: # Gojo: effortless weightless levitation lift
						card_sc=1.0-0.015*p;in_zoom=1.0+0.08*p
						jit=Vector2(0.0,-6.5*p);lum=1.0+0.24*p
					4: # Sukuna: icy predatory stillness building dark tension
						card_sc=1.0-0.030*p;in_zoom=1.0+0.12*p
						jit=Vector2(sin(float(bt)*5.1)*2.2*p,0.0);lum=1.0-0.18*p
			elif bt<36:
				var dt=float(bt-14)
				match id:
					0: # Yuji: explosive punch pop + heavy hit-recoil
						card_sc=1.0+0.11*exp(-dt*0.22)*cos(dt*0.46)
						in_zoom=1.04+0.19*exp(-dt*0.24)*cos(dt*0.36)
						jit=Vector2(sin(dt*4.8),cos(dt*3.7))*9.5*exp(-dt*0.26)
						lum=1.0+0.44*exp(-dt*0.30)
					1: # Megumi: fluid upward shadow surge out of the ink pool
						card_sc=1.0+0.065*exp(-dt*0.20)*sin(dt*0.34+0.6)
						in_zoom=1.03+0.12*exp(-dt*0.22)
						jit=Vector2(0.0,-9.0*exp(-dt*0.18))
						lum=1.0+0.26*exp(-dt*0.24)
					2: # Nobara: rhythmic double-tap hammer resonance bounce
						card_sc=1.0+0.09*exp(-dt*0.21)*cos(dt*0.58)
						in_zoom=1.04+0.15*exp(-dt*0.22)*cos(dt*0.52)
						jit=Vector2(cos(dt*3.8)*4.5,sin(dt*5.0)*5.5)*exp(-dt*0.26)
						lum=1.0+0.40*exp(-dt*0.28)
					3: # Gojo: smooth transcendent spatial expansion (zero frantic shake!)
						card_sc=1.0+0.08*exp(-dt*0.18)*cos(dt*0.28)
						in_zoom=1.04+0.16*exp(-dt*0.20)
						jit=Vector2(0.0,-6.0*exp(-dt*0.15))
						lum=1.0+0.48*exp(-dt*0.26)
					4: # Sukuna: sharp razor horizontal slice-snap impulse!
						card_sc=1.0+0.095*exp(-dt*0.25)*cos(dt*0.42)
						in_zoom=1.05+0.18*exp(-dt*0.26)
						jit=Vector2((12.0 if int(dt)%2==0 else -12.0)*exp(-dt*0.34),0.0)
						lum=1.0+0.36*exp(-dt*0.28)
			elif bt<64:
				var dt=float(bt-36)
				var u=dt/28.0
				var k=pow(1.0-u,2.0)
				card_sc=1.0+0.016*k
				in_zoom=1.025+0.025*k
				lum=1.0+0.08*k
			else:
				in_zoom=1.025+0.010*sin(frame*0.048+float(id))
				pan_x=3.5*sin(frame*0.036+float(id)*1.7)
		var cw=base_w*card_sc
		var ch=base_h*card_sc
		var cx=float(x)+(base_w-cw)*0.5+jit.x
		var cy=base_y+(base_h-ch)*0.5+jit.y
		var r=Rect2(cx,cy,cw,ch)
		box(cx+4,cy+6,cw,ch,Color("050611c0"))
		portrait_ex(id,r,in_zoom,pan_x,pan_y,Color(lum,lum,lum,1.0))
		fade(cx,cy+ch-131,cw,131,Color("090818"),.0,.98,46)
		box(cx,cy+ch-15,cw,15,Color("090818ee"))
		stripe(cx+13,cy+ch-31,4,16,col,5)
		txt(cx+30,cy+ch-15,Duel.ROLES[id],16,col,0,false,3)
		brush(cx+17,cy+ch-44,Duel.NAMES[id],35 if id==2 else 39,LIGHT)
		txt(cx+cw-16,cy+ch-15,"0"+str(id+1),18,alpha(LIGHT,.8),2,true)
		if sel or hovered:
			var b_col=focus if sel else col
			if sel and active_s>=0 and bt>=14 and bt<22:
				b_col=b_col.lerp(LIGHT,1.0-float(bt-14)/8.0)
			outline(cx-1,cy-1,cw+2,ch+2,b_col,3.5 if sel else 3.0)
			box(cx,cy+ch-2,cw,3,b_col)
		else:outline(cx-1,cy-1,cw+2,ch+2,Color("464554"),1)
		for s in 2:
			if picked[s]!=id:continue
			var u_tag=cx+(68.0 if s==1 and a else 0.0)
			stripe(u_tag-1,cy,58,31,SIDE[s],12)
			txt(u_tag+31,cy+23,seat(s),18,INK,1,s==0 or mode!=2)
		if a and b:box(cx+cw*0.5,cy+ch-2,cw*0.5,4,SIDE[1])
		if sel and active_s>=0:
			burst_queue.append([id,active_s,r,bt])
	# Pass B: Render each character's completely bespoke 3-stage manifestation FX above the card row
	for item in burst_queue:
		draw_pick_burst_fx(item[0],item[1],item[2],item[3])
	for i in 2:
		var x=51+i*599
		var id=picked[i]
		var c=SIDE[i]
		box(x,497,577,91,Color("101326ed"))
		box(x,497,4,91,c)
		txt(x+18,528,seat(i)+"   "+Duel.NAMES[id],21,c)
		txt(x+554,526,device(i),15,DIM,2)
		for j in 3:
			var u=x+18+j*183
			var tip=bind_text(i)[j+1] if i==0 or mode==0 else ["一","二","奥"][j]
			box(u,543,37,27,alpha(c,.14))
			txt(u+18,563,tip,16,c,1)
			txt(u+48,564,Duel.MOVES[id][j],18,GOLD if j==2 else LIGHT)
	button(51,606,310,57,"S    模式  /  "+MODES[mode],"mode",LIGHT,false,20)
	button(375,606,346,57,"W    场地  /  "+MAPS[stage],"stage",LIGHT,false,20)
	button(736,606,491,57,"开始对决      ENTER   ››","go",GOLD,true,23)
	txt(640,698,"开局两格   /   小技能命中 +1   /   普攻不回咒力   /   脱身 −1   /   F11 全屏",16,DIM,1)

func help_ui():
	buttons.clear()
	box(0,0,1280,720,Color("07091ce0"))
	box(90,40,1100,640,Color("10142c"))
	outline(90,40,1100,640,Color("565e86"))
	txt(128,94,"招式与按键",31)
	var hint="点击下方键位修改" if capture<0 else "按下新按键，Esc 取消"
	if notice_time>0:hint=notice
	txt(346,90,hint,17,SIDE[1] if notice_time>0 else DIM)
	button(680,62,148,42,"恢复本套默认","reset_keys",DIM,false,16)
	button(842,62,155,42,"F4   切换键位","layout",DIM,false,16)
	button(1010,62,141,42,"Esc   返回","help",GOLD,false,16)
	txt(129,148,"行动",18,DIM)
	for j in 7:txt(431+j*109,148,ACT[j],18,DIM,1)
	for i in 2:
		var y=162+i*50
		box(122,y,1036,43,alpha(SIDE[i],.085))
		txt(136,y+29,["1P    WASD","2P    方向键"+("  +  数字小键盘" if layout==0 else "")][i],18,SIDE[i])
		for j in 7:
			var u=431+j*109
			var r=Rect2(u-45,y+5,90,33)
			buttons.append([r,10+i*7+j])
			var selected=capture==i*7+j
			draw_rect(r,GOLD if selected else alpha(SIDE[i],.27 if over(r) else .085))
			txt(u,y+29,"?" if selected else labels[layout][i][j],19,INK if selected else SIDE[i],1)
	txt(136,292,"手柄   左摇杆 / 十字键",17,GOLD)
	for j in 7:txt(431+j*109,292,PAD_LABEL[j],18,GOLD,1)
	box(122,309,1036,1,Color("3a4167"))
	for i in 2:
		var id=picked[i]
		var x=130+i*530
		txt(x,344,seat(i)+"    "+Duel.NAMES[id]+"  /  "+Duel.ROLES[id],21,SIDE[i])
		txt(x,375,"普攻 · "+Normals.NOTES[id],15,LIGHT)
		for j in 3:
			var y=405+37*j
			txt(x,y,Duel.MOVES[id][j],16,GOLD if j==2 else LIGHT)
			txt(x+96,y,Duel.TIPS[id][j],15,DIM)
	box(122,507,1036,1,Color("3a4167"))
	txt(132,547,"每局两格起步。小技能命中一次回一格，多段只算一次。普攻、受击和奥义均不回咒力。",18)
	txt(132,582,"按住普攻，连打十段触发保护。受击时用方向 + 脱身，消耗一格。强化一格，奥义四格。",18)
	txt(132,618,"N 表示数字小键盘。单手柄双人时控制 2P，单人时控制 1P。训练时 F2 切换咒力规则。",17,DIM)
	txt(132,652,"Esc 暂停     ·     Tab 选人     ·     退格键 重开     ·     M 声音     ·     F11 全屏     ·     每局 90 秒，先得两分获胜",16,DIM)

func render_fx(t):
	var v=1.0-float(t.t)/float(t.n)
	var o=t.o
	var c=t.c
	var d=t.d
	var r=t.r
	var a=1.0-v
	var e=int(t.get("e",0))
	match t.k:
		"ghost":
			var gp=e if e>0 else 2
			var g_lean=0.12 if gp in [2,13,14,15] else 0.06
			actor(int(r),gp,o,2.74,d,alpha(c,a*.44),false,g_lean)
		"dust":
			var cnt=6 if e>0 else 4
			for j in cnt:
				var spread=(j-cnt*.5+.5)*18.0
				var p=o+Vector2(-d*(16.0+v*r*.65)+spread,-(6.0+v*24.0+j*3.0))
				var rad=(12.0+j%3*5.0)*(0.5+v*0.9)
				draw_circle(p,rad,alpha(Color("c6d2f0"),a*.26))
				draw_circle(p+Vector2(0,-2),rad*.55,alpha(LIGHT,a*.16))
		"cast_burst":
			var emp=e>=10
			var rad=r*(.28+v*.92)
			draw_arc(o,rad,0,TAU,40,alpha(c,a*.85),9.0*a+1.5)
			draw_arc(o,rad*.76,0,TAU,32,alpha(LIGHT,a*.82),2.5)
			if emp:
				draw_arc(o,rad*1.18,0,TAU,44,alpha(GOLD,a*.9),5.0*a+1.2)
			for j in (10 if emp else 6):
				var ang=TAU*j/(10.0 if emp else 6.0)+v*1.4
				var dir_v=Vector2.from_angle(ang)
				draw_line(o+dir_v*rad*.55,o+dir_v*rad*1.22,alpha(GOLD if emp and j%2==0 else c,a*.82),3.5*a+1.0)
			star_spark(o,r*.42*a,r*.14*a,alpha(LIGHT,a*.9),v*2.0)
		"blackflash":
			var big_bf=e>=2
			var rad=r*(.52+v*1.28)*(1.22 if big_bf else 1.0)
			var crimson=Color("ff1630")
			if v<.42:
				var dark_a=(1.0-v/.42)*(.58 if big_bf else .42)
				draw_circle(o,rad*.54,alpha(Color("050208"),dark_a))
				draw_arc(o,rad*.56,0,TAU,38,alpha(crimson,(1.0-v/.42)*.95),8.0)
			art(3,o,rad*1.48,rad*1.36,d,v*.45,minf(1.0,a*1.75),Color("ff3d3d"))
			var bolts=14 if big_bf else 10
			for j in bolts:
				var ang=TAU*j/float(bolts)+sin(t.n*3.1+j)*0.22
				var tip=o+Vector2.from_angle(ang)*rad*(1.12+.36*sin(j*5.3+v*4.0))
				lightning_bolt(o,tip,alpha(crimson,a),alpha(Color("07020b"),a),11.5*a+2.4,j*7.1+t.n,7,30.0*a+7.0)
			if a>0.05:
				for j in (10 if big_bf else 7):
					var ang=TAU*j/float(10 if big_bf else 7)+0.4
					var dir_v=Vector2.from_angle(ang)
					var sp=o+dir_v*rad*(.38+v*.98)
					var ortho=dir_v.orthogonal()*(11.0*a+2.2)
					draw_colored_polygon([sp+dir_v*30.0*a,sp+ortho,sp-dir_v*12.0*a,sp-ortho],alpha(Color("08030d"),a*.94))
					draw_line(sp+dir_v*30.0*a,sp-dir_v*12.0*a,alpha(crimson,a*.95),2.4)
			draw_arc(o,rad*.94,0,TAU,44,alpha(crimson,a*.92),8.0*a+1.4)
			draw_arc(o,rad*.76,0,TAU,38,alpha(Color("08030c"),a*.85),4.5*a+1.0)
			draw_arc(o,rad*1.12,0,TAU,44,alpha(GOLD if big_bf else crimson,a*.58),3.0*a+0.8)
			star_spark(o,rad*.64*a,rad*.16*a,alpha(LIGHT,minf(1.0,a*1.5)),v*1.2)
			if v<.30:
				star_spark(o,rad*.30,rad*.09,alpha(Color("08030c"),1.0-v/.30),v*1.2)
		"divergent_dash":
			var cyan=Color("3be6ff")
			var flame=Color("ff4b36")
			for j in 13:
				var seed_y=sin(j*2.7)*52.0
				var shift=fmod(j*37.0,r*.38)
				var u=o+Vector2(d*(r*v*.65+shift),seed_y)
				var seg=d*(r*(.62+.38*sin(j*1.9))*(1.0-.70*v))
				taper_slash(u,u+Vector2(seg,-4.0),9.5*a+1.8,alpha(cyan if j%2==0 else flame,a*.88))
				taper_slash(u,u+Vector2(seg*.85,-3.0),3.2*a+0.7,alpha(LIGHT,a*.85))
			for j in 4:
				var cx=o.x+d*r*(.20+j*.22)*(0.5+0.5*v)
				ellipse(Vector2(cx,o.y),14.0+v*24.0,42.0+j*13.0,alpha(cyan if j%2==0 else flame,a*.72),3.8*a+1.2)
		"divergent_mark":
			var cyan=Color("3be6ff")
			var flame=Color("ff4b36")
			var squeeze=1.0-v*.55
			draw_arc(o,r*.78*squeeze,0,TAU,34,alpha(cyan,.65+.35*v),5.5)
			draw_arc(o,r*.52*squeeze,0,TAU,30,alpha(flame,.7+.3*v),4.0)
			for j in 6:
				var ang=j*TAU/6.0+v*4.8
				var pt=o+Vector2.from_angle(ang)*r*.68*squeeze
				star_spark(pt,18.0,5.5,alpha(LIGHT if j%2==0 else cyan,.9),ang)
			lightning_bolt(o-Vector2(r*.5*squeeze,0),o+Vector2(r*.5*squeeze,0),alpha(cyan,.85),alpha(LIGHT,.9),3.2,v*12.0,4,14.0)
		"divergent_pop":
			var cyan=Color("3be6ff")
			var flame=Color("ff4b36")
			var rad=r*(.42+v*1.22)
			draw_arc(o+Vector2(-d*18,0),rad*1.16,0,TAU,42,alpha(cyan,a*.92),10.5*a+1.8)
			draw_arc(o,rad*.88,0,TAU,38,alpha(flame,a*.95),8.5*a+1.4)
			draw_arc(o,rad*.62,0,TAU,32,alpha(LIGHT,a*.92),3.2)
			ellipse(o+Vector2(0,82),rad*1.15,rad*.28,alpha(cyan,a*.72),3.8*a+1.0)
			for j in 14:
				var ang=TAU*j/14.0+v*.6
				var dir_v=Vector2.from_angle(ang)
				var p0=o+dir_v*rad*.28
				var p1=o+dir_v*rad*(1.22+0.2*sin(j*3.0))
				taper_slash(p0,p1,9.0*a+1.4,alpha(cyan if j%2==0 else flame,a*.9))
				taper_slash(p0,p1,3.2*a+0.6,alpha(LIGHT,a*.85))
			star_spark(o,rad*.58*a,rad*.16*a,alpha(LIGHT,a),v*1.6)
		"shadow_pool":
			var grow=smoothstep(0.0,0.22,v)*clampf(a*3.2,0.0,1.0)
			var rx=r*(.62+.65*grow)
			var ry=rx*.25
			ellipse(o,rx,ry,alpha(Color("04090c"),grow*.90))
			ellipse(o,rx*1.06,ry*1.06,alpha(c,grow*.92),3.0)
			ellipse(o,rx*.76,ry*.76,alpha(c,grow*.62),1.6)
			ellipse(o,rx*.45,ry*.45,alpha(LIGHT,grow*.35),1.2)
			if grow>0.05:
				for j in 10:
					var ang=j*TAU/10.0+v*2.4
					var base=o+Vector2(cos(ang)*rx*.78,sin(ang)*ry*.78)
					var h_rise=(44.0+34.0*sin(v*6.5+j*1.7))*grow
					var tip=base+Vector2(sin(v*8.0+j)*18.0,-h_rise)
					var hw=11.0*grow
					draw_colored_polygon(PackedVector2Array([base+Vector2(-hw,0),tip,base+Vector2(hw,0)]),alpha(Color("05100e"),grow*.88))
					draw_colored_polygon(PackedVector2Array([base+Vector2(-hw*.48,0),tip,base+Vector2(hw*.48,0)]),alpha(c,grow*.68))
		"shadow_claw":
			var rad=r*(.58+v*.85)
			for j in range(-1,3):
				var off=Vector2(d*(j-.5)*20.0,(j-.5)*24.0)
				var a0=-1.22+j*.12
				var a1=0.78+j*.12
				if d==-1:
					a0=PI-a0;a1=PI-a1
				var cur=lerpf(a0,a1,minf(1.0,v*2.2+.35))
				taper_arc(o+off-Vector2(d*rad*.25,0),rad*.90,a0,cur,20.0*a+2.5,alpha(Color("061210"),a*.94),14)
				taper_arc(o+off-Vector2(d*rad*.25,0),rad*.88,a0,cur,11.5*a+1.2,alpha(c,a*.95),14)
				taper_arc(o+off-Vector2(d*rad*.25,0),rad*.87,a0,cur,4.2*a,alpha(LIGHT,a*.95),12)
			for j in 11:
				var ang=TAU*j/11.0+v
				var p=o+Vector2.from_angle(ang)*rad*(.32+v*1.05)
				draw_circle(p,5.5*a+1.6,alpha(Color("050d0c"),a*.9))
				draw_circle(p,2.4*a+0.9,alpha(c,a*.92))
		"nue_bolt":
			var sky=o-Vector2(d*46.0,530.0)
			var jade=Color("49e1ae")
			var electric=Color("b6fff0")
			var w_col=(48.0 if e>0 else 32.0)*a
			if v<.52:
				draw_line(sky,o,alpha(jade,a*.42),w_col*2.9)
				draw_line(sky,o,alpha(electric,a*.84),w_col*1.15)
				draw_line(sky,o,alpha(LIGHT,a*.98),w_col*.48)
			for j in (6 if e>0 else 4):
				var top_p=sky+Vector2((j-2.5)*36.0,0)
				lightning_bolt(top_p,o+Vector2((j-2.5)*26.0,0),alpha(jade,a),alpha(LIGHT,a),9.0*a+2.0,j*11.0+t.n,7,38.0)
			ellipse(o,r*(.52+v*1.05),r*(.19+v*.28),alpha(Color("050c0c"),a*.65))
			ellipse(o,r*(.52+v*1.05),r*(.19+v*.28),alpha(jade,a*.95),6.0*a+1.4)
			ellipse(o,r*(.36+v*.82),r*(.14+v*.22),alpha(LIGHT,a*.92),2.6)
			for j in 14:
				var ang=TAU*j/14.0+v*.9
				var fp=o+Vector2(cos(ang)*r*(.25+v*1.15),-25.0-v*135.0-sin(j*3.0)*55.0)
				draw_colored_polygon([fp+Vector2(-9,5),fp+Vector2(10,-6),fp+Vector2(2,6)],alpha(Color("091416"),a*.94))
				draw_line(fp+Vector2(-8,4),fp+Vector2(9,-5),alpha(jade,a*.85),1.8)
		"nail_flash":
			star_spark(o,r*(.58+v*.65)*a,r*.16*a,alpha(GOLD,a),v*1.8)
			star_spark(o,r*(.36+v*.42)*a,r*.08*a,alpha(LIGHT,a),v*1.8)
			draw_arc(o,r*(.24+v*.88),0,TAU,28,alpha(GOLD,a*.88),4.5*a+1.2)
			draw_arc(o,r*(.16+v*.62),0,TAU,24,alpha(Color("ff3254"),a*.72),2.2)
		"nail_pierce":
			var rad=r*(.42+v*.96)
			art(2,o+Vector2(d*v*20.0,0),rad*.72,rad*1.08,1,-d*PI*.5,a*.98)
			draw_arc(o,rad*.84,0,TAU,32,alpha(GOLD,a*.94),6.0*a+1.2)
			taper_slash(o,o-Vector2(d*rad*2.2,0),5.5*a+1.0,alpha(Color("ff3254"),a*.85))
			for j in 8:
				var ang=TAU*j/8.0+0.3
				var dir_v=Vector2.from_angle(ang)
				taper_slash(o+dir_v*rad*.2,o+dir_v*rad*1.28,5.5*a+1.0,alpha(Color("ff4d6d") if j%3==0 else GOLD,a*.92))
			star_spark(o,rad*.62*a,rad*.16*a,alpha(LIGHT,a),v*2.0)
		"hairpin":
			var rad=r*(.50+v*1.12)
			var cnt=8 if e>0 else 6
			if v<.45:
				draw_line(o-Vector2(0,320.0),o+Vector2(0,50.0),alpha(GOLD,a*.34),44.0*a)
				draw_line(o-Vector2(0,320.0),o+Vector2(0,50.0),alpha(LIGHT,a*.75),12.0*a)
			for j in cnt:
				var ang=-PI*.92+float(j)*PI*.84/float(cnt-1)+v*.15
				var dir_v=Vector2(cos(ang),sin(ang))
				var pos=o+dir_v*rad*(.32+v*.72)
				taper_slash(o,pos+dir_v*42.0,5.5*a+1.2,alpha(Color("ff294e"),a*.88))
				art(2,pos,rad*.52,rad*.88,1,ang+PI*.5,a)
			draw_arc(o,rad*1.02,0,TAU,42,alpha(GOLD,a*.95),9.0*a+1.6)
			draw_arc(o,rad*.72,0,TAU,34,alpha(Color("ff294e"),a*.88),5.0*a+1.0)
			star_spark(o,rad*.66*a,rad*.18*a,alpha(LIGHT,a),v*1.9)
		"thread_bind":
			var rad=r*(1.08-v*.35)
			var crimson=Color("ff294e")
			for j in 12:
				var ang=TAU*j/12.0+v*.95
				var outer_p=o+Vector2.from_angle(ang)*rad*1.65
				taper_slash(outer_p,o,5.0*a+1.2,alpha(crimson,a*.92))
				draw_line(outer_p,o,alpha(GOLD,a*.52),1.2)
			for layer in 2:
				var r_hex=rad*(.72 if layer==0 else .50)
				var dir_s=1.5 if layer==0 else -2.0
				var ring_pts=PackedVector2Array()
				for j in 6:ring_pts.append(o+Vector2.from_angle(TAU*j/6.0+v*dir_s)*r_hex)
				for j in 6:draw_line(ring_pts[j],ring_pts[(j+1)%6],alpha(GOLD if layer==0 else crimson,a*.9),3.0-layer*.8)
		"resonance":
			var rad=r*(.52+v*1.08)
			var crimson=Color("ff294e")
			var top_p=o-Vector2(0,400.0*(1.0-minf(1.0,v*2.5))+96.0)
			if v<.6:
				draw_line(o-Vector2(0,540.0),o,alpha(GOLD,a*.45),84.0*a)
				draw_line(o-Vector2(0,540.0),o,alpha(LIGHT,a*.92),26.0*a)
			art(2,top_p,rad*.96,rad*1.42,1,0.0,minf(1.0,a*1.5))
			for j in 10:
				var ang=TAU*j/10.0+v*.5
				var dv=Vector2.from_angle(ang)
				var end_p=o+Vector2(dv.x*rad*1.55,-88.0+dv.y*rad*.85)
				taper_slash(o-Vector2(0,88.0),end_p,5.5*a+1.2,alpha(crimson,a*.92))
				if j%2==0:art(2,o+Vector2(dv.x*rad*(.55+v*.65),-88.0+dv.y*rad*.45),rad*.4,rad*.65,1,ang+PI*.5,a*.9)
			ellipse(o,rad*1.18,rad*.36,alpha(GOLD,a*.95),7.0*a+1.6)
			ellipse(o,rad*.84,rad*.26,alpha(crimson,a*.90),4.5*a+1.2)
			ellipse(o,rad*.54,rad*.16,alpha(LIGHT,a*.88),2.4)
			star_spark(o-Vector2(0,75.0),rad*.88*a,rad*.22*a,alpha(LIGHT,a),v*1.1)
		"blue_pull":
			var cyan=Color("4db8ff")
			var deep=Color("0e38ff")
			var shrink=1.0-v*.52
			var rad=r*(.64+.62*shrink)
			art(4,o,rad*1.52,rad*1.52,d,-v*5.2,a*.98,Color("82dcff"))
			for j in 16:
				var ang=TAU*j/16.0-v*3.2
				var p0=o+Vector2.from_angle(ang)*rad*(1.42-v*.62)
				var p1=o+Vector2.from_angle(ang+0.24)*rad*(.20+0.18*a)
				taper_slash(p0,p1,5.0*a+1.0,alpha(cyan if j%2==0 else LIGHT,a*.88))
			draw_circle(o,rad*.24*a+5.0,alpha(Color("050d26"),a*.95))
			draw_arc(o,rad*.26*a+6.0,0,TAU,28,alpha(LIGHT,a*.98),3.2)
			draw_arc(o,rad*(1.12-v*.48),0,TAU,40,alpha(deep,a*.92),6.8*a+1.2)
			draw_arc(o,rad*(0.82-v*.35),0,TAU,34,alpha(cyan,a*.82),3.5*a+0.8)
		"red_blast":
			var red=Color("ff193c")
			var rad=r*(.38+v*1.28)
			for k in 9:
				draw_circle(o,rad*(.74-k*.074),alpha(red,a*.16))
			draw_arc(o,rad*1.12,0,TAU,44,alpha(red,a*.95),9.5*a+1.6)
			draw_arc(o,rad*.84,0,TAU,38,alpha(Color("ff7fa0"),a*.86),5.5*a+1.0)
			draw_arc(o,rad*.58,0,TAU,32,alpha(LIGHT,a*.92),3.0)
			for j in 18:
				var ang=TAU*j/18.0+v*.28
				var dir_v=Vector2.from_angle(ang)
				var p0=o+dir_v*rad*.18
				var p1=o+dir_v*rad*(1.24+.28*sin(j*4.0))
				taper_slash(p0,p1,11.0*a+1.8,alpha(red,a*.92))
				taper_slash(p0,p1,3.8*a+0.7,alpha(LIGHT,a*.90))
			star_spark(o,rad*.56*a,rad*.16*a,alpha(LIGHT,a*.98),v*1.4)
			draw_circle(o,rad*.18*a+5.0,alpha(LIGHT,a*.98))
		"purple_boom":
			var violet=Color("b646ff")
			var magenta=Color("ff44d2")
			var rad=r*(.48+v*1.32)
			for k in 9:
				draw_circle(o,rad*(.90-k*.085),alpha(violet,a*.19))
			art(4,o,rad*1.75,rad*1.75,d,v*4.0,a*.96,Color(1.35,0.42,1.5,1.0))
			draw_circle(o,rad*.24*a+6.0,alpha(Color("090314"),a*.90))
			star_spark(o,rad*.72*a,rad*.18*a,alpha(Color("f5ccff"),a*.95),v*2.0)
			for j in 12:
				var ang=TAU*j/12.0+v*1.5
				lightning_bolt(o,o+Vector2.from_angle(ang)*rad*1.34,alpha(magenta,a),alpha(LIGHT,a),7.8*a+1.6,j*9.0+t.n,5,28.0)
			draw_arc(o,rad*1.16,0,TAU,48,alpha(violet,a*.95),11.0*a+1.8)
			draw_arc(o,rad*.90,0,TAU,40,alpha(magenta,a*.88),5.5*a+1.0)
			draw_arc(o,rad*.68,0,TAU,36,alpha(LIGHT,a*.92),3.5)
		"void_burst":
			var rad=r*(.30+v*1.48)
			var cyan=Color("7be6ff")
			if v<.48:
				draw_circle(o,rad*.75,alpha(Color("050512"),(1.0-v/.48)*.62))
			draw_arc(o,rad,0,TAU,52,alpha(LIGHT,a*.98),13.0*a+2.2)
			draw_arc(o,rad*.92,0,TAU,48,alpha(cyan,a*.92),6.5*a+1.4)
			draw_arc(o,rad*.74,0,TAU,44,alpha(Color("b678ff"),a*.82),4.0*a+1.0)
			for j in 22:
				var ang=TAU*j/22.0+v*.25
				var dir_v=Vector2.from_angle(ang)
				taper_slash(o+dir_v*rad*.52,o+dir_v*rad*1.42,6.0*a+1.2,alpha(LIGHT if j%2==0 else cyan,a*.88))
		"slash_cast":
			var a0=-1.18
			var a1=0.98
			if d==-1:
				a0=PI-a0;a1=PI-a1
			taper_arc(o,r*(.68+v*.40),a0,a1,24.0*a+2.5,alpha(c,a*.92),16)
			taper_arc(o,r*(.65+v*.40),a0,a1,8.5*a+1.2,alpha(LIGHT,a*.98),14)
		"dismantle":
			var ang_off=(float(e%4)-1.5)*0.42
			var rad=r*(.92+v*.52)
			art(5,o,rad*1.78,rad*1.08,d,ang_off+v*.18,a*.94)
			var dir_v=Vector2.from_angle(ang_off-(0.55 if d==1 else PI-0.55))
			taper_slash(o-dir_v*rad*1.32,o+dir_v*rad*1.32,16.5*a+2.2,alpha(c,a*.95))
			taper_slash(o-dir_v*rad*1.25,o+dir_v*rad*1.25,6.0*a+1.0,alpha(LIGHT,a*.98))
			for j in 9:
				var sp=o+dir_v*(j-4.0)*rad*.26+dir_v.orthogonal()*sin(j*4.3)*34.0*v
				draw_circle(sp,4.8*a+1.2,alpha(Color("120309"),a*.9))
		"cleave_web":
			var crimson=Color("ff2046")
			var squeeze=1.15-v*.45
			for j in 8:
				var ang=j*PI/8.0+0.15
				var dir_v=Vector2.from_angle(ang)
				var len=r*1.08*squeeze
				taper_slash(o-dir_v*len,o+dir_v*len,6.0,alpha(crimson,.65+.35*v))
				taper_slash(o-dir_v*len*.88,o+dir_v*len*.88,2.2,alpha(LIGHT,.5+.5*v))
			draw_arc(o,r*.78*squeeze,0,TAU,32,alpha(crimson,.85),2.8)
		"cleave_pop":
			var crimson=Color("ff1e42")
			var rad=r*(.76+v*.72)
			art(5,o,rad*1.85,rad*1.15,d,0.22+v*.15,a*.94)
			art(5,o,rad*1.78,rad*1.15,-d,-0.22-v*.15,a*.90)
			for s in [-1.0,1.0]:
				var dir_v=Vector2.from_angle(s*0.62)
				taper_slash(o-dir_v*rad*1.48,o+dir_v*rad*1.48,20.0*a+2.5,alpha(crimson,a*.98))
				taper_slash(o-dir_v*rad*1.40,o+dir_v*rad*1.40,7.2*a+1.2,alpha(LIGHT,a*.98))
			draw_arc(o,rad*.86,0,TAU,36,alpha(crimson,a*.85),6.5*a+1.2)
			for j in 12:
				var ang=TAU*j/12.0+v*.7
				var p=o+Vector2.from_angle(ang)*rad*(.38+v*1.02)
				draw_circle(p,5.8*a+1.2,alpha(Color("110308"),a*.9))
		"shrine_slash":
			var crimson=Color("ff183e")
			var rad=r*(.84+v*.64)
			var base_ang=[-0.62,0.62,0.08,1.38][e%4]
			art(5,o,rad*1.92,rad*1.18,1 if e%2==0 else -1,base_ang,a*.92)
			for k in range(-2,3):
				var ang=base_ang+k*0.20
				var dir_v=Vector2.from_angle(ang)
				var off=dir_v.orthogonal()*k*28.0
				taper_slash(o+off-dir_v*rad*1.38,o+off+dir_v*rad*1.38,18.0*a+2.4,alpha(crimson,a*.95))
				taper_slash(o+off-dir_v*rad*1.30,o+off+dir_v*rad*1.30,6.2*a+1.0,alpha(LIGHT,a*.98))
			for j in 12:
				var p=o+Vector2(sin(j*5.7+e)*rad*1.0,cos(j*3.9+e)*rad*.62)
				draw_circle(p,5.2*a+1.2,alpha(Color("120308"),a*.88))
		"shrine_sever":
			var crimson=Color("ff1238")
			var rad=r*(.96+v*.82)
			art(5,o,rad*2.25,rad*1.38,1,0.35,a*.96)
			art(5,o,rad*2.25,rad*1.38,-1,-0.35,a*.96)
			for j in 10:
				var ang=j*PI/10.0+v*.12
				var dir_v=Vector2.from_angle(ang)
				taper_slash(o-dir_v*rad*1.68,o+dir_v*rad*1.68,22.0*a+2.8,alpha(crimson,a*.98))
				taper_slash(o-dir_v*rad*1.60,o+dir_v*rad*1.60,7.8*a+1.2,alpha(LIGHT,a*.98))
			draw_arc(o,rad*1.08,0,TAU,48,alpha(crimson,a*.95),11.0*a+1.8)
			draw_arc(o,rad*.82,0,TAU,40,alpha(LIGHT,a*.9),4.0)
			star_spark(o,rad*.82*a,rad*.20*a,alpha(LIGHT,a),0.78)
		"bolt":
			art(3,o,r*(1.08+v),r*(.98+v),d,v*.3,minf(1,a*2))
			for j in 5:
				var tip=o+Vector2.from_angle(j*PI*.4+v*.4)*r*(v+.75)
				lightning_bolt(o,tip,alpha(c,a),alpha(INK if c.r>.7 else LIGHT,a),7.5*a+1.2,j*9.0+t.n,5,18.0)
		"claw":
			for j in 3:
				var offset=o+Vector2(17*j,0)
				var v1=Vector2(d*43,-68)*(v+.55)
				draw_line(offset-v1,offset+v1,alpha(c,a),9*a+1)
				draw_line(offset-v1,offset+v1,alpha(LIGHT,a),3*a+1)
		"nail":
			for j in range(-1,2):
				art(2,o+Vector2(r*.47*j,v*72-62),r*.88,r*1.18,d,0,a)
			draw_arc(o,r*(v+.37),0,TAU,38,alpha(c,a),7*a+1)
		"orbit":
			if c.r>.85:
				for k in 8:draw_circle(o,r*(.69-k*.072),alpha(c,a*.13))
				draw_circle(o,r*.19,alpha(LIGHT,a))
			else:art(4,o,r*(.72+v),r*(.72+v),d,v*2.8,a)
			for j in 4:draw_arc(o,r*(v+.4),j*PI/2+v,j*PI/2+v+1.34,26,alpha(c,a),5*a+.5)
		"cut":
			art(5,o,r*1.5,r*.91,d,v*.23,a*.82)
			if r>140:art(5,o,r*1.44,r*.95,-d,-v*.12,a*.62)
		"punch_hit":
			var rad=r*(.45+v*.85)
			ellipse(o+Vector2(d*rad*.22,0),rad*.36,rad*.82,alpha(c,a*.88),5.5*a+1.0)
			ellipse(o+Vector2(d*rad*.12,0),rad*.22,rad*.54,alpha(LIGHT,a*.9),2.2)
			for j in (7 if e>0 else 5):
				var ang=(float(j)-3.0)*.34+sin(t.n+j)*.12
				if d==-1:ang=PI-ang
				var dir_v=Vector2.from_angle(ang)
				var p0=o+dir_v*rad*.18
				var p1=o+dir_v*rad*(1.05+0.25*sin(j*3.1))
				taper_slash(p0,p1,7.5*a+1.2,alpha(GOLD if j%2==0 and e>0 else c,a*.88))
				taper_slash(p0,p1,2.6*a+0.5,alpha(LIGHT,a*.9))
			star_spark(o,rad*.55*a,rad*.14*a,alpha(LIGHT,a),0.35+v)
		"rise_gust":
			var h_col=r*(.8+v*.95)
			var base_p=o+Vector2(0,26)
			var top_p=o-Vector2(-d*24.0*v,h_col)
			taper_slash(base_p,top_p,(24.0 if e>0 else 16.0)*a+2.0,alpha(c,a*.82))
			taper_slash(base_p,top_p,(9.0 if e>0 else 6.0)*a+1.0,alpha(LIGHT,a*.94))
			for j in (4 if e>0 else 3):
				var u=float(j)/3.0
				var cen=base_p.lerp(top_p,u)
				ellipse(cen,(24.0+j*12.0)*(0.6+0.6*v),9.0+j*3.0,alpha(GOLD if j%2==1 and e>0 else c,a*.78),2.6*a+0.8)
			for j in 6:
				var sp=o+Vector2(sin(j*3.2+v*4.0)*36.0,-v*h_col*(0.4+j*.14))
				draw_circle(sp,3.5*a+1.0,alpha(GOLD if j%2==0 else LIGHT,a*.88))
		"shock_cone":
			var rad=r*(.4+v*.95)
			for j in 3:
				var shift=Vector2(d*(rad*.15+j*rad*.24),0)
				var rx=(14.0+j*8.0)*(0.5+0.7*v)
				var ry=rad*(.78-j*.16)
				ellipse(o+shift,rx,ry,alpha(LIGHT if j==1 else c,a*(.86-j*.18)),(5.0-j*1.2)*a+1.0)
			for j in 6:
				var ang=(float(j)-2.5)*0.26
				if d==-1:ang=PI-ang
				var dir_v=Vector2.from_angle(ang)
				taper_slash(o+dir_v*rad*.15,o+dir_v*rad*1.22,7.0*a+1.2,alpha(c,a*.85))
				taper_slash(o+dir_v*rad*.2,o+dir_v*rad*1.05,2.5*a+0.5,alpha(LIGHT,a*.9))
		"floor_wave":
			var rad=r*(.45+v*.95)
			ellipse(o+Vector2(d*rad*.25,0),rad*.95,rad*.24,alpha(Color("050e0c"),a*.65))
			ellipse(o+Vector2(d*rad*.25,0),rad*.95,rad*.24,alpha(c,a*.92),4.5*a+1.0)
			ellipse(o+Vector2(d*rad*.18,0),rad*.62,rad*.15,alpha(LIGHT,a*.85),2.0)
			for j in 6:
				var px=o.x+d*(rad*.2+float(j)*rad*.15)
				var py=o.y-sin(v*PI)*24.0-float(j%3)*12.0
				draw_colored_polygon(PackedVector2Array([Vector2(px-6,o.y),Vector2(px+d*10,py),Vector2(px+6,o.y)]),alpha(Color("071513"),a*.85))
				draw_line(Vector2(px,o.y),Vector2(px+d*10,py),alpha(c,a*.82),1.8)
		"ink_hit":
			var rad=r*(.45+v*.88)
			draw_arc(o,rad*.72,0,TAU,28,alpha(Color("050e0c"),a*.85),7.0*a+1.5)
			draw_arc(o,rad*.74,0,TAU,28,alpha(c,a*.92),3.0*a+0.8)
			for j in (7 if e>0 else 5):
				var ang=TAU*j/float(7 if e>0 else 5)+v*.6
				var dir_v=Vector2.from_angle(ang)
				taper_slash(o+dir_v*rad*.18,o+dir_v*rad*1.12,9.0*a+1.4,alpha(Color("05100e"),a*.88))
				taper_slash(o+dir_v*rad*.22,o+dir_v*rad*1.05,3.6*a+0.6,alpha(c,a*.92))
				draw_circle(o+dir_v*rad*(.55+v*.65),4.5*a+1.2,alpha(Color("061210"),a*.88))
		"bell_hit":
			var rad=r*(.42+v*.95)
			draw_arc(o,rad*.92,0,TAU,34,alpha(c,a*.92),6.0*a+1.2)
			draw_arc(o,rad*.62,0,TAU,28,alpha(Color("ff4866") if e>0 else LIGHT,a*.86),3.2*a+0.8)
			for j in 6:
				var ang=TAU*j/6.0+v*.8+float(e)*.4
				var dir_v=Vector2.from_angle(ang)
				taper_slash(o+dir_v*rad*.35,o+dir_v*rad*1.18,5.5*a+1.0,alpha(GOLD,a*.9))
			star_spark(o,rad*.65*a,rad*.14*a,alpha(LIGHT,a),0.78+v*.6)
		"space_hit":
			var rad=r*(.42+v*.92)
			var hex=PackedVector2Array()
			for j in 6:
				hex.append(o+Vector2.from_angle(TAU*j/6.0+v*.9)*rad*.78)
			for j in 6:
				draw_line(hex[j],hex[(j+1)%6],alpha(c,a*.9),3.2*a+0.8)
			draw_arc(o,rad*(.95 if e>0 else .64),0,TAU,32,alpha(LIGHT,a*.85),2.4)
			if e>0:
				draw_arc(o,rad*.54,0,TAU,26,alpha(Color("b482ff"),a*.8),2.2)
			star_spark(o,rad*.56*a,rad*.12*a,alpha(LIGHT,a),v*1.4)
		"hit","burst","vanish":
			var size=r*(.38+v*.92)
			if t.k=="burst":size=minf(size,238)
			var n=7 if t.k=="hit" else 16
			var seed_ang=float(e)*0.65+float(t.n)*0.3
			for j in n:
				var ang=seed_ang+(float(j)-float(n)*.5)*(0.44 if t.k=="hit" else TAU/float(n))
				if t.k=="hit" and d==-1:ang=PI-ang
				var ray=Vector2.from_angle(ang)
				var p0=o+ray*size*(.22+sin(3*j)*.15)
				var p1=o+ray*size*(.95+sin(5*j)*.26)
				taper_slash(p0,p1,(8.0 if t.k=="hit" else 10.0)*a+1.4,alpha(GOLD if e>=10 and j%2==0 else c,a*.9))
				taper_slash(p0,p1,3.0*a+0.5,alpha(LIGHT,a*.92))
			if t.k=="hit":
				ellipse(o+Vector2(d*size*.12,0),size*.45,size*.78,alpha(c,a*.76),4.0*a+0.8)
				if e>=10:draw_arc(o,size*.95,0,TAU,32,alpha(GOLD,a*.85),3.2*a+0.8)
			else:
				draw_arc(o,size*.82,0,TAU,34,alpha(c,a*.88),6.0*a+1.0)
			if v<.62:
				star_spark(o,size*.72*a,size*.18*a,alpha(Color("fffbc2"),a),seed_ang+v*.8)
			draw_circle(o,4.0+size*.15,alpha(LIGHT,a*.92))
		"ring":
			draw_arc(o,r*(.21+v),0,TAU,40,alpha(c,a*.82),a*8.5+1)
			draw_arc(o,r*(.16+v),0,TAU,40,alpha(LIGHT,a*.82),2.2)
		"arc":
			var a0=-1.22+v*.72
			var a1=0.36+v*.95
			if d==-1:
				a0=PI-a0;a1=PI-a1
			taper_arc(o,r*(.62+v*.38),a0,a1,(16.0+float(e)*2.0)*a+2.0,alpha(c,a*.86),16)
			taper_arc(o,r*(.58+v*.38),a0,a1,(6.5+float(e))*a+1.0,alpha(LIGHT,a*.92),14)
		"streak":
			var cnt=10 if e>=3 else 7
			for j in cnt:
				var sy=sin(j*2.4+t.n)*40.0
				var shift=fmod(j*29.0,r*.32)
				var u=o+Vector2(d*(r*v*.7+shift),sy)
				var seg=d*(r*(.5+.4*cos(j*1.7))*(1.0-.76*v))
				taper_slash(u,u+Vector2(seg,-4.0),6.0*a+1.2,alpha(LIGHT if j%3==0 else c,a*.80))

func art(id,o,w,h,dir=1,angle=0.0,opacity=1.0,tint=Color.WHITE):
	var r=Rect2(512*(id%3)+1,512*int(id/3)+1,510,510)
	draw_set_transform(o+cam,angle,Vector2(dir,1))
	draw_texture_rect_region(ARTS,Rect2(-.5*w,-.5*h,w,h),r,alpha(tint,opacity))
	draw_set_transform(cam)

func sigil(o,rx,ry,c,t,fade_in=1.0):
	var cl=alpha(c,.84*fade_in)
	ellipse(o,rx,ry,alpha(c,.09*fade_in))
	ellipse(o,rx,ry,cl,2)
	ellipse(o,rx*.88,ry*.88,alpha(c,.57*fade_in),1.4)
	for n in 16:
		var a=n*PI/8+t*.037
		var point=Vector2(rx*cos(a),ry*sin(a))
		draw_line(o+point*.9,o+point*1.03,cl,2 if n%2==0 else 1)
		if n%4==0:
			draw_line(o+point*.87,o-point*.87,alpha(c,fade_in*.33),1)
			draw_circle(o+point,3,cl)
func field():
	if game.domain_left<=0:return
	var id=game.domain
	var c=Color(Duel.COLORS[id])
	var f=game.focal
	var left=game.domain_left
	var t=[64,77,64,116,85][id]-left
	var a=clampf(minf(left/13.,.4+t/8.),0,1)
	box(0,0,1280,720,alpha(Color("040310"),.70*a))
	for i in 47:
		var ang=i*TAU/47+.014*sin(.18*frame+i)
		var d=Vector2(cos(ang),sin(ang))
		var o=Vector2(640,375)
		draw_line(o+d*(265+sin(i*4.3+frame*.25)*112),o+d*820,alpha(c,a*.24),float(i%4+1))
	if id!=0:
		var region=Rect2((id-1)%2*836+2,int((id-1)/2)*470+2,831,466)
		draw_texture_rect_region(DOMAINS,Rect2(0,0,1280,720),region,alpha(LIGHT,a*.96))
		box(0,0,1280,720,alpha(INK,.18*a))
	else:
		# Yuji Black Flash spatial distortion lattice
		for j in 12:
			var ang=TAU*j/12.0+.08*sin(game.tick*.15+j)
			var tip=Vector2(640,370)+Vector2.from_angle(ang)*760.0
			lightning_bolt(Vector2(640,370),tip,alpha(Color("ff1830"),a*.58),alpha(Color("08030c"),a*.95),8.0,j*4.3+game.tick*.15,8,28.0)
	if id==1:
		# Megumi Chimera Shadow Garden: dark floor flood & gliding ravens
		fade(0,415,1280,220,Color("03090a"),0.0,.72*a)
		for j in 3:
			var wave_r=140.0+fposmod(frame*4.5+j*120.0,360.0)
			ellipse(f,wave_r,wave_r*.26,alpha(c,a*(1.0-wave_r/500.0)*.62),2.0)
		for j in 9:
			var bx=fposmod(j*187.0+frame*(3.2+j%3),1380.0)-50.0
			var by=145.0+fmod(j*71.0,220.0)+sin(frame*.14+j)*14.0
			draw_colored_polygon([Vector2(bx-16,by+4),Vector2(bx,by-4),Vector2(bx+16,by+5),Vector2(bx,by+2)],alpha(Color("050b0d"),a*.82))
	if id in [1,2,4]:
		sigil(f,[160,188,236,218,305][id],104,c,t,a)
	if id==2:
		# Nobara Resonance: taut crimson cursed threads from straw doll to focal
		var doll=Vector2(640,210)
		for j in 3:
			var loc=Vector2(210*cos(2*PI*j/3-PI/2+t*.015),78*sin(2*PI*j/3-PI/2+t*.015))
			var v2=Vector2(210*cos(2*PI*(j+1)/3-PI/2+t*.015),78*sin(2*PI*(j+1)/3-PI/2+t*.015))
			draw_line(f+loc,f+v2,alpha(GOLD,a*.9),3.0)
			draw_line(doll,f+loc-Vector2(0,42),alpha(Color("ff294e"),a*.72),2.4)
			art(2,f+loc-Vector2(0,81+sin(frame*.14+j*2.0)*8.0),156,178,1,0,a)
	if id==3:
		# Gojo Unlimited Void: hyperspace streaming starlight & singularity rings
		var cen=Vector2(640,340)
		draw_arc(cen,74.0+sin(frame*.15)*10.0,0,TAU,44,alpha(LIGHT,a*.65),3.0)
		draw_arc(cen,112.0+cos(frame*.11)*14.0,0,TAU,48,alpha(Color("7be6ff"),a*.42),2.0)
		for i in 48:
			var ang=i*TAU/48.0+sin(i*3.1)*.08
			var phase=fposmod(frame*(5.5+i%5)+i*47.0,620.0)
			var dir_v=Vector2.from_angle(ang)
			var p0=cen+dir_v*(65.0+phase)
			var p1=cen+dir_v*(65.0+phase+22.0+phase*.18)
			draw_line(p0,p1,alpha(LIGHT if i%3==0 else Color("8ce6ff"),a*.65*(phase/620.0)),1.8)
	if id==4:
		# Sukuna Malevolent Shrine: rising blood-ash embers & flashing domain cuts
		for i in 24:
			var ex=fposmod(i*139.0+sin(frame*.05+i)*40.0,1280.0)
			var ey=630.0-fposmod(frame*(2.4+i%4)+i*53.0,510.0)
			draw_circle(Vector2(ex,ey),2.0+i%3,alpha(Color("ff3250"),a*.68))
		for k in 3:
			if (frame+k*7)%11<3:
				var cx=f.x+sin(frame*1.7+k*5.0)*230.0
				var cy=f.y-90.0+cos(frame*2.3+k*3.0)*75.0
				var dir_v=Vector2.from_angle(k*1.1+frame*.4)
				draw_line(Vector2(cx,cy)-dir_v*95.0,Vector2(cx,cy)+dir_v*95.0,alpha(Color("ff2046"),a*.62),3.5)
				draw_line(Vector2(cx,cy)-dir_v*85.0,Vector2(cx,cy)+dir_v*85.0,alpha(LIGHT,a*.75),1.2)
	brush(635,320,Duel.MARKS[id],176,alpha(c,.18*a),1)

func draw_zone(z):
	var c=z.color
	var o=z.o
	var p=o-Vector2(0,92)
	var d=z.dir
	var pulse=sin(frame*.24)*.4+.6
	if z.wait>0 and z.kind not in ["mine","wolf","nova","crescent"]:
		if z.ult and z.kind not in ["talon","anvil","bind"]:return
		var f=1.0-float(z.wait)/float(maxi(1,z.age+z.wait))
		if z.kind not in ["aftershock","follow"]:
			if not z.ult:
				sigil(o,z.radius,z.depth,GOLD if z.boost else c,z.age)
			if not (z.kind=="anvil" and z.wait>18):
				ellipse(o,z.radius*(1.0-f)+1.0,z.depth*(1.0-f)+1.0,alpha(LIGHT,.86),2.2)
		match z.kind:
			"aftershock":
				var cyan=Color("3be6ff")
				draw_arc(p,48.0*(1.1-f*.5),0,TAU,28,alpha(cyan,.45+.5*f),3.8)
				draw_arc(p,30.0*(1.1-f*.5),0,TAU,24,alpha(Color("ff4b36"),.5+.5*f),3.0)
			"talon":
				var bird_p=p-Vector2(d*(1.0-f)*205.0,305.0*(1.0-f)+18.0)
				ellipse(bird_p-Vector2(0,42),84.0+24.0*f,22.0,alpha(Color("051210"),.58))
				ellipse(bird_p-Vector2(0,42),78.0+20.0*f,18.0,alpha(Color("49e1ae"),.52),2.0)
				if f>.25:
					var ba=clampf((f-.25)*1.3,0.0,1.0)
					lightning_bolt(bird_p,o,alpha(Color("49e1ae"),ba),alpha(LIGHT,ba*.94),5.2,frame*.4,6,22.0)
					lightning_bolt(bird_p+Vector2(d*24,-12),o+Vector2(-d*36,0),alpha(Color("9effdf"),ba*.72),alpha(LIGHT,ba*.8),2.6,frame*.5+3.1,5,16.0)
				for j in 5:
					var trail=bird_p+Vector2(d*(22+j*18),-18-j*14)
					taper_slash(trail,trail+Vector2(d*46,-38),5.5-j*.6,alpha(Color("49e1ae"),.68))
				art(1,bird_p,264 if z.ult else 244,230 if z.ult else 214,d,d*.22,.98)
			"gravity":
				var sz=96.0+168.0*f
				for k in 4:draw_circle(p,sz*.48-k*14.0,alpha(Color("1e78ff"),.14))
				art(4,p,sz,sz,d,-f*4.8,.98,Color("8ae0ff"))
				for j in 12:
					var ang=TAU*j/12.0-f*3.6
					var p0=p+Vector2.from_angle(ang)*(sz*1.08*(1.0-f*.45))
					taper_slash(p0,p+Vector2.from_angle(ang)*sz*.18,5.0,alpha(Color("78d6ff") if j%2==0 else LIGHT,.82))
				draw_arc(p,sz*.34,0,TAU,32,alpha(Color("8ce6ff"),.85),2.8)
				draw_circle(p,14.0+11.0*f,alpha(Color("040c24"),.94))
			"chime","anvil":
				if z.kind=="anvil" and z.wait>18:return
				var f_n=f if z.kind=="chime" else clampf(1.0-float(z.wait)/18.0,0.0,1.0)
				var nail_p=p-Vector2(0,220.0*(1.0-f_n))
				draw_line(o-Vector2(0,340),o,alpha(GOLD,.26+.3*f_n),26.0*(1.0-f_n*.5))
				art(2,nail_p,196 if z.ult else 182,216 if z.ult else 199)
				star_spark(nail_p+Vector2(0,48),36.0*f_n,10.0*f_n,alpha(GOLD,.9),f_n*2.0)
			"bind":
				for j in 6:
					var ang=TAU*j/6.0+f*1.8
					var q=p+Vector2.from_angle(ang)*z.radius*(1.15-f*.45)
					draw_line(q,p,alpha(Color("ff294e"),.45+.5*f),2.6)
			"follow":
				for j in 4:
					var ang=j*PI*.25+0.15
					var dir_v=Vector2.from_angle(ang)
					draw_line(p-dir_v*95.0*(1.1-f*.3),p+dir_v*95.0*(1.1-f*.3),alpha(Color("ff2046"),.55+.45*f),3.0)
		return
	if z.wait>0 and z.kind=="nova":
		var f_n=1.0-float(z.wait)/13.0
		var split=float(z.wait)*9.5
		var orb_ang=f_n*PI*1.35
		var off_v=Vector2(cos(orb_ang)*split*.55,sin(orb_ang)*split)
		var blue_p=p+Vector2(d*50,0)-off_v
		var red_p=p+Vector2(d*50,0)+off_v
		lightning_bolt(blue_p,red_p,alpha(Color("c666ff"),.78),alpha(LIGHT,.92),4.5,frame*.5,4,14.0)
		for k in 8:
			draw_circle(blue_p,52.0-4.5*k,alpha(Color("1572ff"),.24))
			draw_circle(red_p,52.0-4.5*k,alpha(Color("ff1745"),.24))
		draw_circle(blue_p,15,LIGHT)
		draw_circle(red_p,15,LIGHT)
		if z.wait<=3:
			star_spark(p+Vector2(d*50,0),130.0*(1.0-z.wait*.25),32.0,alpha(Color("e6b8ff"),.95),f_n*3.0)
	if z.wait>0 and z.kind!="mine":return
	match z.kind:
		"mine":
			sigil(o,z.radius,z.depth,c,z.age,.6+pulse*.38)
			ellipse(o,z.radius*.62,z.depth*.62,alpha(Color("ff3254"),.45+.35*pulse),2.0)
			var pts=[]
			for j in range(-1,2):
				var bob=sin(frame*.15+j*1.7)*6.5
				var np=o+Vector2(j*26.0,(-36.0 if j else -54.0)+bob)
				pts.append(np)
				art(2,np,76,78 if j else 108,1,j*.26)
				star_spark(np-Vector2(0,18),16.0*pulse,4.0*pulse,alpha(GOLD,.82),frame*.18+j)
			for k in 3:
				var pa=pts[k]
				var pb=pts[(k+1)%3]
				draw_line(pa,pb,alpha(Color("ff2e56"),.55+.35*pulse),2.6)
				draw_line(pa,pb,alpha(GOLD,.65*pulse),1.2)
		"wolf":
			var bob=6.0*sin(z.age*.46)
			ellipse(o,96,17,alpha(Color("04090c"),.7))
			ellipse(o,96,17,alpha(c,.62),2.0)
			for j in 7:
				var tp=p+Vector2(-d*(46.0+j*24.0),14.0+sin(z.age*.55+j)*15.0)
				draw_circle(tp,21.0-j*2.4,alpha(Color("051210"),.56-j*.06))
				taper_slash(tp+Vector2(d*14,0),tp-Vector2(d*46.0,sin(j)*10.0),7.0-j*.7,alpha(c,.78-j*.09))
			taper_slash(p+Vector2(d*56,-14+bob),p-Vector2(d*82,-4+bob),10.0,alpha(Color("7bffd0"),.62))
			art(0,p-Vector2(32*d,-18+bob),256 if z.boost else 242,180 if z.boost else 170,d,d*sin(z.age*.46)*.06)
		"needle":
			var glow_c=GOLD if not z.boost else Color("ff9e44")
			taper_slash(p+Vector2(d*36,0),p-Vector2(d*165,0),13.0,alpha(glow_c,.74))
			taper_slash(p+Vector2(d*30,0),p-Vector2(d*132,0),4.5,alpha(LIGHT,.96))
			for s in 2:
				var ribbon=PackedVector2Array()
				for j in 10:
					var rx=p.x-d*j*14.5
					var ry=p.y+sin(z.age*.72+j*.85+s*PI)*13.0
					ribbon.append(Vector2(rx,ry))
				for j in 9:
					draw_line(ribbon[j],ribbon[j+1],alpha(Color("ff3254") if s==0 else GOLD,.82*(1.0-j*.09)),2.6)
			art(2,p,108,136,1,-d*PI*.5)
			star_spark(p+Vector2(d*28,0),26,7,alpha(LIGHT,.96),z.age*.42)
		"nova":
			# True Hollow Purple annihilation orb + ground scorch wake
			ellipse(o,142,26,alpha(Color("160428"),.76))
			ellipse(o,142,26,alpha(Color("c666ff"),.78),2.8)
			for j in 8:
				var sx=o.x-d*(j*26.0+fmod(z.age*9.0,26.0))
				var sy=o.y-fposmod(z.age*4.0+j*19.0,56.0)
				draw_circle(Vector2(sx,sy),3.5-j*.3,alpha(Color("e680ff"),.78-j*.08))
			for j in 9:
				var wy=sin(j*2.1)*82.0
				var tail_len=280.0+j*34.0
				taper_slash(p+Vector2(d*28.0,wy*.45),p+Vector2(-d*tail_len,wy),17.0-j*.9,alpha(Color("9d2bff"),.44))
				taper_slash(p+Vector2(d*18.0,wy*.3),p+Vector2(-d*tail_len*.75,wy*.6),6.0,alpha(Color("ff80ff"),.42))
			for j in 11:draw_circle(p,178-j*9,Color(.58,.08,.98,.18))
			art(4,p,292,292,d,z.age*.12,.98,Color(1.38,0.44,1.52,1.0))
			for j in 5:draw_circle(p,68-j*9,Color(.14,.02,.28,.36))
			for j in 4:draw_circle(p,40-j*7,Color(.92,.62,1,.28))
			draw_circle(p,16,Color(1,0.94,1,0.98))
			star_spark(p,96,18,alpha(Color("f5ccff"),.85),z.age*.1)
			ellipse(p,162,48,alpha(Color("e680ff"),.76),3.0)
			ellipse(p,54,142,alpha(Color("8ce6ff"),.45),2.0)
			for j in 6:
				var ang=j*TAU/6.0+z.age*.18
				lightning_bolt(p+Vector2.from_angle(ang)*32.0,p+Vector2.from_angle(ang+.45)*174.0,alpha(Color("ff5ce4"),.9),alpha(LIGHT,.95),4.8,z.age+j*7.0,5,20.0)
		"crescent":
			var tilt=.22 if z.o.y>510 else -.24
			ellipse(o,72,14,alpha(Color("ff1e42"),.42),1.8)
			for j in 6:
				var tp=p+Vector2(-d*(22+j*22),sin(j*1.7)*22.0)
				taper_slash(tp+Vector2(d*12,0),tp-Vector2(d*56,0),6.0-j*.6,alpha(Color("ff1a40"),.68-j*.09))
			var ca0=-1.12+tilt
			var ca1=1.12+tilt
			var cb0=-0.96+tilt
			var cb1=0.96+tilt
			if d==-1:
				ca0=PI-ca0;ca1=PI-ca1
				cb0=PI-cb0;cb1=PI-cb1
			taper_arc(p-Vector2(d*26,0),96.0 if z.boost else 84.0,ca0,ca1,26.0,alpha(Color("ff163c"),.86),18)
			taper_arc(p-Vector2(d*20,0),92.0 if z.boost else 80.0,cb0,cb1,11.0,alpha(LIGHT,.96),16)
			taper_arc(p-Vector2(d*42,0),76.0 if z.boost else 66.0,cb0,cb1,12.0,alpha(Color("08020c"),.62),14)
			art(5,p,206 if z.boost else 188,158 if z.boost else 144,d,tilt,.96)

func sync_visuals():
	if vis.size()!=2 or vis[0].id!=game.f[0].id or vis[1].id!=game.f[1].id or vis[0].tick>game.tick:
		reset_visuals()
	for i in 2:
		var p=game.f[i]
		var v=vis[i]
		var anim_t=game.tick if screen=="fight" else frame
		var raw_pose=game.pose(p,anim_t)
		if screen!="fight":
			v.sx=lerpf(v.sx,1.0,0.28)
			v.sy=lerpf(v.sy,1.0,0.28)
			v.lean=lerpf(v.lean,0.0,0.28)
			v.echo_t=0
			continue
		if v.tick==game.tick:continue
		v.tick=game.tick
		if p.dir!=v.prev_dir and p.state in ["idle","run","basic"]:
			v.turn_t=5
		if v.prev_h>4.0 and p.h<=0.0:
			v.land_t=10
		if p.state=="hurt" and (v.prev_state!="hurt" or p.step<=1):
			v.hit_t=8
		if raw_pose!=v.prev_pose and p.state in ["basic","skill0","skill1","super","reprise"]:
			v.echo_pose=v.prev_pose
			v.echo_pos=v.prev_pos
			v.echo_dir=v.prev_dir
			v.echo_lean=v.lean
			v.echo_t=4
		var foot_step=(raw_pose==24 or (p.id in [0,1] and raw_pose==29) or (p.id in [2,4] and raw_pose==28))
		if p.state=="run" and foot_step and raw_pose!=v.prev_pose:
			v.step_dust.append({"o":p.pos+Vector2(-p.dir*14,0),"d":p.dir,"t":11,"n":11})
		for ds in v.step_dust.duplicate():
			ds.t-=1
			if ds.t<=0:v.step_dust.erase(ds)
		v.turn_t=maxi(0,v.turn_t-1)
		v.land_t=maxi(0,v.land_t-1)
		v.hit_t=maxi(0,v.hit_t-1)
		v.echo_t=maxi(0,v.echo_t-1)
		var t_lean=0.0
		var t_sx=1.0
		var t_sy=1.0
		match p.state:
			"idle":
				t_sx=1.0
				t_sy=1.0
				t_lean=0.0
			"run":
				t_sx=1.0
				t_sy=1.0
				t_lean=0.0
			"dash":
				var dp=clampf(float(p.step)/12.0,0.0,1.0)
				t_lean=0.12*(1.0-dp*.55)
				t_sx=1.12-0.16*dp
				t_sy=0.91+0.11*dp
			"basic":
				var m=Normals.motion(p)
				t_sx=m.scale.x
				t_sy=m.scale.y
				t_lean=m.lean
			"skill0","skill1","super","reprise":
				var cast_at=4 if p.state=="reprise" else [7,10,12][["skill0","skill1","super"].find(p.state)]
				if p.step<cast_at:
					var cp=float(p.step)/float(cast_at)
					t_sx=1.0+0.055*sin(cp*PI)
					t_sy=1.0-0.065*sin(cp*PI)
					t_lean=-0.065*sin(cp*PI)
				else:
					var pulse_s=exp(-float(p.step-cast_at)*0.32)
					if p.state=="super" and p.id==0:
						pulse_s=maxf(pulse_s,exp(-float((p.step-cast_at)%12)*0.45))
					t_sx=1.0+0.105*pulse_s
					t_sy=1.0-0.075*pulse_s
					t_lean=0.115*pulse_s
			"hurt":
				if p.h>4.0:
					t_lean=clampf(-p.vz*0.024,-0.26,0.18)
					t_sx=0.96
					t_sy=1.05
				else:
					t_lean=-0.11*(1.0-smoothstep(0.0,14.0,float(p.step)))
		if v.turn_t>0:
			t_sx*=1.0-0.18*sin(PI*float(v.turn_t)/5.0)
		if v.land_t>0:
			var lt=float(v.land_t)/10.0
			t_sx*=1.0+0.14*lt
			t_sy*=1.0-0.13*lt
		if v.hit_t>0:
			var ht=float(v.hit_t)/8.0
			t_sx*=1.0-0.10*ht
			t_sy*=1.0+0.09*ht
		v.lean=lerpf(v.lean,t_lean,0.44)
		v.sx=lerpf(v.sx,t_sx,0.48)
		v.sy=lerpf(v.sy,t_sy,0.48)
		v.prev_state=p.state
		v.prev_pose=raw_pose
		v.prev_dir=p.dir
		v.prev_h=p.h
		v.prev_pos=p.pos-Vector2(0,p.h)

func draw_startup_fx(p,o):
	if p.state not in ["skill0","skill1","super","reprise"]:return
	var cast_at=4 if p.state=="reprise" else [7,10,12][["skill0","skill1","super"].find(p.state)]
	var c=Color(Duel.COLORS[p.id])
	var d=p.dir
	if p.boost and p.state in ["skill0","skill1"] and p.step<cast_at+8:
		var ba=clampf(1.0-maxf(0.0,float(p.step-cast_at))/8.0,0.0,1.0)
		ellipse(p.pos,78.0+sin(frame*.5)*8.0,18.0,alpha(GOLD,ba*.75),2.4)
		for j in 6:
			var sp=o+Vector2(sin(frame*.25+j*1.1)*48.0,-fposmod(frame*6.0+j*32.0,165.0))
			draw_line(sp,sp-Vector2(0,18.0),alpha(GOLD,ba*.8),2.2)
	if p.step>=cast_at+4 and not (p.id==3 and p.state=="super" and p.void_cast) and not (p.id==4 and p.state=="super"):
		return
	var prog=clampf(float(p.step)/float(cast_at),0.0,1.0)
	match p.id:
		0:
			var hand=o+Vector2(-d*28.0*(1.0-prog)+d*42.0*prog,-108.0)
			if p.state=="skill0":
				for k in 5:draw_circle(hand,32.0-k*5.0,alpha(Color("3be6ff"),.24))
				draw_circle(hand,10.0,alpha(Color("ff4b36"),.85))
				star_spark(hand,24.0,7.0,alpha(LIGHT,.9),frame*.3)
			else:
				for k in 5:draw_circle(hand,36.0-k*5.5,alpha(Color("ff1630"),.24))
				draw_circle(hand,11.0,alpha(Color("08030c"),.92))
				lightning_bolt(hand,hand+Vector2.from_angle(frame*.6)*48.0,alpha(Color("ff1630"),.9),alpha(Color("08030c"),.95),4.2,frame*.4,4,12.0)
		1:
			var rx=54.0+36.0*prog
			ellipse(p.pos,rx,rx*.24,alpha(Color("04090c"),.72))
			ellipse(p.pos,rx,rx*.24,alpha(c,.85),2.0)
			for j in 4:
				var q=p.pos+Vector2(sin(frame*.22+j*1.6)*rx*.7,-prog*70.0-j*14.0)
				draw_line(q,q-Vector2(0,26.0),alpha(c,.72),2.4)
		2:
			var tip=o+Vector2(d*36.0,-128.0)
			star_spark(tip,32.0*prog+10.0,9.0,alpha(GOLD,.92),frame*.25)
			star_spark(tip,16.0*prog+5.0,4.0,alpha(LIGHT,.95),frame*.25)
		3:
			if p.state=="skill1" and p.step<10:
				var red=o+Vector2(68*d,-134)
				for n in 8:draw_circle(red,46.0-n*4.5,Color(1,.04,.16,.24))
				draw_arc(red,58.0*(1.0-prog*.65),0,TAU,28,alpha(Color("ff4268"),.85),2.2)
				draw_circle(red,12,LIGHT)
			elif p.state=="skill0" and p.step<9:
				var blue=o+Vector2(58*d,-126)
				for n in 6:draw_circle(blue,36.0-n*4.5,Color(.15,.68,1,.24))
				draw_circle(blue,9,LIGHT)
				draw_arc(blue,48.0*(1.0-prog*.6),0,TAU,24,alpha(Color("7be6ff"),.85),2.0)
			elif p.state=="super" and p.void_cast:
				var halo=o+Vector2(d*14,-154)
				draw_arc(halo,46.0+sin(frame*.2)*6.0,0,TAU,32,alpha(LIGHT,.75),2.4)
				draw_arc(halo,64.0+cos(frame*.18)*8.0,0,TAU,36,alpha(Color("7be6ff"),.52),1.6)
			elif p.state=="super" and p.step<13:
				var cen=o+Vector2(56*d,-126)
				var sp=26.0*(1.0-prog)
				draw_circle(cen+Vector2(0,-sp),14,Color("2288ff"))
				draw_circle(cen+Vector2(0,sp),14,Color("ff2248"))
				draw_circle(cen,8+6*prog,LIGHT)
		4:
			var claw=o+Vector2(d*34,-112)
			if p.state=="super":
				ellipse(p.pos,78.0,18.0,alpha(Color("ff183e"),.65),2.0)
				for j in 4:
					var q=o+Vector2(sin(frame*.18+j*1.6)*48.0,-45.0-j*28.0)
					draw_line(q,q-Vector2(0,22.0),alpha(Color("ff2244"),.72),2.4)
			else:
				star_spark(claw,28.0*prog+8.0,6.0,alpha(Color("ff1e42"),.92),0.6)
				star_spark(claw,14.0*prog+4.0,3.0,alpha(LIGHT,.95),0.6)

func victory_pose_for(t):
	if t<11:return 32
	if t<24:return 33
	return 34 if int((t-24)/14)%2==0 else 35

func draw_victory_fx(p,o,back,sc=1.0):
	var c=Color(Duel.COLORS[p.id])
	var d=p.dir
	var a=clampf(float(win_t)/18.0,0.0,1.0)
	var pulse=0.5+0.5*sin(frame*.14)
	if back:
		ellipse(o,(92.0+14.0*pulse)*sc,(21.0+3.0*pulse)*sc,alpha(c,.24*a))
		ellipse(o,(86.0+10.0*pulse)*sc,(19.0+2.0*pulse)*sc,alpha(GOLD if p.id==2 else c,.76*a),2.4*sc)
		match p.id:
			0:
				for j in 7:
					var sp=o+Vector2(sin(frame*.09+j*1.2)*58.0*sc,-fposmod(frame*3.4+j*34.0,195.0)*sc)
					taper_slash(sp,sp-Vector2(0,24.0*sc),4.8*sc,alpha(Color("ff2b3a") if j%2==0 else Color("3be6ff"),.78*a))
			1:
				ellipse(o,(118.0+18.0*pulse)*sc,26.0*sc,alpha(Color("040a0c"),.74*a))
				ellipse(o,(118.0+18.0*pulse)*sc,26.0*sc,alpha(c,.68*a),2.0*sc)
				for j in 7:
					var ang=frame*.045+j*TAU/7.0
					var fp=o+Vector2(cos(ang)*74.0*sc,(-94.0+sin(ang*2.0)*36.0)*sc)
					draw_colored_polygon([fp+Vector2(-9,11)*sc,fp+Vector2(6,-10)*sc,fp+Vector2(8,2)*sc],alpha(Color("061312"),.88*a))
					draw_line(fp+Vector2(-8,10)*sc,fp+Vector2(6,-9)*sc,alpha(c,.82*a),1.8*sc)
			2:
				sigil(o,86.0*sc,19.0*sc,GOLD,frame*.6,a*.78)
				for j in 6:
					var sp=o+Vector2(sin(frame*.08+j*1.5)*60.0*sc,-fposmod(frame*2.8+j*42.0,185.0)*sc)
					draw_line(sp,sp-Vector2(0,28.0*sc),alpha(Color("ff3254"),.66*a),2.2*sc)
			3:
				var halo=o-Vector2(0,118.0*sc)
				draw_arc(halo,(78.0+8.0*pulse)*sc,0,TAU,44,alpha(Color("7be6ff"),.56*a),2.4*sc)
				draw_arc(halo,(104.0-6.0*pulse)*sc,0,TAU,48,alpha(Color("b678ff"),.38*a),1.8*sc)
				ellipse(halo,96.0*sc,26.0*sc,alpha(LIGHT,.42*a),1.6*sc)
				for j in 12:
					var ang=frame*.04+j*TAU/12.0
					var st=halo+Vector2(cos(ang)*86.0*sc,sin(ang)*54.0*sc)
					draw_circle(st,(2.4+j%2)*sc,alpha(LIGHT if j%2==0 else Color("8ce6ff"),.86*a))
			4:
				sigil(o,110.0*sc,25.0*sc,Color("ff1e42"),frame*.5,a*.86)
				for j in 14:
					var ex=o.x+sin(frame*.07+j*1.9)*80.0*sc
					var ey=o.y-fposmod(frame*(2.4+j%3)+j*31.0,210.0)*sc
					draw_circle(Vector2(ex,ey),(2.6+j%2)*sc,alpha(Color("ff2244"),.8*a))
		return
	# Front highlight flair once the character locks into signature pose (win_t >= 20)
	var fa=clampf(float(win_t-18)/14.0,0.0,1.0)
	if fa<=0.01:return
	match p.id:
		0:
			var fist=o+Vector2(d*50.0*sc,-158.0*sc)
			for k in 4:draw_circle(fist,(22.0-k*4.5)*sc,alpha(Color("ff2b3a"),.22*fa))
			star_spark(fist,24.0*sc*fa*(.8+.3*pulse),6.0*sc*fa,alpha(GOLD,.92*fa),frame*.09)
			if frame%16<6:
				lightning_bolt(fist,fist+Vector2(d*36.0*sc,-28.0*sc),alpha(Color("ff1630"),.9*fa),alpha(Color("08030c"),.94*fa),3.5*sc,frame*.3,4,10.0*sc)
		1:
			for j in 4:
				var wp=o+Vector2(sin(frame*.07+j*2.1)*46.0*sc,-24.0*sc-fposmod(frame*2.2+j*52.0,150.0)*sc)
				draw_circle(wp,3.2*sc,alpha(Color("5ef0c2"),.78*fa))
		2:
			var nails=o+Vector2(d*46.0*sc,-148.0*sc)
			star_spark(nails,28.0*sc*fa*(.82+.28*pulse),6.8*sc*fa,alpha(GOLD,.96*fa),frame*.07)
			star_spark(nails,15.0*sc*fa,3.5*sc*fa,alpha(LIGHT,.98*fa),frame*.07+0.4)
		3:
			var fingers=o+Vector2(d*38.0*sc,-214.0*sc)
			draw_arc(fingers,(14.0+5.0*pulse)*sc,0,TAU,24,alpha(Color("7be6ff"),.82*fa),2.0*sc)
			star_spark(fingers,22.0*sc*fa*(.85+.25*pulse),5.0*sc*fa,alpha(LIGHT,.96*fa),frame*.06)
		4:
			var palm=o+Vector2(d*68.0*sc,-168.0*sc)
			for k in 4:draw_circle(palm,(22.0-k*4.5)*sc,alpha(Color("ff1438"),.24*fa))
			star_spark(palm,22.0*sc*fa*(.8+.3*pulse),5.2*sc*fa,alpha(Color("ff2a52"),.9*fa),-frame*.08)

func world_ui():
	sync_visuals()
	field()
	for i in 2:
		var p=game.f[i]
		var v=vis[i]
		var rid=game.pose(p,game.tick if screen=="fight" else frame)
		if p.hp<=0:rid=11
		elif screen in ["end","over"] and game.winner==i:rid=victory_pose_for(win_t)
		ellipse(p.pos,69,14,Color("040511b8"))
		ellipse(p.pos,53,10,Color("030410a5"))
		if stage==0:
			var is_vic_r=screen in ["end","over"] and game.winner==i and p.hp>0
			var off_x=Normals.offset(p).x if p.state=="basic" and not is_vic_r else 0.0
			actor(p.id,rid,p.pos+Vector2(off_x,2+p.h*.25),2.74,p.dir,Color(.65,.70,.96,.17),true,0.0,Vector2.ONE if is_vic_r else Vector2(v.sx,v.sy))
		ellipse(p.pos,63,13,alpha(SIDE[i],.76),1.8)
		for ds in v.step_dust:
			var dv=1.0-float(ds.t)/float(ds.n)
			var da=1.0-dv
			var dp=ds.o+Vector2(-ds.d*(10.0+dv*26.0),-4.0-dv*14.0)
			draw_circle(dp,6.0+dv*10.0,alpha(Color("cfd8f6"),da*.26))
	for z in game.zones:draw_zone(z)
	for t in game.fx:
		if t.k in ["ghost","shadow_pool","dust"]:render_fx(t)
	var ordered=[0,1] if game.f[0].pos.y<=game.f[1].pos.y else [1,0]
	for i in ordered:
		var p=game.f[i]
		var v=vis[i]
		var o=p.pos-Vector2(0,p.h)
		var pose=game.pose(p,game.tick if screen=="fight" else frame)
		var col=Color(Duel.COLORS[p.id])
		var is_vic=screen in ["end","over"] and game.winner==i and p.hp>0
		if p.hp<=0:pose=11
		elif is_vic:pose=victory_pose_for(win_t)
		if is_vic:draw_victory_fx(p,o,true)
		if p.safe>0:
			sigil(p.pos,78,19,SIDE[i],frame)
			for l in 7:
				var pos=o+Vector2(71*cos(l*8.4+frame*.06),-fposmod(frame*4.+l*33,190))
				draw_line(pos,pos-Vector2(0,25),alpha(SIDE[i],.55),2)
		var mod=Color.WHITE if p.safe<=0 or frame%6<4 else Color(.82,.97,1,.73)
		if p.state=="hurt" and game.freeze>0:
			mod=Color(1.9,1.35,1.35)
			o.x+=((frame%2)*2-1)*minf(5.0,float(game.freeze)*1.15)
		if p.state=="run" and not is_vic:
			for j in 3:
				var pt=p.pos+Vector2(-p.dir*(52+j*14),-13-j*5)
				draw_line(pt,pt+Vector2(-p.dir*(28+j*12),0),alpha(LIGHT,.31),1.5)
		if p.state=="dash" and not is_vic:
			o.y-=4.0*sin(PI*clampf(float(p.step)/12.0,0.0,1.0))
		if p.power>=4:
			for j in 17:
				var ang=j*6.57+frame*.044
				var vv=fposmod(12*j+frame*1.5,206)
				var q=o+Vector2(sin(ang)*(43+j%4*10),-vv)
				draw_line(q,q-Vector2(3,11),alpha(col,.65*(1-vv/221)),2)
		if p.state=="basic" and not is_vic:
			o+=Normals.motion(p).offset
		if p.state=="hurt" and not is_vic:
			o.x-=p.dir*6.5*(1.0-smoothstep(0.,9.,float(p.step)))
			if p.h==0:o.y+=3.0*sin(PI*clampf(float(p.step)/16.0,0,1))
		if p.id==3 and p.state=="super" and p.void_cast and not is_vic:pose=8
		if v.echo_t>0 and not is_vic and p.state in ["basic","skill0","skill1","super","reprise"]:
			var ea=float(v.echo_t)/4.0
			actor(p.id,v.echo_pose,v.echo_pos-Vector2(p.dir*6.0,0),2.74,v.echo_dir,alpha(col,ea*.25),false,v.echo_lean,Vector2(v.sx,v.sy))
		var breath=0.0
		if p.state=="idle" and pose==0:
			var bt=float(game.tick if screen=="fight" else frame)
			breath=0.5-0.5*cos(bt*0.068+float(i)*1.7)
		if p.second>0 and p.id==0 and not is_vic:
			var pulse_s=0.5+0.5*sin(frame*.42)
			draw_arc(o-Vector2(0,95),58.0+16.0*pulse_s,0,TAU,32,alpha(GOLD,.62+.3*pulse_s),3.0)
			draw_arc(o-Vector2(0,95),44.0+10.0*(1.0-pulse_s),0,TAU,28,alpha(Color("ff1630"),.72),2.2)
		actor(p.id,pose,o,2.74,p.dir,mod,false,0.0 if is_vic else v.lean,Vector2.ONE if is_vic else Vector2(v.sx,v.sy),breath)
		if is_vic:draw_victory_fx(p,o,false)
		else:
			draw_startup_fx(p,o)
			if p.state=="basic":normal_trail(p,o)
		if p.buff>0 and p.id in [1,2,3]:
			var enemy=game.f[1-i]
			var pt=enemy.pos-Vector2(0,enemy.h+132)
			if p.id==2:
				art(2,pt+Vector2(0,sin(frame*.14)*4.0),64,73,p.dir,-.38*p.dir)
				draw_arc(pt,28.0+sin(frame*.2)*4.0,0,TAU,24,alpha(Color("ff3254"),.55),1.6)
			if p.id==1:
				for j in 3:
					var u=pt+Vector2(44*sin(frame*.09+j*2.1),-25*cos(frame*.09+j*2.1))
					draw_colored_polygon([u+Vector2(-8,12),u+Vector2(5,-9),u+Vector2(7,1)],Color("071312"))
					draw_line(u+Vector2(-7,11),u+Vector2(5,-8),col,1.8)
			if p.id==3:
				draw_arc(pt+Vector2(0,30),42.0+sin(frame*.22)*5.0,0,TAU,28,alpha(Color("4db8ff"),.68),2.2)
		var u=Vector2(clampf(o.x,73,1207),maxf(o.y-251,139))
		var other=game.f[1-i]
		if abs(p.pos.x-other.pos.x)<158 and abs(o.y-(other.pos.y-other.h))<38 and (p.showtime>0 or other.showtime>0):
			if o.y<other.pos.y-other.h or (o.y==other.pos.y-other.h and i==0):u.y-=40
		var tag=seat(i)
		if p.showtime>0:tag=p.show
		if p.second>0:tag="追击  "+bind_text(i)[2]
		elif p.buff>0 and p.id in [1,2,3]:tag=["","黑羽","钉印","苍",""][p.id]+"  %.1f"%(p.buff/60.0)
		if p.hit_notice>0:tag="咒力不足"
		var w=maxf(49,20+tag.length()*16)
		u.x=clampf(u.x,w*.5+5,1275-w*.5)
		u.y=maxf(136,u.y)
		stripe(u.x-w/2-3,u.y-18,w,27,Color("070919e8"),7)
		txt(u.x,u.y+2,tag,16,GOLD if p.second>0 or p.buff>0 else SIDE[i],1)
		draw_colored_polygon([u+Vector2(-7,10),u+Vector2(7,10),u+Vector2(0,17)],SIDE[i])
	for t in game.fx:
		if t.k not in ["ghost","shadow_pool","dust"]:render_fx(t)
	if game.flash_t>0:
		box(-24,-24,1328,768,alpha(game.flash_col,float(game.flash_t)/7.0*.24))
	if game.impact>0:
		var imp_c=Color.WHITE
		if game.impact_id>=0:
			imp_c=Color("ff1a32") if game.impact_id==0 else Color(Duel.COLORS[game.impact_id]).lerp(Color.WHITE,0.45)
			if game.impact_id==0 and game.impact>=10:
				box(0,0,1280,720,alpha(Color("08020a"),(game.impact-9)*.055))
		for j in 28:
			var ang=TAU*j/28.0
			var vec=Vector2(cos(ang),sin(ang))
			var cen=Vector2(640,355)
			var width=vec.orthogonal()*22.0
			draw_colored_polygon([cen+vec*775+width,cen+vec*(240+fmod(j*16.71,195)),cen+vec*775-width],alpha(imp_c,game.impact*.026))

func hud():
	fade(0,0,1280,144,Color("060615"),.96,0.0)
	box(0,0,1280,110,Color("07091c99"))
	box(0,110,1280,2,Color("58506890"))
	box(0,623,1280,97,Color("050615cf"))
	for i in 2:
		var p=game.f[i]
		var c=SIDE[i]
		var id=p.id
		var x=25 if i==0 else 1171
		box(x,16,84,84,Color("202641"))
		face(id,x,16,84,1-i*2)
		outline(x,16,84,84,c,3)
		var left=123 if i==0 else 718
		var a=left if i==0 else left+439
		var end=left+439 if i==0 else left
		var t=seat(i)+"   "+Duel.NAMES[id] if i==0 else Duel.NAMES[id]+"   "+seat(i)
		txt(a,40,t,22,c,i*2)
		txt(end,39,str(p.hp)+" / 10000",19,LIGHT,2-i*2,true)
		box(left,49,439,24,Color("3a2446"))
		var ratio=p.hp/10000.0
		var lag=p.laghp/10000.0
		box(left+(439*(1-lag) if i==1 else 0),49,439*lag,24,GOLD)
		var u=left+(439*(1-ratio) if i==1 else 0)
		box(u,49,439*ratio,24,c)
		box(u,49,439*ratio,5,alpha(LIGHT,.46))
		for n in range(1,10):box(left+43.9*n,49,2,24,alpha(INK,.49))
		for j in 4:
			var px=a+(1-2*i)*j*69-(64 if i else 0)
			var lit=p.power>j
			var tone=GOLD if lit else Color("383d59")
			if lit and p.power_blink>6 and j==p.power-1:tone=LIGHT
			if p.hit_notice>0 and not lit:tone=Color("843243")
			box(px,82,64,13,tone)
			if lit:box(px,82,64,3,alpha(LIGHT,.48))
		txt(403 if i==0 else 877,95,"咒力  %d/4"%p.power,15,GOLD if p.power>=4 else LIGHT,i*2,false,2)
		for j in 2:
			var px=end+(2*i-1)*(10+27*j)
			draw_circle(Vector2(px,90),8,GOLD if scores[i]>j else Color("393c5d"))
			draw_arc(Vector2(px,90),8,0,TAU,16,LIGHT if scores[i]>j else Color("7b81a1"),1)
		if p.keep>0:
			var px=1129 if i==0 else 151
			txt(px,191,"%02d"%p.last_combo+" HIT",45,SIDE[1-i],1,true,8)
			txt(px,225,str(p.total)+" 伤害",20,LIGHT,1,false,6)
			if p.normal_hit:
				for mark in 10:
					var tone=SIDE[1-i] if mark<p.last_combo else Color("46425a")
					stripe(px-66+mark*13,238,9,6,tone,2)
		var panel=11 if i==0 else 660
		box(panel,632,609,76,Color("0e122cef"))
		var labels=bind_text(i)
		for col in 6:
			var j=[0,5,4,1,2,3][col]
			var xx=panel+6+col*100
			var cd=[0,p.cd[0],p.cd[1],0,p.cd[2],p.cd[3]][j]
			var mine=p.id==2 and j==2 and game.has_mine(i)
			var second=j==2 and p.second>0
			if mine or second:cd=0
			var ready=cd==0 and (j!=3 or p.power>=4) and (j!=4 or p.power>=1)
			var tone=(c if j!=3 and not second else GOLD) if ready else Color("939fbd")
			box(xx,638,96,64,alpha(tone,.12))
			var cap=labels[j] if i==0 or mode==0 else "·"
			if cd>0:cap="%.1fs"%(cd/60.0)
			if j==3 and p.power<4:cap=cap+"   "+str(p.power)+"/4"
			txt(xx+48,662,cap,17,tone,1)
			var label=ACT[j] if j not in [1,2,3] else Duel.MOVES[id][j-1]
			if j==4:
				label="脱身 · 1格" if p.power>0 else "咒力不足"
				if p.state=="hurt" and ready:tone=GOLD
			if mine:label="引爆"
			if second:label="黑闪追击"
			if j==2 and id==2 and p.buff>0:label="远程引爆"
			if j==3 and p.void_cast and p.state=="super":label="无量空处"
			txt(xx+48,689,label,16,LIGHT if ready else DIM,1)
			var frac=1.0
			if cd>0:frac=1.0-float(cd)/Duel.CD[[1,2,4,5].find(j)]
			if j==3:frac=p.power/4.0
			if j==4 and p.power==0:frac=0.0
			box(xx,699,96*frac,3,tone)
	txt(640,67,"∞" if mode==2 else "%02d"%ceili(game.clock/60.0),54,LIGHT,1,mode!=2)
	txt(640,96,"训练" if mode==2 else "第 %d 局"%round_no,17,GOLD,1)
	var info="Esc 暂停    /    F1 招式"
	if mode==2:info="F2   "+("无限咒力" if game.unlimited else "实战咒力")+"   /   F1 招式"
	txt(640,139,info,15,LIGHT,1,false,5)

func draw_cut_in(id,slide):
	var r=Rect2(0,176,604-slide,360)
	if r.size.x>0:
		var width=minf(383.0,383.0*r.size.x/604)
		var src=Rect2(id*396.5+7+(383-width),133,width,226)
		draw_texture_rect_region(ROSTER,r,src)
func banners():
	if screen=="count" or screen=="end" or (screen=="fight" and game.tick<28 and mode!=2):
		var text="开战"
		var tint=GOLD
		var by=253
		if screen=="count":text=str(ceili(count/33.0)) if mode!=2 else "训练开始"
		if screen=="end":
			by=178
			text="平局" if game.winner<0 else seat(game.winner)+"   拿下本局"
			if game.winner>=0:tint=SIDE[game.winner]
		stripe(428,by,395,102,Color("090d25da"),30)
		stripe(429,by+102,395,4,tint,1)
		brush(640,by+71,text,55,tint,1)
	if game.cut_left>0 and screen=="fight":
		var i=game.cut
		var id=picked[i]
		var c=Color(Duel.COLORS[id])
		var t=game.cut_left
		var s=minf(1.0,(51-t)/8.0)
		var slide=(1.0-s)*(1.0-s)*550 + (t-25)*.6
		if t<7:slide=-pow(1-float(t)/7,2.0)*613
		box(0,0,1280,720,Color("060514b5"))
		box(0,175,1280,362,Color("0a0714fb"))
		for j in range(31):
			var x=fposmod(84*j-21*t,1630)-240
			stripe(x,190+j*11,163,1+j%4,alpha(c,.12+.05*(j%5)),13)
		draw_cut_in(id,slide)
		stripe(480-slide,175,131,362,Color("090716"),117)
		stripe(500-slide,175,17,362,c,117)
		stripe(485-slide,175,5,362,LIGHT,117)
		var cursor=657+slide
		txt(cursor,277,seat(i)+"   /   "+Duel.NAMES[id]+"       ·       奥义",23,c,0,false,3)
		brush(cursor,400,"无量空处" if game.f[i].void_cast else Duel.MOVES[id][2],91 if id in [1,4] else 104,LIGHT)
		stripe(cursor,440,419,3,c,6)
		txt(cursor,485,"N I G H T    R A I L      /      O V E R D R I V E",16,c,0,true)
		box(0,172,1280,5,c)
		box(0,535,1280,5,c)
		if t>46:box(0,0,1280,720,alpha(c,(t-46)*.075))
	if paused:
		box(0,0,1280,720,Color("07091ccb"))
		box(389,146,502,426,Color("10142cfb"))
		box(389,146,502,6,GOLD)
		txt(640,225,"暂停对局",38,GOLD,1)
		txt(640,295,"%d   :   %d"%scores,44,LIGHT,1,true)
		for j in 3:
			button(451,324+66*j,378,51,["继续    Esc","重新对战    Backspace","返回选人    Tab"][j],["back","restart","menu"][j],GOLD if j==menu_focus else LIGHT,j==menu_focus,19)
		txt(640,547,"F1 招式与按键     /     M 声音",16,DIM,1)
	elif screen=="over":
		var wi=game.winner if game.winner>=0 else 0
		var wid=picked[wi]
		var wc=Color(Duel.COLORS[wid])
		var tint=SIDE[wi]
		# Darkened stage backdrop with glowing left victory showcase & crisp right result card
		box(0,0,1280,720,Color("060818c2"))
		stripe(170,0,340,720,alpha(wc,.11),120)
		stripe(235,0,210,720,alpha(LIGHT,.045),120)
		brush(335,340,Duel.MARKS[wid],260,alpha(wc,.15),1)
		# Large Hero Signature Victory Pose Showcase on the left half
		var vo=Vector2(345,590)
		var vpose=victory_pose_for(win_t)
		var vp={"id":wid,"dir":1,"pos":vo}
		ellipse(vo,138,28,Color("040511d8"))
		draw_victory_fx(vp,vo,true,1.45)
		actor(wid,vpose,vo+Vector2(0,4),4.15,1,Color(.68,.75,1,.22),true)
		actor(wid,vpose,vo,4.15,1,Color.WHITE)
		draw_victory_fx(vp,vo,false,1.45)
		stripe(212,626,266,34,Color("0b0f26e8"),14)
		stripe(212,660,266,3,wc,2)
		txt(348,650,seat(wi)+"  ·  "+Duel.NAMES[wid],19,LIGHT,1)
		# Sleek Right-Hand Match Result & Rematch Panel
		box(642,138,546,462,Color("0e122cf2"))
		box(642,138,546,6,tint)
		stripe(686,174,158,32,alpha(wc,.92),10)
		txt(770,197,"V I C T O R Y",16,INK,1,true)
		txt(915,264,seat(wi)+"   "+Duel.NAMES[wid]+" 获胜",39,tint,1)
		txt(915,332,"%d   :   %d"%scores,50,LIGHT,1,true)
		stripe(686,356,458,2,alpha(wc,.55),6)
		txt(915,396,WIN_QUOTES[wid],18,LIGHT,1)
		button(726,428,378,60,"再来一场    Enter","restart",GOLD,true,22)
		button(726,506,378,60,"返回选人    Tab","menu",LIGHT,false,21)

func draw_ult_finish():
	var wi=game.ult_finish if game.ult_finish>=0 else 0
	var id=picked[wi]
	var foe_id=picked[1-wi]
	var c=Color(Duel.COLORS[id])
	var is_void=(id==3 and game.ult_void)
	var t=210-ult_fin_t
	var bar_in=smoothstep(0.0,16.0,float(t))
	var bar_out=1.0-smoothstep(188.0,210.0,float(t))
	var bar_h=84.0*minf(bar_in,bar_out)
	var fade_out=1.0-smoothstep(188.0,210.0,float(t))
	var sx_sh=0.0
	var sy_sh=0.0
	if t<10 or (t>=94 and t<110) or (id==0 and t in [36,37,38,56,57,58,76,77,78,98,99,100,101,102]) or (id==3 and not is_void and t>=74 and t<92):
		var mag=11.0 if t>=94 else 7.0
		sx_sh=sin(frame*2.7)*mag
		sy_sh=cos(frame*2.1)*mag*.6
	var cen=Vector2(640.0+sx_sh,360.0+sy_sh)
	# ACT 1 (0..28): Lethal impact freeze + triple screen crack + Kanji burn
	if t<28:
		var a1=smoothstep(0.0,6.0,float(t))
		box(0,0,1280,720,alpha(Color("05040e"),.86*a1))
		if t<9:
			var fl=1.0-float(t)/9.0
			box(0,0,1280,720,alpha(LIGHT if t<4 else c,fl*.85))
		var crack_a=clampf(1.0-float(t)/28.0,0.0,1.0)
		taper_slash(Vector2(-40,630),Vector2(1320,90),44.0*crack_a+8.0,alpha(c,.98))
		taper_slash(Vector2(-40,630),Vector2(1320,90),16.0*crack_a+3.0,alpha(LIGHT,.98))
		taper_slash(Vector2(140,720),Vector2(1140,0),18.0*crack_a+3.0,alpha(GOLD,.72))
		for j in 20:
			var ang=TAU*j/20.0+0.25
			var dv=Vector2.from_angle(ang)
			taper_slash(cen+dv*75.0,cen+dv*820.0,20.0*crack_a+3.0,alpha(c if j%2==0 else LIGHT,.62))
		var mark_s="空" if is_void else Duel.MARKS[id]
		brush(640,425,mark_s,290,alpha(c,.38*a1),1)
		brush(640,420,mark_s,274,alpha(LIGHT,.96*crack_a),1)
	# ACT 2 (28..118): 6 supercharged character ultimate finisher sequences
	elif t<118:
		var p2=float(t-28)/90.0
		box(0,0,1280,720,Color("05040e"))
		if id!=0:
			var reg=Rect2((id-1)%2*836+2,int((id-1)/2)*470+2,831,466)
			var zm=1.0+p2*0.18
			var rw=1280.0*zm
			var rh=720.0*zm
			draw_texture_rect_region(DOMAINS,Rect2(640.0-rw*.5+sx_sh,360.0-rh*.5+sy_sh,rw,rh),reg,Color(1,1,1,.94))
			box(0,0,1280,720,Color("05040f58"))
		match id:
			0:
				# Yuji: 4 escalating Black Flash strikes + kanji beat stamps + shattered space glass
				var beats=[36,56,76,98]
				var poses=[6,8,7,21]
				var marks_b=["一","二","三","闪"]
				var cur_b=0
				for b_idx in 4:
					if t>=beats[b_idx]:cur_b=b_idx
				var dt_b=maxi(0,t-beats[cur_b])
				var bf_a=clampf(1.0-float(dt_b)/20.0,0.0,1.0)
				for j in 18:
					var ang=TAU*j/18.0+float(cur_b)*0.35
					lightning_bolt(cen,cen+Vector2.from_angle(ang)*820.0,alpha(Color("ff1630"),.56+.35*bf_a),alpha(Color("08030c"),.96),9.5,j*5.3+cur_b*11.0,7,32.0)
				brush(1080,290,marks_b[cur_b],220,alpha(Color("ff2038"),.25+.55*bf_a),1)
				var bx=270.0+float(cur_b)*100.0+sx_sh
				var by=575.0+sy_sh
				ellipse(Vector2(bx,by),115.0,26.0,alpha(Color("ff1630"),.75),3.2)
				ellipse(Vector2(bx,by),82.0,18.0,alpha(Color("3be6ff"),.68),2.2)
				actor(foe_id,10,Vector2(bx+265.0+dt_b*3.5,by-dt_b*1.5),3.6,-1,alpha(Color("ff8890"),.88-p2*.15),false,-0.22)
				actor(0,poses[cur_b],Vector2(bx,by),3.7,1,Color.WHITE,false,0.12)
				if t>=beats[0]:
					var hit_o=Vector2(bx+215.0,by-150.0)
					var rad=(205.0+float(cur_b)*58.0)*(0.5+float(dt_b)/13.0)
					art(3,hit_o,rad*1.55,rad*1.45,1,p2*1.6,bf_a*.98,Color("ff3d3d"))
					for j in (10+cur_b*2):
						var ang=TAU*j/float(10+cur_b*2)+cur_b
						lightning_bolt(hit_o,hit_o+Vector2.from_angle(ang)*rad*1.38,alpha(Color("ff1630"),bf_a),alpha(Color("06020a"),bf_a),13.5*bf_a+2.8,j*7.0+cur_b*19.0,6,30.0)
					if bf_a>0.06:
						for j in 10:
							var ang=TAU*j/10.0+cur_b*.7
							var dv=Vector2.from_angle(ang)
							var sp=hit_o+dv*(60.0+float(dt_b)*18.0)
							var ortho=dv.orthogonal()*(14.0*bf_a+2.0)
							draw_colored_polygon([sp+dv*34.0*bf_a,sp+ortho,sp-dv*14.0*bf_a,sp-ortho],alpha(Color("09030e"),bf_a*.95))
							draw_line(sp+dv*34.0*bf_a,sp-dv*14.0*bf_a,alpha(Color("ff1630"),bf_a),2.4)
					if cur_b==3 and dt_b<15:
						box(0,0,1280,720,alpha(Color("ff1630") if dt_b%4<2 else Color("08020c"),(1.0-float(dt_b)/15.0)*.42))
					draw_arc(hit_o,rad*.92,0,TAU,44,alpha(Color("ff1630"),bf_a*.96),10.0*bf_a+1.5)
					star_spark(hit_o,rad*.92*bf_a,rad*.24*bf_a,alpha(Color("ff243c"),bf_a*.95),p2*3.2)
					star_spark(hit_o,rad*.54*bf_a,rad*.13*bf_a,alpha(LIGHT,minf(1.0,bf_a*1.35)),p2*3.2)
			1:
				# Megumi: Chimera Shadow Garden ocean ripples + twin Divine Dogs + colossal Nue thunderbolt
				fade(0,390,1280,270,Color("030a0b"),0.0,.86)
				for j in 4:
					var wr=140.0+fposmod(float(t)*9.0+j*130.0,520.0)
					ellipse(Vector2(760,570),wr,wr*.24,alpha(c,(1.0-wr/660.0)*.72),2.6)
				for j in 18:
					var bx=fposmod(j*143.0+t*8.5,1440.0)-80.0
					var by=105.0+fmod(j*61.0,280.0)+sin(t*.18+j)*18.0
					draw_colored_polygon(PackedVector2Array([Vector2(bx-22,by+5),Vector2(bx,by-7),Vector2(bx+22,by+6),Vector2(bx,by+2)]),Color("050d0e"))
				ellipse(Vector2(290,585),120.0,28.0,alpha(Color("03080a"),.88))
				ellipse(Vector2(290,585),120.0,28.0,alpha(c,.85),2.8)
				actor(1,8 if t>=74 else 21,Vector2(290.0+sx_sh,585.0+sy_sh),3.5,1,Color.WHITE)
				actor(foe_id,10,Vector2(760.0+sx_sh,560.0+sy_sh),3.4,-1,Color(.75,.95,.88,.9),false,-0.16)
				if t>=36 and t<94:
					var wp=clampf(float(t-36)/36.0,0.0,1.0)
					var w_a=1.0-smoothstep(0.76,1.0,wp)
					art(0,Vector2(lerpf(320.0,980.0,wp),455.0-sin(wp*PI)*85.0),380,270,1,-0.14,w_a)
					art(0,Vector2(lerpf(1220.0,500.0,wp),435.0-sin(wp*PI)*70.0),380,270,-1,0.14,w_a)
					if wp>0.32:
						for k in range(-1,3):
							taper_slash(Vector2(610+k*44,300),Vector2(900+k*44,545),22.0*w_a,alpha(c,w_a*.96))
							taper_slash(Vector2(610+k*44,300),Vector2(900+k*44,545),7.5*w_a,alpha(LIGHT,w_a))
				if t>=68:
					var np=clampf(float(t-68)/16.0,0.0,1.0)
					var bird_p=Vector2(lerpf(450.0,760.0,np),lerpf(50.0,320.0,np))
					art(1,bird_p,410,350,1,0.28,1.0)
					if t>=82:
						var ba=clampf(1.0-float(t-82)/34.0,0.0,1.0)
						draw_line(Vector2(760,0),Vector2(760,645),alpha(c,ba*.54),165.0*ba)
						draw_line(Vector2(760,0),Vector2(760,645),alpha(Color("b6fff0"),ba*.88),82.0*ba)
						draw_line(Vector2(760,0),Vector2(760,645),alpha(LIGHT,ba*.98),40.0*ba)
						for j in 8:
							lightning_bolt(Vector2(680+j*24,0),Vector2(660+j*32,625),alpha(c,ba),alpha(LIGHT,ba),12.0*ba+2.2,j*9.0+t*.35,8,44.0)
						ellipse(Vector2(760,565),310.0*(1.35-ba*.4),80.0*(1.35-ba*.4),alpha(c,ba*.95),7.5*ba+1.8)
						ellipse(Vector2(760,565),210.0*(1.35-ba*.4),54.0*(1.35-ba*.4),alpha(LIGHT,ba*.9),3.2)
						for j in 22:
							var ang=TAU*j/22.0+float(t-82)*.08
							var fp=Vector2(760,460)+Vector2(cos(ang)*(60.0+float(t-82)*14.0),sin(ang)*(40.0+float(t-82)*8.0)-float(t-82)*5.0)
							draw_colored_polygon([fp+Vector2(-10,5),fp+Vector2(11,-6),fp+Vector2(2,6)],alpha(Color("081316"),ba*.95))
						if t<91:box(0,0,1280,720,alpha(Color("b6fff0"),(1.0-float(t-82)/9.0)*.58))
			2:
				# Nobara: Giant Straw Doll + 18 Crimson Threads + Double Hexagram + 12 Exploding Resonance Nails
				var tgt=Vector2(780.0+sx_sh,420.0+sy_sh)
				actor(2,6 if t>=84 else (21 if t>=68 else 8),Vector2(310.0+sx_sh,585.0+sy_sh),3.5,1,Color.WHITE)
				actor(foe_id,10,Vector2(780.0+sx_sh,565.0+sy_sh),3.4,-1,Color(1,.92,.8,.92),false,-0.15)
				for j in 18:
					var ang=TAU*j/18.0+p2*1.15
					var rim=tgt+Vector2.from_angle(ang)*620.0
					taper_slash(rim,tgt,6.0,alpha(Color("ff294e"),.90))
					draw_line(rim,tgt,alpha(GOLD,.52),1.4)
				for layer in 2:
					var hex_r=(240.0 if layer==0 else 165.0)*(1.18-p2*.36)
					var dir_h=2.4 if layer==0 else -3.0
					var hpts=PackedVector2Array()
					for j in 6:hpts.append(tgt+Vector2.from_angle(TAU*j/6.0+p2*dir_h)*hex_r)
					for j in 6:draw_line(hpts[j],hpts[(j+1)%6],alpha(GOLD if layer==0 else Color("ff294e"),.95),4.0-layer)
				if t>=52 and t<86:
					var np=clampf(float(t-52)/32.0,0.0,1.0)
					art(2,Vector2(780.0,lerpf(-100.0,340.0,np*np)),290,345,1,0.0,1.0)
				if t>=84:
					var ba=clampf(1.0-float(t-84)/34.0,0.0,1.0)
					star_spark(Vector2(375,495),115.0*ba,22.0*ba,alpha(GOLD,ba),0.4)
					draw_line(Vector2(780,0),Vector2(780,680),alpha(GOLD,ba*.54),175.0*ba)
					draw_line(Vector2(780,0),Vector2(780,680),alpha(LIGHT,ba*.98),46.0*ba)
					art(2,Vector2(780.0,390.0),360,440,1,0.0,ba)
					for j in 12:
						var ang=TAU*j/12.0+0.18
						var dv=Vector2.from_angle(ang)
						art(2,tgt+dv*(105.0+float(t-84)*14.0),125,188,1,ang+PI*.5,ba)
					ellipse(Vector2(780,565),320.0*(1.3-ba*.35),78.0*(1.3-ba*.35),alpha(GOLD,ba*.95),7.0*ba+1.5)
					star_spark(tgt,400.0*ba,64.0*ba,alpha(LIGHT,ba),p2*2.2)
					if t<93:box(0,0,1280,720,alpha(GOLD,(1.0-float(t-84)/9.0)*.58))
			3:
				if is_void:
					# Gojo Unlimited Void: 84 Hyperspace Streams + Infinity Symbol + Triple Event Horizon + Prism Shatter
					for j in 84:
						var ang=TAU*j/84.0+sin(j*3.7)*.05
						var dist=fposmod(float(t)*(14.0+j%7)+j*39.0,760.0)
						var dv=Vector2.from_angle(ang)
						var col_s=LIGHT if j%3==0 else (Color("8ce6ff") if j%3==1 else Color("c48cff"))
						draw_line(cen+dv*(45.0+dist),cen+dv*(45.0+dist+48.0+dist*.26),alpha(col_s,.82*(dist/760.0)),2.8)
					brush(640,420,"∞",340,alpha(Color("8ce6ff"),.24+.22*sin(t*.2)),1)
					var ring_r=45.0+p2*560.0
					draw_arc(cen,ring_r,0,TAU,60,alpha(LIGHT,.98),16.0*(1.0-p2*.55)+2.5)
					draw_arc(cen,ring_r*.88,0,TAU,54,alpha(Color("7be6ff"),.9),7.5)
					draw_arc(cen,ring_r*.66,0,TAU,48,alpha(Color("b678ff"),.8),4.5)
					actor(3,8,Vector2(340.0+sx_sh,590.0+sy_sh),3.5,1,Color.WHITE)
					actor(foe_id,10,Vector2(860.0+sx_sh,565.0+sy_sh),3.3,-1,Color(.85,.95,1,.88))
					for k in 3:
						ellipse(Vector2(860.0,450.0),92.0+k*26.0,32.0+k*10.0,alpha(Color("8ce6ff"),.72-k*.16),2.4)
					if t>=94:
						var fa=clampf(1.0-float(t-94)/24.0,0.0,1.0)
						box(0,0,1280,720,alpha(LIGHT,fa*.92))
						star_spark(cen,640.0*fa,52.0*fa,alpha(Color("7be6ff"),fa),0.2)
						star_spark(cen,420.0*fa,34.0*fa,alpha(Color("c48cff"),fa),-0.5)
				else:
					# Gojo Hollow Purple: Cosmic Vacuum Spiral -> Singularity Collapse -> Screen-Filling Purple Beam-Orb
					actor(3,20 if t>=74 else 9,Vector2(270.0+sx_sh,585.0+sy_sh),3.5,1,Color.WHITE)
					if t<74:
						var mp=clampf(float(t-28)/46.0,0.0,1.0)
						var sep=280.0*(1.0-mp*mp)
						var ang=mp*PI*2.8
						var bp=cen+Vector2(cos(ang)*sep,sin(ang)*sep*.65)
						var rp=cen-Vector2(cos(ang)*sep,sin(ang)*sep*.65)
						for j in 14:
							var sa=TAU*j/14.0-mp*4.0
							taper_slash(cen+Vector2.from_angle(sa)*440.0*(1.0-mp*.4),cen+Vector2.from_angle(sa)*120.0,5.0,alpha(Color("b66eff"),.65))
						lightning_bolt(bp,rp,alpha(Color("c666ff"),.92),alpha(LIGHT,.98),7.5,t*.6,6,26.0)
						for k in 10:
							draw_circle(bp,108.0-k*10.0,alpha(Color("1672ff"),.24))
							draw_circle(rp,108.0-k*10.0,alpha(Color("ff1846"),.24))
						draw_circle(bp,28,LIGHT)
						draw_circle(rp,28,LIGHT)
						if t>=69:
							var wf=float(t-69)/5.0
							star_spark(cen,420.0*wf,58.0*wf,alpha(LIGHT,wf),mp*4.0)
					else:
						var bp=clampf(float(t-74)/44.0,0.0,1.0)
						var orb_c=Vector2(lerpf(540.0,910.0,bp)+sx_sh,360.0+sy_sh)
						var rad=285.0+bp*165.0
						for j in 14:
							var wy=sin(j*2.3)*175.0
							taper_slash(orb_c+Vector2(45,wy*.4),orb_c-Vector2(860,wy),32.0,alpha(Color("9d2bff"),.48))
							taper_slash(orb_c+Vector2(25,wy*.25),orb_c-Vector2(660,wy*.6),11.0,alpha(Color("ff80ff"),.46))
						for k in 11:draw_circle(orb_c,rad-k*16.0,Color(.58,.06,.98,.20))
						art(4,orb_c,rad*1.9,rad*1.9,1,t*.13,.98,Color(1.4,0.42,1.55,1.0))
						for k in 5:draw_circle(orb_c,112.0-k*15.0,Color(.14,.02,.28,.36))
						draw_circle(orb_c,32,Color(1,.94,1,.98))
						ellipse(orb_c,rad*1.12,rad*.34,alpha(Color("f08cff"),.78),3.6)
						ellipse(orb_c,rad*.34,rad*1.02,alpha(Color("8ce6ff"),.52),2.4)
						star_spark(orb_c,250.0,30.0,alpha(Color("f5ccff"),.9),t*.09)
						for j in 10:
							var ang=TAU*j/10.0+t*.16
							lightning_bolt(orb_c+Vector2.from_angle(ang)*48.0,orb_c+Vector2.from_angle(ang+.45)*rad*1.35,alpha(Color("ff5ce4"),.92),alpha(LIGHT,.98),7.0,t+j*9.0,5,32.0)
						if t<85:box(0,0,1280,720,alpha(Color("e6b8ff"),(1.0-float(t-74)/11.0)*.78))
			4:
				# Sukuna: Malevolent Shrine 8-stage Razor Lattice -> Pitch-Black Cut Grid -> Apocalyptic Shatter!
				for j in 28:
					var ex=fposmod(j*117.0+sin(t*.12+j)*45.0,1280.0)
					var ey=640.0-fposmod(float(t)*(5.0+j%4)+j*43.0,550.0)
					draw_circle(Vector2(ex,ey),2.5+j%3,alpha(Color("ff2648"),.78))
				actor(4,21 if t>=92 else 8,Vector2(290.0+sx_sh,585.0+sy_sh),3.5,1,Color.WHITE)
				actor(foe_id,10,Vector2(820.0+sx_sh,565.0+sy_sh),3.4,-1,Color(1,.72,.78,.9),false,-0.2)
				if t>=86 and t<94:
					box(0,0,1280,720,Color("050107f2"))
				var cuts_n=clampi(int((t-28)/7)+1,0,8)
				var slash_specs=[
					[Vector2(340,95),Vector2(1260,605)],
					[Vector2(1240,105),Vector2(380,625)],
					[Vector2(310,360),Vector2(1280,335)],
					[Vector2(820,45),Vector2(780,675)],
					[Vector2(420,585),Vector2(1260,165)],
					[Vector2(500,85),Vector2(1140,635)],
					[Vector2(340,210),Vector2(1260,510)],
					[Vector2(1240,235),Vector2(380,485)]]
				for s_i in cuts_n:
					var sp=slash_specs[s_i]
					var age_s=float(t-(28+s_i*7))
					var sa=clampf(1.0-age_s/46.0,0.32,1.0)
					taper_slash(sp[0],sp[1],32.0*sa+5.0,alpha(Color("ff1238"),sa*.98))
					taper_slash(sp[0],sp[1],11.0*sa+1.8,alpha(LIGHT,sa*.98))
				if t>=94:
					var ba=clampf(1.0-float(t-94)/24.0,0.0,1.0)
					art(5,Vector2(820,400),640,420,1,0.32,ba*.98)
					art(5,Vector2(820,400),640,420,-1,-0.32,ba*.98)
					for j in 12:
						var ang=TAU*j/12.0+0.15
						var dv=Vector2.from_angle(ang)
						taper_slash(Vector2(820,400)-dv*620.0,Vector2(820,400)+dv*620.0,30.0*ba+3.5,alpha(Color("ff1238"),ba))
						taper_slash(Vector2(820,400)-dv*580.0,Vector2(820,400)+dv*580.0,10.0*ba+1.2,alpha(LIGHT,ba))
					draw_arc(Vector2(820,400),180.0+float(t-94)*16.0,0,TAU,48,alpha(Color("ff183e"),ba*.9),10.0*ba+2.0)
					if t<103:box(0,0,1280,720,alpha(Color("ff1a3a"),(1.0-float(t-94)/9.0)*.68))
		if t>=112:
			box(0,0,1280,720,alpha(LIGHT,float(t-112)/6.0*.88))
	# ACT 3 & 4 (118..210): Dramatic Anime Ultimate Finish Poster Freeze + Nonlinear Left Portrait Motion
	else:
		var dt3=float(t-118)
		var p3=clampf(dt3/14.0,0.0,1.0)
		var ease_p=1.0-pow(1.0-p3,3.0)
		box(0,0,1280,720,alpha(Color("070614"),fade_out))
		if id!=0:
			var reg=Rect2((id-1)%2*836+2,int((id-1)/2)*470+2,831,466)
			draw_texture_rect_region(DOMAINS,Rect2(0,0,1280,720),reg,alpha(LIGHT,.36*fade_out))
		else:
			for j in 10:
				var ang=TAU*j/10.0+0.18
				lightning_bolt(Vector2(940,360),Vector2(940,360)+Vector2.from_angle(ang)*520.0,alpha(Color("ff1a32"),.34*fade_out),alpha(Color("09030e"),.75*fade_out),6.0,j*6.1,6,22.0)
			brush(1080,450,"闪",320,alpha(Color("ff2a3c"),.14*fade_out),1)
		for j in 32:
			var sx=fposmod(92.0*j-float(t)*14.0,1620.0)-220.0
			stripe(sx,96.0+j*17.0,195.0,1.5+float(j%3),alpha(c,(.12+.05*(j%4))*fade_out),22)
		# --- Nonlinear Elastic Spring + Overshoot + Chromatic Echo + Breathing Parallax on Left Portrait ---
		var spring_x=-510.0*exp(-dt3*0.30)*cos(dt3*0.35)
		var spring_y=24.0*exp(-dt3*0.27)*sin(dt3*0.52)
		var tilt_p=-0.082*exp(-dt3*0.25)*cos(dt3*0.38)
		var slam_sh=Vector2.ZERO
		if dt3>=4.0 and dt3<16.0:
			var sh_k=exp(-(dt3-4.0)*0.34)
			slam_sh=Vector2(sin(dt3*3.3)*8.0,cos(dt3*2.5)*5.0)*sh_k
		var beat_p=pow(maxf(0.0,sin(dt3*0.20)),6.0)
		var float_y=sin(dt3*0.068)*6.0+sin(dt3*0.155+1.1)*2.4
		var float_x=sin(dt3*0.052+0.6)*4.0
		var frame_sc=1.0+0.075*exp(-dt3*0.24)*cos(dt3*0.42)+0.012*beat_p
		var pw=444.0*frame_sc
		var ph=554.0*frame_sc
		var pcx=278.0+spring_x+float_x+slam_sh.x
		var pcy=363.0+spring_y+float_y+slam_sh.y
		var p_rect=Rect2(pcx-pw*0.5,pcy-ph*0.5,pw,ph)
		# Interior nonlinear zoom punch -> S-curve Ken-Burns & Lissajous parallax crop (preserves full torso & fist!)
		var in_zoom=1.0+0.20*exp(-dt3*0.22)*cos(dt3*0.30)+0.045*(1.0-exp(-dt3*0.032))+0.014*sin(dt3*0.088)+0.020*beat_p
		var pan_x=sin(dt3*0.064)*8.0+sin(dt3*0.148+1.3)*3.0
		var pan_y=18.0+cos(dt3*0.054)*12.0-14.0*smoothstep(0.0,46.0,dt3)
		# Chromatic / theme speed afterimages trailing behind during elastic slam-in
		if dt3<18.0:
			for g_i in 2:
				var g_dt=maxf(0.0,dt3-float(g_i+1)*2.4)
				var gx=-510.0*exp(-g_dt*0.30)*cos(g_dt*0.35)
				var gt=-0.082*exp(-g_dt*0.25)*cos(g_dt*0.38)
				var ga=exp(-dt3*0.20)*(0.44 if g_i==0 else 0.26)*fade_out
				var g_col=c if g_i==0 else Color("78e6ff")
				var g_rect=Rect2(278.0+gx-pw*0.5,363.0-ph*0.5,pw,ph)
				portrait_ex(id,g_rect,in_zoom,pan_x,pan_y,alpha(g_col,ga),gt,680.0)
		# Outer glowing frame + slam impact expanding shock border
		box(p_rect.position.x-5,p_rect.position.y-5,p_rect.size.x+10,p_rect.size.y+10,alpha(c,(.86+.14*beat_p)*fade_out))
		if dt3>=4.0 and dt3<26.0:
			var su=(dt3-4.0)/22.0
			var spad=38.0*(1.0-pow(1.0-su,3.0))
			var sa=pow(1.0-su,1.6)*fade_out
			outline(p_rect.position.x-spad,p_rect.position.y-spad,p_rect.size.x+spad*2.0,p_rect.size.y+spad*2.0,alpha(c,sa*0.92),5.5*sa+1.0)
			outline(p_rect.position.x-spad*0.55,p_rect.position.y-spad*0.55,p_rect.size.x+spad*1.1,p_rect.size.y+spad*1.1,alpha(LIGHT,sa*0.85),2.5*sa+0.6)
		# Main portrait with nonlinear luminance surge on slam & cursed-energy beat
		var slam_lum=1.0+0.42*exp(-maxf(0.0,dt3-4.0)*0.32)*(1.0 if dt3>=4.0 else 0.0)+0.13*beat_p
		portrait_ex(id,p_rect,in_zoom,pan_x,pan_y,Color(slam_lum,slam_lum,slam_lum,fade_out),tilt_p,680.0)
		fade(p_rect.position.x,p_rect.end.y-145.0,p_rect.size.x,145.0,Color("070614"),0.0,.88*fade_out)
		# Cubic-accelerated diagonal specular sheen sweeping strictly inside the left portrait!
		var sweep_u=fposmod(maxf(0.0,dt3-10.0)/36.0,1.45)
		if dt3>=10.0 and sweep_u<1.0:
			var eased_s=sweep_u*sweep_u*(3.0-2.0*sweep_u)
			var sa=sin(eased_s*PI)*0.34*fade_out
			var lx=p_rect.position.x
			var rx=p_rect.end.x
			var bx=lerpf(lx-52.0,rx,eased_s)
			var tl=clampf(bx+44.0,lx,rx);var tr=clampf(bx+98.0,lx,rx)
			var bl=clampf(bx,lx,rx);var br=clampf(bx+54.0,lx,rx)
			if tr>tl or br>bl:
				draw_colored_polygon(PackedVector2Array([Vector2(tl,p_rect.position.y),Vector2(tr,p_rect.position.y),Vector2(br,p_rect.end.y),Vector2(bl,p_rect.end.y)]),alpha(LIGHT,sa))
		# Character-themed animated energy accents hugging the left portrait!
		match id:
			0:
				var fist_o=Vector2(p_rect.position.x+160.0,p_rect.end.y-92.0)
				for j in 3:
					var ang=-2.5+float(j)*0.85+sin(dt3*0.2+j)*0.18
					var tip=fist_o+Vector2.from_angle(ang)*(95.0+beat_p*42.0)
					lightning_bolt(fist_o,tip,alpha(Color("ff1832"),(.72+.28*beat_p)*fade_out),alpha(Color("08030c"),.94*fade_out),4.8,dt3*0.22+j*4.1,5,15.0)
				star_spark(fist_o,28.0*(0.65+0.55*beat_p),6.5,alpha(GOLD,.88*fade_out),dt3*0.1)
			1:
				for j in 5:
					var fy=p_rect.end.y-fposmod(dt3*(2.8+float(j%3))+float(j)*95.0,p_rect.size.y)
					var fx=p_rect.position.x+24.0+fmod(float(j)*73.0,110.0)+sin(dt3*0.1+j)*14.0
					draw_colored_polygon([Vector2(fx-10,fy+12),Vector2(fx+6,fy-10),Vector2(fx+8,fy+3)],alpha(Color("051210"),.86*fade_out))
					draw_line(Vector2(fx-9,fy+11),Vector2(fx+6,fy-9),alpha(c,.82*fade_out),1.8)
			2:
				for j in 3:
					var ny=p_rect.position.y+110.0+float(j)*160.0
					draw_line(Vector2(p_rect.position.x,ny+35.0),Vector2(p_rect.end.x-50.0,ny-45.0),alpha(Color("ff294e"),(.38+.32*beat_p)*fade_out),2.0)
					star_spark(Vector2(p_rect.position.x+58.0+float(j)*120.0,ny),24.0*(0.55+0.55*beat_p),5.5,alpha(GOLD,.88*fade_out),dt3*0.09+j)
			3:
				var gc=Vector2(p_rect.position.x+215.0,p_rect.position.y+230.0)
				draw_arc(gc,64.0+18.0*sin(dt3*0.14),0,TAU,40,alpha(Color("7be6ff"),(.36+.25*beat_p)*fade_out),2.4)
				draw_arc(gc,96.0+14.0*cos(dt3*0.11),0,TAU,44,alpha(Color("c48cff"),.26*fade_out),1.6)
				star_spark(gc+Vector2(-24,-18),26.0*(0.6+0.5*beat_p),5.5,alpha(LIGHT,.9*fade_out),dt3*0.08)
			4:
				for j in 2:
					if int(dt3+j*9)%16<5:
						var sy_l=p_rect.position.y+165.0+float(j)*215.0
						taper_slash(Vector2(p_rect.position.x-14.0,sy_l+48.0),Vector2(p_rect.end.x-35.0,sy_l-58.0),11.0*fade_out,alpha(Color("ff163c"),.82*fade_out))
						taper_slash(Vector2(p_rect.position.x-6.0,sy_l+44.0),Vector2(p_rect.end.x-42.0,sy_l-54.0),3.5*fade_out,alpha(LIGHT,.92*fade_out))
		# Elastic overlapping follow-through on the diagonal divider (stays pinned right of portrait, never cuts face!)
		var div_x=spring_x+24.0*exp(-dt3*0.24)*sin(dt3*0.45)+float_x*0.5
		stripe(426.0+div_x,82.0,146.0,558.0,alpha(Color("070614"),.97*fade_out),96)
		stripe(432.0+div_x,82.0,14.0+4.0*beat_p,558.0,alpha(c,fade_out),96)
		stripe(420.0+div_x,82.0,4.5,558.0,alpha(LIGHT,fade_out),96)
		# Right-side calligraphy finish badge, move title & quote
		var tx=585.0+(1.0-ease_p)*240.0
		stripe(tx,166.0,218.0,42.0,alpha(GOLD,fade_out),14)
		var glint_u=fposmod(float(t-118)/38.0,1.6)
		if glint_u<1.0:
			stripe(tx+glint_u*176.0,166.0,34.0,42.0,alpha(LIGHT,.68*(1.0-absf(glint_u-0.5)*1.8)*fade_out),14)
		txt(tx+114.0,196.0,"奥 义 终 结",22,alpha(INK,fade_out),1)
		txt(tx+240.0,195.0,seat(wi)+"   /   "+Duel.NAMES[id],21,alpha(c,fade_out),0,false,3)
		var title_s="无量空处" if is_void else Duel.MOVES[id][2]
		brush(tx,330.0,title_s,96 if id in [1,4] else 112,alpha(LIGHT,fade_out))
		var sub_s="领域展开 · 无量空处" if is_void else ULT_SUBS[id]
		txt(tx+4.0,378.0,sub_s,24,alpha(GOLD,fade_out),0,false,4)
		stripe(tx,402.0,580.0,3.5,alpha(c,fade_out),8)
		var quote_s=ULT_VOID_QUOTE if is_void else ULT_QUOTES[id]
		txt(tx,468.0,quote_s,26,alpha(LIGHT,fade_out),0,false,4)
		txt(tx,532.0,"U L T I M A T E   F I N I S H     /     N I G H T   R A I L",15,alpha(DIM,fade_out),0,true)
		# Character-themed animated poster flair & drifting embers
		match id:
			0:
				for j in 3:
					var by=160.0+j*185.0
					lightning_bolt(Vector2(1060.0,by),Vector2(1265.0,by+sin(t*.18+j)*42.0),alpha(Color("ff1a32"),.52*fade_out),alpha(Color("08030c"),.85*fade_out),4.2,t*.12+j*5.0,4,16.0)
			1:
				for j in 8:
					var fx=fposmod(560.0+j*98.0+float(t)*(1.4+j%3),740.0)+540.0
					var fy=620.0-fposmod(float(t)*(1.8+j%3)+j*55.0,520.0)
					draw_colored_polygon([Vector2(fx-10,fy+12),Vector2(fx+6,fy-10),Vector2(fx+8,fy+3)],alpha(Color("051210"),.78*fade_out))
					draw_line(Vector2(fx-9,fy+11),Vector2(fx+6,fy-9),alpha(c,.65*fade_out),1.6)
			2:
				for j in 4:
					draw_line(Vector2(540.0,115.0+j*140.0),Vector2(1270.0,210.0+j*115.0),alpha(Color("ff294e"),.32*fade_out),1.8)
				for j in 5:
					var sx2=640.0+j*135.0
					var sy2=135.0+fmod(j*117.0,410.0)
					star_spark(Vector2(sx2,sy2),18.0*(.6+.4*sin(t*.18+j)),4.5,alpha(GOLD,.75*fade_out),t*.06+j)
			3:
				draw_arc(Vector2(1110,270),92.0+sin(t*.12)*10.0,0,TAU,44,alpha(Color("7be6ff"),.34*fade_out),2.2)
				draw_arc(Vector2(1110,270),134.0+cos(t*.09)*12.0,0,TAU,48,alpha(Color("c48cff"),.24*fade_out),1.6)
				for j in 6:
					var gx=620.0+j*118.0
					var gy=130.0+fmod(j*97.0,430.0)
					star_spark(Vector2(gx,gy),16.0*(.5+.5*sin(t*.2+j)),3.5,alpha(LIGHT,.78*fade_out),t*.08+j)
			4:
				for j in 2:
					if (t+j*11)%19<5:
						var sy3=220.0+j*230.0
						taper_slash(Vector2(570.0,sy3+45.0),Vector2(1250.0,sy3-55.0),10.0*fade_out,alpha(Color("ff1a3c"),.68*fade_out))
						taper_slash(Vector2(580.0,sy3+42.0),Vector2(1240.0,sy3-52.0),3.2*fade_out,alpha(LIGHT,.82*fade_out))
		for j in 28:
			var ex=fposmod(j*131.0+float(t)*(1.8+j%3),1280.0)
			var ey=630.0-fposmod(float(t)*(2.2+j%4)+j*47.0,540.0)
			draw_circle(Vector2(ex,ey),2.0+j%3,alpha(GOLD if j%3==0 else c,.76*fade_out))
		if t<128:
			box(0,0,1280,720,alpha(LIGHT,(1.0-float(t-118)/10.0)*.82))
	# Widescreen Cinema Letterbox Bars (top & bottom)
	if bar_h>1.0:
		box(0,0,1280,bar_h,Color("04040a"))
		box(0,720.0-bar_h,1280,bar_h,Color("04040a"))
		box(0,bar_h-2.0,1280,2.5,alpha(c,.85*fade_out))
		box(0,720.0-bar_h,1280,2.5,alpha(c,.85*fade_out))
		if t>=45 and t<186:
			txt(1244,720.0-bar_h*.38,"ENTER / 空格  跳过",14,alpha(DIM,.75),2)

func _draw():
	buttons.clear()
	cam=Vector2.ZERO
	backdrop()
	if screen=="choose":
		select_ui()
	elif screen=="ult_fin":
		if 210-ult_fin_t<28 or ult_fin_t<24:
			world_ui()
		draw_ult_finish()
	else:
		if screen!="over":
			if screen=="fight" and (game.shake>0 or game.hit_kick.length()>0.3):
				cam=game.hit_kick+Vector2(sin(frame*2.5)*game.shake*.9,cos(frame*1.9)*game.shake*.55)
				draw_set_transform(cam)
			world_ui()
			cam=Vector2.ZERO
			draw_set_transform(Vector2.ZERO)
		hud()
		banners()
	if help:help_ui()

func key_label(code):
	if code==KEY_SPACE:return "空格"
	if code>=KEY_KP_0 and code<=KEY_KP_9:return "N"+str(code-KEY_KP_0)
	return OS.get_keycode_string(code).to_upper()

func allowed_key(code):
	return ((code>=KEY_A and code<=KEY_Z) or (code>=KEY_0 and code<=KEY_9) or (code>=KEY_KP_0 and code<=KEY_KP_9) or code in [KEY_SPACE,KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_SEMICOLON,KEY_APOSTROPHE,KEY_COMMA,KEY_PERIOD,KEY_SLASH,KEY_MINUS,KEY_EQUAL,KEY_BACKSLASH]) and code not in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_M]

func assign_key(code):
	if code==KEY_ESCAPE:
		capture=-1
		return
	if not allowed_key(code):
		notice="请用字母、数字或标点，避开 WASD 和 M"
		notice_time=108
		return
	var i=int(capture/7)
	var j=capture%7
	var old=binds[layout][i][j]
	for side in 2:
		var pos=binds[layout][side].find(code)
		if pos>=0:
			binds[layout][side][pos]=old
			labels[layout][side][pos]=key_label(old)
	binds[layout][i][j]=code
	labels[layout][i][j]=key_label(code)
	capture=-1
	notice_time=0
	save_options()
	sfx("select")

func save_options():
	var config=ConfigFile.new()
	config.set_value("player","layout",layout)
	config.set_value("player","sound",vol)
	for l in 2:
		for i in 2:
			config.set_value("bindings",str(l)+str(i),binds[l][i])
	config.save(PREFS)

func read_options():
	var config=ConfigFile.new()
	if config.load(PREFS)!=OK:return
	layout=clampi(int(config.get_value("player","layout",0)),0,1)
	vol=clampi(int(config.get_value("player","sound",0)),0,2)
	music.volume_db=-16 if vol==0 else -80
	for l in 2:
		var list=[]
		for i in 2:
			var seq=config.get_value("bindings",str(l)+str(i),[])
			if seq is Array and seq.size()==7:
				for code in seq:
					if code is int and allowed_key(code) and not list.has(code):list.append(code)
		if list.size()==14:
			for i in 2:
				for j in 7:
					var code=list[i*7+j]
					binds[l][i][j]=code
					if code!=BINDINGS[l][i][j]:labels[l][i][j]=key_label(code)
