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
# World-space thresholds on the four painted doorsteps, in atlas order.
const DOORS := [Vector2(178,181),Vector2(520,179),Vector2(174,489),Vector2(486,491)]
const ROOM_ORIGIN := Vector2(1024,0)
var room: Interior
var camera: Camera2D
var door_index := -1

func nearby_door() -> int:
	if room != null:
		return door_index if player.position.distance_to(ROOM_ORIGIN + Interior.EXIT) <= 37 else -1
	for i in DOORS.size():
		var offset: Vector2 = player.position - DOORS[i]
		if offset.y >= 0 and offset.y <= 38 and absf(offset.x) <= 24:
			return i
	return -1

func _unhandled_key_input(event: InputEvent):
	if event is InputEventKey and event.pressed and not event.echo and (event.keycode == KEY_E or event.physical_keycode == KEY_E):
		var index := nearby_door()
		if index < 0:
			return
		if room == null:
			door_index = index
			room = Interior.new()
			room.kind = index
			room.position = ROOM_ORIGIN
			room.z_index = -1
			add_child(room)
			player.position = ROOM_ORIGIN + Vector2(256,244)
			facing_row = 1
		else:
			remove_child(room)
			room.queue_free()
			room = null
			player.position = DOORS[index] + Vector2(0,22)
			facing_row = 0
			door_index = -1
		player.velocity = Vector2.ZERO
		walk_frame = 0
		walk_distance = 0.0
		update_camera()
		queue_redraw()
		get_viewport().set_input_as_handled()

func update_camera():
	if room != null:
		camera.global_position = ROOM_ORIGIN + Interior.CENTER
		var fit := get_viewport_rect().size / Vector2(528,310)
		camera.zoom = Vector2.ONE * minf(2.0,minf(fit.x,fit.y))
	else:
		camera.position = Vector2.ZERO
		camera.zoom = Vector2(2,2)
	camera.force_update_scroll()

func draw_prompt():
	var index := nearby_door()
	if index < 0:
		return
	var text: String = "EXIT" if room != null else "ENTER  " + Interior.TITLES[index]
	var font := ThemeDB.fallback_font
	var width := ceilf(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,10).x) + 30
	var anchor := player.position.round() - Vector2(round(width/2),59 if room != null else -12)
	var accent := Color(Interior.LIGHTS[index])
	draw_rect(Rect2(anchor,Vector2(width,19)),Color("#090b1b"))
	draw_rect(Rect2(anchor,Vector2(width,19)),accent,false,1)
	draw_rect(Rect2(anchor+Vector2(3,3),Vector2(13,13)),accent)
	draw_string(font,anchor+Vector2(6,13),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("#101225"))
	draw_string(font,anchor+Vector2(21,13),text,HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color.WHITE)

func _ready():
	street = preload("res://street.gd").new().build()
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
	player = CharacterBody2D.new()
	player.position = Vector2(320, 270)
	var shape := CircleShape2D.new()
	shape.radius = 7
	var collider := CollisionShape2D.new()
	collider.shape = shape
	player.add_child(collider)
	add_child(player)
	camera = Camera2D.new()
	camera.zoom = Vector2(2,2)
	player.add_child(camera)
	camera.make_current()

func _physics_process(_delta):
	var direction := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right")) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left")),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down")) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_action_pressed("ui_up")))
	if direction != Vector2.ZERO:
		facing_row = (2 if direction.x > 0 else 3) if direction.x else (0 if direction.y > 0 else 1)
	var previous := player.position
	player.velocity = direction.normalized() * 105.0
	player.move_and_slide()
	if room == null:
		player.position = player.position.clamp(Vector2(12,12),Vector2(660,564))
	else:
		update_camera()
	# Drive the stride from actual travel so pushing into walls stops the feet.
	var travel := previous.distance_to(player.position)
	if travel > 0.01 and direction != Vector2.ZERO:
		walk_distance = fmod(walk_distance + travel, 36.0)
		walk_frame = 1 + int(walk_distance / 9.0)
	else:
		walk_distance = 0.0
		walk_frame = 0
	queue_redraw()

func draw_street():
	draw_rect(Rect2(-1500,-1000,3600,2400),Color("#080a18"))
	draw_texture(street, Vector2.ZERO)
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
	if room == null:
		draw_street()
	if is_instance_valid(player):
		var p := player.position.round()
		draw_rect(Rect2(p + Vector2(-10,-2), Vector2(20,5)), Color("#07091d70"))
		draw_rect(Rect2(p + Vector2(-7,-3), Vector2(14,7)), Color("#06071972"))
		var frame := Rect2(Vector2(walk_frame, facing_row) * FRAME_SIZE, FRAME_SIZE)
		draw_texture_rect_region(RUNNER, Rect2(p - FOOT_ANCHOR, FRAME_SIZE), frame)
		draw_prompt()
