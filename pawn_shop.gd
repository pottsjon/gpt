extends Control

signal closed

const Bag := preload("res://inventory.gd")
const GOLD := Color("#ffc15e")
const GREEN := Color("#71edaa")
var bag: Bag
var panel := Control.new()
var items := ItemList.new()
var sale := Button.new()
var back := Button.new()
var selected := -1
var receipt := ""

func _ready():
	hide()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	panel.size = Vector2(520,498)
	panel.draw.connect(paint)
	items.position = Vector2(18,76)
	items.size = Vector2(484,290)
	items.fixed_icon_size = Vector2i(42,42)
	items.add_theme_font_size_override("font_size",16)
	items.add_theme_color_override("font_selected_color",Color.WHITE)
	for state in ["panel","selected","selected_focus","hovered"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#0d1931") if state=="panel" else Color("#244362")
		items.add_theme_stylebox_override(state,style)
	items.item_selected.connect(select_item)
	panel.add_child(items)
	for action: Button in [back,sale]:
		action.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		action.add_theme_font_size_override("font_size",17)
		for state in ["normal","pressed","disabled","hover","focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = Color("#203856") if state in ["hover","focus"] else Bag.INK
			style.set_border_width_all(2)
			style.border_color = Bag.MUTED if action==back or state=="disabled" else GOLD
			action.add_theme_stylebox_override(state,style)
		panel.add_child(action)
	back.position = Vector2(18,434)
	back.size = Vector2(148,44)
	back.text = "Back  [Esc]"
	back.pressed.connect(func(): closed.emit())
	sale.position = Vector2(180,434)
	sale.size = Vector2(322,44)
	sale.pressed.connect(sell_selected)
	resized.connect(layout)
	layout()

func layout():
	var factor := minf(1.35,minf(size.x/536,size.y/514))
	panel.scale = Vector2.ONE*factor
	panel.position = ((size-panel.size*factor)/2).round()

func open():
	show()
	receipt = ""
	refresh()
	if items.item_count:
		items.grab_focus()
	else:
		back.grab_focus()

func refresh():
	items.clear()
	selected = -1
	for i in Bag.CAPACITY:
		var id := bag.stacks[i]
		if id<0 or id==Bag.Loot.cash_id:
			continue
		var title := "%s  ×%s   •   %s"%[bag.item_name(id),Bag.format_amount(bag.quantities[i]),Bag.money(bag.stack_price(i))]
		var row := items.add_item(title,bag.icons[id])
		items.set_item_metadata(row,i)
		items.set_item_custom_fg_color(row,bag.tint(id))
	items.visible = items.item_count>0
	sale.disabled = true
	sale.text = "Select a stack" if items.item_count else "Nothing to sell"
	panel.queue_redraw()

func select_item(row: int):
	selected = items.get_item_metadata(row)
	sale.disabled = not bag.can_sell(selected)
	receipt = "Make room for the full payout." if sale.disabled else ""
	sale.text = "Sell Stack ×%s  •  +%s"%[Bag.format_amount(bag.quantities[selected]),Bag.money(bag.stack_price(selected))]
	panel.queue_redraw()

func sell_selected():
	if not is_visible_in_tree() or selected<0 or sale.disabled:
		return
	var paid := bag.sell_stack(selected)
	receipt = "+%s added to your bag"%Bag.money(paid) if paid else "Sale cancelled."
	refresh()
	if items.item_count:
		items.grab_focus()
	else:
		back.grab_focus()

func _input(event: InputEvent):
	if not is_visible_in_tree():
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		closed.emit()
	if event is InputEventMouseButton and event.pressed and event.ctrl_pressed and event.button_index==MOUSE_BUTTON_LEFT:
		# Consume the press before the list or Sell button handles it again.
		if items.visible and items.get_global_rect().has_point(event.position):
			var scroll := items.get_v_scroll_bar()
			if scroll.visible and scroll.get_global_rect().has_point(event.position):
				return
			var row := items.get_item_at_position(items.get_global_transform().affine_inverse()*event.position,true)
			if row<0:
				return
			items.select(row)
			select_item(row)
		elif not sale.get_global_rect().has_point(event.position):
			return
		get_viewport().set_input_as_handled()
		sell_selected()

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("#010512dc"))

func paint():
	var font := ThemeDB.fallback_font
	var box := Rect2(Vector2.ZERO,panel.size)
	panel.draw_rect(box,Bag.INK)
	panel.draw_rect(box,GOLD.darkened(0.42),false,1)
	panel.draw_rect(Rect2(18,0,72,4),GOLD)
	panel.draw_string(font,Vector2(18,36),"PAWN  /  SELL",0,-1,23,GOLD)
	panel.draw_string(font,Vector2(250,35),"%s in bag"%Bag.money(bag.counts[Bag.Loot.cash_id]),2,252,17,GREEN)
	panel.draw_string(font,Vector2(18,61),"CARRIED STACKS    /    TOTAL PRICE    •    Extract to save",0,-1,13,Bag.MUTED)
	if items.item_count==0:
		panel.draw_string(font,Vector2(18,220),"No items to sell in your bag.",1,484,18,Bag.MUTED)
	panel.draw_string(font,Vector2(18,390),receipt if receipt else "Select a stack to review the offer.",0,-1,16,Color.WHITE)
	panel.draw_string(font,Vector2(18,414),"Click Sell Stack or Ctrl+click a stack to sell immediately.",0,-1,14,Bag.MUTED)
