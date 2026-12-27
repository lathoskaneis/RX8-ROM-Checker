# RX8 ROM Checker

Offline, read-only identification of ROM files. Drag in a file or choose one
to see its size, strategy ID, calibration ID and SHA-256. It does not connect
to an ECU, check or fix checksums, establish compatibility, or determine
whether a ROM is safe to flash.

## Run

The local `Apps/` folder contains standalone builds:

- Windows x64: `Apps/Windows/RX-8 ROM Checker.exe`
- Linux x64: `Apps/Linux/RX-8 ROM Checker` (make executable if necessary)
- macOS Intel: `Apps/macOS Intel/RX-8 ROM Checker.app`
- macOS Apple Silicon: `Apps/macOS Apple Silicon/RX-8 ROM Checker.app`
- macOS original Swift version: `Apps/macOS Swift/RX-8 ROM Checker.app`

The Windows and Linux builds and interactive drag-and-drop have not been
verified on those platforms. The apps are local build outputs and are not
tracked in Git.

## Build

The cross-platform Avalonia source is in `CrossPlatform/`. With the .NET 8 SDK:

```sh
dotnet publish CrossPlatform/Rx8.RomChecker.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -o out
```

Replace `win-x64` with `linux-x64`, `osx-x64` or `osx-arm64`. macOS
publishing produces an executable, not an app bundle. The published Windows
or Linux executable can be renamed to `RX-8 ROM Checker.exe` or
`RX-8 ROM Checker`, respectively.

The original AppKit source is in `MacOS-Swift/`. On macOS,
`bash MacOS-Swift/build.sh` builds its app in `Apps/macOS Swift/` and refuses
to overwrite an existing app.

## Test

Build the cross-platform project in Release, then run
`python3 CrossPlatform/test_rom_checker.py`. The Swift app tests run with
`python3 MacOS-Swift/test_rom_checker.py`. To include the real-ROM tests, set
`RX8_ROM_SAMPLES` to the path of the original project's `allfilesbuck` folder.
ROM files are not included in this repository.
