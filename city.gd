extends Node2D

var artwork: Texture2D
var new_atlas := false
var player: CharacterBody2D
var facing := Vector2.DOWN
var buildings := [Rect2(64,64,192,128), Rect2(384,64,224,128), Rect2(64,352,192,160), Rect2(384,352,224,160)]

func _ready():
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://cyberpunk_buildings.png"):
		artwork = load("res://cyberpunk_buildings.png") as Texture2D
		new_atlas = true
	elif ResourceLoader.exists("res://buildings.png"):
		artwork = load("res://buildings.png") as Texture2D
	for rect in buildings:
		var body := StaticBody2D.new()
		body.position = rect.get_center()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		var collider := CollisionShape2D.new()
		collider.shape = shape
		body.add_child(collider)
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
	var index := 0
	for rect in buildings:
		if artwork != null:
			var regions := [Rect2(0,0,245,230), Rect2(505,0,260,230), Rect2(0,235,245,245), Rect2(1020,485,255,265)]
			if new_atlas:
				regions = [Rect2(0,0,296,295), Rect2(591,0,296,295), Rect2(0,295,296,295), Rect2(1182,590,296,297)]
			var region: Rect2 = regions[index]
			var size: Vector2 = region.size * (0.60 if new_atlas else 0.75)
			var target := Rect2(Vector2(rect.get_center().x-size.x/2,rect.end.y-size.y),size)
			draw_texture_rect_region(artwork,target,region)
			index += 1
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
