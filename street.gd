extends RefCounted

# Paint once at world pixel resolution. A private seed keeps the street stable.
var rng := RandomNumberGenerator.new()
var surface := Image.create(672, 576, false, Image.FORMAT_RGB8)

func box(x: int, y: int, w: int, h: int, ink: String):
	surface.fill_rect(Rect2i(x,y,w,h), Color(ink))

func tint(x: int, y: int, color: Color, amount: float):
	if x >= 0 and x < 672 and y >= 0 and y < 576:
		surface.set_pixel(x,y,surface.get_pixel(x,y).lerp(color,amount))

func paint(x: int, y: int, w: int, h: int, ink: String):
	var color := Color(ink)
	for j in range(y,y+h):
		for i in range(x,x+w):
			if rng.randf() > 0.065:
				tint(i,j,color,rng.randf_range(0.49,0.89))

func pavement():
	for y in 576:
		for x in 672:
			var u := absi(2*x-639)/2.0-47.5
			var v := absi(2*y-543)/2.0-63.5
			var d := int(minf(minf(u,v), (u+v-14)*0.707))
			var ink := "22283a"
			if d >= 6:
				var a := x%32
				var b := y%24
				ink = ["404658","3d4355","393f52","42475a"][(int(x/32)*7+int(y/24)*13+int(x/32)*int(y/24))%4]
				if a == 0 or b == 0:
					ink = "202638"
				elif b == 1 or a == 1:
					ink = "50576a"
				elif a == 31 or b == 23:
					ink = "303647"
				if (a == 3 or a == 29) and (b == 3 or b == 21):
					ink = "282e40"
			elif d >= -6:
				var along := x if v < u else y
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
			surface.set_pixel(x,y,Color(ink))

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
			surface.set_pixel(x+i,y+j,Color(ink))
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

func build() -> Texture2D:
	rng.seed = 7284
	pavement()
	markings()
	utilities()
	for i in 35000:
		var x := rng.randi_range(0,671)
		var y := rng.randi_range(0,575)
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
	return ImageTexture.create_from_image(surface)
