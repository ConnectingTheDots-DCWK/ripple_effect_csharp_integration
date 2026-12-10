# The bindings

The decisions behind the C# layer in `src/RippleFx.Engine/` and its generated interop. Root: `../CLAUDE.md`.

## The decisions

- **The interop is generated, and checked against its header twice.**
  ClangSharp writes `Native.g.cs` from the pinned archive's `ripple.h`; CI
  regenerates it and fails on any difference, and the layout test holds
  every struct's size and offsets to what clang made of the same header, on
  every platform CI runs. C names are kept, so a line is found by grepping
  the header. `bool` fields are `byte`, and an optional is a `present` byte
  and a value.
- **Blittable only, and nothing calls back.** The ABI has no function
  pointers, so every `DllImport` takes pointers and blittable structs: no
  marshalling stub, which is what lets NativeAOT and IL2CPP take it as it
  is. Strings go in as UTF-8 written into `Scratch`, unmanaged memory freed
  when the call is over; nothing is pinned.
- **The layer copies out of every batch**, as `ripple.hpp` does: an `Effect`
  is a record of managed strings, and the engine's batch is freed before a
  verb returns. `RippleEngine.Outstanding` is zero whenever no call is in
  flight, and a test holds it there.
- **C# 9 and `netstandard2.1`**, because that is what Unity compiles and
  loads. No `readonly record struct`, `required`, file-scoped namespaces or
  generic math in `src/`; records with `init` need the `IsExternalInit`
  polyfill in `Internal/`. The tool and the tests are net8.0.
- **A disposed handle throws `ObjectDisposedException`.** `SafeHandle`
  still answers its old pointer after `Dispose`, so each handle's `Raw`
  checks `IsClosed` before the engine sees it; a forgotten `Dispose` is the
  finalizer's. A session made from a campaign outlives it, as in the engine.
- **Exceptions, typed by the engine's code.** One `RippleException` per kind
  of failure, the engine's `RippleError` copied into `Failure`. The C++
  layer's no-exceptions mode has no C# counterpart worth its weight.
- **Interfaces for the speaker**, not base classes as in C++, so a
  `MonoBehaviour` or a Godot `Node` can be one. `Resolves` is required: an
  interface default is one more thing for IL2CPP to get right.
- **Verbs read as what the reader did.** `Choose(index)` and `Leave()` rather
  than C++'s `choose(std::optional)`; `Answer(null)` is leaving a form.
- **The effects are nested** — `Effect.Show`, `Effect.Trace` — so a host that
  also says `using System.Diagnostics;` has no `Trace` to collide with.
- **Two engine packages, one managed one.** The managed package names no
  engine, so a consumer picks the variant by which engine package it adds,
  and the `buildTransitive` targets refuse both. A project with neither
  builds, and `EnsureLoaded` throws `EngineNotFoundException` naming them.
- **The driver and the player own no clock and no thread**, as in C++: a
  `Func<ulong>` of milliseconds, `Clocks.Steady()` unless a test passes a
  number.
- **The player runs a countdown; the session never does.** A countdown is
  two waits on the host's clock (`campaign-host-api.md` §4b), so `Player`
  keeps them beside the hold: measured from when the begin was due rather
  than from when `Update` came round, kept across `SetLocale` — the same
  visit — and dropped by any verb that moves the story. A verb that answers
  an empty batch moved nothing, and one the engine refused left the story
  where it was, so both keep the hold and the countdown: a permit after the
  story has begun is the case that hangs a story otherwise, since nothing
  would set the hold again.
  `PlayerHandlers.Countdowns = false` runs none, which is the conformance
  driver's setting (a fixture's moves say when) and a reader's who asked for
  no time limits.
- **What a story reads of the world is pushed, and the wall clock is a
  handler.** `PlayerHandlers.Now` is a `Func<Moment?>` the player hands to
  `SetNow` before every verb; the millisecond clock above stays the one that
  times holds and countdowns, because a story's *now* is the reader's wall
  clock and a timer's is monotonic. A permission kind is `PermissionKind`
  over the C ABI's `uint32_t`, open for appending: a kind this binding does
  not name arrives as its number. Its members are the generated
  `RipplePermissionKind`'s, so the numbers come from the header rather than
  being spelled here; a swap fails `Senses` and every fixture that permits.
- **New fields arrive as `init` properties** where a positional record
  already had a constructor — `PromptField`'s `Label`, `Placeholder`,
  `Optional` and `Options` — so a 1.5 caller's `new PromptField(name, type,
  default)` still compiles. `Effect.Notice` and `Effect.Permit` are flat, as
  `Ended` and `Failed` are: a nested `Notice` record could not hold a
  property named `Notice`.
