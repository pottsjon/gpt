extends RefCounted

# Paint once at world pixel resolution. A private seed keeps the street stable.
var rng := RandomNumberGenerator.new()
# About two typical shop widths beyond the exterior facades.
const BOUNDS := Rect2(-704,-384,2112,1608)
const ORIGIN := Vector2i(BOUNDS.position)
const SIZE := Vector2i(BOUNDS.size)
var surface := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGB8)

func box(x: int, y: int, w: int, h: int, ink: String):
	surface.fill_rect(Rect2i(x-ORIGIN.x,y-ORIGIN.y,w,h), Color(ink))

func tint(x: int, y: int, color: Color, amount: float):
	x -= ORIGIN.x
	y -= ORIGIN.y
	if x >= 0 and x < SIZE.x and y >= 0 and y < SIZE.y:
		surface.set_pixel(x,y,surface.get_pixel(x,y).lerp(color,amount))

func paint(x: int, y: int, w: int, h: int, ink: String):
	var color := Color(ink)
	for j in range(y,y+h):
		for i in range(x,x+w):
			if rng.randf() > 0.065:
				tint(i,j,color,rng.randf_range(0.49,0.89))

func pavement():
	for y in range(ORIGIN.y,ORIGIN.y+SIZE.y):
		for x in range(ORIGIN.x,ORIGIN.x+SIZE.x):
			# Main avenue, a narrower collector, and a freight road. Side streets
			# alternate across the collector, with two short service cuts.
			var u := absf(x-319.5)-47.5
			if y<272:
				u = minf(u,absf(x-681.5)-36.5)
			elif y<558:
				u = minf(u,absf(x+17.5)-33.5)
				u = minf(u,absf(x-644.5)-15.5)
			elif y<913:
				u = absf(x-353.5)-39.5
				u = minf(u,absf(x-804.5)-23.5)
			else:
				u = 999.0
			var v := minf(absf(y-271.5)-63.5,minf(absf(y-557.5)-34.5,absf(y-912.5)-40.5))
			# Rear access from the collector's south leg, plus a short east spur.
			if x>=-24 and x<=354:
				v = minf(v,absf(y-635.5)-15.5)
			if x>=805:
				v = minf(v,absf(y-814.5)-19.5)
			var d := int(minf(minf(u,v), (u+v-14)*0.707))
			if x>=-29 and x<0 and y>608 and y<665:
				d = int(maxf(x*-1-24,absf(y-635.5)-15.5))
			var ink := "22283a"
			if d >= 6:
				var a := (x-ORIGIN.x)%32
				var b := (y-ORIGIN.y)%24
				ink = ["404658","3d4355","393f52","42475a"][(int(x/32)*7+int(y/24)*13+int(x/32)*int(y/24)+4000)%4]
				if a == 0 or b == 0:
					ink = "202638"
				elif b == 1 or a == 1:
					ink = "50576a"
				elif a == 31 or b == 23:
					ink = "303647"
				if (a == 3 or a == 29) and (b == 3 or b == 21):
					ink = "282e40"
			elif d >= -6:
				var along := x-ORIGIN.x if v < u else y-ORIGIN.y
				if u < 14 and v < 14:
					along = int(u-v)+50
				var seam := along%16
				var amber := (v < u and u < 60) or (u <= v and v < 38)
				ink = ["111628","1d2232","252c41","141929","363d50","121827","232a3e","535c74","68748a","9199a8","4b5367","1c2132"][d+6]
				if d in [1,2,3] and amber and along%32 < 16:
					ink = ["956134","dc9144","ffca64"][d-1]
				if d >= 0 and seam == 0:
					ink = "242939"
			else:
				var track := minf(absf(absf(v+36)-13),absf(absf(u+25)-10))
				if track < 4 and (u > 0 or v > 0):
					ink = "202537"
			surface.set_pixel(x-ORIGIN.x,y-ORIGIN.y,Color(ink))

