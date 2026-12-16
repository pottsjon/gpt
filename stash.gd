extends Control

const Bag := preload("res://inventory.gd")
const CYAN := Bag.CYAN
const PINK := Bag.PINK
const INK := Bag.INK
const SLOTS := Bag.CAPACITY
const LIMIT := Bag.STACK_LIMIT
var bag: Bag
var ids: Array[int] = []
var amounts := PackedInt32Array()
var save_path := "user://hack-tuah-items"
var revision := 0
var locked := false
var status := ""
var sheet := Control.new()
var cells: Array[Button] = []
var move_all := Button.new()
var back := Button.new()
var retry := Button.new()

func _ready():
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ids.resize(SLOTS)
	ids.fill(-1)
	amounts.resize(SLOTS)
	add_child(sheet)
	sheet.mouse_filter = MOUSE_FILTER_IGNORE
	sheet.draw.connect(paint)
	resized.connect(layout)
	for i in SLOTS*2:
		var cell := Button.new()
		cell.flat = false
		cell.size = Vector2(68,68)
		cell.expand_icon = true
		cell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_theme_constant_override("icon_max_width",48)
		cell.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		cell.pressed.connect(transfer.bind(i))
		cell.draw.connect(draw_count.bind(i))
		sheet.add_child(cell)
		cells.append(cell)
	action(move_all,"Move All  →",CYAN)
	move_all.pressed.connect(transfer.bind(-1))
	action(back,"Back",Bag.MUTED)
	back.pressed.connect(close)
	action(retry,"Retry Save",PINK)
	retry.pressed.connect(checkpoint)
	layout()
	restore()

func action(control: Button, title: String, color: Color):
	control.text = title
	control.size = Vector2(166,42)
	control.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	control.add_theme_font_size_override("font_size",17)
	for state in ["normal","hover","pressed","focus","disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#193858") if state in ["hover","focus"] else INK
		style.set_border_width_all(1)
		style.border_color = color if state!="disabled" else Color("#314562")
		control.add_theme_stylebox_override(state,style)
	sheet.add_child(control)

func layout():
	var narrow := size.x < size.y
	sheet.size = Vector2(424,840) if narrow else Vector2(840,468)
	var factor := minf(1.35,minf(size.x/(sheet.size.x+16),size.y/(sheet.size.y+16)))
	sheet.scale = Vector2.ONE*factor
	sheet.position = ((size-sheet.size*factor)/2).round()
	for i in cells.size():
		var slot := i%SLOTS
		cells[i].position = panel_origin(i>=SLOTS)+Vector2(19+slot%5*76,62+floori(slot/5.0)*76)
	move_all.position = Vector2(19,300)
	back.position = sheet.size-Vector2(185,58)
	retry.position = Vector2(19,sheet.size.y-58)
	sheet.queue_redraw()

func panel_origin(stash_side: bool) -> Vector2:
	if not stash_side:
		return Vector2.ZERO
	return Vector2(0,360) if sheet.size.x<500 else Vector2(420,0)

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("#010512ec"))

func paint():
	var font := ThemeDB.fallback_font
	for side in [false,true]:
		var at := panel_origin(side)
		var color := PINK if side else CYAN
		var box := Rect2(at,Vector2(412,350))
		sheet.draw_rect(box,INK)
		sheet.draw_rect(box,color.darkened(0.4),false,1)
		sheet.draw_rect(Rect2(at+Vector2(19,0),Vector2(56,4)),color)
		var used := SLOTS-(ids if side else bag.stacks).count(-1)
		sheet.draw_string(font,at+Vector2(19,40),"STASH" if side else "PLAYER INVENTORY",0,-1,21,color)
		sheet.draw_string(font,at+Vector2(300,39),"%d / %d"%[used,SLOTS],2,92,16,Color.WHITE)
		if side:
			sheet.draw_string(font,at+Vector2(19,326),"Stored here between runs",0,-1,16,Bag.MUTED)
	var note := status if status else "Click an item to move one to the other side."
	sheet.draw_string(font,Vector2(19,sheet.size.y-82),note,0,-1,15,Color.WHITE)

func draw_count(i: int):
	var n := amounts[i%SLOTS] if i>=SLOTS else bag.quantities[i]
	if n>0:
		cells[i].draw_rect(Rect2(41,45,24,20),INK)
		cells[i].draw_string(ThemeDB.fallback_font,Vector2(41,60),str(n),1,24,14,Color.WHITE)

func refresh():
	for i in cells.size():
		var id := ids[i%SLOTS] if i>=SLOTS else bag.stacks[i]
		var cell := cells[i]
		cell.disabled = id<0 or locked
		cell.icon = bag.icons[id] if id>=0 else null
		cell.tooltip_text = bag.item_name(id) if id>=0 else ""
		var tint := bag.tint(id) if id>=0 else Color("#314562")
		for state in ["normal","hover","pressed","disabled","focus"]:
			var style := StyleBoxFlat.new()
			var hot: bool = state in ["hover","focus"]
			style.bg_color = INK.lerp(tint,0.22 if hot else 0.085)
			style.set_border_width_all(2 if hot else 1)
			style.border_color = Color.WHITE if hot else tint.darkened(0.4)
			cell.add_theme_stylebox_override(state,style)
		cell.queue_redraw()
	move_all.disabled = locked or bag.total==0
	retry.visible = locked
	sheet.queue_redraw()

