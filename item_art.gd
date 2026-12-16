extends RefCounted

# Original 64-unit vector masters. Rasterize once per variant, with mipmaps
# for the smaller pickup notification and scaled inventory layouts.
const STEEL := "url(#steel)"
const GOLD := "url(#gold)"
const DARK := "url(#dark)"
const COLOR := "url(#tint)"
const INK := "#070e21"
const WHITE := "#f4fcff"
const CYAN := "#56f6ff"
const RED := "#ff467d"
const EDGE := "#97aed1"
const DEFS := """<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">
<defs>
<linearGradient id="steel" x1="0%" y1="0%" x2="70%" y2="100%">
<stop stop-color="#ffffff"/><stop offset=".4" stop-color="#a2bad8"/><stop offset=".59" stop-color="#e5eeff"/><stop offset="1" stop-color="#546783"/></linearGradient>
<linearGradient id="gold" x1="0%" y1="0%" x2="83%" y2="100%">
<stop stop-color="#fffaca"/><stop offset=".32" stop-color="#ffac38"/><stop offset=".55" stop-color="#fff499"/><stop offset="1" stop-color="#c65a16"/></linearGradient>
<linearGradient id="dark" x1="0%" y1="0%" x2="55%" y2="100%">
<stop stop-color="#657dab"/><stop offset=".6" stop-color="#25385c"/><stop offset="1" stop-color="#10182c"/></linearGradient>
<linearGradient id="tint" x1="0%" y1="0%" x2="80%" y2="100%">
<stop stop-color="LIGHT"/><stop offset=".45" stop-color="BASE"/><stop offset="1" stop-color="SHADE"/></linearGradient>
</defs><g stroke-linejoin="round" stroke-linecap="round">"""
var svg: String
var tone: String

func path(d:String, fill:String, edge:String="none", width:float=2):
	svg += '<path d="%s" fill="%s" stroke="%s" stroke-width="%s"/>'%[d,fill,edge,width]

func line(d:String, color:String, width:float=2):
	path(d,"none",color,width)

func box(x:float,y:float,w:float,h:float,r:float,fill:String,edge:String="none"):
	svg += '<rect x="%s" y="%s" width="%s" height="%s" rx="%s" fill="%s" stroke="%s" stroke-width="1.6"/>'%[x,y,w,h,r,fill,edge]

func dot(x:float,y:float,r:float,fill:String,edge:String="none"):
	svg += '<circle cx="%s" cy="%s" r="%s" fill="%s" stroke="%s" stroke-width="2"/>'%[x,y,r,fill,edge]

func lens(x:int,y:int,r:int):
	dot(x,y,r,DARK,EDGE)
	dot(x,y,r*.76,INK)
	dot(x,y,r*.56,COLOR)
	dot(x,y,r*.39,"#144073")
	dot(x-r*.22,y-r*.24,r*.19,WHITE)

func build(title:String, ink:Color) -> Texture2D:
	tone = "#"+ink.to_html(false)
	svg = DEFS.replace("LIGHT","#"+ink.lightened(.55).to_html(false)).replace("BASE",tone).replace("SHADE","#"+ink.darkened(.5).to_html(false))
	draw_item(title)
	var image := Image.new()
	var err := image.load_svg_from_string(svg+"</g></svg>",3.0)
	if err!=OK:
		push_error("Invalid icon: "+title)
		return null
	image.fix_alpha_edges()
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)

