extends AutoworkTest

func test_write_video_ts_authors_next_scene_button() -> void:
	var root := OS.get_user_data_dir().path_join("inter_dvd_module_tests_scenes")
	DirAccess.make_dir_recursive_absolute(root)

	var next := InterDVDButton.new()
	next.highlight = Rect2(400, 390, 280, 60)
	next.action = InterDVDButton.ACTION_JUMP_TITLE
	next.target = 2

	var scene1 := InterDVDPGC.new()
	scene1.resource_name = "Scene One"
	scene1.buttons = [next]
	var scene2 := InterDVDPGC.new()

	var play := InterDVDButton.new()
	play.highlight = Rect2(80, 200, 240, 60)
	var menu := InterDVDMenu.new()
	menu.buttons = [play]

	var project := InterDVDProject.new()
	project.titles = [scene1, scene2]
	project.menus = [menu]

	assert_eq(InterDVDIfoWriter.write_video_ts(root, project, true, ""), OK)

	var ifo := FileAccess.open(root.path_join("VIDEO_TS").path_join("VIDEO_TS.IFO"), FileAccess.READ)
	assert_not_null(ifo)
	var vmg := ifo.get_buffer(ifo.get_length())
	assert_eq(vmg[2049], 2, "TT_SRPT should list two titles")

	var title := FileAccess.open(root.path_join("VIDEO_TS").path_join("VTS_01_1.VOB"), FileAccess.READ)
	assert_not_null(title)
	var nav := title.get_buffer(2048)
	assert_eq(nav[158], 1, "Title 1 should overlay a NEXT SCENE button")
	assert_eq(nav[197], 0x30)
	assert_eq(nav[198], 0x03, "NEXT SCENE JUMP_TITLE from VTST is JumpVTS_TT")
	assert_eq(nav[202], 2, "NEXT SCENE should target title 2")
