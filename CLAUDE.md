# ripple_effect_csharp_integration

The C# bindings of the Ripple Effect engine: P/Invoke over the engine's C ABI,
generated from its header, and a C# layer over it, published to nuget.org
with the engine itself in two native packages. **The engine is not built
here.** It is released from the private `ripple_effect` repository as
`engine-v<version>` in the public `ripple_engine_releases`, and this
repository pins one (`engine.json`). Why the C ABI is shaped as it is lives
in that repository, as ADR *the-engine-speaks-c* and
*docs/internals/integrating-a-host.md* §11; neither is repeated here.

The C/C++
binding (`ripple_effect_c_cpp_integration`) is the sibling this one follows,
and a Unity package will be built on this one.

| | |
| --- | --- |
| `src/RippleFx.Engine/` | The bindings, `netstandard2.1;net8.0`, C# 9: `Campaign`, `Session`, `Effect`, `Value`, the records, the exceptions, `Mixer`, `ISpeaker`/`IVoice`, `SoundscapeDriver`, `Player`. `Internal/` reads the engine's structs into records (`From`) and lays arguments out for it (`Scratch`, `Arena`). |
| `src/RippleFx.Engine/Interop/Native.g.cs` | **Generated**: the header as P/Invoke, by ClangSharp, C names kept. Never edited; `tool/generate.sh` rewrites it. |
| `packaging/` | `RippleFx.Engine.Native` and `.NoPython` — one project, `RippleVariant` picking the package — and the `buildTransitive` guard against referencing both. |
| `tool/Engine/` | Fetches and verifies the pinned engine (`fetch`), or lays every target out for the native packages (`stage`); builds `RIPPLE_ENGINE_TREE` with cargo. The twin of the C/C++ binding's `RippleEngine.cmake`. |
| `build/Engine.targets` | The engine for a project here that runs it: fetched before the build, the library copied beside the program. Imported when a project sets `RippleNeedsEngine`. |
| `engine.json`, `engine-signing.pub`, `tool/pin-engine.sh` | The pin and its trust anchor, the same files as the C/C++ binding's. |
| `tool/generate.sh` | The interop and `tests/RippleFx.Engine.Tests/layout.json`, from the pinned header. |
| `tool/check-packages.sh`, `tool/check-android.sh`, `tool/check-ios.sh` | The packages as a consumer meets them, from a local feed: a console, an Android APK, and an iOS app (device and simulator, the static engine linked in). |
| `tests/RippleFx.Engine.Tests/` | NUnit: conformance through `Session` and `Player`, the driver, a countdown on the player's clock, what a story reads of the world, values, the layout. |
| `examples/ConsolePlayer/` | A terminal player over any bundle folder. |
| `docs/speaker.md`, `docs/consuming.md` | The speaker contract, and how a project takes the packages. |
| `tool/check.sh` | The one definition of green: the hooks, CI's check legs and a person run it. |

Read before working there:
- `src/CLAUDE.md` (mandatory for the bindings): the decisions behind the layer and the interop.
- `tests/CLAUDE.md` (mandatory before calling a change done): what to run, and what the suite proves.
- `packaging/CLAUDE.md` (mandatory for packages, `build/` and platforms): the traps of NuGet, Android and iOS.
- `.github/CLAUDE.md` (maintainers): publishing and cutting a release.

## Environment

The .NET 10 SDK (`global.json`), with the .NET 8 runtime for the tests. On
the maintainer's Linux machine it is user-local, under `~/.dotnet` from
`dotnet-install.sh`, and not on the system `PATH`: `export
DOTNET_ROOT=~/.dotnet PATH=~/.dotnet:$PATH`. `tool/generate.sh` also needs
`clang` and `python3`; `check-android.sh` the `android` workload, an Android
SDK (`ANDROID_HOME`) and a JDK. `cargo`, only with `RIPPLE_ENGINE_TREE`.

Each of those keeps its own pin: the SDK is `global.json`'s, which CI's
`setup-dotnet` reads too, and ClangSharp is `.config/dotnet-tools.json`'s.
What has no such home — TruffleHog, pre-commit, jq, and the Python they and
`generate.sh` run on — is pinned in `mise.toml`; `mise install` puts it on a
machine, `ctd-doctor` checks those pins, and `mise run doctor`
(`tool/doctor.sh`) checks the rest, SDK and workloads included, and says how
to fix what is missing.

A commit pays for the secret scan (TruffleHog; a clone needs the binary),
codespell and a whitespace check; a push (`tool/pre_push.json`) for
`dotnet format` with the analyzers and the suite in both variants.