func draw_item(title:String):
	match title:
		"Cash":
			for y in [23,19,15]:
				box(5,y,54,27,2,"#228666",INK)
				box(8,y+3,48,21,1,"#71edaa",INK)
			dot(32,29,9,"#178165",WHITE)
			line("M35 25H29V29H35V33H29M32 23V35",WHITE,1.8)
			for x in [15,49]:
				dot(x,29,3,"#178165")
		"Hard Drive":
			box(10,4,44,56,5,DARK,EDGE)
			box(13,6,38,47,4,STEEL)
			dot(31,26,16,DARK)
			dot(31,26,13,STEEL)
			dot(31,26,5,INK)
			dot(31,26,2,CYAN)
			path("M44 48L31 30L48 42Z",WHITE,INK)
			dot(45,45,4,STEEL,INK)
			line("M18 56h16",GOLD,3)
			dot(45,56,1.7,CYAN)
		"Floppy Disk":
			path("M7 7H49L57 15V57H7Z","#7864d6","#c0baff")
			box(18,7,26,19,2,STEEL,INK)
			box(33,10,6,13,1,INK)
			box(15,32,34,25,2,WHITE)
			box(15,32,34,6,1,RED)
			line("M21 44h22M21 50h15",EDGE)
			box(9,49,4,5,1,INK)
		"CD":
			svg += '<path fill-rule="evenodd" d="M32 5a27 27 0 1 0 .01 0 M32 26a6 6 0 1 1 -.01 0" fill="url(#steel)" stroke="#dbfaff"/>'
			path("M10 17Q15 9 25 7L29 22L23 26Z",CYAN)
			path("M54 47Q49 55 39 57L35 42L41 38Z","#ff93ed")
			line("M14 13L25 25M39 39L50 51",WHITE,3)
			dot(32,32,10,"none","#647b9f")
			dot(32,32,6,"none",WHITE)
		"Thumb Drive":
			svg += '<g transform="rotate(30 32 32)">'
			box(22,4,20,20,2,STEEL)
			box(25,9,5,6,0,INK)
			box(34,9,5,6,0,INK)
			box(17,21,30,39,6,COLOR,WHITE)
			box(20,26,24,9,2,DARK)
			line("M27 30h10",RED,3)
			box(26,49,12,5,2,INK)
			svg += "</g>"
		"Laptop":
			box(8,10,48,36,4,DARK,EDGE)
			box(12,14,40,27,1,INK)
			path("M13 15H44L18 40H13Z","#21385d")
			line("M19 22l6 5-6 5M30 33h10",CYAN,3)
			path("M8 45H56L62 52L59 55H5L2 52Z",STEEL)
			line("M26 48h12",DARK,3)
		"Watch":
			box(22,3,20,58,5,"#aa552b",GOLD)
			line("M27 7h10M27 57h10",INK,3)
			box(49,27,6,10,2,GOLD)
			dot(32,32,21,GOLD)
			dot(32,32,16,DARK,INK)
			line("M32 20v12l8 4",WHITE,3)
			line("M32 32L25 40",CYAN)
			dot(32,32,2,RED)
		"Necklace":
			line("M6 7Q10 34 32 39Q54 34 58 7",GOLD,3)
			for i in 9:
				var t := i*PI/8
				dot(32+26*cos(t),7+31*sin(t),2.7,GOLD)
			path("M32 34L43 46L32 60L21 46Z",RED,GOLD,3)
			path("M32 38L25 46H32Z",WHITE)
		"Ring":
			line("M32 20a18 18 0 1 0 .01 0",GOLD,7)
			path("M16 13L23 5H41L48 13L32 29Z",COLOR,WHITE)
			path("M16 13H48L32 29Z","#2087cf")
			path("M26 13L32 5L38 13L32 27Z",CYAN)
			line("M8 26h10M13 21v10",WHITE,2.5)
		"Document","Travel Itinerary","Check","Map","Diary","Credit Card":
			paper(title)
		"Beer","Wine","Gin","Sake","Whiskey","Drinking Glass","Cocktail Shaker":
			drinks(title)
		"Flux Console","Nova Console","Bit Arcade","Orbit Pocket","Pixel Fold","Camera","Camcorder":
			devices(title)
		"Shirt","Pants","Shoes","Hat","Suitcase":
			travel(title)
		"Hammer","Wrench","Screwdriver","Diagnostic Tablet":
			tools(title)
		_:
			augments(title)

