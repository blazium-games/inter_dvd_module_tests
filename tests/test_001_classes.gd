extends AutoworkTest

const CLASSES := [
	"InterDVDInstruction",
	"InterDVDMachine",
	"InterDVDProject",
	"InterDVDPGC",
	"InterDVDMenu",
	"InterDVDButton",
	"InterDVDCell",
	"InterDVDStream",
	"InterDVDExportProgress",
	"InterDVDIfoWriter",
	"InterDVDSceneBaker",
	"EditorExportPlatformWindowsInterDVD",
]

const SETTING_KEYS := [
	"blazium/inter_dvd/project",
	"blazium/inter_dvd/default_region_mask",
	"blazium/inter_dvd/default_parental_level",
	"blazium/inter_dvd/cache_path",
	"blazium/inter_dvd/ac3_bitrate_k",
	"blazium/inter_dvd/ac3_channels",
	"blazium/inter_dvd/gop_size",
	"blazium/inter_dvd/title_safe_bottom",
	"blazium/inter_dvd/pip_blackdetect_sec",
	"blazium/inter_dvd/pip_blackdetect_pix_th",
	"blazium/inter_dvd/bake_warmup_frames",
]

func test_runtime_classes_exist() -> void:
	assert_true(ClassDB.class_exists("Autowork"))
	for name in CLASSES:
		assert_true(ClassDB.class_exists(name), "Missing class %s" % name)

func test_inter_dvd_project_settings_exist() -> void:
	for key in SETTING_KEYS:
		assert_true(ProjectSettings.has_setting(key), "Missing %s" % key)

func test_export_presets_include_iso() -> void:
	var cfg := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_true(cfg.contains("Windows Interactive DVD Folder"))
	assert_true(cfg.contains("Windows Interactive DVD Zip"))
	assert_true(cfg.contains("Windows Interactive DVD ISO"))
	assert_true(cfg.contains("inter_dvd/output_kind=2"))
