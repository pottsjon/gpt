extends Control

const SKY := preload("res://skyline.png")
const CYAN := Color("#52faff")
const PINK := Color("#ff377d")
const GLYPHS := {
	"H":[99,99,99,127,99,99,99],
	"A":[62,99,99,127,99,99,99],
	"C":[62,99,96,96,96,99,62],
	"K":[99,102,108,120,108,102,99],
	"U":[99,99,99,99,99,99,62],
	"T":[127,127,12,12,12,12,12]
}
var enter := Button.new()
var unit := 1.0
var origin := Vector2.ZERO
var wind := preload("res://menu_wind.gd").new(SKY)

func _process(delta: float):
	wind.elapsed += delta
	queue_redraw()

func _ready():
	visibility_changed.connect(func(): set_process(is_visible_in_tree()))
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	enter.text = "Enter City"
	enter.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	enter.add_theme_font_size_override("font_size",23)
	for state in ["normal","hover","pressed","focus"]:
		enter.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	for key in ["font_color","font_hover_color","font_pressed_color","font_focus_color"]:
		enter.add_theme_color_override(key,Color("#060e20"))
	enter.mouse_entered.connect(queue_redraw)
	enter.mouse_exited.connect(queue_redraw)
	enter.button_down.connect(queue_redraw)
	enter.button_up.connect(queue_redraw)
	add_child(enter)
	resized.connect(layout)
	layout()

func layout():
	unit = minf(size.y/648.0,size.x/(430.0 if size.aspect()<1.2 else 1030.0))
	origin = Vector2(size.x*0.066,size.y*0.5-150*unit)
	if size.aspect()<1.2:
		origin.y = size.y-345*unit
	enter.scale = Vector2.ONE*unit
	enter.position = origin+Vector2(0,234)*unit
	enter.size = Vector2(266,56)
	queue_redraw()

func title(word: String, at: Vector2, ink: Color, px: float):
	for letter in word:
		var width := 7
		for row in 7:
			for col in width:
				if GLYPHS[letter][row] & (1<<(width-col-1)):
					var offset := Vector2(col+(6-row)*0.2,row)*px
					draw_rect(Rect2(at+offset,Vector2.ONE*(px+0.3)),ink)
		at.x += (width+1)*px

func _draw():
	var portrait := size.aspect()<1.2
	var factor := maxf(size.x/SKY.get_width(),size.y/SKY.get_height())
	var art_size := SKY.get_size()*factor
	var shift := (size-art_size)*Vector2(0.88 if portrait else 0.48,0.5)
	draw_texture_rect(SKY,Rect2(shift,art_size),false)
	draw_set_transform(shift,0,Vector2.ONE*factor)
	wind.paint(self)
	draw_set_transform(Vector2.ZERO)
	if portrait:
		draw_rect(Rect2(0,origin.y-25*unit,size.x,size.y-origin.y+25*unit),Color("#06091ce8"))
	draw_set_transform(origin,0,Vector2.ONE*unit)
	var font := ThemeDB.fallback_font
	for j in 3:
		draw_rect(Rect2(j*7,1,4,12),PINK)
	draw_string(font,Vector2(30,13),"D I S T R I C T    0 9",HORIZONTAL_ALIGNMENT_LEFT,-1,15,CYAN)
	for j in [1,0]:
		var offset: Vector2 = Vector2(-3,5)*j
		title("HACK",Vector2(2,39)+offset,Color("#195976") if j else Color("#ecfbff"),10)
		title("TUAH",Vector2(2,125)+offset,Color("#77205a") if j else PINK,10)
	draw_set_transform(enter.position,0,enter.scale)
	var color := Color.WHITE if enter.is_hovered() else CYAN
	if enter.button_pressed: color=Color("#22b3d6")
	draw_colored_polygon(PackedVector2Array([Vector2(0,0),Vector2(266,0),Vector2(266,43),Vector2(253,56),Vector2(0,56)]),color)
	for x in [225,235]:
		draw_polyline(PackedVector2Array([Vector2(x,20),Vector2(x+7,28),Vector2(x,36)]),Color("#07152c"),3)
	draw_rect(Rect2(0,61,64,2),PINK)