func paper(title:String):
	match title:
		"Document","Travel Itinerary":
			path("M12 5H39L52 18V59H12Z",COLOR,WHITE,1.5)
			path("M39 5V18H52Z",WHITE)
			line("M19 16h12M19 25h25M19 32h22M19 39h13",INK,2.8)
			if title=="Document":
				path("M39 49L36 61L44 57L52 61L49 49",tone,INK)
				dot(44,46,11,DARK,INK)
				dot(44,46,8,COLOR)
				line("M40 46l3 3 5-6",INK,2.5)
			else:
				box(18,42,29,12,2,WHITE)
				line("M23 46v4M27 46v4M35 46v4M41 46v4",INK)
				line("M31 46v4",INK,3)
		"Diary":
			box(10,5,43,54,6,DARK,EDGE)
			box(12,44,41,13,4,STEEL)
			box(10,5,43,46,5,COLOR)
			line("M19 6V50",INK,2.5)
			box(25,16,22,13,2,GOLD,INK)
			line("M30 22h12",INK)
			path("M36 40h7v21l-4-4-3 4Z",RED)
		"Map":
			path("M4 14L22 6L41 14L60 6V50L41 58L22 50L4 58Z",COLOR,WHITE)
			path("M22 6L41 14V58L22 50Z",WHITE)
			line("M8 44L22 27L35 39L49 23M9 22l11 6M32 15l-5 17",DARK,3)
			path("M46 38Q27 15 46 13Q65 15 46 38Z",RED,INK)
			dot(46,22,3,WHITE)
		"Credit Card","Check":
			box(3,13,58,38,5,COLOR,WHITE)
			if title=="Credit Card":
				box(4,21,56,8,0,INK)
				box(10,33,12,9,2,GOLD)
				line("M27 42h5M36 42h5M45 42h6",WHITE,3)
			else:
				box(7,17,50,30,2,WHITE)
				box(40,21,14,7,1,tone,INK)
				line("M12 24h16M12 31h21M11 42h40",DARK)
				line("M28 40q7-14 6-4t8-1l5 3",INK,2)

func drinks(title:String):
	match title:
		"Beer":
			box(36,20,22,26,8,"none",WHITE)
			box(39,23,16,20,5,"none",EDGE)
			box(9,15,35,42,5,GOLD,WHITE)
			line("M16 27V48M26 28V48M36 26V48",WHITE,3)
			path("M9 24Q3 18 9 12Q14 7 19 11Q23 1 34 9Q46 6 46 18Q45 23 38 22H23V32Q19 39 16 32V23Z",STEEL,WHITE)
			box(10,49,33,7,3,COLOR)
		"Gin":
			path("M26 8H38V17L49 24V53L44 59H20L15 53V24L26 17Z","#126070",WHITE)
			box(24,3,16,8,2,COLOR)
			line("M21 26v26M43 26v26","#56cada",3)
			path("M32 23L47 38L32 53L17 38Z",COLOR,WHITE,1)
			path("M32 30L37 38L32 46L27 38Z",DARK)
		"Wine","Whiskey":
			var wine := title=="Wine"
			var glass := "#943459" if wine else "#b85a23"
			var w := 14 if wine else 20
			box(26,6,12,22,3,glass,EDGE)
			box(24,4,16,8,2,COLOR,WHITE)
			box(32-w,20,w*2,39,12 if wine else 5,glass,EDGE)
			box(33-w,31,w*2-2,18,2,COLOR)
			line("M29 14v6M"+str(37-w)+" 26v24",WHITE,2)
			if wine: path("M32 33L38 39L32 46L26 39Z",glass)
			else:
				box(16,33,32,14,2,INK)
				line("M21 38h21M25 43h13",GOLD,2.5)
		"Sake":
			path("M15 9H31Q26 21 37 32Q43 40 37 55H9Q3 40 9 32Q20 20 15 9Z",STEEL,WHITE)
			box(13,6,20,6,3,COLOR)
			dot(23,39,9,RED)
			path("M36 38H60L55 54H41Z",COLOR,WHITE)
			line("M41 41h14",DARK,3)
		"Drinking Glass":
			path("M12 9H52L45 56H19Z",DARK,WHITE)
			path("M18 30Q29 25 46 30L43 50H21Z",COLOR)
			line("M18 16L23 44M23 52H41",WHITE,3)
			box(27,23,11,11,3,STEEL,WHITE)
		"Cocktail Shaker":
			box(25,4,14,10,3,STEEL)
			path("M15 20Q32 0 49 20L43 58H21Z",STEEL,WHITE)
			line("M16 22h32M19 29h26",DARK,3)
			line("M23 33l3 19",WHITE,3)

