# AppTrail

A native Mac launcher and uninstaller built with Swift and SwiftUI. See when apps were last used, review associated files and move selected items to Trash. Optional local MCP tools let a compatible client prepare a review.

## Build on macOS

Requires macOS 14 or later, Apple’s command line developer tools with a recent Swift compiler, and Python 3 for the optional protocol smoke test. No package downloads are needed. The build is ad hoc signed for local use.

```sh
./test.sh
./test-agent.sh
./build.sh
open .build/AppTrail.app
```

Copy the app to a stable location before granting any optional permissions. Local rebuilds can require reauthorization. Tests use disposable fixture files and exercise real macOS Trash and restore operations. No existing application is removed.

## Use

- **Launcher** lists eligible installed apps. Filter for running apps or sort by last use. Dates come from Spotlight, can be stale and may be unavailable. Running state is separate. **Open** launches the app. **Review Files** scans it. You can also drag in an app or choose one elsewhere.
- **Review** groups app data, containers, preferences, caches, logs and related items. The magnifying glass reveals the path in Finder. Sizes are logical bytes. A dash means unavailable and ≥ indicates a partial sum. Results appear before size calculations or the background Spotlight search finish.
- **Select All** includes unlocked rows. **Deselect All** clears the entire selection. Use **All** and **None** for one category. **Reset** restores the defaults. Uncheck the application to keep it. Shared app data requires a separate opt-in for each scan. System services, hidden home data and extra Spotlight hits are Finder-only.
- **Move to Trash…** asks for confirmation. Quit the target first. Support folders and containers may include projects, sign-ins or mail. Inspect them and keep backups. AppTrail rechecks the selection. If moving a selected app fails, it stops before moving its other files.
- **Undo Last Removal** attempts to restore the latest batch before another removal or quitting. It skips occupied paths and changed items. Check partial results in Finder. AppTrail never empties Trash.

## Permissions and limitations

The bottom strip stays visible across views. Full Disk Access is estimated using four protected Library directories. On means at least two checks succeeded and none were denied. Off means all conclusive checks were denied. Mixed results show Limited. Inconclusive results show Unknown. System Settings is authoritative. **Turn Off…** requests confirmation before resetting only this app’s Full Disk Access grant. This can interrupt the session and lose pending undo.

The scanner checks known Library, configuration and temporary locations, embedded helpers, service metadata, app groups and selected legacy identifiers. It cannot establish exclusive ownership or find every possible leftover. Spotlight coverage varies. Apple apps, nested apps as targets, symbolic links and the running uninstaller are excluded. Use a developer-supplied uninstaller for VPNs, drivers, extensions and complex system services.

## Project

- [Shared UI and suite roadmap](docs/Design.md)
- [MCP setup, supported tools and privacy model](docs/Agents.md)
- [Performance measurement](docs/Performance.md)
- [MIT license](LICENSE)

Agent access is optional and off at launch. Any process under your user account can use the enabled local interface. Results may be sent to a provider by your chosen client. No personal app inventory, credentials or scan results are part of this repository.
