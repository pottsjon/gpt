extends RefCounted

# Local cutouts in skyline.png coordinates. Each piece has a pinned edge and
# a chain of joints. Only the small exposed areas behind them need backing.
var pieces := []
var patches := []
var drops := []
var splashes := []
var elapsed := 0.0

enum { SHORT_TAIL, LONG_TAIL, CROWN, LOCK, HEM, SLEEVE }

func _init(sky: Texture2D):
	var art := sky.get_image()
	# Trace both fabric edges separately so the lower tail can swing behind the upper.
	var fork := [0,33, 15,33, 39,24, 50,26, 65,33, 79,41, 86,50]
	cut(art, SHORT_TAIL, Rect2i(1406,428,86,81), fork+[86,81, 0,81])
	cut(art, LONG_TAIL, Rect2i(1406,428,111,60), fork+[86,60, 111,60, 111,0, 0,0])
	cut(art, CROWN, Rect2i(1346,342,52,37), [
		0,6, 16,6, 27,0, 24,13, 33,13, 33,17, 51,17, 42,31, 30,36, 0,32])
	cut(art, LOCK, Rect2i(1359,369,42,37), [
		0,0, 24,2, 41,15, 28,24, 32,36, 14,32, 0,25])
	cut(art, HEM, Rect2i(1325,523,59,21), [
		0,12, 9,9, 9,0, 25,0, 25,3, 57,3, 57,18, 0,20])
	cut(art, SLEEVE, Rect2i(1285,469,15,29), [
		7,0, 15,0, 15,27, 0,27, 0,17])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1408
	for layer in 3:
		for i in [380,145,42][layer]:
			drops.append(Vector4(rng.randf(),rng.randf(),rng.randf_range(0.7,1.25),layer))
	for i in 48:
		var x := rng.randf_range(786,1408)
		var y := rng.randf_range(925.0-(x-786)*0.29,940.0)
		splashes.append(Vector3(x,y,rng.randf()))

func cut(art: Image, kind: int, area: Rect2i, outline: Array):
	var path := PackedVector2Array()
	for i in range(0,outline.size(),2):
		path.append(Vector2(outline[i],outline[i+1]))
	var cloth := art.get_region(area)
	cloth.convert(Image.FORMAT_RGBA8)
	var backing := Image.create_empty(area.size.x,area.size.y,false,Image.FORMAT_RGBA8)
	for x in area.size.x:
		for y in area.size.y:
			var p := Vector2i(x,y)
			if not Geometry2D.is_point_in_polygon(Vector2(p)+Vector2.ONE*0.5,path):
				cloth.set_pixelv(p,Color.TRANSPARENT)
				continue
			var at := area.position+p
			var ink := cloth.get_pixelv(p)
			var fill: Color
			match kind:
				SHORT_TAIL, LONG_TAIL:
					# Blue sky through the fork and between the fringe threads.
					if ink.b > ink.r*1.28 and ink.g > ink.r*0.76 and ink.g > 0.13:
						backing.set_pixelv(p,art.get_pixel(at.x,423).lerp(art.get_pixel(at.x,510),(at.y-423)/87.0))
						cloth.set_pixelv(p,Color.TRANSPARENT)
						continue
					fill = art.get_pixel(at.x,423).lerp(art.get_pixel(at.x,510),(at.y-423)/87.0)
				CROWN, LOCK:
					fill = art.get_pixel(at.x,338).lerp(art.get_pixel(1402,at.y),0.55)
					if at.y>395 and at.x<1379:
						fill = Color("#100e2c")
				HEM:
					fill = art.get_pixel(at.x,545)
				SLEEVE:
					fill = art.get_pixel(1282,at.y)
			backing.set_pixelv(p,fill)
	patches.append([ImageTexture.create_from_image(backing),Vector2(area.position)])
	pieces.append(ImageTexture.create_from_image(cloth))

