extends Node2D

var street: Texture2D
var artwork: Texture2D
var new_atlas := false
var player: CharacterBody2D
# Sheet rows face down, up, right and left. Column zero is the idle pose.
const RUNNER := preload("res://runner.png")
const FRAME_SIZE := Vector2(32, 40)
const FOOT_ANCHOR := Vector2(16, 35)
var facing_row := 0
var walk_distance := 0.0
var walk_frame := 0
var buildings := [Rect2(64,64,192,128), Rect2(384,64,224,128), Rect2(64,352,192,160), Rect2(384,352,224,160)]

const ATLAS_SCALE := 0.60
const REGIONS := [Rect2(0,0,296,295), Rect2(591,0,296,295), Rect2(0,295,296,295), Rect2(1182,590,296,297)]
const LEGACY_REGIONS := [Rect2(0,0,245,230), Rect2(505,0,260,230), Rect2(0,235,245,245), Rect2(1020,485,255,265)]
const SOLID_ALPHA := 0.75
var sprite_regions: Array[Rect2] = []
var sprite_targets: Array[Rect2] = []

func sprite_outline(image: Image, region: Rect2, target: Rect2) -> PackedVector2Array:
	var mask := BitMap.new()
	mask.create_from_image_alpha(image.get_region(Rect2i(region)), SOLID_ALPHA)
	# Each crop contains one building. Discard disconnected specks and adjacent sprites.
	var largest := PackedVector2Array()
	var largest_area := 0.0
	for contour in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, mask.get_size()), 2.0):
		var area := 0.0
		for i in contour.size():
			area += contour[i - 1].cross(contour[i])
		if absf(area) > largest_area:
			largest_area = absf(area)
			largest = contour
	for i in largest.size():
		largest[i] *= target.size / region.size
	return largest

func sprite_target(rect: Rect2, region: Rect2) -> Rect2:
	var size := region.size * (ATLAS_SCALE if new_atlas else 0.75)
	return Rect2(Vector2(rect.get_center().x - size.x / 2, rect.end.y - size.y), size)

const Interior := preload("res://interior.gd")
const Shops := preload("res://businesses.png")
const Streets := preload("res://street.gd")
const BOUNDS := Streets.BOUNDS
const FOOT_RADIUS := 7.0
var playable: Rect2

# Capture only exterior buildings, before adding street furniture or rooms.
func halfway_perimeter() -> Rect2:
	var extent := Rect2(DOORS[0],Vector2.ZERO)
	for body in get_children():
		if body is StaticBody2D:
			var collider := body.get_child(0)
			var transform_to_city: Transform2D = body.transform * collider.transform
			if collider is CollisionPolygon2D:
				for vertex in collider.polygon:
					extent = extent.expand(transform_to_city * vertex)
			elif collider is CollisionShape2D:
				extent = extent.merge(transform_to_city * collider.shape.get_rect())
	return Rect2(BOUNDS.position.lerp(extent.position,0.5),BOUNDS.size.lerp(extent.size,0.5))

# Crops end at the painted threshold. The last two units use the original sheet.
const UNITS := [
	Rect2(40,80,450,403), Rect2(541,80,454,403), Rect2(1041,80,451,403),
	Rect2(39,570,457,384), Rect2(540,570,455,384), Rect2(1036,570,460,384),
	Rect2(600,295,281,260), Rect2(1175,295,295,263)
]
const WIDTHS := [185,191,174,253,194,255,149,158]
const DOORS := [
	Vector2(178,181),Vector2(520,179),Vector2(174,489),Vector2(486,491),
	Vector2(-152,179),Vector2(852,181),Vector2(944,748),
	Vector2(-196,824),Vector2(832,499),Vector2(609,824),
	Vector2(116,800),Vector2(-218,494)
]
var map_open := false

