extends Node2D

const Loot := preload("res://loot_tables.gd")

const TITLES := ["RAMEN  24", "NEON CLINIC", "VIOLET BAR", "HOTEL  09","PHARMACY","LAUNDRY","PHARMA","DEPOT 01","REPAIR","CARGO 02","AUGS","PAWN"]
const LIGHTS := ["ff9a40","42f6ff","ff50df","ff477c","53ff97","769cff","ff56bc","ffad46","ff7231","58caff","45ecff","ffc15e"]
const EXIT := Vector2(256,274)
const PAWN := 11
const KIOSK := Rect2(410,113,42,38)
const CENTER := Vector2(256,148)
var kind: int
var light: Color
var props: Array[Dictionary] = []
var storage: Array[Rect2] = []
var searched := {}
var selected_unit := -1:
	set(value):
		if selected_unit != value:
			selected_unit = value
			queue_redraw()

func nearby_unit(feet: Vector2) -> int:
	var best := -1
	var distance := INF
	for i in storage.size():
		var box := storage[i]
		var gap := feet.distance_squared_to(feet.clamp(box.position,box.end))
		if gap<=21*21 and gap<distance:
			distance = gap
			best = i
	return best

func solid(rect: Rect2):
	var body := StaticBody2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var col := CollisionShape2D.new()
	col.shape = shape
	body.position = rect.get_center()
	body.add_child(col)
	add_child(body)

func prop(style: String, x: int, y: int, w: int, h: int):
	var rect := Rect2(x,y,w,h)
	props.append({"style":style,"rect":rect})
	solid(rect)

func _ready():
	light = Color(LIGHTS[kind])
	solid(Rect2(0,0,512,94))
	solid(Rect2(0,278,512,18))
	solid(Rect2(0,0,22,296))
	solid(Rect2(490,0,22,296))
	match kind:
		0:
			prop("counter",123,94,266,29)
			for x in range(145,390,40):
				prop("stool",x,139,16,10)
			for x in [60,389]:
				prop("table",x,202,63,30)
				for y in [184,240]:
					prop("stool",x+22,y,18,10)
		1:
			for x in [58,387]:
				for y in [117,205]:
					prop("bed",x,y,66,50)
					prop("monitor",x+67,y,18,23)
			prop("terminal",191,100,130,27)
			for x in [177,306]:
				prop("seat",x,209,30,23)
		2:
			prop("counter",55,94,260,31)
			for x in range(76,310,42):
				prop("stool",x,141,16,10)
			for x in [49,363]:
				prop("seat",x,221,100,30)
				prop("table",x+18,183,64,22)
			for x in [368,408,448]:
				prop("arcade",x,99,32,35)
		3:
			prop("desk",161,96,190,35)
			for x in [48,374]:
				prop("seat",x,202,90,32)
				prop("table",x+13,157,64,21)
			for x in [43,439]:
				prop("case",x,109,30,22)
		_:
			business_layout()
	for x in [29,460]:
		prop("plant",x,253,22,16)
		if kind == 0 or kind == 3:
			prop("plant",x,95,22,15)
	if Loot.VENUES.has(kind):
		for item in props:
			if item.style in Loot.VENUES[kind][0]:
				storage.append(item.rect)
		storage.sort_custom(func(a,b): return a.position.y < b.position.y if a.position.y!=b.position.y else a.position.x < b.position.x)
	props.sort_custom(func(a,b): return a.rect.end.y < b.rect.end.y)

func box(x,y,w,h,c):
	draw_rect(Rect2(x,y,w,h),Color(c))

