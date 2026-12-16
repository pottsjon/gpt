extends Node2D

var artwork: Texture2D
var new_atlas := false
var player: CharacterBody2D
var facing := Vector2.DOWN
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

func _ready():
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
	var camera := Camera2D.new()
	camera.zoom = Vector2(2,2)
	player.add_child(camera)
	camera.make_current()

func _physics_process(_delta):
	var direction := Vector2(
		float(Input.is_physical_key_pressed(KEY_D) or Input.is_action_pressed("ui_right")) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_action_pressed("ui_left")),
		float(Input.is_physical_key_pressed(KEY_S) or Input.is_action_pressed("ui_down")) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_action_pressed("ui_up")))
	if direction != Vector2.ZERO:
		facing = direction.normalized()
	player.velocity = direction.normalized() * 105.0
	player.move_and_slide()
	player.position = player.position.clamp(Vector2(12,12),Vector2(660,564))
	queue_redraw()

func _draw():
	draw_rect(Rect2(0,0,672,576), Color("#171b2b"))
	draw_rect(Rect2(0,208,672,128), Color("#292d3d"))
	draw_rect(Rect2(272,0,96,576), Color("#292d3d"))
	for x in range(0,672,32):
		draw_rect(Rect2(x,270,16,2),Color("#8a7857"))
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
	if is_instance_valid(player):
		var p := player.position.round()
		draw_rect(Rect2(p+Vector2(-7,-5),Vector2(14,12)),Color("#10121b"))
		draw_rect(Rect2(p+Vector2(-5,-11),Vector2(10,12)),Color("#4c93a8"))
		draw_rect(Rect2(p+Vector2(-4,-17),Vector2(8,7)),Color("#d6a07d"))
		draw_rect(Rect2(p+Vector2(-3,-17)+facing*2,Vector2(6,2)),Color("#f36ba8"))
