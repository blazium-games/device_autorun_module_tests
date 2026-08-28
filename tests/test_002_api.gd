extends AutoworkTest

func test_empty_fields_omitted() -> void:
	var inf := AutorunInf.new()
	var text := inf.build()
	assert_true(text.contains("[autorun]"))
	assert_false(text.contains("open="))
	assert_false(text.contains("icon="))
	assert_false(text.contains("action="))
	assert_false(text.contains("label="))
	assert_false(text.contains("shell="))

func test_property_roundtrip() -> void:
	var inf := AutorunInf.new()
	inf.icon = "Game.exe,0"
	inf.open = "Game.exe"
	inf.action = "Play"
	inf.shell = "open"
	inf.shell_verbs = { "open": "Game.exe" }
	assert_eq(inf.icon, "Game.exe,0")
	assert_eq(inf.open, "Game.exe")
	assert_eq(inf.action, "Play")
	assert_eq(inf.shell, "open")
	assert_eq(str(inf.shell_verbs.get("open", "")), "Game.exe")
	var text := inf.build()
	assert_true(text.contains("icon=Game.exe,0"))
	assert_true(text.contains("shell\\open\\command=Game.exe"))

func test_example_scene_loads() -> void:
	assert_true(ResourceLoader.exists("res://examples/main.tscn"), "Missing res://examples/main.tscn")
	var packed: PackedScene = load("res://examples/main.tscn")
	assert_not_null(packed, "Failed to load res://examples/main.tscn")
	var inst := packed.instantiate()
	assert_not_null(inst, "Failed to instantiate res://examples/main.tscn")
	inst.free()

func test_export_presets_cover_autorun_options() -> void:
	assert_true(FileAccess.file_exists("res://export_presets.cfg"), "Missing export_presets.cfg")
	var text := FileAccess.get_file_as_string("res://export_presets.cfg")
	assert_true(text.contains("name=\"Windows Desktop\""), "Missing Windows Desktop preset")
	assert_true(text.contains("name=\"Windows Desktop Zip\""), "Missing Windows Desktop Zip preset")
	assert_true(text.contains("name=\"Windows Desktop No Autorun\""), "Missing enable=false preset")
	assert_true(text.contains("autorun/enable=true"))
	assert_true(text.contains("autorun/enable=false"))
	assert_true(text.contains("autorun/icon="))
	assert_true(text.contains("autorun/action="))
	assert_true(text.contains("autorun/shell="))
	assert_true(text.contains("autorun/shell_verbs="))
	assert_true(text.contains("autorun/write_usb_note=true"))
	assert_true(text.contains("autorun/write_usb_note=false"))
	assert_false(text.contains("../" + "blazium"), "Export presets must not hardcode a sibling engine path")
