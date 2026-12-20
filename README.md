# Interactive DVD module tests

<p align="center"><img src=".github/readme/card.png" width="100%" alt="Interactive DVD module tests for Blazium Engine"></p>

**Interactive DVD:** Authors menus, chapters and buttons and exports a playable interactive DVD image.

Main classes: `InterDVDDisc`, `InterDVDMenu`, `InterDVDButton`, `InterDVDMachine`.

## Watch it run

<a href="https://github.com/blazium-games/blazium-assets/blob/main/Marketing/Videos/modules/module-inter-dvd-walkthrough.mp4"><img src=".github/readme/results.png" width="100%" alt="The Interactive DVD tests running on Blazium 0.9.83"></a>

Recorded on 2026-12-19 with the released Blazium 0.9.83 editor for Windows (Godot 4.8 line): **24 tests, 203 checks, none failing.** [Watch the walkthrough](https://github.com/blazium-games/blazium-assets/blob/main/Marketing/Videos/modules/module-inter-dvd-walkthrough.mp4) (28 s). It shows the test files, the code of one test and the real run, with nothing typed by hand.

Run the same tests yourself from this folder. The [Blazium CLI](https://blazium.app/download/cli) downloads the exact editor version and gives you its path, so you test on the same build as the recording:

```bash
blazium-cli install 0.9.83
"$(blazium-cli editors path 0.9.83)" --headless --path . -s run_tests.gd
```

In PowerShell:

```powershell
blazium-cli install 0.9.83
& (blazium-cli editors path 0.9.83) --headless --path . -s run_tests.gd
```

To try another build, install it by version number (`blazium-cli install <version>`) and pass that number to `editors path`. `blazium-cli editors` lists what you have installed.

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