func open():
	if not get_parent().is_visible_in_tree():
		return
	get_parent().settings.dismiss()
	for control in [get_parent().enter,get_parent().stash,get_parent().settings]:
		control.hide()
	show()
	refresh()
	back.grab_focus()

func close():
	if locked:
		get_parent().stash.text = "Stash · Unsaved"
	hide()
	if not locked:
		status = ""
	for control in [get_parent().enter,get_parent().stash,get_parent().settings]:
		control.show()
	get_parent().stash.grab_focus()

func _input(event: InputEvent):
	if is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()

func transfer(index: int):
	if not is_visible_in_tree() or locked:
		return
	var moved := 0
	if index==-1:
		for slot in SLOTS:
			while move_one(slot,false):
				moved += 1
	else:
		moved = int(move_one(index%SLOTS,index>=SLOTS))
	if moved==0 or (index==-1 and bag.total>0):
		status = "Inventory full." if index>=SLOTS else "Stash full. Remaining items stay in your bag."
	else:
		status = "Moved %d to %s."%[moved,"inventory" if index>=SLOTS else "stash"]
	if moved:
		checkpoint()
	refresh()

func move_one(slot: int, withdraw: bool) -> bool:
	var source := ids if withdraw else bag.stacks
	var qty := amounts if withdraw else bag.quantities
	var dest := bag.stacks if withdraw else ids
	var dest_qty := bag.quantities if withdraw else amounts
	var id := source[slot]
	if id<0:
		return false
	var target := dest.find(-1)
	for i in SLOTS:
		if dest[i]==id and dest_qty[i]<LIMIT:
			target = i
			break
	if target<0:
		return false
	dest[target] = id
	dest_qty[target] += 1
	qty[slot] -= 1
	if qty[slot]==0:
		source[slot] = -1
	var delta := 1 if withdraw else -1
	bag.counts[id] += delta
	bag.total += delta
	return true

# Alternate complete snapshots so a failed write cannot split bag and stash.
func snapshot() -> Array:
	var rows := []
	for i in SLOTS*2:
		var id := ids[i%SLOTS] if i>=SLOTS else bag.stacks[i]
		var qty := amounts[i%SLOTS] if i>=SLOTS else bag.quantities[i]
		rows.append([] if id<0 else [bag.item_name(id),qty])
	return rows

func read_slot(path: String) -> Dictionary:
	var config := ConfigFile.new()
	if config.load(path)!=OK or config.get_value("items","version",0)!=1:
		return {}
	var generation = config.get_value("items","revision",0)
	var rows = config.get_value("items","slots",[])
	if not generation is int or generation<1 or not rows is Array or rows.size()!=SLOTS*2:
		return {}
	var catalog := {}
	for id in bag.counts.size():
		catalog[bag.item_name(id)] = id
	for row in rows:
		if not row is Array:
			return {}
		if row.is_empty():
			continue
		if row.size()!=2 or not row[0] is String or not catalog.has(row[0]):
			return {}
		if not row[1] is int or row[1]<1 or row[1]>LIMIT:
			return {}
	return {"revision":generation,"rows":rows,"catalog":catalog}

func latest_save() -> Dictionary:
	var newest := {"revision":0}
	for suffix in ["-0.cfg","-1.cfg"]:
		var path: String = save_path+suffix
		if not FileAccess.file_exists(path):
			continue
		var data := read_slot(path)
		if data.is_empty():
			return {}
		if data.revision>newest.revision:
			newest = data
	return newest

func restore():
	var data := latest_save()
	if data.is_empty():
		save_error("Unreadable save. Existing files protected.")
		return
	revision = data.revision
	if revision==0:
		return
	bag.counts.fill(0)
	bag.total = 0
	for i in SLOTS*2:
		var row: Array = data.rows[i]
		var id: int = -1 if row.is_empty() else data.catalog[row[0]]
		var n: int = 0 if row.is_empty() else row[1]
		if i<SLOTS:
			bag.stacks[i] = id
			bag.quantities[i] = n
			if id>=0:
				bag.counts[id] += n
				bag.total += n
		else:
			ids[i-SLOTS] = id
			amounts[i-SLOTS] = n

func checkpoint():
	var data := latest_save()
	if data.is_empty() or data.revision!=revision:
		save_error("Save changed or unreadable. Files protected.")
		return
	var rows := snapshot()
	if revision>0 and rows==data.rows and not locked:
		return
	var config := ConfigFile.new()
	config.set_value("items","version",1)
	config.set_value("items","revision",revision+1)
	config.set_value("items","slots",rows)
	var temp := save_path+"-%d.tmp"%get_instance_id()
	var target := save_path+"-%d.cfg"%((revision+1)%2)
	if config.save(temp)!=OK or read_slot(temp).get("rows")!=rows or DirAccess.rename_absolute(temp,target)!=OK:
		save_error("Save failed. Items remain in memory. Retry.")
		return
	revision += 1
	if locked:
		locked = false
		status = "Saved."
		get_parent().stash.text = "Stash"
		refresh()

func save_error(reason: String):
	locked = true
	status = reason
	open()
