# godot --headless --script tests/pawn_flow.gd
extends "res://tests/inventory_flow.gd"

const Loot := preload("res://loot_tables.gd")

func put(bag, slot, id, amount):
	bag.stacks[slot] = id
	bag.quantities[slot] = amount
	bag.counts[id] += amount
	bag.total += amount

func press_at(point: Vector2, ctrl := false):
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.ctrl_pressed = ctrl
		event.position = point
		root.push_input(event,true)

func run():
	root.size = Vector2i(1152,648)
	var temp := OS.get_environment("TEMP" if OS.has_feature("windows") else "TMPDIR")
	if temp.is_empty():
		temp = "/tmp"
	var path := temp.path_join("pawn-%s"%Crypto.new().generate_random_bytes(16).hex_encode())
	var c = load("res://main.tscn").instantiate()
	var s = c.storage
	s.save_path = path
	root.add_child(c)
	await process_frame
	c.enter_city()
	var b = c.inventory
	var p = c.pawn
	var cash := Loot.cash_id
	var Bag = preload("res://inventory.gd")
	for n in [0,5,999,1000,25000,999999,1000000]:
		var expected = {0:"0",5:"5",999:"999",1000:"1,000",25000:"25,000",999999:"999,999",1000000:"1,000,000"}[n]
		assert(Bag.quantity_text(cash,n)=="$"+expected and Bag.quantity_text(2,n)==expected)
	var font := ThemeDB.fallback_font
	assert(font.get_string_size("$25,000",0,-1,13).x+6<=62)
	assert(font.get_string_size("$1,000,000 in bag",0,-1,17).x<=252)
	assert(font.get_string_size("Sell Stack ×10  •  +$1,000,000",0,-1,17).x<=318)
	print("Cash, counts and label widths passed")
	c.player.position = c.DOORS[11]+Vector2(0,22)
	key(KEY_E)
	await process_frame
	assert(c.room.kind==11)
	c.player.position = c.ROOM_ORIGIN+Vector2(220,156)
	assert(not c.at_kiosk())
	c.player.position = c.ROOM_ORIGIN+Vector2(430,164)
	c.update_prompt()
	assert(c.at_kiosk() and c.prompt_label=="SELL ITEMS")
	key(KEY_E)
	await process_frame
	assert(p.visible and p.sale.disabled and not p.items.visible and not b.visible)
	key(KEY_ESCAPE)
	assert(not p.visible and b.visible)
	put(b,0,2,2)
	put(b,1,cash,24880)
	put(b,2,2,3)
	put(b,3,2,4)
	c.prompt.pressed.emit()
	await process_frame
	assert(p.visible and p.items.item_count==3 and p.items.get_item_text(0).ends_with("$30"))
	assert(p.sale.disabled)
	var point = p.items.get_global_transform()*Vector2(48,25)
	press_at(point)
	assert(p.selected==0)
	assert(b.quantities[0]==2 and not p.sale.disabled)
	assert(p.sale.text.contains("×2") and p.sale.text.ends_with("+$30"))
	click(p.sale)
	assert(p.receipt=="+$30 added to your bag")
	assert(b.stacks[0]==-1 and b.counts[2]==7 and b.counts[cash]==24910)
	click(p.sale)
	assert(p.selected==-1 and b.counts[2]==7 and b.counts[cash]==24910)
	assert(p.sale.disabled and b.quantities[2]==3 and b.quantities[3]==4)
	await process_frame
	press_at(point)
	var second = p.items.get_global_transform()*p.items.get_item_rect(1).get_center()
	press_at(second,true)
	assert(b.stacks[3]==-1 and b.quantities[2]==3 and b.counts[cash]==24970)
	assert(p.selected==-1 and p.sale.disabled)
	await process_frame
	press_at(point)
	assert(p.selected==2)
	press_at(p.sale.get_global_rect().get_center(),true)
	assert(b.stacks[0]==cash and b.quantities[0]==15 and b.total==25015)
	assert(p.items.item_count==0 and b.sell_stack(0)==0)
	assert(b.counts[2]==0 and b.counts[cash]==25015)
	print("Single-click stack sale, repeat-click guard and both Ctrl shortcuts passed")
	click(p.back)
	assert(not p.visible and b.visible)
	c.player.position = c.ROOM_ORIGIN+c.Interior.EXIT
	c.interact()
	assert(c.room==null)
	c.extract()
	s.open()
	s.transfer(-1)
	assert(s.status=="Moved $25,015 to stash.")
	assert(s.amounts[0]==25000 and s.amounts[1]==15 and b.total==0)
	s.transfer(15)
	assert(s.status=="Moved $25,000 to inventory.")
	assert(b.counts[cash]==25000 and s.amounts[0]==0)
	var saved = s.snapshot()
	c.queue_free()
	await process_frame
	c = load("res://main.tscn").instantiate()
	s = c.storage
	s.save_path = path
	root.add_child(c)
	await process_frame
	b = c.inventory
	assert(saved==s.snapshot() and b.total==25000 and s.amounts[1]==15)
	print("Right kiosk, empty bag, sale, close, cash transfers and reload passed")
	c.enter_city()
	put(b,1,2,2)
	for i in range(2,15):
		put(b,i,0,10)
	b.quantities[0] -= 10
	b.counts[cash] -= 10
	b.total -= 10
	# Simulate a high-value item to exercise the all-or-nothing check.
	var original = Loot.prices[2]
	Loot.prices[2] = 13000
	var before = s.snapshot()
	assert(not b.can_sell(1) and b.sell_stack(1)==0 and before==s.snapshot())
	Loot.prices[2] = original
	var paid = b.sell_stack(1)
	assert(paid==30 and b.quantities[0]==25000 and b.quantities[1]==20)
	assert(b.counts[cash]==25020 and b.counts[2]==0 and b.total==25150)
	assert(b.stack_limit(2)==10 and b.stack_limit(cash)==25000)
	print("Full bag rejection, freed slot and split payout passed")
	c.queue_free()
	await process_frame
	for suffix in ["-0.cfg","-1.cfg"]:
		DirAccess.remove_absolute(path+suffix)
	quit()
