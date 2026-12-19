# Performance

Run `./benchmark.sh` for three read-only passes over installed third-party apps or supply bundle identifiers as arguments. The command prints aggregate sample counts and timings. It does not output app names or paths. Compare the same machine, permissions, app set and release optimization settings. For a meaningful comparison also verify matched paths, protection states and selection defaults with `./test.sh`.

This measures the primary association scan only. It excludes application discovery, last-used metadata, Spotlight’s separate search, background sizing and UI rendering. It is not an end-to-end uninstall benchmark.

The scanner compares names before constructing file URLs. It checks matched paths again before Trash. The launcher reads Spotlight usage metadata off the main thread. Size estimates use two workers, a per-tree time budget, cancellation and batched updates. The icon cache is bounded. An enabled MCP bridge waits on a local socket, with no HTTP listener.

Profile launch, scrolling, switching reviews, idle energy and memory with Instruments before adding resident services. Measure any proposed native library against the same fixture suite. Introduce a second language only when a measured bottleneck justifies the build and interoperability costs.