func add_units(image: Image):
	var shops := Shops.get_image()
	if shops.is_compressed():
		shops.decompress()
	for i in UNITS.size():
		var crop: Rect2 = UNITS[i]
		var size: Vector2 = crop.size * (float(WIDTHS[i])/crop.size.x)
		var target := Rect2(DOORS[i+4]-Vector2(size.x/2,size.y),size)
		var body := StaticBody2D.new()
		body.position = target.position
		var source: Image = shops if i<6 else image
		if source != null:
			var polygon := CollisionPolygon2D.new()
			polygon.polygon = sprite_outline(source,crop,target)
			body.add_child(polygon)
		else:
			var obstacle := CollisionShape2D.new()
			var box := RectangleShape2D.new()
			box.size = size
			obstacle.position = size/2
			obstacle.shape = box
			body.add_child(obstacle)
		add_child(body)
		sprite_targets.append(target)
		sprite_regions.append(crop)

func draw_units():
	for i in UNITS.size():
		var texture: Texture2D = Shops if i<6 else artwork
		if texture != null:
			draw_texture_rect_region(texture,sprite_targets[i+4],UNITS[i])
		else:
			draw_rect(sprite_targets[i+4],Color("#34334d"))

func directory():
	var view := get_viewport_rect().size / camera.zoom
	var ratio := minf((view.x-20)/playable.size.x,(view.y-20)/playable.size.y)
	var center := camera.get_screen_center_position()
	var size := playable.size*ratio
	var corner := center-size/2
	draw_rect(Rect2(center-view/2,view),Color("#080c1b"))
	var projection := Transform2D(0,Vector2.ONE*ratio,0,corner-playable.position*ratio)
	# Reuse the street art at map scale, without drawing interaction labels.
	draw_texture_rect_region(street,Rect2(corner,size),Rect2(playable.position-BOUNDS.position,playable.size))
	draw_set_transform_matrix(projection)
	draw_facades()
	draw_set_transform_matrix(Transform2D.IDENTITY)
	# Rotating sites are discoverable only on the street.
	for i in FIXED_COUNT:
		draw_exit(projection*exits[i],maxf(5.0,EXIT_RADIUS*ratio))
	draw_bezel(Rect2(corner,size))
	draw_heading(projection * player.position)

func draw_bezel(panel: Rect2):
	# Use the existing gutter so the playable rectangle keeps its full scale.
	draw_rect(panel.grow(4),Color("#273650"),false,6)
	draw_rect(panel.grow(7),Color("#516480"),false,0.5)
	draw_rect(panel.grow(1),Color("#090f21"),false,1.5)
	draw_rect(panel.grow(2),Color("#59bccb"),false,0.5)
	for dx in [-1,1]:
		for dy in [-1,1]:
			var axis := Vector2(dx,dy)
			var tip := panel.get_center() + axis * (panel.size/2 + Vector2(5,5))
			var h := Vector2(-dx,0)
			var v := Vector2(0,-dy)
			var neon := Color("#62faff") if dx==dy else Color("#ff538e")
			var bracket := PackedVector2Array([tip+h*29,tip+h*4,tip+v*4,tip+v*16])
			draw_polyline(bracket,Color("#10172a"),4)
			draw_polyline(bracket,neon,1.5,true)
			for j in 3:
				var start := tip+h*(33+j*4)-v
				draw_line(start,start+h*2+v*2,neon,1.5,true)
			for j in 4:
				var tick := tip+v*(22+4*j)
				draw_line(tick,tick+h*2,Color("#8298af"),1)
	for dy in [-1,1]:
		var mid := panel.get_center()+Vector2(0,dy*(panel.size.y/2+5))
		draw_rect(Rect2(mid-Vector2(16,1),Vector2(32,2)),Color("#101628"))
		draw_rect(Rect2(mid-Vector2(10,0.5),Vector2(20,1)),Color("#61f9ff"))

const HEADINGS := [Vector2.DOWN,Vector2.UP,Vector2.RIGHT,Vector2.LEFT]