func label(x,y,text,size,c):
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	draw_string(font,Vector2(round(x-width/2),y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,Color(c))

func glow(x,y,w,h):
	for i in range(1,12):
		var s := i/11.0
		box(x-round(w*s),y-round(h*s),round(w*s)*2,round(h*s)*2,Color(light,0.026))

func bottle(x,y,i):
	var color = ["5bc6cb","d7649e","f49843","987ae9"][i%4]
	box(x-1,y-9,7,10,"0c1021")
	box(x+1,y-13,3,6,color)
	box(x,y-8,5,8,color)
	box(x,y-6,5,3,"e4ccd0")
	box(x+1,y-8,1,7,"ffffff77")

func wall():
	box(0,0,512,96,"101125")
	for x in range(16,488,24):
		box(x,9,22,78,"2d2941")
		box(x+1,11,2,74,"494259")
		for y in [16,79]:
			box(x+17,y,2,2,"141728")
	for x in [30,314]:
		box(x,20,168,58,"0b1021")
		box(x+3,23,162,52,light.darkened(0.72) if kind>=4 else ["713838","183e52","41204b","583143"][kind])
		match kind:
			0:
				for j in 7:
					var a: int = x+7+j*22
					box(a,26,17,39,"ffe1a2")
					box(a,26,17,6,"d13436")
					for k in 4:
						box(a+6,35+5*k,5+(k+j)%3,3,"65303c")
					box(a+4,58,9,3,"e87732")
			1:
				for j in 3:
					var a: int = x+8+52*j
					box(a,27,47,42,"0c2539")
					for k in 4:
						box(a+4,33+k*8,10,2,light)
					draw_polyline(PackedVector2Array([Vector2(a+4,52),Vector2(a+17,52),Vector2(a+21,40),Vector2(a+27,61),Vector2(a+31,52),Vector2(a+44,52)]),light,1)
			2:
				for y in [45,68]:
					box(x+4,y,160,3,light)
					for j in 13:
						bottle(x+8+j*12,y,j+y)
			3:
				for j in 2:
					var a: int = x+10+j*81
					box(a,27,66,51,"161526")
					box(a+3,30,60,48,"624250")
					box(a+32,30,2,48,"251e33")
					box(a+20,29,25,11,"101728")
					label(a+33,38,str(10+j+int(x/300)*2),9,"ffd076")
			_:
				business_wall(x)
		box(x,77,168,3,light)
	for x in [12,200,297,488]:
		box(x,10,11,84,"101324")
		box(x+3,19,5,61,"5c5261")
		box(x+4,26,3,39,light)
		box(x+5,26,1,39,"fff5d7")
	box(213,16,82,60,"090c1d")
	box(216,19,76,54,"30223d")
	box(218,21,72,50,"101324")
	glow(254,46,52,32)
	label(254,64,TITLES[kind],10,light)
	match kind:
		0:
			for i in 7:
				box(238+i,39+i,32-i*2,1,light)
			box(246,47,16,2,"ffe09b")
			for x in [246,253,260]:
				box(x,29,2,7,"ffe6c3")
		1:
			box(250,26,8,24,light)
			box(242,34,24,8,light)
		2:
			draw_polyline(PackedVector2Array([Vector2(241,29),Vector2(267,29),Vector2(254,43),Vector2(241,29)]),light,2)
			box(253,42,2,7,light)
			box(247,49,14,2,light)
		3:
			label(254,49,"H",27,"ffcd85")
		_:
			label(254,46,["RX","W","RX","01","FIX","02","A+","$"][kind-4],18,light)
	box(16,86,480,8,"101020")
	box(20,88,472,2,light)

func floor_tiles():
	var base := Color(["493141","27445a","2b2448","43243c","214143","303c5b","482f4c","393440","40343a","213954","253549","453439"][kind])
	for y in range(94,278,16):
		for x in range(16,496,24):
			box(x,y,23,15,base.lightened(((x*7+y*11)%13)*0.004))
			box(x,y,23,1,"ffffff18")
			box(x+2,y+3,1,1,"05092066")
			if kind == 0:
				box(x,y+8,24,1,"281c2a")
				box(x+4,y+6,13,1,"ffac6417")
			if kind == 2 and x>161 and x<350 and y>158 and y<238:
				box(x,y,23,15,["483064","613464","293862"][(x/24+y/16)%3])
				box(x+3,y+2,17,1,"ff92eb60")
	if kind == 3:
		box(196,111,120,167,"771e44")
		for x in [199,205,306,312]:
			box(x,111,2,167,"e5a364")
		for y in [157,196,235]:
			draw_polyline(PackedVector2Array([Vector2(256,y-13),Vector2(273,y),Vector2(256,y+13),Vector2(239,y),Vector2(256,y-13)]),Color("bd684f"),2)
	if kind in [7,8,9]:
		for x in [178,331]:
			for y in range(100,269,13):
				box(x,y,3,9,light)
	if kind == 1:
		for x in [154,353]:
			box(x,95,3,180,"56c4cd")
		for y in [166,179,192]:
			box(247,y,18,3,"79e5ed")
	for x in [0,490]:
		box(x,0,22,296,"111326")
		for y in range(97,276,30):
			box(x+4,y,14,27,"343146")
			box(x+9,y+3,4,15,light)
	for x in [16,289]:
		box(x,278,207,18,"111326")
		box(x,278,207,3,light)
	box(223,278,66,18,"080b18")
	for y in [278,283,288]:
		box(224,y,64,2,"514a62")
	box(226,277,60,2,light)
	label(256,290,"EXIT",10,"ffffff")

func furniture(item):
	var r: Rect2 = item.rect
	var w := int(r.size.x)
	var h := int(r.size.y)
	draw_set_transform(r.position)
	box(-2,4,w+4,h,"07091e80")
	box(0,0,w,h,"0c0e21")
	box(2,2,w-4,h-5,"413852")
	box(3,h-5,w-6,2,light)
	match item.style:
		"counter","desk","terminal","table":
			for x in range(5,w-9,15):
				box(x,4,10,h-13,"251b32")
				box(x+1,5,2,h-15,"654555")
			box(-2,-8,w+4,h-4,"100f22")
			box(0,-6,w,h-8,["b96138","7fbed0","6c4278","995254"][kind%4])
			box(0,-5,w,2,"ffeac477")
			box(0,h-11,w,2,light)
			for x in range(12,w-6,72 if item.style == "desk" else 36):
				if kind == 0:
					box(x-6,1,15,4,"342235")
					box(x-4,4,10,2,"e9a179")
					box(x-5,-3,13,6,"ffe2bc")
					box(x-4,-3,11,3,"ef652a")
					box(x,-3,4,2,"f7d451")
					box(x+4,-8,1,7,"fff5c2")
					box(x+6,-9,1,7,"fff5c2")
				elif kind == 2:
					bottle(x,2,x/36)
				elif item.style != "table":
					box(x,1,14,3,"1b2131")
					box(x+4,-5,5,6,"24253d")
					box(x-3,-15,20,13,"0f1321")
					box(x-1,-13,16,9,"275574")
					box(x,-12,10,1,light)
					box(x,-9,6,1,light)
				else:
					box(x,-4,10,6,"d7ac86")
		"stool","seat":
			box(1,-4,w-2,h-1,"120f22")
			box(3,-3,w-6,h-5,["c73839","398ea7","9a3480","9e3659"][kind%4])
			box(4,-2,w-8,2,"ffffff55")
			if w > 20:
				box(0,h-13,w,10,"23172f")
				box(2,h-12,w-4,7,light.darkened(0.45))
				for x in [0,w-8]:
					box(x,-1,8,h-2,"221a35")
					box(x+1,0,6,h-6,light.darkened(0.6))
					box(x+1,0,6,2,light)
				for x in range(10,w,19):
					box(x,h-11,2,4,"1a1a2a")
		"bed":
			box(3,-2,w-6,h-8,"bbdfeb")
			box(6,0,14,h-13,"f3ffff")
			box(24,-1,36,h-10,"4c8ca7")
			box(25,0,4,h-12,"79cdda")
			box(40,12,5,15,light)
			box(35,17,15,5,light)
		"monitor","arcade":
			box(0,-15,w,h,"0b1021")
			box(2,-14,w-4,h-6,light.darkened(0.5))
			box(3,-12,w-6,h-10,"13233f")
			for x in range(5,w-5,4):
				box(x,-9+(x%5),2,4,"7cfaff")
			box(2,h-19,w-4,5,"595374")
			box(4,h-18,4,2,"ffb463")
			box(w-7,h-18,3,2,light)
		"plant":
			box(3,2,16,10,"995448")
			box(3,3,16,2,"eeae79")
			for i in 7:
				var x := i*3
				var y: int = [-7,-15,-10,-20,-14,-16,-8][i]
				box(x,y,4,-y+4,"10444b")
				box(x,y,3,9,"2c9677")
				box(x,y,2,3,"87da80")
		"case":
			box(9,-9,12,10,"121323")
			box(11,-7,8,7,"493e54")
			box(2,1,w-4,h-5,"c7773d")
			for x in [6,21]:
				box(x,1,3,h-5,"4f3340")
		_:
			business_prop(item.style,w,h)
	draw_set_transform(Vector2.ZERO)

func _draw():
	box(-1500,-1000,3600,2400,"080a18")
	floor_tiles()
	wall()
	for x in [45,254,461]:
		glow(x,100,70,46)
	for item in props:
		furniture(item)
	if kind==PAWN:
		var center := KIOSK.get_center().round()-Vector2(0,56)
		draw_rect(Rect2(center-Vector2(46,9),Vector2(92,18)),Color("#080e20"))
		draw_rect(Rect2(center-Vector2(46,9),Vector2(92,18)),light,false,1)
		label(center.x,center.y+4,"SELL ITEMS",11,light)
	for i in storage.size():
		var center := storage[i].get_center().round()
		var empty := searched.has(Vector2i(kind,i))
		if empty:
			draw_rect(storage[i].grow(-2),Color("#060e2266"))
		elif selected_unit==i:
			var outline := storage[i].grow(-1)
			outline.position.y -= 5
			draw_rect(outline,Color("#6bffff20"))
			draw_rect(outline,Color("#69ffff"),false,1)
		var badge := center+Vector2(0,3)
		draw_rect(Rect2(badge-Vector2(10,6),Vector2(20,12)),Color("#080e20"))
		if empty:
			draw_polyline(PackedVector2Array([badge+Vector2(-4,0),badge+Vector2(-1,3),badge+Vector2(4,-3)]),Color("#64e7bd"),1.5)
		else:
			label(badge.x,badge.y+4,"%02d"%(i+1),10,light)

func business_layout():
	match kind:
		4,6:
			prop("terminal",145 if kind==4 else 211,100,162,27)
			for x in ([62,335] if kind==4 else [83,353]):
				for y in [158,220]:
					prop("medicine",x,y,88,25)
			prop("seat",371 if kind==4 else 44,108,54,23)
		5:
			for x in [43,332]:
				for y in [118,217]:
					for i in 3:
						prop("washer",x+39*i,y,36,31)
			prop("terminal",203,96,106,30)
			prop("case",180,182,30,20)
			prop("case",309,182,30,20)
		7,9:
			for x in [52,335]:
				for y in [116,194]:
					var span := 3 if (kind==7 or y==116) else 2
					for i in span:
						prop("freight",x+i*35,y,34,38)
			prop("freight",218 if kind==7 else 272,106,50,36)
			prop("terminal",349 if kind==9 else 60,249,94,23)
		8:
			prop("workbench",126,102,260,31)
			for x in [53,345]:
				prop("engine",x,183,112,53)
				prop("case",x,139,26,20)
		10:
			prop("terminal",148,99,210,30)
			for x in [54,381]:
				prop("bed",x,178,64,61)
				prop("monitor",x+66,177,21,28)
				prop("arcade",x,108,33,33)
		PAWN:
			prop("desk",89,107,248,35)
			prop("arcade",int(KIOSK.position.x),int(KIOSK.position.y),int(KIOSK.size.x),int(KIOSK.size.y))
			for x in [55,319]:
				prop("display",x,205,129,34)
				prop("case",x+128,205,26,20)

func stock(x,y,w):
	for i in range(0,w-6,10):
		var c = ["fca555","4dbdbf","df548a","9097ec"][(i/10+y)%4]
		box(x+i,y,8,12,"121928")
		box(x+i+1,y+1,6,10,"ccd5e6")
		box(x+i+1,y+3,6,4,c)
		box(x+i+2,y+8,3,1,"45526e")

func drum(x,y,r):
	for i in 5:
		var c = [Color("090f26"),light,Color("385072"),Color("0d1b37"),Color("23456a")][i]
		draw_circle(Vector2(x,y),r-i*2,c)
	box(x-5,y-5,4,2,"ace8ed")
	box(x-7,y-2,3,3,"6ac0e4")

func business_wall(x):
	match kind:
		4,6,11:
			for j in 3:
				stock(x+8,26+16*j,153)
				box(x+6,38+16*j,156,2,light)
		5:
			for i in 4:
				box(x+6+i*40,28,36,43,"8499bc")
				drum(x+24+i*40,52,14)
				box(x+10+i*40,31,18,3,light)
		7,9:
			for j in 11:
				box(x+7,26+j*4,154,3,"525566" if kind==7 else "305975")
			for j in 14:
				for n in 5:
					box(x+8+j*11+n,67+n,6,1,light)
			box(x+54,32,61,26,"151727")
			label(x+84,50,"BAY 01" if kind==7 else "-18 C",14,light)
		8:
			for i in 11:
				var a: int = x+12+i*14
				box(a,32,4,27+i%3*4,"a9b1cc")
				box(a-2,29,8,8,"a9b1cc")
				box(a,28,4,5,"343146")
				box(a,49,4,9,light)
		10:
			for j in 6:
				var a: int = x+9+j*26
				box(a,26,21,46,"15162a")
				box(a+3,29,15,38,"1c5467")
				box(a+7,34,7,7,light)
				box(a+5,43,11,14,light)
				box(a+7,57,3,6,light)
				box(a+12,57,3,6,light)

func business_prop(style,w,h):
	match style:
		"medicine","display":
			box(0,-10,w,h+3,"111524")
			box(2,-8,w-4,h-1,"4e667b")
			stock(5,-6,w-7)
			box(3,7,w-6,2,light)
			if style=="display": stock(5,10,w-7)
		"washer":
			box(0,-11,w,h+6,"161732")
			box(2,-9,w-4,h+2,"a7b1d5")
			drum(18,9,13)
			box(4,-7,7,3,"2d3659")
			box(25,-7,6,3,light)
		"freight":
			box(1,-5,w-2,h-1,"171a2a")
			box(3,-3,w-6,h-5,"985139" if kind==7 else "29577a")
			for j in range(4,w-4,6):
				box(j,-2,2,h-7,"13182766")
			box(3,1,w-6,3,light)
			box(6,9,12,7,"d4c0a0")
			box(8,11,7,2,"474251")
			box(w-9,h-16,4,4,light)
		"engine":
			box(4,2,w-8,h-10,"5e657a")
			for j in [10,w-27]:
				for k in [0,32]:
					box(j,k,17,16,"0a1021")
					box(j+3,k+4,12,4,"465066")
			box(24,-5,w-48,50,light.darkened(0.35))
			box(28,3,w-56,27,"171b2d")
			for j in range(31,w-33,7):
				box(j,6,4,21,"7e8da3")
			box(31,34,50,6,"321c36")
			box(33,35,46,2,light)
		"workbench":
			for j in range(6,w-23,31):
				box(j,1,26,18,"b83336")
				for k in 3:
					box(j+3,4+k*5,20,2,"e59362")
