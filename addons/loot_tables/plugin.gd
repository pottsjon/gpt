@tool
extends EditorPlugin

const Loot = preload("res://loot_tables.gd")
const Bag = preload("res://inventory.gd")
const Rooms = preload("res://interior.gd")

var page := VBoxContainer.new()
var building := OptionButton.new()
var search := LineEdit.new()
var table := Tree.new()
var summary := Label.new()
var message := Label.new()

func _has_main_screen(): return true
func _get_plugin_name(): return "Loot Tables"
func _get_plugin_icon(): return EditorInterface.get_base_control().get_theme_icon("GridContainer","EditorIcons")
func _make_visible(show_page): page.visible = show_page
func _exit_tree(): page.queue_free()

func _enter_tree():
	EditorInterface.get_editor_main_screen().add_child(page)
	page.hide()
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bar := HBoxContainer.new()
	page.add_child(bar)
	bar.add_child(building)
	for v in Rooms.TITLES.size():
		building.add_item(Rooms.TITLES[v]+("" if Loot.VENUES.has(v) else "  /  No loot"),v)
	building.item_selected.connect(refresh)
	bar.add_child(search)
	search.placeholder_text = "Filter by item or rarity"
	search.clear_button_enabled = true
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.text_changed.connect(refresh)
	bar.add_child(summary)
	summary.modulate = Color("81e8da")
	page.add_child(message)
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(table)
	table.size_flags_vertical = Control.SIZE_EXPAND_FILL
	table.hide_root = true
	table.select_mode = Tree.SELECT_ROW
	table.columns = 5
	table.column_titles_visible = true
	for c in table.columns:
		table.set_column_title(c,["Item","Rarity","Chance per roll","Credits","Stack limit"][c])
		table.set_column_expand_ratio(c,[3,2,2,1,1][c])
		table.set_column_custom_minimum_width(c,roundi([130,100,130,70,85][c]*EditorInterface.get_editor_scale()))
		table.set_column_title_alignment(c,HORIZONTAL_ALIGNMENT_LEFT if c<2 else HORIZONTAL_ALIGNMENT_RIGHT)
	var note := Label.new()
	note.text = "Read only    /    Chance includes rarity. Each search rolls 2 to 5 items independently."
	note.clip_text = true
	page.add_child(note)
	refresh()
	if "--show-loot-tables" in OS.get_cmdline_user_args():
		open_tab()

func open_tab():
	await get_tree().create_timer(1.5).timeout
	EditorInterface.set_main_screen_editor(_get_plugin_name())

# Reproduce the conditional draws in Loot.roll without consuming random numbers.
# The non-tool script's static arrays are initialized only during play.
const BASE_NAMES := ["Hard Drive","Floppy Disk","CD","Thumb Drive","Laptop","Watch","Necklace","Ring","Document"]

func distribution(v:int) -> Array:
	var rows := []
	if not Loot.VENUES.has(v): return rows
	var special_total := 0.0
	for title in Loot.SPECIAL: special_total += Loot.SPECIAL[title][0].get(v,0)
	var share := Loot.SPECIAL_PERCENT/100.0 if special_total>0 else 0.0
	var weights:Array = Loot.VENUES[v][1]
	var total := 0.0
	for w in weights: total += w
	for index in weights.size():
		var title:String = BASE_NAMES[Loot.ITEM_IDS[index]]
		var prices:Array = [Loot.CREDITS[index]] if index<Loot.CREDITS.size() else Loot.DOCUMENT_CREDITS
		add_variants(rows,title,prices,(1.0-share)*weights[index]/total)
	for title in Loot.SPECIAL:
		var info:Array = Loot.SPECIAL[title]
		if info[0].has(v):
			add_variants(rows,title,info[1],share*info[0][v]/special_total)
	return rows

func add_variants(rows:Array,title:String,prices:Array,chance:float):
	if prices.size()==1:
		rows.append([title,-1,prices[0],chance])
		return
	var total := 0.0
	for w in Loot.DOCUMENT_WEIGHTS: total += w
	for g in prices.size():
		rows.append([title,g,prices[g],chance*Loot.DOCUMENT_WEIGHTS[g]/total])

func refresh(_filter=null):
	var v := building.get_selected_id()
	var odds := distribution(v)
	var query := search.text.strip_edges().to_lower()
	table.clear()
	var root := table.create_item()
	var shown := 0.0
	for row in odds:
		var rank:int = row[1]
		var rarity:String = Bag.GRADES[rank] if rank>=0 else "Ungraded"
		if query!="" and not query in (row[0]+" "+rarity).to_lower(): continue
		var item := table.create_item(root)
		var values = [row[0],rarity,"%.4f%%"%(row[3]*100),str(row[2]),str(Bag.STACK_LIMIT)]
		for c in values.size():
			item.set_text(c,values[c])
			if c>=2: item.set_text_alignment(c,HORIZONTAL_ALIGNMENT_RIGHT)
		item.set_custom_color(1,Color(Bag.TINTS[rank]) if rank>=0 else Color("98a5bc"))
		item.set_custom_color(2,Color("81e8da"))
		shown += row[3]
	var count := root.get_child_count()
	summary.text = "  %d variants   /   %.4f%% shown  "%[count,shown*100]
	table.visible = count>0
	message.visible = count==0
	message.text = "No loot in "+Rooms.TITLES[v]+"." if odds.is_empty() else "No matching items."

