extends AutoworkTest

func test_write_video_ts_authors_play_button() -> void:
	var root := OS.get_user_data_dir().path_join("inter_dvd_module_tests_button")
	DirAccess.make_dir_recursive_absolute(root)

	var play := InterDVDButton.new()
	play.highlight = Rect2(80, 200, 240, 60)
	play.action = InterDVDButton.ACTION_JUMP_TITLE
	play.target = 1

	var menu := InterDVDMenu.new()
	menu.buttons = [play]

	var project := InterDVDProject.new()
	project.titles = [InterDVDPGC.new()]
	project.menus = [menu]

	assert_eq(InterDVDIfoWriter.write_video_ts(root, project, true, ""), OK)

	var vob := FileAccess.open(root.path_join("VIDEO_TS").path_join("VIDEO_TS.VOB"), FileAccess.READ)
	assert_not_null(vob)
	var nav := vob.get_buffer(2048)
	assert_eq(nav[142], 1, "PCI HLI status should mark buttons present")
	assert_eq(nav[158], 1, "Menu VOB should contain one highlight button")

	var ifo := FileAccess.open(root.path_join("VIDEO_TS").path_join("VIDEO_TS.IFO"), FileAccess.READ)
	assert_not_null(ifo)
	var vmg := ifo.get_buffer(ifo.get_length())
	var fp := (vmg[0x84] << 24) | (vmg[0x85] << 16) | (vmg[0x86] << 8) | vmg[0x87]
	assert_eq(vmg[fp + 0xF4], 0x30)
	assert_eq(vmg[fp + 0xF5], 0x06)
	assert_eq(vmg[fp + 0xF9], 0x42, "First Play should JumpSS to the title menu")
	assert_eq(nav[197], 0x30)
	assert_eq(nav[198], 0x02)
	assert_eq(nav[202], 1, "PLAY should JumpTT title 1")

func test_button_action_target_resolves_jumptt() -> void:
	var btn := InterDVDButton.new()
	btn.action = InterDVDButton.ACTION_JUMP_TITLE
	btn.target = 2
	var cmd := btn.resolve_command(InterDVDButton.DOMAIN_VMGM)
	assert_eq(cmd.size(), 8)
	assert_eq(cmd[0], 0x30)
	assert_eq(cmd[1], 0x02)
	assert_eq(cmd[5], 2)
	var title_cmd := btn.resolve_command(InterDVDButton.DOMAIN_VTST)
	assert_eq(title_cmd[0], 0x30, "JUMP_TITLE from a title is JumpVTS_TT")
	assert_eq(title_cmd[1], 0x03)
	assert_eq(title_cmd[5], 2)
	var menu := InterDVDButton.new()
	menu.action = InterDVDButton.ACTION_JUMP_MENU
	var call := menu.resolve_command(InterDVDButton.DOMAIN_VTST)
	assert_eq(call[1], 0x08)
	assert_eq(call[4], 1, "JUMP_MENU from a title is CallSS; prefer JUMP_TITLE to a menu PGC")
	assert_eq(call[5], 0x42)
	var pgc := InterDVDButton.new()
	pgc.action = InterDVDButton.ACTION_JUMP_PGC
	pgc.target = 2
	var link := pgc.resolve_command(InterDVDButton.DOMAIN_VTST)
	assert_eq(link[0], 0x20)
	assert_eq(link[1], 0x04)
	assert_eq(link[7], 2)
