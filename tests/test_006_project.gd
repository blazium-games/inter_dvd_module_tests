extends AutoworkTest

func test_seed_from_project_settings() -> void:
	var project := InterDVDProject.new()
	project.region_mask = 99
	project.parental_level = 8
	project.ac3_bitrate_k = 64
	project.gop_size = 1
	project.title_safe_bottom = 2
	project.bake_warmup_frames = 0
	project.seed_from_project_settings()
	assert_eq(project.region_mask, int(ProjectSettings.get_setting("blazium/inter_dvd/default_region_mask")))
	assert_eq(project.parental_level, int(ProjectSettings.get_setting("blazium/inter_dvd/default_parental_level")))
	assert_eq(project.ac3_bitrate_k, int(ProjectSettings.get_setting("blazium/inter_dvd/ac3_bitrate_k")))
	assert_eq(project.gop_size, int(ProjectSettings.get_setting("blazium/inter_dvd/gop_size")))
	assert_eq(project.title_safe_bottom, int(ProjectSettings.get_setting("blazium/inter_dvd/title_safe_bottom")))
	assert_eq(project.bake_warmup_frames, int(ProjectSettings.get_setting("blazium/inter_dvd/bake_warmup_frames")))

func test_sanitize_volume_id_and_language() -> void:
	assert_eq(InterDVDProject.sanitize_volume_id("My Disc!"), "MY_DISC")
	assert_eq(InterDVDProject.sanitize_volume_id(""), "BLAZIUM_DVD")
	assert_eq(InterDVDProject.sanitize_volume_id("  abc  "), "ABC")
	assert_eq(InterDVDProject.language_be16("en"), (int("e".unicode_at(0)) << 8) | int("n".unicode_at(0)))
	assert_eq(InterDVDProject.language_be16(""), InterDVDProject.language_be16("en"))

func test_cell_hold_and_stream() -> void:
	var cell := InterDVDCell.new()
	assert_eq(cell.bake_hold_sec, 0.0)
	cell.bake_hold_sec = 2.5
	assert_eq(cell.bake_hold_sec, 2.5)

	var stream := InterDVDStream.new()
	stream.kind = InterDVDStream.KIND_AUDIO
	stream.source_path = "res://audio/bgm.wav"
	stream.language = "en"
	stream.code_extension = 0
	stream.enabled = true
	assert_eq(stream.kind, InterDVDStream.KIND_AUDIO)
	assert_eq(stream.source_path, "res://audio/bgm.wav")
	assert_eq(stream.language, "en")
	assert_true(stream.enabled)

	var sub := InterDVDStream.new()
	sub.kind = InterDVDStream.KIND_SUBTITLE
	sub.language = "es"
	sub.enabled = false
	cell.streams = [stream, sub]
	assert_eq(cell.streams.size(), 2)
	assert_eq(cell.streams[1].kind, InterDVDStream.KIND_SUBTITLE)
	assert_false(cell.streams[1].enabled)

func test_add_title_from_video() -> void:
	var project := InterDVDProject.new()
	var title: InterDVDPGC = project.add_title_from_video("res://video/clip.mpg")
	assert_not_null(title)
	assert_eq(project.titles.size(), 1)
	assert_eq(title.cells.size(), 1)
	assert_eq(title.cells[0].source_path, "res://video/clip.mpg")

func test_toolchain_iso_args() -> void:
	var args: PackedStringArray = InterDVDIfoWriter.toolchain_iso_args("work", "out.iso", "work/disc.interdvd.json")
	assert_true(args.has("interdvd"))
	assert_true(args.has("iso"))
	assert_true(args.has("--dir"))
	assert_true(args.has("out.iso"))
	assert_true(args.has("--meta"))
	assert_true(args.has("--write-meta"))
	assert_true(args.has("--json"))
	assert_false(args.has("-dvd-video"))
	assert_false(args.has("-u2"))
