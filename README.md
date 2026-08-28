# Device autorun module tests

Standalone Autowork + PowerShell gate for the Blazium `device_autorun` module. This repository is not the engine module.

## Requirements

- Windows
- Blazium editor built with `module_device_autorun_enabled=yes`, `module_autowork_enabled=yes`, and `tests=yes`
- Standard Windows Desktop template (`target=template_release`), not a flavored suffix
- Use the editor tests console binary: `blazium.windows.editor.tests.x86_64.console.exe`

## Environment

| Variable | Used for |
|---|---|
| `BLAZIUM_EXE` | Editor / tests binary (required) |
| `BLAZIUM_TEMPLATE` | Standard Windows Desktop `template_release` executable (required for export) |
| `TEST_PROJECT` | Optional override of this suite root |

Scripts error with the variable name if a required tool is unset. They do not assume a sibling engine checkout. Committed export presets leave `custom_template` empty; `validate_all.ps1` injects `BLAZIUM_TEMPLATE` into a temporary copy.

## How to run

```powershell
$env:BLAZIUM_EXE = "blazium.windows.editor.tests.x86_64.console.exe"
$env:BLAZIUM_TEMPLATE = "blazium.windows.template_release.x86_64.exe"
& $env:BLAZIUM_EXE --headless --path . --script res://run_tests.gd
.\tools\validate_all.ps1
```

## Coverage

- **C++ doctest** (`--test-case=*[DeviceAutorun]*`): `AutorunInf.build()` keys and `usb_note_text()`.
- **Autowork**: class registration, empty-field omit, property get/set, `examples/main.tscn` load, export preset options including `autorun/enable=false`.
- **PowerShell**: Windows Desktop export writes `autorun.inf` (open defaults to the exe name, icon, action, shell verbs) and `START.txt`; ZIP includes both at archive root; `autorun/enable=false` writes neither file.

## License

MIT License. See `LICENSE`.