func draw_heading(at: Vector2):
	# Use the current sprite row, including the last idle heading.
	var forward: Vector2 = HEADINGS[facing_row]
	var side := forward.orthogonal()
	var dart := PackedVector2Array([forward*7.5,side*5.5-forward*5.5,-forward*3,-side*5.5-forward*5.5])
	draw_set_transform(at)
	draw_circle(Vector2.ZERO,10,Color("#11eaff36"))
	draw_colored_polygon(Transform2D(0,Vector2.ONE*1.28,0,Vector2.ZERO)*dart,Color("#030719"))
	draw_colored_polygon(dart,Color("#52faff"))
	draw_colored_polygon(PackedVector2Array([forward*6,side*3.5-forward*3,-forward*1.5,-side*3.5-forward*3]),Color.WHITE)
	draw_set_transform_matrix(Transform2D.IDENTITY)

const ROOM_ORIGIN := Vector2(3072,0)
var room: Interior
var camera: Camera2D
var door_index := -1
var inventory := preload("res://inventory.gd").new()
var pawn := preload("res://pawn_shop.gd").new()

func at_kiosk() -> bool:
	if room==null or room.kind!=Interior.PAWN:
		return false
	var feet := player.position-ROOM_ORIGIN
	var kiosk := Interior.KIOSK
	return feet.distance_to(feet.clamp(kiosk.position,kiosk.end))<=26

func close_shop():
	pawn.hide()
	inventory.show()
	wait_for_release = movement()!=Vector2.ZERO
	update_prompt()

func toggle_map():
	if menu.visible or room != null or inventory.opened:
		return
	cancel_walk()
	map_open = not map_open
	inventory.button.visible = not map_open
	update_prompt()
	queue_redraw()

func toggle_inventory():
	if menu.visible or map_open or pawn.visible:
		return
	cancel_walk()
	inventory.set_open(not inventory.opened)
	update_prompt()
	queue_redraw()

func nearby_storage() -> int:
	if room == null:
		return -1
	var unit := room.nearby_unit(player.position-ROOM_ORIGIN)
	if unit<0 or inventory.searched.has(Vector2i(room.kind,unit)):
		return -1
	return unit

func interact():
	if menu.visible or map_open or inventory.opened or pawn.visible:
		return
	if at_kiosk():
		cancel_walk()
		inventory.hide()
		pawn.open()
		update_prompt()
		return
	if nearby_door()>=0:
		use_door()
		return
	var unit := nearby_storage()
	if unit>=0:
		cancel_walk()
		inventory.search(Vector2i(room.kind,unit))
		update_prompt()

func refresh_storage():
	if room!=null:
		room.queue_redraw()
	update_prompt()

func nearby_door() -> int:
	if room != null:
		return door_index if player.position.distance_to(ROOM_ORIGIN + Interior.EXIT) <= 37 else -1
	for i in DOORS.size():
		var offset: Vector2 = player.position - DOORS[i]
		if offset.y >= 0 and offset.y <= 38 and absf(offset.x) <= 24:
			return i
	return -1

const WalkRoute := preload("res://walk_route.gd")
var street_routes: WalkRoute
var room_routes: WalkRoute
var pending_click := Vector2.INF
var waypoints := PackedVector2Array()

func cancel_walk():
	pending_click = Vector2.INF
	waypoints.clear()

func _unhandled_input(event: InputEvent):
	if menu.visible or map_open or inventory.opened or pawn.visible or wait_for_release:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var point := make_canvas_position_local(event.position)
		if room == null:
			for door in DOORS:
				if Rect2(door-Vector2(20,36),Vector2(40,42)).has_point(point):
					point = door+Vector2(0,22)
					break
		elif not Rect2(ROOM_ORIGIN,Interior.CENTER*2).has_point(point):
			return
		pending_click = point
		get_viewport().set_input_as_handled()

