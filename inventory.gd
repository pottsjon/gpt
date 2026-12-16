extends Control

signal toggled
signal loot_changed

const GRADES := ["Common","Uncommon","Rare","Epic","Legendary"]
const TINTS := ["cbd6e8","63f6a7","60baff","da88ff","ffbf50"]
const Loot := preload("res://loot_tables.gd")
const CYAN := Color("#62faff")
const INK := Color("#080e20")
const PINK := Color("#ff4589")
const MUTED := Color("#a4b7d7")
const EMPTY := Vector2i(-1,-1)
const CAPACITY := 15
const STACK_LIMIT := 10
const CASH_LIMIT := 25000

static func stack_limit(id: int) -> int:
	return CASH_LIMIT if id==Loot.cash_id else STACK_LIMIT

static func format_amount(amount: int) -> String:
	var digits := str(amount)
	for index in range(digits.length()-3,1 if amount<0 else 0,-3):
		digits = digits.insert(index,",")
	return digits

static func money(amount: int) -> String:
	return "$"+format_amount(amount)

static func quantity_text(id: int, amount: int) -> String:
	return money(amount) if id==Loot.cash_id else format_amount(amount)
const Art := preload("res://item_art.gd")

var counts := PackedInt32Array()
var total := 0
var latest := -1
var searched := {} # Cleared units only. Rooms share this dictionary for check marks.
var remaining := {}
# Whole seconds are visible rows still in the crate. The fraction belongs
# to the next hidden row, so taking a visible row never restarts its clock.
var progress := {}
var active := EMPTY
var opened := false
var button := Button.new()
var map_button := Button.new()
var notice := Timer.new()
var rng := RandomNumberGenerator.new()
var icons: Array[Texture2D] = []
var stacks: Array[int] = []
var quantities := PackedInt32Array()
var selected := -1
var sheet: Vector2
var origin: Vector2
var zoom := 1.0
var columns := 5
var loot_columns := 3
var bag_width := 442
var storage_x := 460
var mobile_view := false
var bag_y := 0
const STORAGE_HEIGHT := 246
var all_button: Rect2
var back_button: Rect2
var pointer := Vector2.INF
var blocked := false
var message := ""

func _ready():
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	counts.resize(Loot.names.size())
	stacks.resize(CAPACITY)
	quantities.resize(CAPACITY)
	stacks.fill(-1)
	mouse_exited.connect(clear_hover)
	var art := Art.new()
	for id in counts.size():
		icons.append(art.build(Loot.names[id],tint(id)))
	rng.randomize()
	# Pages uses Godot 4.3, before Control exposed accessibility names.
	if "accessibility_name" in button:
		button.accessibility_name = "Inventory"
		map_button.accessibility_name = "Map"
	for action: Button in [map_button, button]:
		action.focus_mode = Control.FOCUS_NONE
		action.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		action.size = Vector2(40,40)
		action.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		for state in ["normal","hover","pressed","hover_pressed","disabled"]:
			action.add_theme_stylebox_override(state,StyleBoxEmpty.new())
		action.draw.connect(draw_action.bind(action, pixel_icon(BAG if action == button else MAP)))
		add_child(action)
	button.pressed.connect(func(): toggled.emit())
	notice.one_shot = true
	notice.timeout.connect(queue_redraw)
	add_child(notice)
	resized.connect(layout)
	layout()

func layout():
	var scale_factor := clampf(size.x/1152.0,0.8,1.2)
	button.scale = Vector2.ONE*scale_factor
	map_button.scale = button.scale
	map_button.position = Vector2(size.x-(button.size.x+14)*scale_factor,14*scale_factor).round()
	button.position = map_button.position + Vector2(0,roundf((button.size.y+6)*scale_factor))
	var vertical := active!=EMPTY and (mobile_view or size.x<size.y)
	columns = 3 if size.x<size.y and not vertical else 5
	loot_columns = 5 if vertical else 3
	bag_width = 32+82*columns
	bag_y = STORAGE_HEIGHT+14 if vertical else 0
	storage_x = 0 if vertical else bag_width+16
	var height := 530 if columns==3 else 366
	var width := storage_x+40+74*loot_columns if active!=EMPTY and not vertical else bag_width
	sheet = Vector2(width,height+bag_y)
	if vertical:
		back_button = Rect2(20,178,144,50)
		all_button = Rect2(176,178,width-196,50)
	else:
		all_button = Rect2(storage_x+20,height-62,width-storage_x-40,42)
		back_button = Rect2(storage_x+20,height-103,width-storage_x-40,33)
	clear_hover()
	var top := 88.0 if vertical and size.x<size.y else (12.0 if vertical else 62.0)
	zoom = clampf(minf((size.x-24)/sheet.x,(size.y-top-14)/sheet.y),0.1,1.25)
	origin = ((size-sheet*zoom+Vector2(0,top-14))/2).round()
	queue_redraw()

