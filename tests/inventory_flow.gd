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
	# Block only the temporary file. The last successful snapshot must survive.
	var temp_path := "%s-%d-%d.tmp"%[path,OS.get_process_id(),s.get_instance_id()]
	var result := DirAccess.make_dir_absolute(temp_path)
	assert(result==OK)
	c.enter_city()
	hud.remaining[Vector2i.ZERO] = [9,9]
	hud.progress[Vector2i.ZERO] = 2.0
	hud.set_open(true)
	hud.active = Vector2i.ZERO
	hud.take(-1)
	c.extract()
	await process_frame
	assert(s.pending_save and not s.locked and s.visible and s.retry.visible)
	assert(not s.move_all.disabled and not s.cells[0].disabled)
	click(s.cells[0])
	assert(hud.total==2 and s.amounts[1]==1)
	click(s.move_all)
	assert(hud.total==0 and s.amounts[1]==3 and s.pending_save)
	click(s.cells[16])
	assert(hud.total==1 and hud.counts[9]==1 and s.amounts[1]==2)
	assert(s.latest_save().rows==saved)
	result = DirAccess.remove_absolute(temp_path)
	assert(result==OK)
	click(s.retry)
	assert(not s.pending_save and not s.locked and not s.retry.visible)
	var recovered = s.snapshot()
	assert(s.latest_save().rows==recovered)
	s.restore()
	assert(s.snapshot()==recovered and hud.total==1 and hud.counts[9]==1)
	print("failed extraction write, pending transfers, retry and reload OK")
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
	var before = s.snapshot()
	s.transfer(15)
	assert(s.locked and s.visible and before==s.snapshot())
	print("corrupt save protected OK")
	c.queue_free()
	await process_frame
	for suffix in ["-0.cfg","-1.cfg"]:
		DirAccess.remove_absolute(path+suffix)
	print("Inventory flow passed")
	quit()
