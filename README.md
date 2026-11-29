# Argus

Argus is a native macOS menu bar monitor. It refreshes system uptime and
one-minute load every second. Open **Metric Details** from the Argus menu to
see uptime and the one-, five-, and fifteen-minute load averages.

Open **Settings…** from the same menu to enable metrics, move them up or down,
and switch between **Name and value** and **Value only**. Argus saves changes
immediately and restores them on the next launch. With every metric disabled,
a gauge icon keeps the menu available.

## Build and launch

Use macOS 13 or later with the Swift 5.9 or later toolchain. The project has no
third-party dependencies.

```sh
./scripts/build-app
open -n .build/Argus.app
```

The build script creates an ad hoc signed app bundle for local use.

## Package a versioned build

Run `./scripts/package-app VERSION` on the target Mac with the approved
three-component version number. It sets the app's short version before signing
and produces `.build/Argus-VERSION-ARCH.zip` containing `Argus.app`. The script
prints the archive's SHA-256. The app is ad hoc signed and has no notarization.

Packaging runs on explicit invocation. After an authorized upload, download the
published archive and verify its SHA-256 before handing off the version, download
URL, and verified checksum for the separately maintained Homebrew cask.

## Verify

```sh
swift test
./scripts/smoke-app
```

The unit tests cover metric selection, ordering, presentation persistence and
invalid stored preferences. Run the smoke check from a macOS graphical session.
It launches the debug executable twice with a temporary preferences domain, uses
the native menu actions to open both windows and quit, and exercises the settings
controls. It checks for live menu bar updates and confirms that the second
process restores the first process’s settings.