func set_open(value: bool):
	set_process(false)
	active = EMPTY
	blocked = false
	opened = value
	map_button.disabled = opened
	selected = -1
	tooltip_text = ""
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	mouse_filter = Control.MOUSE_FILTER_STOP if opened else Control.MOUSE_FILTER_IGNORE
	if opened:
		notice.stop()
	button.queue_redraw()
	layout()

func begin_run():
	searched.clear()
	remaining.clear()
	progress.clear()
	set_open(false)
	show()

func search(key: Vector2i):
	if opened or searched.has(key) or not Loot.VENUES.has(key.x):
		return
	if not remaining.has(key):
		var items: Array[int] = []
		for i in rng.randi_range(2,5):
			items.append(Loot.roll(key.x,rng))
		remaining[key] = items
		progress[key] = 0.0
	set_open(true)
	active = key
	selected = 0 if revealed()>0 else -1
	set_process(revealed()<remaining[key].size())
	layout()

func revealed() -> int:
	return 0 if active==EMPTY else floori(progress[active]+0.0000001)

func _process(delta: float):
	if active==EMPTY or not is_visible_in_tree():
		return
	var count: int = remaining[active].size()
	progress[active] = minf(count,progress[active]+delta)
	if selected<0 and revealed()>0:
		selected = 0
	if revealed()==count:
		progress[active] = float(count)
		set_process(false)
	queue_redraw()

func take(index: int):
	if active==EMPTY or not opened:
		return
	var items: Array = remaining[active]
	if index < -1 or index>=revealed() or (index==-1 and revealed()!=items.size()):
		return
	# Transfer only items that fit. Skipped rows stay in their original order.
	var amount := 0
	var leftovers: Array[int] = []
	blocked = false
	for i in items.size():
		var id: int = items[i]
		if index>=0 and i!=index:
			leftovers.append(id)
			continue
		var free := -1
		for slot_index in CAPACITY:
			if stacks[slot_index]==id and quantities[slot_index]<stack_limit(id):
				free = slot_index
				break
		if free<0:
			free = stacks.find(-1)
			if free<0:
				blocked = true
				leftovers.append(id)
				continue
			stacks[free] = id
		quantities[free] += 1
		latest = id
		counts[id] += 1
		total += 1
		amount += 1
	if amount==0:
		queue_redraw()
		return
	items.assign(leftovers)
	message = "+"+format_amount(amount)
	if items.is_empty():
		searched[active] = true
		remaining.erase(active)
		progress.erase(active)
		set_open(false)
		notice.start(2.3)
	else:
		progress[active] = maxf(0.0,progress[active]-amount)
		selected = mini(maxi(index,0),revealed()-1)
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		tooltip_text = ""
	button.queue_redraw()
	queue_redraw()
	loot_changed.emit()

func tint(id: int) -> Color:
	if id==Loot.cash_id:
		return Color("#71edaa")
	var rank: int = Loot.grades[id]
	return CYAN if rank<0 else Color(TINTS[rank])

func item_name(id: int) -> String:
	var rank: int = Loot.grades[id]
	return ("" if rank<0 else GRADES[rank]+" ")+Loot.names[id]

func clear_hover():
	pointer = Vector2.INF
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	queue_redraw()

func bag_slot(i: int) -> Rect2:
	return Rect2(Vector2(20,bag_y+74)+Vector2(i%columns,floori(float(i)/columns))*82,Vector2(74,74))

func slot(i: int) -> Rect2:
	if bag_y>0:
		return Rect2(20+i*82,68,74,74)
	return Rect2(Vector2(storage_x+23,78)+Vector2(i%loot_columns,floori(float(i)/loot_columns))*74,Vector2(68,68))

