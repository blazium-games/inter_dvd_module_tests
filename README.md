# Interactive DVD module tests

Standalone Autowork + PowerShell gate for the Blazium `inter_dvd` authoring module. This repository is not the engine module.

## Requirements

- Windows
- Blazium editor built with `module_inter_dvd_enabled=yes`, `module_autowork_enabled=yes`, and `tests=yes`
- Use the editor tests console binary: `blazium.windows.editor.tests.x86_64.console.exe`

## Environment

| Variable | Used for |
|---|---|
| `BLAZIUM_EXE` | Editor / tests binary (required) |
| `TEST_PROJECT` | Optional override of this suite root |
| `VLC_EXE` | Optional playback check (`vlc` on PATH also works) |
| `FFMPEG_EXE` | Optional MPEG cell / bake check (`ffmpeg` on PATH also works) |
| `ISO_TOOL` | Optional `oscdimg` / `mkisofs` (`oscdimg`, `mkisofs`, or `genisoimage` on PATH also works) |

Scripts error with the variable name if a required tool is unset. They do not assume a sibling engine checkout.

## How to run

```powershell
$env:BLAZIUM_EXE = "blazium.windows.editor.tests.x86_64.console.exe"
& $env:BLAZIUM_EXE --headless --path . --script res://run_tests.gd
.\tools\validate_all.ps1
```

`validate_all.ps1` runs C++ doctest, Autowork, then folder/zip disc export. ISO is attempted only when `ISO_TOOL` is set or `oscdimg` / `mkisofs` is on PATH; otherwise it is skipped with a warning.

## Coverage

- **C++ doctest** (`--test-case=*[InterDVD]*`): IFO/VOB byte layout, command encode, writer internals.
- **Autowork**: class registration, `blazium/inter_dvd` settings, `InterDVDProject` / `InterDVDStream` / `InterDVDExportProgress`, Interaction Machine encode, scene `resolve_command`, export preset strings including ISO (`output_kind=2`).
- **PowerShell**: `InterDVDIfoWriter.write_video_ts` disc tree, zip of VIDEO_TS / AUDIO_TS, optional VLC / ffmpeg / ISO.

## License

MIT License. See `LICENSE`.
