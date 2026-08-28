extends AutoworkTest

var _calls: Array = []

func _on_progress(step: int, total: int, label: String, line: String) -> void:
	_calls.append({"step": step, "total": total, "label": label, "line": line})

func test_format_clock() -> void:
	assert_eq(InterDVDExportProgress.format_clock(0), "00:00")
	assert_eq(InterDVDExportProgress.format_clock(90 * 1000000), "01:30")
	assert_eq(InterDVDExportProgress.format_clock(3661 * 1000000), "01:01:01")

func test_begin_report_and_notify() -> void:
	_calls.clear()
	var progress := InterDVDExportProgress.new()
	progress.notify = Callable(self, "_on_progress")
	progress.begin(3)
	assert_eq(progress.get_total(), 3)
	assert_eq(progress.get_step(), 0)
	progress.report("Loading project")
	progress.report("Muxing title")
	assert_eq(progress.get_step(), 2)
	assert_eq(progress.get_label(), "Muxing title")
	assert_eq(_calls.size(), 2)
	assert_eq(_calls[0].step, 1)
	assert_eq(_calls[0].total, 3)
	assert_eq(_calls[0].label, "Loading project")
	assert_true(progress.format_line().contains("[2/3]"))
	assert_true(progress.format_line().contains("Muxing title"))