func hovered_stack() -> int:
	for i in CAPACITY:
		if stacks[i]>=0 and bag_slot(i).has_point(pointer):
			return i
	return -1

func hovered_loot() -> int:
	for i in revealed():
		if slot(i).has_point(pointer):
			return i
	return -1

func stack_price(i: int) -> int:
	if i<0 or i>=CAPACITY or stacks[i]<0 or quantities[i]<1:
		return 0
	return Loot.credits(stacks[i])*quantities[i]

func can_sell(i: int) -> bool:
	var price := stack_price(i)
	if price<=0:
		return false
	# The entire selected stack leaves the bag, freeing its slot.
	var space := CASH_LIMIT
	for slot in CAPACITY:
		if stacks[slot]==Loot.cash_id:
			space += CASH_LIMIT-quantities[slot]
		elif stacks[slot]<0:
			space += CASH_LIMIT
	return space>=price

func sell_stack(i: int) -> int:
	if not can_sell(i):
		return 0
	var price := stack_price(i)
	counts[stacks[i]] -= quantities[i]
	total -= quantities[i]
	stacks[i] = -1
	quantities[i] = 0
	blocked = false
	var left := price
	for target in [Loot.cash_id,-1]:
		for slot in CAPACITY:
			if stacks[slot]!=target:
				continue
			var amount := mini(left,CASH_LIMIT-quantities[slot])
			stacks[slot] = Loot.cash_id
			quantities[slot] += amount
			counts[Loot.cash_id] += amount
			total += amount
			left -= amount
			if left==0:
				return price
	return 0

func discard():
	var i := hovered_stack()
	if i>=0:
		remove_one(i)

func remove_one(i: int):
	var id := stacks[i]
	counts[id] -= 1
	total -= 1
	quantities[i] -= 1
	blocked = false
	if quantities[i]==0:
		stacks[i] = -1
	button.queue_redraw()
	queue_redraw()

func _gui_input(event: InputEvent):
	if not opened: return
	if not (event is InputEventMouseMotion or event is InputEventMouseButton): return
	pointer = (event.position-origin)/zoom
	var hit := hovered_loot()
	if hit>=0: selected = hit
	var all_hover: bool = active!=EMPTY and revealed()==remaining[active].size() and all_button.has_point(pointer)
	var back_hover := active!=EMPTY and back_button.has_point(pointer)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if hit>=0 or all_hover or back_hover else Control.CURSOR_ARROW
	queue_redraw()
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		accept_event()
		var in_bag := Rect2(0, bag_y, bag_width, sheet.y-bag_y).has_point(pointer)
		var in_loot := active != EMPTY and Rect2(storage_x, 0, sheet.x - storage_x, STORAGE_HEIGHT if bag_y else sheet.y).has_point(pointer)
		if back_hover or not (in_bag or in_loot):
			toggled.emit()
		elif all_hover:
			take(-1)
		elif hit>=0:
			take(hit)

func loot_key(key: int):
	if not opened: return
	if key==KEY_X:
		discard()
		return
	var n := revealed()
	if n==0: return
	match key:
		KEY_UP, KEY_W, KEY_LEFT, KEY_A: selected = n-1 if selected<=0 else selected-1
		KEY_DOWN, KEY_S, KEY_RIGHT, KEY_D: selected = (selected+1)%n
		KEY_ENTER, KEY_KP_ENTER, KEY_E:
			if selected>=0: take(selected)
		KEY_SPACE: take(-1)
	queue_redraw()

const BAG := [
	".....wwwwww.....",
	".....s....s.....",
	"...wwccccccss...",
	"..wcccttttttts..",
	"..cttttttttttd..",
	"..tddddddddddd..",
	".sdwwwwwwwwwsds.",
	".sdstttttttddds.",
	".cdsddddddddddc.",
	".tdswwwwwwssddt.",
	".tdsddppppddddt.",
	".ddsddppppddddd.",
	".sdsdddddddddds.",
	"..dssssssssssd..",
	"...dddddddddd...",
	"................",
]
const MAP := [
	"................",
	".....w.....ww...",
	"...wwcss.wwccsw.",
	".wwcccssswwcccs.",
	".wcccttsswpppcs.",
	".wctcttssppwpps.",
	".wtttttssppppps.",
	".wcccttsswpppcs.",
	".wcccttsswcpcts.",
	".wcppttsswcttcs.",
	".wpcctppswppccs.",
	".wcccwssppwcccs.",
	".wccwwssswwttcs.",
	".www..sssw...ss.",
	"........s.......",
	"................",
]