func devices(title:String):
	match title:
		"Flux Console":
			path("M5 26L16 14H52L59 26V50H5Z",DARK,EDGE)
			path("M5 26L16 14H52L59 26Z",STEEL)
			box(8,33,48,11,2,INK)
			line("M12 37h27",EDGE,2)
			line("M45 39h7",CYAN,3)
			line("M9 29h43",WHITE)
		"Nova Console":
			box(18,7,28,49,5,DARK,EDGE)
			path("M10 4L24 9V56H14Q16 34 10 4M54 4L40 9V56H50Q48 34 54 4",STEEL)
			line("M27 12V51",RED,3)
			line("M36 25V48",INK,3)
			box(10,54,44,5,2,STEEL)
		"Bit Arcade":
			path("M11 5H53L49 34L55 40V59H9V40L15 34Z","#8252c9",EDGE)
			box(15,8,34,6,2,RED)
			box(17,16,30,17,3,INK)
			line("M24 26l5-5 4 6 5-4",CYAN,3)
			box(9,39,46,7,2,STEEL)
			line("M21 40V34",INK,3)
			dot(21,34,4,RED)
			dot(41,41,3,RED)
			box(27,49,10,7,2,INK)
		"Orbit Pocket","Pixel Fold":
			var fold := title=="Pixel Fold"
			if fold:
				box(11,5,42,26,5,STEEL)
				box(15,8,34,20,3,DARK)
				line("M20 21l8-8M27 23l9-9",CYAN,2)
			var y := 34 if fold else 16
			var h := 23 if fold else 32
			box(3,y,58,h,8,STEEL if fold else COLOR)
			box(15,y,34,h,1,INK)
			box(18,y+3,28,h-6,2,DARK)
			line("M22 "+str(y+13)+"l6-6",CYAN,3)
			if not fold: path("M49 16H54Q61 16 61 24V40Q61 48 54 48H49Z",RED)
			box(6,y+8,7,3,1,INK)
			box(8,y+6,3,7,1,INK)
			dot(54,y+13,3,INK)
		"Camera":
			path("M4 20H17L23 11H41L46 20H60V49H4Z",STEEL,WHITE)
			box(4,24,56,25,3,DARK)
			lens(33,34,18)
			box(8,17,9,4,1,RED)
			dot(53,27,2,GOLD)
		"Camcorder":
			box(12,10,32,14,6,DARK,EDGE)
			box(5,19,46,26,5,STEEL)
			box(44,17,14,30,3,DARK,EDGE)
			line("M57 21V43",CYAN,3)
			box(8,28,29,23,3,INK,EDGE)
			box(11,31,23,17,2,DARK)
			dot(16,36,3,RED)
			line("M20 44h9",CYAN)

func travel(title:String):
	match title:
		"Shirt":
			path("M21 7Q32 16 43 7L61 19L53 32L45 27V56H19V27L11 32L3 19Z",COLOR,WHITE)
			line("M21 8Q32 29 43 8M20 49h24M14 16l-5 9",DARK,2.5)
			path("M33 24h9v8l-4 3-5-3Z",DARK)
			line("M20 25v21",WHITE,2)
		"Pants":
			path("M14 5H50L54 58H37L32 27L27 58H10Z",COLOR,WHITE)
			line("M14 13H50M16 23l8-9M48 23l-8-9M13 51h13M38 51h13M32 14v8",DARK,3)
			box(28,8,8,7,1,GOLD,INK)
		"Shoes":
			for j in 2:
				svg += '<g transform="translate(%s %s)">'%[12-j*10,6+j*22]
				path("M5 3Q12 11 21 3L34 14Q47 15 47 25H4Z",COLOR,WHITE)
				path("M4 19H26Q40 22 47 19V26H4Z",STEEL)
				line("M7 9l8 7h6M25 8l-5 4M30 12l-5 4",DARK,3)
				svg += "</g>"
		"Hat":
			path("M5 38Q5 12 25 12Q44 12 46 37L34 44L5 42Z",COLOR,WHITE)
			path("M33 36Q51 37 61 49L42 51L25 43Z",COLOR,EDGE)
			line("M26 12Q19 21 19 40M6 36L27 38",DARK)
			dot(25,12,3,tone)
			path("M32 21l6 6-5 6-6-6Z",WHITE)
		"Suitcase":
			box(24,5,16,17,4,DARK,EDGE)
			box(10,15,44,41,6,COLOR,WHITE)
			line("M18 17V56M46 17V56",DARK,5)
			for x in [18,46]:
				box(x-4,30,8,6,1,GOLD)
				dot(x,57,3,STEEL)
			path("M24 26L38 22L41 31L27 35Z",WHITE)
			dot(34,43,6,RED)