func markings():
	for x in range(0,672,26):
		if x < 186 or x > 436:
			for y in [269,274]:
				paint(x,y,16,2,"f1ac51")
	for y in range(0,576,26):
		if y < 158 or y > 370:
			paint(319,y,2,14,"eaad5a")
	for x in [225,393]:
		for y in range(220,326,10):
			paint(x,y,22,5,"a7b5c3")
	for x in [214,424]:
		paint(x,281 if x == 214 else 219,3,44,"bcc4cf")
	for y in [181,360]:
		paint(282 if y == 181 else 327,y,31,3,"b3bdc6")
	for x in range(8,672,24):
		if x < 200 or x > 441:
			for y in [217,326]:
				paint(x,y,20,1,"8292a7")
	for y in range(6,576,24):
		if y < 149 or y > 382:
			for x in [281,358]:
				paint(x,y,1,18,"8292a7")
	for side in [-1,1]:
		var x: int = 320-side*167
		var y: int = 272+side*24
		paint(x-9,y-1,18,3,"9aa9be")
		for i in 7:
			paint(x+side*(8-i),y-i,3,2,"adb8c2")
			paint(x+side*(8-i),y+i,3,2,"adb8c2")

func drain(x: int,y: int):
	box(x,y,20,8,"101320")
	box(x+1,y+1,18,6,"4a5268")
	box(x+1,y+7,18,1,"6a7283")
	for i in 6:
		box(x+2+i*3,y+2,2,4,"121627")

func cover(x: int,y: int):
	for j in range(-12,13):
		for i in range(-12,13):
			var r := int(Vector2(i,j).length())
			if r > 11:
				continue
			var ink := "363e52"
			if r == 11 or r == 8:
				ink = "101421"
			elif r == 10:
				ink = "697187" if j < 0 else "282e40"
			elif r < 7 and (i+j)%4 == 0:
				ink = "1a2033"
			surface.set_pixel(x-ORIGIN.x+i,y-ORIGIN.y+j,Color(ink))
	for dx in [-6,4]:
		box(x+dx,y-1,3,2,"090f1b")

func service_panel(x: int, y: int):
	box(x,y,49,25,"141828")
	box(x+1,y+1,47,23,"5c6272")
	box(x+2,y+2,45,21,"2b3043")
	for i in 8:
		box(x+4+i*5,y+4,4,16,"191d2e")
		box(x+4+i*5,y+4,1,16,"41475a")
	for j in [6,16]:
		box(x+2,y+j,44,2,"4a5165")
		box(x+2,y+j+2,44,1,"101627")
	for i in 3:
		box(x+32+i*4,y+21,3,1,"f0904c")

func utilities():
	service_panel(32,96)
	service_panel(576,48)
	service_panel(32,456)
	service_panel(576,432)
	for x in [50,183,440,605]:
		drain(x,209)
		drain(x+7,327)
	for x in [224,392]:
		for y in [196,341]:
			box(x,y,24,7,"806046")
			for i in range(1,24,3):
				for j in [1,4]:
					box(x+i,y+j,2,2,"dd9953")
					box(x+i,y+j,2,1,"ffc574")
	for x in [32,255,383,631]:
		for y in range(46,560,120):
			if y > 180 and y < 355:
				continue
			box(x,y,9,26,"1c2032")
			box(x+1,y+1,7,24,"515c74")
			for j in range(4,21,3):
				box(x+2,y+j,5,2,"212739")
			box(x+3,y+22,3,1,"ff9759")
	for p in [Vector2i(82,250),Vector2i(350,298),Vector2i(548,290),Vector2i(302,102),Vector2i(335,462)]:
		cover(p.x,p.y)
	for x in [18,99,260,372,544,637]:
		for y in [210,333]:
			box(x-2,y-1,14,4,"101629")
			box(x,y,10,2,"40bacc")
			box(x+1,y,8,1,"bbffff")
			glow(x+5,y,17,9,Color("24dbff"),0.32)

func glow(x: int,y: int,w: int,h: int,color: Color,strength: float):
	for j in range(-h,h):
		for i in range(-w,w):
			var f := maxf(0.0,1.0-Vector2(float(i)/w,float(j)/h).length())
			tint(x+i,y+j,color,strength*f*f)

func reflection(x: int,y: int,color: Color):
	glow(x,y,96,78,color,0.37)
	for i in 155:
		var dx := int(rng.randfn(0,21))
		var dy := int(rng.randfn(0,25))
		var strength := rng.randf_range(0.08,0.47)*maxf(0,1-absf(dy)/61)
		for k in rng.randi_range(2,14):
			tint(x+dx+k,y+dy,color,strength)

