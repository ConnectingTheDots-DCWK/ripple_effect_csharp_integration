# Packages and platforms

The traps of the native packages in `packaging/`, the engine wiring in `build/Engine.targets`, and the Android, iOS and browser targets. Root: `../CLAUDE.md`.

## Traps

- **`CopyToOutputDirectory="PreserveNewest"` keeps the wrong variant.** The
  two engines' libraries carry their archives' mtimes, a second apart, so
  after switching `RippleVariant` the older one is never copied over the
  newer. `build/Engine.targets` copies `Always`.
- **.NET's RID graph falls back from `android-*` to `linux-*`.** A native
  package that lost its Android libraries still builds an APK — with the
  glibc build inside, which a phone refuses at load. `check-android.sh`
  compares the APK's library with the package's Android one byte for byte,
  never by name.
- **A distro's SDK names its own RID** (`ubuntu.24.04-x64`), and the engine
  ships for portable ones. `build/Engine.targets` builds the RID from the OS
  and the architecture, not from `NETCoreSdkRuntimeIdentifier`.
- **NuGet appends the recursive directory to a folder `PackagePath`.** The
  runtimes are packed with `PackagePath="runtimes"`; `runtimes/%(RecursiveDir)`
  doubles every path.
- **.NET in the browser cannot link the engine.** The `wasm-tools` workload
  brings its own Emscripten (3.1.56 in .NET 10), whose `wasm-opt` rejects
  `--enable-bulk-memory-opt` in the engine's objects; the engine's floor is
  4.0. Measured, not assumed — and `docs/consuming.md` says it.
- **A tree build replaces the pinned one in `out/engine/`** and drops the
  digest marker, so the next pinned fetch unpacks the release again rather
  than trusting it.
- **iOS is static-only, and linking the `.a` is not enough.** The engine ships
  no iOS dylib, so the native package's `buildTransitive` targets link
  `libripple_effect_engine.a` into the app with a `<NativeReference>`
  (`ForceLoad`, plus the frameworks `native-static-libs.txt` names — the Python
  build wants CoreFoundation and iconv). But a force-loaded archive whose
  symbols nothing references is dead-stripped, and a dynamic P/Invoke name is
  not referenced, so every C entry point is named in `<ReferenceNativeSymbol>`
  to be kept and exported, and `NativeLibraryResolver` (net8.0 only;
  `netstandard2.1`, which Unity compiles, has no `NativeLibrary`) points the
  `ripple_effect_engine` name at the main image. Desktop keeps loading the
  dylib. `tool/check-ios.sh` builds for device and simulator and plays a
  fixture; the `IosSymbols` test holds the symbol list to Native.g.cs.
- **`RuntimeIdentifiers` (plural) that names a simulator makes a device build
  target the simulator.** The iOS SDK sets `_SdkIsSimulator` from *either*
  `RuntimeIdentifier` or `RuntimeIdentifiers` containing `simulator`, so a
  project listing both and built with `-r ios-arm64` compiles for the simulator
  while linking the device `.a`, and `ld` fails on the architecture mismatch.
  Build one runtime identifier at a time with `-r`, and do not pre-declare
  both.
- **A device build is unsigned on a free runner.** `-p:EnableCodeSigning=false`
  gets the link — which is what `check-ios.sh` proves on the device, running
  nothing, as `check-android.sh` runs nothing on a phone.
- **The .NET iOS workload needs its matching Xcode, and a hosted runner lags.**
  `dotnet workload install ios` on a given SDK band pulls the workload built for
  the current Xcode (27.0.10722 needs Xcode 27), and GitHub's macOS images are
  often a release behind (26.6 at most, late 2026), so the build fails outright
  with *requires Xcode 27.0, current is 26.6*. The `ios` job therefore gates on
  the runner's Xcode major and skips with a notice when it is too old — it is
  not red, and it runs for real the moment a runner ships the Xcode. Locally
  the workload and Xcode already agree, so `check-ios.sh` is the real check
  until then. Do not pin the workload down to the runner's Xcode to force it
  green: that diverges what CI builds from what a consumer on current tools
  gets.