func click_velocity(delta: float) -> Vector2:
	if pending_click != Vector2.INF:
		var routes := room_routes if room != null else street_routes
		waypoints = routes.route(player,pending_click)
		pending_click = Vector2.INF
	while not waypoints.is_empty():
		var offset := waypoints[0]-player.position
		if offset.length()>0.05:
			return (offset/delta).limit_length(105.0)
		waypoints.remove_at(0)
	return Vector2.ZERO

func _unhandled_key_input(event: InputEvent):
	if menu.visible or pawn.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_I or event.physical_keycode==KEY_I or (inventory.opened and event.keycode==KEY_ESCAPE):
			toggle_inventory()
			get_viewport().set_input_as_handled()
			return
	if inventory.opened:
		if event is InputEventKey and event.pressed and not event.echo:
			inventory.loot_key(event.keycode)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		toggle_map()
		return
	if map_open:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_E or event.physical_keycode == KEY_E):
		if nearby_door() >= 0 or nearby_storage() >= 0 or at_kiosk():
			interact()
			get_viewport().set_input_as_handled()

func use_door():
	var index := nearby_door()
	if index < 0:
		return
	cancel_walk()
	if room == null:
		door_index = index
		room = Interior.new()
		inventory.map_button.hide()
		room.kind = index
		room.searched = inventory.searched
		room.position = ROOM_ORIGIN
		room.z_index = -1
		add_child(room)
		room_routes = WalkRoute.new(room,Rect2(ROOM_ORIGIN,Interior.CENTER*2),FOOT_RADIUS,3.0)
		player.position = ROOM_ORIGIN + Vector2(256,244)
		facing_row = 1
	else:
		remove_child(room)
		room.queue_free()
		room = null
		inventory.map_button.show()
		room_routes = null
		player.position = DOORS[index] + Vector2(0,22)
		facing_row = 0
		door_index = -1
	player.velocity = Vector2.ZERO
	walk_frame = 0
	walk_distance = 0.0
	update_camera()
	queue_redraw()

const MAX_ROOM_HEIGHT_PX := 900.0
var mobile_view := OS.has_feature("mobile") or DisplayServer.is_touchscreen_available()

func follow_room() -> bool:
	var view := get_viewport_rect().size
	return mobile_view or view.y > view.x

func update_camera():
	if room != null and follow_room():
		var view := get_viewport_rect().size
		# Fit height uniformly. Keep at least a player and an interaction label
		# in view even in exceptionally narrow split-screen windows.
		var room_height := minf(view.y,MAX_ROOM_HEIGHT_PX)
		var scale_factor := maxf(0.01,minf(room_height/(2.0*Interior.CENTER.y),view.x/112.0))
		camera.zoom = Vector2.ONE * scale_factor
		var half_width := minf(Interior.CENTER.x,view.x/(2.0*scale_factor))
		var x := clampf(player.position.x-ROOM_ORIGIN.x,half_width,2.0*Interior.CENTER.x-half_width)
		camera.global_position = ROOM_ORIGIN + Vector2(x,Interior.CENTER.y)
	elif room != null:
		camera.global_position = ROOM_ORIGIN + Interior.CENTER
		var fit := get_viewport_rect().size / Vector2(528,310)
		camera.zoom = Vector2.ONE * minf(2.0,minf(fit.x,fit.y))
	else:
		var margin := (get_viewport_rect().size/4.0).min(BOUNDS.size/2)
		camera.global_position = player.position.clamp(BOUNDS.position+margin,BOUNDS.end-margin).round()
		camera.zoom = Vector2(2,2)
	camera.force_update_scroll()
	update_prompt()

var prompt := Button.new()
var prompt_label := ""
var prompt_index := -1

