extends AutoworkTest

func test_autorun_class_exists() -> void:
	assert_true(ClassDB.class_exists("AutorunInf"), "Build Blazium with the device_autorun module enabled")
	assert_true(ClassDB.class_exists("EditorExportDeviceAutorun"))
	assert_true(ClassDB.class_exists("Autowork"))

func test_build_autorun_inf() -> void:
	var inf := AutorunInf.new()
	inf.open = "MyGame.exe"
	inf.icon = "MyGame.exe,0"
	inf.action = "Start My Game"
	inf.label = "My Game"
	inf.shell = "play"
	inf.shell_verbs = { "play": "MyGame.exe" }
	var text := inf.build()
	assert_true(text.contains("[autorun]"))
	assert_true(text.contains("open=MyGame.exe"))
	assert_true(text.contains("icon=MyGame.exe,0"))
	assert_true(text.contains("action=Start My Game"))
	assert_true(text.contains("label=My Game"))
	assert_true(text.contains("shell=play"))
	assert_true(text.contains("shell\\play\\command=MyGame.exe"))

func test_usb_note_text() -> void:
	var note := AutorunInf.usb_note_text()
	assert_true(note.contains("Windows 7"))
	assert_true(note.contains("OPEN="))
	assert_true(note.contains("LABEL="))