func pixel_icon(rows: Array) -> Texture2D:
	var palette := {"w":Color(Art.WHITE), "c":Color(Art.CYAN), "t":Color("#238ca7"),
		"s":Color(Art.EDGE), "d":Color("#30456c"), "p":Color(Art.RED)}
	var image := Image.create(16,16,false,Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var pixel = rows[y][x]
			if pixel != ".":
				image.set_pixel(x,y,palette[pixel])
	return ImageTexture.create_from_image(image)

func draw_action(action: Button, icon: Texture2D):
	var hover := action.is_hovered() and not action.disabled
	var box := Rect2(Vector2.ZERO,action.size)
	action.draw_rect(box,Color("#193558") if hover else INK)
	action.draw_rect(box.grow(-0.5),Color.WHITE if hover else CYAN,false,1)
	var offset := Vector2(4,6 if action.is_pressed() else 4)
	action.draw_texture_rect(icon,Rect2(offset,Vector2(32,32)),false, MUTED if action.disabled else Color.WHITE)


func text(at: Vector2, value: String, color: Color, px: int = 15, width: int = -1, align := HORIZONTAL_ALIGNMENT_LEFT):
	draw_string(ThemeDB.fallback_font,at,value,align,width,px,color)

func icon(id: int, center: Vector2, scale_px: int):
	var extent := Vector2.ONE*24*scale_px
	draw_texture_rect(icons[id],Rect2(center-extent/2,extent),false)

func _draw():
	if not opened:
		if not notice.is_stopped():
			draw_set_transform(Vector2(size.x/2-48,16),0,Vector2.ONE)
			draw_rect(Rect2(0,0,96,44),INK)
			draw_rect(Rect2(0,0,4,44),tint(latest))
			icon(latest,Vector2(26,22),1)
			text(Vector2(48,28),message,Color.WHITE,16)
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color("#010512ca"))
	draw_set_transform(origin,0,Vector2.ONE*zoom)
	draw_bag()
	if active!=EMPTY:
		draw_loot()
	draw_hover()

func panel(x: float, width: float, accent: Color, height: float):
	var box := Rect2(x,0,width,height)
	draw_rect(box,INK)
	draw_rect(box,accent.darkened(0.43),false,1)
	draw_rect(Rect2(x+20,0,56,4),accent)
	draw_rect(Rect2(x+20,56,width-40,1),Color("#314562"))

func tile(rect: Rect2, id: int, hot: bool, amount: int = 0):
	var ink := tint(id)
	draw_rect(rect,INK.lerp(ink,0.20 if hot else 0.085))
	draw_rect(rect.grow(-0.5),Color.WHITE if hot else ink.darkened(0.45),false,2 if hot else 1)
	draw_rect(Rect2(rect.position,Vector2(22,3)),ink)
	icon(id,rect.get_center()+Vector2(-2,-2) if amount>0 else rect.get_center(),2)
	if amount>0:
		var value := quantity_text(id,amount)
		var w := maxi(19,8+ceili(ThemeDB.fallback_font.get_string_size(value,0,-1,13).x))
		draw_rect(Rect2(rect.end-Vector2(w+3,21),Vector2(w,18)),Color("#040917ed"))
		text(rect.end-Vector2(w+3,7),value,Color.WHITE,13,w,HORIZONTAL_ALIGNMENT_CENTER)