func setup_prompt():
	# The button itself draws the label and consumes clicks before click-to-walk.
	prompt.focus_mode = Control.FOCUS_NONE
	prompt.mouse_filter = Control.MOUSE_FILTER_STOP
	prompt.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	prompt.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
	for state in ["normal","hover","pressed","hover_pressed"]:
		prompt.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	prompt.draw.connect(draw_prompt)
	prompt.mouse_entered.connect(prompt.queue_redraw)
	prompt.mouse_exited.connect(prompt.queue_redraw)
	prompt.pressed.connect(interact)
	prompt.hide()
	add_child(prompt)

func update_prompt():
	if menu.visible or map_open or inventory.opened or pawn.visible:
		prompt.hide()
		return
	var index := nearby_door()
	var unit := nearby_storage() if index<0 else -1
	if room != null:
		room.selected_unit = unit
	var sell := at_kiosk()
	if index<0 and unit<0 and not sell:
		prompt.hide()
		return
	var label := "EXIT"
	var above := room != null
	if sell:
		index = Interior.PAWN
		label = "SELL ITEMS"
		above = false
	elif unit>=0:
		index = room.kind
		label = "SEARCH  %02d"%(unit+1)
		above = player.position.y-ROOM_ORIGIN.y < room.storage[unit].get_center().y
	elif room == null:
		label = "ENTER  " + Interior.TITLES[index]
	if prompt_label != label or prompt_index != index:
		prompt_label = label
		prompt_index = index
		var width := ThemeDB.fallback_font.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x
		prompt.size = Vector2(ceilf(width)+30,19)
		prompt.queue_redraw()
	prompt.position = player.position.round() - Vector2(round(prompt.size.x/2),59 if above else -12)
	if room != null and follow_room():
		var half_view := get_viewport_rect().size/(2.0*camera.zoom)
		var center := camera.get_screen_center_position()
		prompt.position = prompt.position.clamp(center-half_view+Vector2.ONE,center+half_view-prompt.size-Vector2.ONE)
	prompt.show()

func draw_prompt():
	var font := ThemeDB.fallback_font
	var accent := Color(Interior.LIGHTS[prompt_index])
	var dark := Color("#090b1b")
	var hover := prompt.is_hovered()
	var box := Rect2(Vector2.ZERO,prompt.size)
	prompt.draw_rect(box,accent if hover else dark)
	prompt.draw_rect(box.grow(-0.5),Color.WHITE if hover else accent,false,1)
	prompt.draw_rect(Rect2(3,3,13,13),dark if hover else accent)
	prompt.draw_string(font,Vector2(6,13),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,10,accent if hover else dark)
	prompt.draw_string(font,Vector2(21,13),prompt_label,HORIZONTAL_ALIGNMENT_LEFT,-1,10,dark if hover else Color.WHITE)

# Open lanes connected to the central crossing, clear of every possible Leave ring.
const STARTS := [
	Vector2(320,270), Vector2(320,72), Vector2(682,106),
	Vector2(-192,270), Vector2(552,270), Vector2(1016,270),
	Vector2(-18,405), Vector2(320,418),
	Vector2(-246,558), Vector2(68,558), Vector2(354,558),
	Vector2(624,558), Vector2(994,558),
	Vector2(-146,912), Vector2(354,912), Vector2(816,912)
]
var last_start := -1

func random_start() -> Vector2:
	var index := randi_range(0, STARTS.size()-1)
	while index == last_start:
		index = randi_range(0, STARTS.size()-1)
	last_start = index
	return STARTS[index]

const EXIT_RADIUS := 46.0
const FIXED_COUNT := 2
const EXIT_GREEN := Color("#62ffab")
const ROTATING_SITES := [
	Vector2(-417,558), Vector2(-340,925), Vector2(320,-80), Vector2(70,270),
	Vector2(354,693), Vector2(151,920), Vector2(1050,-90), Vector2(852,249)
]
const ROTATION_SECONDS := 60.0
var rotation_left := ROTATION_SECONDS
var exits: Array[Vector2] = []
var site_rng := RandomNumberGenerator.new()