func tools(title:String):
	match title:
		"Hammer":
			svg += '<g transform="rotate(32 32 32)">'
			box(26,15,11,47,3,GOLD,INK)
			box(25,36,13,25,4,RED,INK)
			path("M10 6H38Q50 6 56 20L40 16L35 22H25L19 18H10Z",STEEL,EDGE)
			box(7,5,9,16,2,STEEL,INK)
			line("M28 40h6M28 46h6M28 52h6",DARK)
			svg += "</g>"
		"Screwdriver":
			path("M23 35L47 11L56 6L58 8L53 17L29 41Z",STEEL,EDGE)
			path("M27 25L39 37L20 56Q13 63 6 53Q2 47 8 42Z",RED,WHITE)
			line("M12 47L25 34M22 27l15 15",GOLD,3)
		"Wrench":
			path("M56 10Q60 29 43 28L24 48A10 10 0 1 1 16 40L35 21Q34 4 53 6L43 16L49 20Z",STEEL,WHITE)
			dot(15,49,5,INK)
			line("M23 41L39 25",DARK,3)
		"Diagnostic Tablet":
			box(10,4,44,56,6,GOLD,WHITE)
			box(14,8,36,48,4,INK)
			box(17,11,30,37,2,DARK)
			line("M20 31h5l4-9 5 16 5-10h5",CYAN,3)
			line("M28 52h8",WHITE)

func augments(title:String):
	match title:
		"Optic Implant":
			path("M8 24L18 9L39 5L54 16L60 36L48 53L26 59L7 44Z",STEEL,tone)
			lens(31,31,21)
			line("M44 44l7 7h8",RED,4)
			line("M13 21l8-8",WHITE,3)
		"Neural Chip":
			for j in range(12,54,8):
				box(j,3,4,58,1,GOLD)
				box(3,j,58,4,1,GOLD)
			box(9,9,46,46,5,DARK,EDGE)
			box(15,15,34,34,4,COLOR,INK)
			box(22,22,20,20,2,DARK)
			path("M25 25H39L25 39Z",WHITE)
			dot(47,47,2,WHITE)
		"Servo Hand":
			for i in 4:
				var y := 4+absi(i-1)*4
				box(17+i*10,y,8,34-y,4,COLOR,WHITE)
				box(17+i*10,y+9,8,4,1,DARK)
			path("M17 32V28H55V42L46 53V60H23V53L5 32Q5 22 12 26Z",STEEL,EDGE)
			box(23,52,23,8,1,DARK)
			lens(35,40,10)
		"Spine Link":
			line("M35 4Q22 22 33 36Q41 48 30 60",STEEL,11)
			for i in 5:
				var x := 31+5*sin(i*1.35+2)
				var y := 6+i*11
				box(x-17,y,34,7,3,COLOR,WHITE)
				box(x-9,y-2,18,11,3,DARK)
				dot(x,y+3,3,tone)
		"Audio Implant":
			line("M14 35C-2 0 53-4 51 24C51 39 36 34 36 51",STEEL,11)
			line("M14 35C-2 0 53-4 51 24C51 39 36 34 36 51",tone,5)
			lens(22,31,13)
			dot(35,53,7,COLOR,WHITE)
		_:
			push_error("Unknown item icon: "+title)