func gust(t: float) -> float:
	return 0.5+0.32*sin(2.35*t)+0.18*sin(4.7*t-1.3)

func bend(kind: int, u: float) -> Vector2:
	var t := elapsed-u*0.31
	var air := gust(t)
	match kind:
		SHORT_TAIL, LONG_TAIL:
			var short := kind==SHORT_TAIL
			var lag := 0.13 if short else 0.0
			var wave := sin(7.6*(elapsed-lag)-5.3*u+sin(t*2.3))
			var lift := (gust(t-lag)-0.38)*(18 if short else 24)
			return Vector2(u*u*(air*4-3+2*wave),u*((4+5*air)*wave-lift+u*2*sin(15*t)))
		CROWN, LOCK:
			var phase := 0.8 if kind==LOCK else 0.0
			return Vector2(u*air*2.4,u*u*(1.6-8*air+3.3*sin(10*t-phase)+sin(17*t)))
		HEM:
			return Vector2(1.8*u*air,-u*(3.8*air+1.6*sin(9*t-1.2)))
		_:
			return Vector2(-u*(1.6*air+0.8*sin(9*t)),u*air)

func articulate(canvas: Control, kind: int):
	var tex: Texture2D = pieces[kind]
	var base: Vector2 = patches[kind][1]
	var dims := tex.get_size()
	var n := 14 if kind<=LONG_TAIL else 6
	var last := Vector2.ZERO
	for i in n:
		var a := float(i)/n
		var b := float(i+1)/n
		var tip := bend(kind,b)
		var uv := PackedVector2Array([Vector2(a,0),Vector2(a,1),Vector2(b,1),Vector2(b,0)])
		var points := PackedVector2Array()
		for j in 4:
			if kind==HEM:
				uv[j] = Vector2(uv[j].y,uv[j].x)
			elif kind==SLEEVE:
				uv[j].x = 1.0-uv[j].x
			var offset := last if j<2 else tip
			if kind==HEM:
				offset *= 0.55+0.45*sin(PI*uv[j].x+elapsed*5.0)
			points.append(base+uv[j]*dims+offset)
		canvas.draw_polygon(points,PackedColorArray([Color.WHITE]),uv,tex)
		last = tip

func weather(canvas: Control, foreground: bool):
	var slope := 0.193+0.058*gust(elapsed)
	for d: Vector4 in drops:
		var layer := int(d.w)
		if (layer==2)!=foreground:
			continue
		var travel: float = elapsed*[345,625,955][layer]*d.z
		var y := fposmod(d.y*1060+travel,1060)-80
		var x := fposmod(d.x*1712-travel*0.22,1712)
		if not foreground and (Rect2(1272,312,154,420).has_point(Vector2(x,y)) or Rect2(1425,390,91,114).has_point(Vector2(x,y))):
			continue
		var length_px: float = [15,31,58][layer]*d.z
		var color := Color("#94ddff") if x<1400 else Color("#ffb5ef")
		color.a = [0.14,0.29,0.36][layer]*d.z*(0.36 if x<560 else 1.0)
		canvas.draw_line(Vector2(x,y),Vector2(x-slope*length_px,y+length_px),color,1.9 if foreground else 1.1,true)
	if foreground:
		for s: Vector3 in splashes:
			var age := fposmod(s.z+elapsed*(0.8+s.z),1.0)
			if age>0.24: continue
			var c := Color(0.7,0.93,1.0,0.78*(1-age/0.24))
			var at := Vector2(s.x,s.y)
			for side in [-1,1]:
				canvas.draw_line(at+Vector2(side*age*25,0),at+Vector2(side*(age*36+1),-sin(age*13)*3),c,1.4,true)

func paint(canvas: Control):
	weather(canvas,false)
	for patch in patches:
		canvas.draw_texture(patch[0],patch[1])
	for kind in pieces.size():
		articulate(canvas,kind)
	weather(canvas,true)
