extends SceneTree

func _write_tone_wav(path: String, freq: float, seconds: float) -> void:
	var abs_path := ProjectSettings.globalize_path(path)
	var dir := abs_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir)
	var sr := 48000
	var n := int(sr * seconds)
	var pcm := PackedByteArray()
	pcm.resize(n * 4)
	for i in n:
		var s := int(sin(TAU * freq * float(i) / float(sr)) * 12000.0)
		var o := i * 4
		pcm[o] = s & 0xFF
		pcm[o + 1] = (s >> 8) & 0xFF
		pcm[o + 2] = s & 0xFF
		pcm[o + 3] = (s >> 8) & 0xFF
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return
	var data_size := pcm.size()
	f.store_buffer("RIFF".to_ascii_buffer())
	f.store_32(36 + data_size)
	f.store_buffer("WAVE".to_ascii_buffer())
	f.store_buffer("fmt ".to_ascii_buffer())
	f.store_32(16)
	f.store_16(1)
	f.store_16(2)
	f.store_32(sr)
	f.store_32(sr * 4)
	f.store_16(4)
	f.store_16(16)
	f.store_buffer("data".to_ascii_buffer())
	f.store_32(data_size)
	f.store_buffer(pcm)
	f.close()

func _scene_cell(scene_path: String, duration: float) -> InterDVDCell:
	var cell := InterDVDCell.new()
	cell.packed_scene = load(scene_path)
	cell.duration_sec = duration
	cell.include_audio = true
	return cell

func _initialize() -> void:
	_write_tone_wav("res://audio/bgm.wav", 220.0, 4.0)

	var play := InterDVDButton.new()
	play.highlight = Rect2(80, 200, 240, 60)
	play.action = InterDVDButton.ACTION_JUMP_TITLE
	play.target = 1
	play.control_path = NodePath("Play")

	var menu := InterDVDMenu.new()
	menu.resource_name = "Menu"
	menu.buttons = [play]
	menu.cell = _scene_cell("res://scenes/menu.tscn", 4.0)

	var next_scene := InterDVDButton.new()
	next_scene.highlight = Rect2(400, 390, 280, 60)
	next_scene.action = InterDVDButton.ACTION_JUMP_TITLE
	next_scene.target = 2
	next_scene.control_path = NodePath("NextScene")

	var scene1 := InterDVDPGC.new()
	scene1.resource_name = "Scene One"
	scene1.cells = [_scene_cell("res://scenes/scene_scroll.tscn", 8.0)]
	scene1.buttons = [next_scene]

	var back := InterDVDButton.new()
	back.highlight = Rect2(80, 390, 200, 60)
	back.action = InterDVDButton.ACTION_JUMP_TITLE
	back.target = 3
	back.control_path = NodePath("Menu")

	var replay := InterDVDButton.new()
	replay.highlight = Rect2(400, 390, 240, 60)
	replay.action = InterDVDButton.ACTION_JUMP_TITLE
	replay.target = 1
	replay.control_path = NodePath("Replay")

	var scene2 := InterDVDPGC.new()
	scene2.resource_name = "Scene Two"
	scene2.cells = [_scene_cell("res://scenes/scene_two.tscn", 6.0)]
	scene2.buttons = [back, replay]

	# Same page as the VMGM menu, but a title PGC so MENU is LinkPGCN.
	# JumpSS/CallSS from VTST is what crashes VLC on "back to menu".
	var menu_title := InterDVDPGC.new()
	menu_title.resource_name = "Menu"
	menu_title.cells = [_scene_cell("res://scenes/menu.tscn", 4.0)]
	menu_title.buttons = [play]

	var project := InterDVDProject.new()
	project.region_mask = 1
	project.parental_level = 1
	project.volume_id = "INTERDVDTESTS"
	project.disc_title = "InterDVD Module Tests"
	project.publisher = "Blazium"
	project.author = "QA"
	project.studio = "Blazium Games"
	project.website = "https://blazium.app"
	project.version = "1.0"
	project.license = "MIT"
	project.readme = "InterDVD module test disc"
	project.extras_dir = "res://extras"
	project.extras = PackedStringArray(["res://extras/README.txt:README.TXT"])
	project.titles = [scene1, scene2, menu_title]
	project.menus = [menu]

	var err := ResourceSaver.save(project, "res://examples/inter_dvd_project.tres")
	quit(0 if err == OK else 1)
