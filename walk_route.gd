extends RefCounted

# The grid finds a corridor. Sweep the actual player along each shortcut so
# walking follows straight lines and never cuts through a corner.
var grid := AStarGrid2D.new()
var limits: Rect2
var spacing: float

func _init(scene: Node2D, bounds: Rect2, radius: float, step: float):
	limits = bounds.grow(-radius)
	spacing = step
	grid.region = Rect2i(Vector2i.ZERO,Vector2i(limits.size/step)+Vector2i.ONE)
	grid.offset = limits.position
	grid.cell_size = Vector2.ONE*step
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	# Include clearance for the gap between adjacent samples.
	var clearance := sqrt(radius*radius+step*step*0.5)+0.5
	for body in scene.get_children():
		if not body is StaticBody2D:
			continue
		for shape in body.get_children():
			if shape is CollisionPolygon2D:
				var outline: PackedVector2Array = shape.global_transform * shape.polygon
				for expanded in Geometry2D.offset_polygon(outline,clearance):
					var box := Rect2(expanded[0],Vector2.ZERO)
					for point in expanded:
						box = box.expand(point)
					block(box,expanded)
			elif shape is CollisionShape2D and shape.shape is RectangleShape2D:
				var box: Rect2 = shape.global_transform * shape.shape.get_rect()
				block(box.grow(clearance))

func block(box: Rect2, polygon := PackedVector2Array()):
	var low := Vector2i(((box.position-grid.offset)/spacing).ceil()).max(Vector2i.ZERO)
	var high := Vector2i(((box.end-grid.offset)/spacing).floor()).min(grid.region.end-Vector2i.ONE)
	for y in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var id := Vector2i(x,y)
			if polygon.is_empty() or Geometry2D.is_point_in_polygon(grid.get_point_position(id),polygon):
				grid.set_point_solid(id)

func clear_line(player: CharacterBody2D, start: Vector2, end: Vector2) -> bool:
	return not player.test_move(Transform2D(0,start),end-start)

func nearest(point: Vector2, player: CharacterBody2D = null) -> Vector2i:
	var cell := Vector2i(((point-grid.offset)/spacing).round()).clamp(Vector2i.ZERO,grid.region.end-Vector2i.ONE)
	var best := Vector2i(-1,-1)
	var distance := INF
	# A player pressed against a wall may be between the obstacle and the
	# first open sample. Only connect to samples reachable from their feet.
	var search := 4 if player else maxi(grid.region.size.x,grid.region.size.y)
	for ring in search:
		if (ring-0.5)*spacing > distance:
			break
		for y in range(-ring,ring+1):
			for x in range(-ring,ring+1):
				if maxi(absi(x),absi(y)) != ring:
					continue
				var id := cell+Vector2i(x,y)
				if not grid.is_in_boundsv(id) or grid.is_point_solid(id):
					continue
				var pos := grid.get_point_position(id)
				if point.distance_to(pos)<distance and (not player or clear_line(player,point,pos)):
					distance = point.distance_to(pos)
					best = id
	return best

func route(player: CharacterBody2D, click: Vector2) -> PackedVector2Array:
	var start := player.global_position
	var target := click.clamp(limits.position,limits.end)
	if clear_line(player,start,target):
		return PackedVector2Array([target])
	var first := nearest(start,player)
	var last := nearest(target)
	var result := PackedVector2Array()
	if first.x<0 or last.x<0:
		return result
	var path := grid.get_point_path(first,last,true)
	if path.is_empty():
		return result
	if clear_line(player,path[-1],target):
		path.append(target)
	var anchor := start
	var i := 0
	while i<path.size():
		var j := path.size()-1
		while j>=i and not clear_line(player,anchor,path[j]):
			j -= 1
		if j<i:
			break
		anchor = path[j]
		result.append(anchor)
		i = j+1
	return result
