# Trail for macOS

Trail is a launcher and four independent native Swift apps. Start one utility, close the launcher and keep working. Each utility has its own controls, permission status and optional local MCP server.

| App | Purpose | First step |
| --- | --- | --- |
| Trail | Open the other apps and see which are running | Keep all five bundles together |
| AppTrail | Review installed apps, last use and associated files | Choose **Review Files** |
| [WindowTrail](docs/WindowTrail.md) | Arrange and restore focused windows | Allow Accessibility and switch on window control |
| [ClipTrail](docs/ClipTrail.md) | Search and pin recent plain text | Choose **Start Recording** when ready |
| [BarTrail](docs/BarTrail.md) | Hide a section of the menu bar and arrange app shortcuts | Create a group or Command-drag the divider |

## Install with Homebrew

This repository is a Homebrew tap. Review the [formula](Formula/trail-suite.rb) and install the five apps together from the pinned release.

```sh
brew tap benschreiberca/apptrail https://github.com/benschreiberca/AppTrail.git
brew trust --formula benschreiberca/apptrail/trail-suite
brew install --formula benschreiberca/apptrail/trail-suite
trail-suite
```

See [installation and updates](docs/Installation.md) for Finder integration, MCP paths, alternate package builds and removal. The Homebrew build uses the local Apple toolchain. A separate unsigned macOS installer can be built with `./package-suite.sh`.

## Build the complete suite

Use macOS 14 or newer with current Apple command line developer tools and Python 3 for tests. The scripts build for the current CPU and sign locally. There are no package downloads.

```sh
./build-suite.sh
./test.sh
./test-agent.sh
./test-suite.sh
open ".build/Trail Suite/Trail.app"
```

Copy the entire **Trail Suite** folder to a stable location before granting permissions or connecting clients. Each app also works when launched directly. The parent checks the sibling bundle, ID and signature before launch. Local ad hoc signatures allow integrity checks but do not establish publisher identity. A rebuild may require reauthorization. If another AppTrail is already running, finish any pending undo there before quitting it and starting the suite copy.

The first release covers core workflows. WindowTrail supports 13 layouts and per-window undo. ClipTrail keeps text only in memory, including pins, and starts paused. BarTrail uses a movable divider plus menus of app shortcuts. Other apps retain control of their original icons. The divider depends on available space and macOS behavior. Check the individual guides before retiring any existing utility.

**Agents are off by default.** Register only the apps you want to control. [MCP setup and privacy](docs/SuiteAgents.md) covers 30 tools including all nine BarTrail controls. Neither the launcher nor any agent grants system permissions. No account, background login item, network service or telemetry is required.

## AppTrail standalone

A native Mac launcher and uninstaller built with Swift and SwiftUI. See when apps were last used, review associated files and move selected items to Trash. Optional local MCP tools let a compatible client prepare a review.

### Build AppTrail only

Requires macOS 14 or later, Apple’s command line developer tools with a recent Swift compiler, and Python 3 for the optional protocol smoke test. No package downloads are needed. The build is ad hoc signed for local use.

```sh
./test.sh
./test-agent.sh
./build.sh
open .build/AppTrail.app
```

Copy the app to a stable location before granting any optional permissions. Local rebuilds can require reauthorization. Tests use disposable fixture files and exercise real macOS Trash and restore operations. No existing application is removed.

### Use AppTrail

- **Launcher** lists eligible installed apps. Filter for running apps or sort by last use. Dates come from Spotlight, can be stale and may be unavailable. Running state is separate. **Open** launches the app. **Review Files** scans it. You can also drag in an app or choose one elsewhere.
- **Review** groups app data, containers, preferences, caches, logs and related items. The magnifying glass reveals the path in Finder. Sizes are logical bytes. A dash means unavailable and ≥ indicates a partial sum. Results appear before size calculations or the background Spotlight search finish.
- **Select All** includes unlocked rows. **Deselect All** clears the entire selection. Use **All** and **None** for one category. **Reset** restores the defaults. Uncheck the application to keep it. Shared app data requires a separate opt-in for each scan. System services, hidden home data and extra Spotlight hits are Finder-only.
- **Move to Trash…** asks for confirmation. Quit the target first. Support folders and containers may include projects, sign-ins or mail. Inspect them and keep backups. AppTrail rechecks the selection. If moving a selected app fails, it stops before moving its other files.
- **Undo Last Removal** attempts to restore the latest batch before another removal or quitting. It skips occupied paths and changed items. Check partial results in Finder. AppTrail never empties Trash.

### AppTrail permissions and limitations

The bottom strip stays visible across views. Full Disk Access is estimated using four protected Library directories. On means at least two checks succeeded and none were denied. Off means all conclusive checks were denied. Mixed results show Limited. Inconclusive results show Unknown. System Settings is authoritative. **Turn Off…** requests confirmation before resetting only this app’s Full Disk Access grant. This can interrupt the session and lose pending undo.

The scanner checks known Library, configuration and temporary locations, embedded helpers, service metadata, app groups and selected legacy identifiers. It cannot establish exclusive ownership or find every possible leftover. Spotlight coverage varies. Apple apps, nested apps as targets, symbolic links and the running uninstaller are excluded. Use a developer-supplied uninstaller for VPNs, drivers, extensions and complex system services.

## Project

- [Shared UI and suite roadmap](docs/Design.md)
- [MCP setup, supported tools and privacy model](docs/Agents.md)
- [Performance measurement](docs/Performance.md)
- [MIT license](LICENSE)

Agent access is optional and off at launch. Any process under your user account can use the enabled local interface. Results may be sent to a provider by your chosen client. No personal app inventory, credentials or scan results are part of this repository.
