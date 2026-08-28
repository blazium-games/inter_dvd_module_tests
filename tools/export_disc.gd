extends SceneTree

func _initialize() -> void:
	var project: InterDVDProject = load("res://examples/inter_dvd_project.tres")
	if project == null:
		push_error("Missing res://examples/inter_dvd_project.tres")
		quit(1)
		return
	var dest := OS.get_environment("INTER_DVD_EXPORT_DIR")
	if dest.is_empty():
		dest = ProjectSettings.globalize_path("res://export/disc")
	DirAccess.make_dir_recursive_absolute(dest)
	var ffmpeg := OS.get_environment("FFMPEG_EXE")
	var err := InterDVDIfoWriter.write_video_ts(dest, project, true, ffmpeg, true)
	quit(0 if err == OK else 1)
