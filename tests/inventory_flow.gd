# Run with godot --headless --script tests/inventory_flow.gd
extends SceneTree


func _initialize():
	create_timer(60).timeout.connect(func(): quit(1))
	run.call_deferred()

func click(b):
	for down in [true,false]:
		var e = InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = b.get_global_rect().get_center()
		e.pressed = down
		root.push_input(e,true)

func key(k):
	var e = InputEventKey.new()
	e.keycode = k
	e.pressed = true
	root.push_input(e,true)

func run():
	root.size = Vector2i(1152,648)
	var c = load("res://main.tscn").instantiate()
	var s = c.storage
	var temp := OS.get_environment("TEMP" if OS.has_feature("windows") else "TMPDIR")
	if temp.is_empty():
		temp = "/tmp"
	s.save_path = temp.path_join("inventory-%s"%Crypto.new().generate_random_bytes(16).hex_encode())
	root.add_child(c)
	await process_frame
	c.enter_city()
	await process_frame
	var hud = c.inventory
	for action in [hud.map_button,hud.button]:
		assert(action.text.is_empty() and action.get_tooltip().is_empty())
	assert(hud.map_button.position.x==hud.button.position.x)
	assert(hud.map_button.get_global_rect().end.y<hud.button.position.y)
	click(hud.map_button)
	assert(c.map_open)
	key(KEY_M)
	assert(not c.map_open)
	await process_frame
	click(hud.button)
	assert(hud.opened)
	key(KEY_I)
	assert(not hud.opened)
	s.open()
	assert(not s.visible)
	hud.remaining[Vector2i.ZERO] = [8,8,9]
	hud.progress[Vector2i.ZERO] = 3.0
	hud.set_open(true)
	hud.active = Vector2i.ZERO
	hud.take(-1)
	c.player.position = c.exits[0]
	assert(not c.update_leave(0.1))
	assert(c.update_leave(10.0))
	print("extraction ",hud.total," ",s.revision," ",s.status)
	assert(hud.total==3 and s.revision==1)
	await process_frame
	click(c.menu.stash)
	await process_frame
	assert(s.visible)
	root.size = Vector2i(480,840)
	await process_frame
	assert(root.get_visible_rect().encloses(s.sheet.get_global_rect()))
	assert(s.cells[15].get_global_rect().position.y > s.move_all.get_global_rect().end.y)
	click(s.cells[0])
	assert(hud.total==2 and s.amounts[0]==1)
	click(s.cells[15])
	assert(hud.total==3 and s.amounts[0]==0)
	click(s.move_all)
	assert(hud.total==0 and s.amounts[0]==2 and s.amounts[1]==1)
	click(s.cells[16])
	assert(hud.total==1 and hud.counts[9]==1)
	print("transfer and Move All OK ",s.revision)
	var saved = s.snapshot()
	click(s.back)
	c.enter_city()
	assert(not s.is_visible_in_tree() and hud.total==1)
	s.transfer(-1)
	assert(saved==s.snapshot())
	c.extract()
	var path = s.save_path
	c.queue_free()
	await process_frame
	c = load("res://main.tscn").instantiate()
	s = c.storage
	s.save_path = path
	root.add_child(c)
	await process_frame
	hud = c.inventory
	assert(s.snapshot()==saved and hud.total==1 and hud.counts[9]==1)
	print("reload, grade and run isolation OK")
	s.open()
	for i in 15:
		s.ids[i]=9
		s.amounts[i]=10
	s.amounts[14]=9
	hud.quantities[0]=3
	hud.counts[9]=3
	hud.total=3
	s.transfer(-1)
	assert(hud.total==2 and s.amounts[14]==10 and hud.quantities[0]==2)
	s.transfer(0)
	assert(hud.total==2)
	print("capacity OK")
	var corrupt = FileAccess.open(path+"-0.cfg", FileAccess.WRITE)
	corrupt.store_string("[items]\nversion=100")
	corrupt.close()
	s.checkpoint()
	assert(s.locked and s.visible)
	print("corrupt save protected OK")
	s.save_path = path+"/missing/fail"
	s.revision=0
	s.checkpoint()
	assert(s.locked and s.visible and s.status.contains("failed"))
	print("write error surfaced OK")
	c.queue_free()
	await process_frame
	for suffix in ["-0.cfg","-1.cfg"]:
		DirAccess.remove_absolute(path+suffix)
	print("Inventory flow passed")
	quit()