func build(doors: Array, lights: Array) -> Texture2D:
	rng.seed = 7284
	pavement()
	markings()
	utilities()
	extension()
	for pos in PLANTERS:
		planter(pos.x,pos.y)
	for i in 125000:
		var x := rng.randi_range(-384,1055)
		var y := rng.randi_range(0,991)
		var color := Color("b8cbe1") if i%3 == 0 else Color("050817")
		var strength := rng.randf_range(0.02,0.11)
		for j in rng.randi_range(1,3):
			tint(x+j,y,color,strength)
	for x in [166,492]:
		for y in [131,437]:
			glow(x,y,148,96,Color("060719"),0.95)
	reflection(171,192,Color("ff5330"))
	reflection(515,194,Color("1ce6ff"))
	reflection(165,341,Color("ef39e7"))
	reflection(486,346,Color("ff2676"))
	reflection(161,493,Color("fc36ed"))
	reflection(488,497,Color("ff6540"))
	for i in range(4,doors.size()):
		var p: Vector2 = doors[i]
		glow(p.x,p.y-60,154,104,Color("060719"),0.92)
		reflection(p.x,p.y+8,Color(lights[i]))
	outer_pavement()
	return ImageTexture.create_from_image(surface)

func zebra(x:int, y:int, half:int):
	for j in range(y-half+10,y+half-7,10):
		paint(x,j,19,5,"b2bfcd")
	for j in [y-half-9,y+half+4]:
		box(x,j,20,5,"825339")
		for k in range(1,19,3):
			box(x+k,j+1,2,3,"ffc367")

func loading(x:int):
	box(x-150,606,300,248,"2a2d3b")
	for y in range(607,853,22):
		box(x-149,y,298,1,"353946")
	for j in range(-142,145,8):
		for n in 5:
			box(x+j+n,611+n,4,1,"d7a34f")
	for side in [-1,1]:
		for dx in [48,111]:
			paint(x+side*dx,830,2,32,"ffba4a")
		for n in range(0,41,8):
			for j in 6:
				paint(x+side*(56+n+j),835+j,5,1,"dfac4f")
		drain(x+side*131-8,844)
		box(x+side*136,633,3,182,"97713c")
	for i in 8:
		paint(x-i,836+i,2,2,"d1d1c6")
		paint(x+i,836+i,2,2,"d1d1c6")
	paint(x-1,837,3,16,"d1d1c6")

func parking(x:int,y:int,count:int):
	for i in count:
		box(x+i*31,y,31,53,"282f43")
		box(x+i*31,y,1,53,"9192a3")
		box(x+i*31+7,y+5,18,4,"151624")
		box(x+i*31+8,y+5,16,2,"d8a550")
	box(x+31*count,y,1,53,"9393a7")

const PLANTERS := [
	Vector2(-326,91),Vector2(-39,160),Vector2(57,139),Vector2(620,121),
	Vector2(993,155),Vector2(1000,124),Vector2(-340,472),Vector2(-96,405),
	Vector2(57,473),Vector2(605,478),Vector2(710,438),Vector2(988,385),
	Vector2(232,817),Vector2(278,817),Vector2(858,772),Vector2(1014,766)
]

func planter(x: int,y: int):
	glow(x,y,36,17,Color("070916"),0.9)
	box(x-18,y-7,36,15,"0e1121")
	box(x-17,y-6,34,12,"62647a")
	box(x-16,y-5,32,8,"1a1a2b")
	box(x-12,y+4,24,1,"55ffdc")
	for i in 46:
		var dx := rng.randi_range(-15,13)
		var dy := rng.randi_range(-12,-2)
		box(x+dx,y+dy,4,4,"10332c")
		box(x+dx,y+dy,3,2,["62ac50","368043","205830","8ecc4d"][i%4])
		if i%5==0:
			box(x+dx,y+dy,2,2,"ff6085")
	glow(x,y+6,20,7,Color("53efc8"),0.3)