func rotate_sites():
	# Permanent corner sites always occupy slots 0 and 1.
	if leave_zone >= FIXED_COUNT:
		reset_leave()
	var inset := Vector2.ONE*88
	var next: Array[Vector2] = [playable.position+inset,playable.end-inset]
	var options := ROTATING_SITES.duplicate()
	if exits.size() > FIXED_COUNT:
		var previous := exits[FIXED_COUNT]
		options.erase(previous)
		# Keep every alternative possible, with odds proportional to distance squared.
		var weights := PackedFloat32Array()
		for site in options:
			weights.append(previous.distance_squared_to(site))
		next.append(options[site_rng.rand_weighted(weights)])
	else:
		next.append(options[site_rng.randi_range(0,options.size()-1)])
	exits = next

func tick_sites(delta: float):
	rotation_left -= delta
	while rotation_left <= 0.000001:
		rotation_left += ROTATION_SECONDS
		rotate_sites()

var menu := preload("res://menu.gd").new()
var storage := preload("res://stash.gd").new()
var wait_for_release := false

func setup_menu():
	site_rng.randomize()
	var layer := CanvasLayer.new()
	add_child(layer)
	inventory.hide()
	inventory.mobile_view = mobile_view
	layer.add_child(inventory)
	pawn.bag = inventory
	layer.add_child(pawn)
	pawn.closed.connect(close_shop)
	inventory.toggled.connect(toggle_inventory)
	inventory.map_button.pressed.connect(toggle_map)
	inventory.loot_changed.connect(refresh_storage)
	layer.add_child(menu)
	storage.bag = inventory
	menu.add_child(storage)
	menu.stash.pressed.connect(storage.open)
	menu.enter.pressed.connect(enter_city)

func enter_city():
	if storage.visible or not menu.visible:
		return
	cancel_walk()
	inventory.begin_run()
	reset_leave()
	rotation_left = ROTATION_SECONDS
	rotate_sites()
	player.position = random_start()
	player.velocity = Vector2.ZERO
	facing_row = 0
	walk_distance = 0
	walk_frame = 0
	door_index = -1
	map_open = false
	inventory.button.show()
	wait_for_release = movement() != Vector2.ZERO
	menu.hide()
	update_camera()
	queue_redraw()

func extract():
	cancel_walk()
	inventory.set_open(false)
	inventory.notice.stop()
	inventory.hide()
	reset_leave()
	player.velocity = Vector2.ZERO
	map_open = false
	menu.show()
	storage.checkpoint()
	prompt.hide()
	menu.queue_redraw()
	queue_redraw()

func draw_exit(pos: Vector2, radius: float):
	var small := radius < 20
	var line := 1.2 if small else 2.0
	draw_circle(pos,radius,Color("#061e22da"))
	draw_circle(pos,radius,Color("#2fff9240"))
	draw_circle(pos,radius,Color("#10ff9233"),false,line*4,true)
	draw_circle(pos,radius,EXIT_GREEN,false,line,true)
	if not small:
		draw_circle(pos,radius-6,Color("#50f69999"),false,1,true)
		for i in 12:
			var a := TAU*i/12
			draw_arc(pos,radius-3,a,a+0.28,10,EXIT_GREEN,2,true)
		draw_string(ThemeDB.fallback_font,pos+Vector2(-50,20),"Leave",HORIZONTAL_ALIGNMENT_CENTER,100,10,Color.WHITE)
	var center := pos if small else pos-Vector2(0,10)
	var w := radius*0.39
	for j in [-1,1]:
		var p := center + Vector2(0,j*w*0.3)
		draw_polyline(PackedVector2Array([p+Vector2(-w,w*0.3),p-Vector2(0,w*0.3),p+Vector2(w,w*0.3)]),Color("#ceffeb"),line*1.45,true)


