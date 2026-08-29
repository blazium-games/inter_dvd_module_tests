extends AutoworkTest

func test_project_meta_and_extras_fields() -> void:
	var project := InterDVDProject.new()
	project.extras = PackedStringArray(["res://extras/README.txt:README.TXT"])
	project.extras_dir = "res://extras"
	project.copyright = "Copyright test"
	project.license = "MIT"
	project.readme = "Readme text"
	project.credits = "Credits text"
	project.autorun_label = "InterDVD Tests"
	project.autorun_open = "README.TXT"
	project.publisher = "Blazium"
	project.author = "QA"
	project.studio = "Blazium Games"
	project.website = "https://blazium.app"
	project.version = "1.0"
	assert_eq(project.extras.size(), 1)
	assert_eq(project.extras[0], "res://extras/README.txt:README.TXT")
	assert_eq(project.extras_dir, "res://extras")
	assert_eq(project.copyright, "Copyright test")
	assert_eq(project.license, "MIT")
	assert_eq(project.publisher, "Blazium")
	assert_eq(project.author, "QA")
	assert_eq(project.studio, "Blazium Games")
	assert_eq(project.website, "https://blazium.app")
	assert_eq(project.version, "1.0")
	assert_eq(project.autorun_label, "InterDVD Tests")

func test_split_extra_spec() -> void:
	var win: PackedStringArray = InterDVDProject.split_extra_spec("C:\\shots:SCREENSHOTS")
	assert_eq(win[0], "C:\\shots")
	assert_eq(win[1], "SCREENSHOTS")
	var bare: PackedStringArray = InterDVDProject.split_extra_spec("note.txt")
	assert_eq(bare[0], "note.txt")
	assert_eq(bare[1], "")

func test_write_disc_meta_schema() -> void:
	var project := InterDVDProject.new()
	project.volume_id = "My Disc!"
	project.disc_title = "Hello Disc"
	project.publisher = "Studio"
	project.extras = PackedStringArray(["res://extras/README.txt:README.TXT"])
	var dest := ProjectSettings.globalize_path("res://tmp/disc.interdvd.json")
	DirAccess.make_dir_recursive_absolute(dest.get_base_dir())
	assert_eq(InterDVDIfoWriter.write_disc_meta(dest, project), OK)
	var f := FileAccess.open(dest, FileAccess.READ)
	assert_not_null(f)
	var text := f.get_as_text()
	assert_true(text.contains("blazium.interdvd.meta/v1"))
	assert_true(text.contains("MY_DISC"))
	assert_true(text.contains("Hello Disc"))
	assert_true(text.contains("README.TXT"))
