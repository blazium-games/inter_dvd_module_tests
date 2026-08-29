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
	var err := InterDVDIfoWriter.write_video_ts(dest, project, true)
	if err != OK:
		quit(1)
		return
	var meta := dest.path_join("disc.interdvd.json")
	if not FileAccess.file_exists(meta):
		err = InterDVDIfoWriter.write_disc_meta(meta, project)
		if err != OK:
			quit(1)
			return
	if OS.get_environment("INTER_DVD_ISO").is_empty():
		quit(0)
		return
	var iso := OS.get_environment("INTER_DVD_ISO")
	var args := InterDVDIfoWriter.toolchain_iso_args(dest, iso, meta)
	print("toolchain iso args: ", args)
	quit(0)