func _ready():
	street = Streets.new().build(DOORS, Interior.LIGHTS)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://cyberpunk_buildings.png"):
		artwork = load("res://cyberpunk_buildings.png") as Texture2D
		new_atlas = true
	elif ResourceLoader.exists("res://buildings.png"):
		artwork = load("res://buildings.png") as Texture2D
	var image: Image = artwork.get_image() if new_atlas and artwork != null else null
	if image != null and image.is_compressed() and image.decompress() != OK:
		image = null
	for index in buildings.size():
		var rect: Rect2 = buildings[index]
		var region: Rect2 = REGIONS[index] if new_atlas else LEGACY_REGIONS[index]
		var target := sprite_target(rect, region)
		if new_atlas and index == 1:
			# Trim the neighboring sprite without moving the clinic.
			region = region.grow_side(SIDE_LEFT, -32)
			target = target.grow_side(SIDE_LEFT, -32 * ATLAS_SCALE)
		sprite_regions.append(region)
		sprite_targets.append(target)
		var body := StaticBody2D.new()
		var points := PackedVector2Array()
		if image != null:
			points = sprite_outline(image, region, target)
		if points.size() >= 3:
			body.position = target.position
			var polygon := CollisionPolygon2D.new()
			polygon.polygon = points
			body.add_child(polygon)
		else:
			body.position = rect.get_center()
			var box := RectangleShape2D.new()
			box.size = rect.size
			var obstacle := CollisionShape2D.new()
			obstacle.shape = box
			body.add_child(obstacle)
		add_child(body)
	add_units(image)
	playable = halfway_perimeter()
	var planters := StaticBody2D.new()
	for point in Streets.PLANTERS:
		var base := RectangleShape2D.new()
		base.size = Vector2(36,15)
		var planter := CollisionShape2D.new()
		planter.shape = base
		planter.position = point
		planters.add_child(planter)
	add_child(planters)
	street_routes = WalkRoute.new(self,playable,FOOT_RADIUS,6.0)
	player = CharacterBody2D.new()
	player.position = STARTS[0]
	var shape := CircleShape2D.new()
	shape.radius = FOOT_RADIUS
	var collider := CollisionShape2D.new()
	collider.shape = shape
	player.add_child(collider)
	add_child(player)
	camera = Camera2D.new()
	camera.zoom = Vector2(2,2)
	player.add_child(camera)
	camera.make_current()
	setup_prompt()
	update_camera()

	setup_menu()

func movement() -> Vector2:
	return Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right")) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left")),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down")) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_action_pressed("ui_up")))

func _physics_process(delta):
	if menu.visible:
		return
	# Close expired sites before checking for a completed departure.
	tick_sites(delta)
	var direction := movement()
	if direction == Vector2.ZERO:
		wait_for_release = false
	var speed := Vector2.ZERO
	if not map_open and not inventory.opened and not pawn.visible and not wait_for_release:
		if direction != Vector2.ZERO:
			cancel_walk()
			speed = direction.normalized()*105.0
		else:
			speed = click_velocity(delta)
	direction = speed
	if direction != Vector2.ZERO:
		facing_row = (2 if direction.x > 0 else 3) if absf(direction.x)>=absf(direction.y) else (0 if direction.y > 0 else 1)
	var previous := player.position
	player.velocity = speed
	player.move_and_slide()
	if room == null:
		# Constrain both axes together, including diagonal motion at corners.
		var limits := playable.grow(-FOOT_RADIUS)
		player.position = player.position.clamp(limits.position,limits.end)
	if update_leave(delta):
		return
	update_camera()
	# Drive the stride from actual travel so pushing into walls stops the feet.
	var travel := previous.distance_to(player.position)
	if not waypoints.is_empty() and travel < 0.01:
		cancel_walk()
	if travel > 0.01 and direction != Vector2.ZERO:
		walk_distance = fmod(walk_distance + travel, 36.0)
		walk_frame = 1 + int(walk_distance / 9.0)
	else:
		walk_distance = 0.0
		walk_frame = 0
	queue_redraw()

