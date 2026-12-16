extends Control

signal quit_requested

const FILE := "user://hack-tuah-audio.cfg"
const BUS := "SFX"
const CYAN := Color("#52faff")
const PINK := Color("#ff377d")
const INK := Color("#060e21")
const PANEL := Rect2(0,52,278,108)
var gear := Button.new()
var close := Button.new()
var slider := HSlider.new()
var bus_index: int
var web_hint := false
var dragging := false

func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = PANEL.end
	bus_index = AudioServer.get_bus_index(BUS)
	if bus_index < 0:
		AudioServer.add_bus()
		bus_index = AudioServer.bus_count-1
		AudioServer.set_bus_name(bus_index,BUS)
		AudioServer.set_bus_send(bus_index,"Master")

	setup_button(gear,186,"Sound settings")
	setup_button(close,236,"Quit" if not OS.has_feature("web") else "Close game")
	gear.pressed.connect(toggle_settings)
	close.pressed.connect(quit_game)
	slider.position = Vector2(20,109)
	slider.size = Vector2(238,36)
	slider.step = 1
	slider.max_value = 100
	slider.scrollable = false
	slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	slider.tooltip_text = "Sound Effects"
	var knob := Image.create_empty(14,22,false,Image.FORMAT_RGBA8)
	knob.fill(CYAN)
	knob.fill_rect(Rect2i(6,5,2,12),INK)
	slider.add_theme_icon_override("grabber",ImageTexture.create_from_image(knob))
	knob.fill(Color.WHITE)
	knob.fill_rect(Rect2i(6,5,2,12),INK)
	slider.add_theme_icon_override("grabber_highlight",ImageTexture.create_from_image(knob))
	for key in ["slider","grabber_area","grabber_area_highlight"]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = Color("#324361") if key=="slider" else CYAN
		bar.content_margin_top = 3
		bar.content_margin_bottom = 3
		slider.add_theme_stylebox_override(key,bar)
	add_child(slider)
	slider.hide()
	var config := ConfigFile.new()
	var loaded := config.load(FILE)==OK
	slider.value = clampf(float(config.get_value("sound","effects",100)),0,100) if loaded else 100
	apply_volume(slider.value)
	slider.drag_started.connect(func(): dragging = true)
	slider.drag_ended.connect(func(_changed): dragging = false; save_volume())
	slider.value_changed.connect(volume_changed)
	visibility_changed.connect(dismiss)

func setup_button(button: Button, x: int, hint: String):
	button.position = Vector2(x,0)
	button.size = Vector2(42,42)
	button.tooltip_text = hint
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for key in ["normal","pressed","hover","hover_pressed"]:
		button.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	button.mouse_entered.connect(queue_redraw)
	button.mouse_exited.connect(queue_redraw)
	add_child(button)

func apply_volume(percent: float):
	AudioServer.set_bus_mute(bus_index,percent==0)
	AudioServer.set_bus_volume_db(bus_index,linear_to_db(maxf(0.0001,percent/100.0)))
	queue_redraw()

func volume_changed(percent: float):
	apply_volume(percent)
	if not dragging:
		save_volume()

func save_volume():
	var config := ConfigFile.new()
	config.set_value("sound","effects",int(slider.value))
	if config.save(FILE)!=OK:
		push_warning("Could not save sound settings.")

func dismiss():
	if dragging:
		dragging = false
		save_volume()
	web_hint = false
	slider.hide()
	queue_redraw()

func toggle_settings():
	if slider.visible:
		dismiss()
	else:
		web_hint = false
		slider.show()
		queue_redraw()

func quit_game():
	if OS.has_feature("web"):
		var show_hint := not web_hint
		dismiss()
		web_hint = show_hint
		queue_redraw()
	else:
		dismiss()
		close.disabled = true
		gear.disabled = true
		quit_requested.emit()

func _input(event: InputEvent):
	if not is_visible_in_tree() or not (slider.visible or web_hint):
		return
	if event.is_action_pressed("ui_cancel"):
		dismiss()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * event.position
		if not PANEL.has_point(p) and not gear.get_rect().has_point(p) and not close.get_rect().has_point(p):
			dismiss()

func plate(box: Rect2, accent: Color):
	var a := box.position
	var b := box.end
	var path := PackedVector2Array([a+Vector2(6,0),Vector2(b.x,a.y),b-Vector2(0,6),
		b-Vector2(6,0),Vector2(a.x,b.y),a+Vector2(0,6),a+Vector2(6,0)])
	draw_colored_polygon(path,INK)
	draw_polyline(path,accent,1.5,true)

func _draw():
	var active := gear.is_hovered() or slider.visible
	plate(gear.get_rect(),CYAN if active else Color("#4289a1"))
	plate(close.get_rect(),PINK if close.is_hovered() or web_hint else Color("#ad3d69"))
	var center := gear.get_rect().get_center()
	var tint := Color.WHITE if active else CYAN
	var teeth := PackedVector2Array()
	for i in 32:
		teeth.append(center+Vector2.RIGHT.rotated((i-0.5)*TAU/32)*(12 if i%4<2 else 9))
	draw_colored_polygon(teeth,tint)
	draw_circle(center,4.5,INK,true,-1,true)
	var x := close.get_rect().get_center()
	for sign_x in [-1,1]:
		var v := Vector2(8*sign_x,8)
		draw_line(x-v,x+v,Color.WHITE if close.is_hovered() else PINK,3,true)
	var font := ThemeDB.fallback_font
	if web_hint:
		plate(Rect2(0,52,278,54),PINK)
		draw_string(font,Vector2(19,85),"Close this tab to quit the game.",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
	elif slider.visible:
		plate(PANEL,CYAN)
		draw_rect(Rect2(20,52,44,3),PINK)
		draw_string(font,Vector2(20,94),"Sound Effects",HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color.WHITE)
		draw_string(font,Vector2(190,94),"%d%%" % int(slider.value),HORIZONTAL_ALIGNMENT_RIGHT,68,18,CYAN)