func extension():
	for x in [135,210,280]:
		drain(x,622)
		drain(x,642)
	for x in [856,912,968,1024]:
		paint(x,814,20,2,"d3bd87")
	for x in [-336,-260,944]:
		for y in [222,300]:
			paint(x,y,22,1,"868fa1")
	loading(-196)
	loading(609)
	for x in range(-382,1040,26):
		if (x<0 or x>659) and abs(x+18)>95 and abs(x-682)>82:
			for y in [269,274]:
				paint(x,y,16,2,"efb45c")
		if abs(x+18)>56 and abs(x-336)>102 and abs(x-644)>40 and abs(x-805)>44:
			paint(x,557,14,2,"e6ac55")
		if abs(x-354)>76 and abs(x-805)>49:
			paint(x,912,17,2,"ebaa47")
	for y in range(4,167,24):
		paint(681,y,2,13,"eba845")
	for y in range(368,505,23):
		paint(-19,y,2,11,"db9d49")
	for y in range(619,859,24):
		paint(353,y,2,14,"dbaa52")
	for x in [-99,41,605,740]:
		zebra(x,272,64)
	for x in [-89,245,417,858]:
		zebra(x,558,34)
	for x in [269,419]:
		zebra(x,913,40)
	for y in [210,333,526,588,875,949]:
		for x in range(-350,1044,94):
			if y<340 and x>0 and x<648: continue
			if abs(x-333)<78 or abs(x+20)<52 or abs(x-665)<48 or abs(x-802)<35: continue
			box(x,y,12,3,"10172a")
			box(x+1,y,10,1,"ffb54d" if y>=870 else "63e7fa")
			glow(x+5,y,19,11,Color("ffac42" if y>=870 else "45dafa"),0.31)
	for p in [Vector2i(-287,253),Vector2i(885,307),Vector2i(695,545),Vector2i(372,725),Vector2i(148,932),Vector2i(958,895)]:
		cover(p.x,p.y)
	for x in [-359,-288,751,967]:
		drain(x,209)
		drain(x,327)
		drain(x,584)
		drain(x,941)
	for x in [-357,720,959]:
		for y in [34,397]:
			service_panel(x,y)
	parking(-365,127,3)
	parking(-119,436,2)
	parking(932,440,3)
	parking(208,708,3)
	parking(-32,732,2)
	for x in [-367,-63,30,212,431,712,870,994]:
		for j in range(6):
			box(x+j*6,968,4,12,"1c2032")
			box(x+j*6,970,4,3,"c58c45")

func outer_pavement():
	# Run after the original district so its seeded detail is unchanged.
	for x in range(ORIGIN.x+10,ORIGIN.x+SIZE.x-22,26):
		if x>=-400 and x<1056: continue
		for y in [269,274,557,912]:
			paint(x,y,16,2,"ebb059")
		for y in [217,326,533,582,882,943]:
			paint(x,y,20,1,"818ba1")
		if x>1056: paint(x,814,16,2,"d3bd87")
	for y in range(ORIGIN.y+12,-14,24):
		for x in [319,681]:
			paint(x,y,2,14,"edaa49")
		for x in [281,358,654,709]:
			paint(x,y,1,18,"8995ac")
	for x in [-658,-534,-431,1119,1245,1347]:
		for y in [210,333,526,588,875,949]:
			box(x,y,14,3,"101629")
			box(x+1,y,12,1,"64eaff" if y<870 else "ffb66a")
			glow(x+6,y,17,9,Color("42cdee" if y<870 else "ffab59"),0.32)
		for y in [209,327,584,941]:
			drain(x+18,y)
	for y in [-331,-203,-75]:
		for x in [273,364,647,715]:
			box(x,y,2,12,"6cddff")
			glow(x,y+6,11,18,Color("56cfee"),0.29)
	for p in [Vector2i(-582,249),Vector2i(1172,291),Vector2i(1305,546),Vector2i(-498,926),Vector2i(300,-144),Vector2i(697,-269)]:
		cover(p.x,p.y)
	for y in [-312,-144,48,384,696,1080]:
		for x in range(-640,1350,224):
			if y>=0 and y<992 and x>-440 and x<1056: continue
			if y<0 and (abs(x-300)<95 or abs(x-660)<82): continue
			service_panel(x,y)
	for i in 290000:
		var x := rng.randi_range(ORIGIN.x,ORIGIN.x+SIZE.x-1)
		var y := rng.randi_range(ORIGIN.y,ORIGIN.y+SIZE.y-1)
		if x>=-384 and x<1056 and y>=0 and y<992: continue
		var ink := Color("b8cbe1") if i%3==0 else Color("050817")
		var strength := rng.randf_range(0.02,0.11)
		for j in rng.randi_range(1,3):
			tint(x+j,y,ink,strength)