func draw_street():
	draw_rect(Rect2(-1500,-1000,3600,2400),Color("#080a18"))
	draw_texture(street, BOUNDS.position)
	for i in exits.size():
		draw_exit(exits[i],EXIT_RADIUS)
	draw_facades()

func draw_facades():
	draw_units()
	for index in buildings.size():
		var rect: Rect2 = buildings[index]
		if artwork != null:
			draw_texture_rect_region(artwork, sprite_targets[index], sprite_regions[index])
			continue
		draw_rect(rect.grow(8),Color("#414357"))
		draw_rect(rect,Color("#34334d"))
		draw_rect(Rect2(rect.position,Vector2(rect.size.x,rect.size.y-28)),Color("#222638"))
		draw_rect(Rect2(rect.position+Vector2(12,12),Vector2(rect.size.x-24,4)),Color("#3b4562"))
		for x in range(int(rect.position.x)+16,int(rect.end.x)-12,32):
			draw_rect(Rect2(x,rect.end.y-22,18,10),Color("#32d8cb"))
		draw_rect(Rect2(rect.position+Vector2(12,24),Vector2(56,8)),Color("#e84ca8"))

func _draw():
	if menu.visible:
		return
	if room == null:
		draw_street()
	if is_instance_valid(player):
		if not waypoints.is_empty() and not map_open:
			var goal := waypoints[-1]
			draw_circle(goal,6,Color("#041023bb"),false,3,true)
			draw_circle(goal,6,Color("#62faffce"),false,1,true)
			draw_circle(goal,1.5,Color("#bfffff"))
		var p := player.position.round()
		draw_rect(Rect2(p + Vector2(-10,-2), Vector2(20,5)), Color("#07091d70"))
		draw_rect(Rect2(p + Vector2(-7,-3), Vector2(14,7)), Color("#06071972"))
		var frame := Rect2(Vector2(walk_frame, facing_row) * FRAME_SIZE, FRAME_SIZE)
		draw_texture_rect_region(RUNNER, Rect2(p - FOOT_ANCHOR, FRAME_SIZE), frame)
		if map_open:
			directory()
		if leave_zone >= 0:
			draw_countdown()

const LEAVE_SECONDS := 10.0
var leave_zone := -1
var leave_remaining := LEAVE_SECONDS

func reset_leave():
	leave_zone = -1
	leave_remaining = LEAVE_SECONDS

func update_leave(delta: float) -> bool:
	var inside := -1
	if room == null:
		for i in exits.size():
			if player.position.distance_squared_to(exits[i]) <= EXIT_RADIUS*EXIT_RADIUS:
				inside = i
				break
	if inside != leave_zone:
		# Start timing on contact. Never count time from outside or another ring.
		leave_zone = inside
		leave_remaining = LEAVE_SECONDS
	elif inside >= 0:
		leave_remaining -= delta
		if leave_remaining <= 0.000001:
			extract()
			return true
	return false

func draw_countdown():
	var top := camera.get_screen_center_position() - Vector2(0,get_viewport_rect().size.y/(2*camera.zoom.y))
	var pos := (top+Vector2(-73,12)).round()
	var panel := Rect2(pos,Vector2(146,38))
	draw_rect(panel,Color("#071420f7"))
	draw_rect(panel,EXIT_GREEN,false,1)
	var font := ThemeDB.fallback_font
	draw_string(font,pos+Vector2(9,15),"Leaving in",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)
	draw_string(font,pos+Vector2(9,28),"Step out to cancel",HORIZONTAL_ALIGNMENT_LEFT,-1,9,Color("#b5cbd9"))
	var seconds := maxi(1,ceili(leave_remaining-0.000001))
	draw_string(font,pos+Vector2(92,24),str(seconds)+"s",HORIZONTAL_ALIGNMENT_CENTER,48,20,EXIT_GREEN)
	draw_rect(Rect2(pos+Vector2(1,34),Vector2(144*leave_remaining/LEAVE_SECONDS,3)),EXIT_GREEN)
