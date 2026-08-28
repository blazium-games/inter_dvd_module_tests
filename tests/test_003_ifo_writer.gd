extends AutoworkTest

func test_write_video_ts_dummy() -> void:
	var root := OS.get_user_data_dir().path_join("inter_dvd_module_tests_out")
	DirAccess.make_dir_recursive_absolute(root)

	var title := InterDVDPGC.new()
	var project := InterDVDProject.new()
	project.titles = [title]

	assert_eq(InterDVDIfoWriter.write_video_ts(root, project, true, ""), OK)

	var video := root.path_join("VIDEO_TS")
	assert_file_exists(video.path_join("VIDEO_TS.IFO"))
	assert_file_exists(video.path_join("VIDEO_TS.BUP"))
	assert_file_exists(video.path_join("VTS_01_0.IFO"))
	assert_file_exists(video.path_join("VTS_01_0.BUP"))
	assert_file_exists(video.path_join("VTS_01_1.VOB"))
	assert_true(DirAccess.dir_exists_absolute(root.path_join("AUDIO_TS")))

	var ifo := FileAccess.open(video.path_join("VIDEO_TS.IFO"), FileAccess.READ)
	assert_not_null(ifo)
	assert_eq(ifo.get_buffer(12).get_string_from_utf8(), "DVDVIDEO-VMG")

	var vts := FileAccess.open(video.path_join("VTS_01_0.IFO"), FileAccess.READ)
	assert_not_null(vts)
	assert_eq(vts.get_buffer(12).get_string_from_utf8(), "DVDVIDEO-VTS")

func test_write_video_ts_uses_cell_duration() -> void:
	var root := OS.get_user_data_dir().path_join("inter_dvd_module_tests_duration")
	DirAccess.make_dir_recursive_absolute(root)

	var cell := InterDVDCell.new()
	cell.duration_sec = 8.0
	var title := InterDVDPGC.new()
	title.cells = [cell]
	var project := InterDVDProject.new()
	project.titles = [title]

	assert_eq(InterDVDIfoWriter.write_video_ts(root, project, true, ""), OK)

	var vts := FileAccess.open(root.path_join("VIDEO_TS").path_join("VTS_01_0.IFO"), FileAccess.READ)
	assert_not_null(vts)
	var bytes := vts.get_buffer(vts.get_length())
	var pgcit := 4096
	var pgc_rel := (bytes[pgcit + 12] << 24) | (bytes[pgcit + 13] << 16) | (bytes[pgcit + 14] << 8) | bytes[pgcit + 15]
	var pgc := pgcit + pgc_rel
	assert_ne(bytes[pgc + 6], 2, "PGC playback seconds must not stay at the old 2s placeholder")
	assert_eq(bytes[pgc + 6], 0x08, "8s cell should author NTSC BCD 00:00:08")