func draw_bag():
	draw_set_transform(origin+Vector2(0,bag_y*zoom),0,Vector2.ONE*zoom)
	panel(0,bag_width,CYAN,sheet.y-bag_y)
	draw_rect(Rect2(28,16,12,9),CYAN,false,3)
	draw_rect(Rect2(21,21,26,22),CYAN)
	draw_rect(Rect2(24,31,20,9),INK)
	draw_rect(Rect2(25,33,18,2),CYAN)
	draw_rect(Rect2(39,33,3,5),CYAN)
	text(Vector2(59,41),"BAG",Color.WHITE,22)
	var used := CAPACITY-stacks.count(-1)
	text(Vector2(120,39),"%d / 15"%used,PINK if used==CAPACITY else CYAN,16,bag_width-140,HORIZONTAL_ALIGNMENT_RIGHT)
	draw_set_transform(origin,0,Vector2.ONE*zoom)
	for i in CAPACITY:
		var cell := bag_slot(i)
		if stacks[i]<0:
			draw_rect(cell,Color("#0d172b"))
			draw_rect(cell,Color("#23334d"),false,1)
			draw_rect(Rect2(cell.get_center()-Vector2(5,1),Vector2(10,2)),Color("#314564"))
			draw_rect(Rect2(cell.get_center()-Vector2(1,5),Vector2(2,10)),Color("#314564"))
		else:
			tile(cell,stacks[i],cell.has_point(pointer),quantities[i])
	var y := sheet.y-21
	draw_rect(Rect2(20,y-17,21,21),PINK)
	text(Vector2(25,y-1),"X",INK,14)
	text(Vector2(50,y),"Discard one" if bag_width < 320 else "Discard one on hover",Color.WHITE,14)
	if blocked:
		text(Vector2(22,y),"Bag full",PINK,15,bag_width-42,HORIZONTAL_ALIGNMENT_RIGHT)

func draw_loot():
	var items: Array = remaining[active]
	var known := revealed()
	var ready := known==items.size()
	var width := sheet.x-storage_x
	panel(storage_x,width,PINK,STORAGE_HEIGHT if bag_y else sheet.y)
	text(Vector2(storage_x+20,40),"STORAGE  %02d"%(active.y+1),Color.WHITE,19)
	if not ready:
		draw_rect(Rect2(storage_x+20,55,(width-40)*maxf(0.0,progress[active]-known),3),CYAN)
	for i in items.size():
		var rect := slot(i)
		if i>=known:
			draw_rect(rect,Color("#1b2231"))
			draw_rect(rect,Color("#3d485a"),false,1)
			text(rect.position+Vector2(0,45),"?",Color("#9ca7ba"),30,rect.size.x,HORIZONTAL_ALIGNMENT_CENTER)
		else:
			tile(rect,items[i],selected==i or rect.has_point(pointer))
	if bag_y:
		text(Vector2(0,165),"Items left in storage" if blocked else "Tap an item to take it",PINK if blocked else MUTED,16,width,HORIZONTAL_ALIGNMENT_CENTER)
	else:
		text(Vector2(storage_x,245),"Take with E",MUTED,15,width,HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(back_button,Color("#243b59") if back_button.has_point(pointer) else Color("#122036"))
	text(back_button.position+Vector2(0,31 if bag_y else 22),"Close" if bag_y else "Close   [Esc]",Color.WHITE,18 if bag_y else 14,back_button.size.x,HORIZONTAL_ALIGNMENT_CENTER)
	draw_rect(all_button,(Color.WHITE if all_button.has_point(pointer) else CYAN) if ready else Color("#222a39"))
	text(all_button.position+Vector2(0,31 if bag_y else 27),"Take All" if bag_y else "Take All   [Space]",INK if ready else Color("#9daabe"),18 if bag_y else 15,all_button.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func draw_hover():
	var i := hovered_stack()
	var j := hovered_loot()
	if i<0 and j<0: return
	var id: int = stacks[i] if i>=0 else remaining[active][j]
	var rect := bag_slot(i) if i>=0 else slot(j)
	var title := item_name(id)
	var font := ThemeDB.fallback_font
	var w := ceilf(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x)+28
	var at := Vector2(clampf(rect.get_center().x-w/2,0,sheet.x-w),rect.position.y-45)
	if bag_y and j>=0 and origin.y>=48*zoom:
		at.y = -46
	draw_rect(Rect2(at+Vector2(2,3),Vector2(w,38)),Color("#010310bc"))
	draw_rect(Rect2(at,Vector2(w,38)),Color("#020611"))
	draw_rect(Rect2(at,Vector2(w,38)),tint(id),false,1.5)
	text(at+Vector2(14,25),title,Color.WHITE,17)
