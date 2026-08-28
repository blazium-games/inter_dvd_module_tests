extends AutoworkTest

func test_scene_two_menu_and_replay_resolve() -> void:
	var menu := InterDVDButton.new()
	menu.action = InterDVDButton.ACTION_JUMP_TITLE
	menu.target = 3
	var menu_cmd := menu.resolve_command(InterDVDButton.DOMAIN_VTST)
	assert_eq(menu_cmd.size(), 8)
	assert_eq(menu_cmd[0], 0x30)
	assert_eq(menu_cmd[1], 0x03, "MENU JUMP_TITLE from VTST is JumpVTS_TT")
	assert_eq(menu_cmd[5], 3)

	var replay := InterDVDButton.new()
	replay.action = InterDVDButton.ACTION_JUMP_TITLE
	replay.target = 1
	var replay_cmd := replay.resolve_command(InterDVDButton.DOMAIN_VTST)
	assert_eq(replay_cmd[0], 0x30)
	assert_eq(replay_cmd[1], 0x03)
	assert_eq(replay_cmd[5], 1)

func test_write_video_ts_authors_scene_two_buttons() -> void:
	var root := OS.get_user_data_dir().path_join("inter_dvd_module_tests_nav")
	DirAccess.make_dir_recursive_absolute(root)

	var next := InterDVDButton.new()
	next.highlight = Rect2(400, 390, 280, 60)
	next.action = InterDVDButton.ACTION_JUMP_TITLE
	next.target = 2

	var scene1 := InterDVDPGC.new()
	scene1.resource_name = "Scene One"
	scene1.buttons = [next]

	var back := InterDVDButton.new()
	back.highlight = Rect2(80, 390, 200, 60)
	back.action = InterDVDButton.ACTION_JUMP_TITLE
	back.target = 3

	var replay := InterDVDButton.new()
	replay.highlight = Rect2(400, 390, 240, 60)
	replay.action = InterDVDButton.ACTION_JUMP_TITLE
	replay.target = 1

	var scene2 := InterDVDPGC.new()
	scene2.resource_name = "Scene Two"
	scene2.buttons = [back, replay]

	var menu_title := InterDVDPGC.new()
	menu_title.resource_name = "Menu"

	var play := InterDVDButton.new()
	play.highlight = Rect2(80, 200, 240, 60)
	play.action = InterDVDButton.ACTION_JUMP_TITLE
	play.target = 1
	var menu := InterDVDMenu.new()
	menu.buttons = [play]

	var project := InterDVDProject.new()
	project.titles = [scene1, scene2, menu_title]
	project.menus = [menu]

	assert_eq(InterDVDIfoWriter.write_video_ts(root, project, true, ""), OK)

	var title := FileAccess.open(root.path_join("VIDEO_TS").path_join("VTS_01_1.VOB"), FileAccess.READ)
	assert_not_null(title)
	title.seek(2048)
	var nav2 := title.get_buffer(2048)
	assert_eq(nav2[158], 2, "Scene Two should overlay MENU and REPLAY")
	assert_eq(nav2[197], 0x30)
	assert_eq(nav2[198], 0x03)
	assert_eq(nav2[202], 3, "MENU should JumpVTS_TT title 3")
	assert_eq(nav2[215], 0x30)
	assert_eq(nav2[216], 0x03)
	assert_eq(nav2[220], 1, "REPLAY should JumpVTS_TT title 1")

func test_extra_button_actions() -> void:
	var exit_btn := InterDVDButton.new()
	exit_btn.action = InterDVDButton.ACTION_EXIT
	assert_eq(exit_btn.resolve_command()[1], 0x01)

	var chapter := InterDVDButton.new()
	chapter.action = InterDVDButton.ACTION_JUMP_CHAPTER
	chapter.target = 2
	var ptt := chapter.resolve_command(InterDVDButton.DOMAIN_VTST)
	assert_eq(ptt[0], 0x30)
	assert_eq(ptt[1], 0x05)

	var audio := InterDVDButton.new()
	audio.action = InterDVDButton.ACTION_SET_AUDIO
	audio.stream = 1
	assert_eq(audio.resolve_command().size(), 8)

	var resume := InterDVDButton.new()
	resume.action = InterDVDButton.ACTION_RESUME
	assert_eq(resume.resolve_command(InterDVDButton.DOMAIN_VMGM).size(), 8)
