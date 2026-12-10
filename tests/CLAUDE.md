# Verifying a change

What to run before a change is done, and what the suite in `tests/` proves. Root: `../CLAUDE.md`.

```sh
dotnet build src/RippleFx.Engine -c Release                 # both frameworks
dotnet test                                                 # python
dotnet test -p:RippleVariant=no-python
RIPPLE_ENGINE_TREE=<a ripple_effect checkout> dotnet test   # an unreleased engine
dotnet format RippleFx.sln --verify-no-changes --exclude src/RippleFx.Engine/Interop/
# the packages, as CI's `packages` job makes and checks them:
for v in python no-python; do
  dotnet run --project tool/Engine -c Release -- stage --variant $v --out out/stage/$v
  dotnet pack packaging/RippleFx.Engine.Native -c Release -p:RippleVariant=$v -o out/packages
done
dotnet pack src/RippleFx.Engine -c Release -o out/packages
bash tool/check-packages.sh out/packages out/engine/conformance/fixtures/the-choir/bundle
bash tool/check-android.sh out/packages python
# an iOS app, device and simulator, from a local feed (needs Xcode and its
# simulators; plays the fixture on a booted simulator when one can be had):
bash tool/check-ios.sh out/packages out/engine/conformance/fixtures/the-choir/bundle python
bash tool/check-ios.sh out/packages out/engine/conformance/fixtures/the-choir/bundle no-python
```

The suite plays every conformance fixture of the pinned release through
`Session` and through `Player`, in the configured variant: 33 with Python,
27 without, skipping 6 — counts asserted, and the engine asked, not the
configuration. The driver does what the engine's own reference driver
(*ripple-runtime/src/conformance/runner.rs*) does with what `FORMAT.md` has
not caught up with yet: the input's `now`, `permit` and `standIns`, told
before `Start` and again after a resume; the `countdown`, `expire` and
`permit` moves; a passage's `timer`, and the `permit` and `notice` events.

It checks nothing the engine handed out is left over, holds the driver to
the scheduler on a recording speaker and a numeric clock, runs a countdown on
the player's clock (`Countdowns`), carries a whole position fix, a
stand-in, the refusals and a form's labels in two languages (`Senses`),
compares .NET's layout of all 75 structs with clang's, holds a disposed
handle to refusing a call, and holds the iOS native-symbol list to the
P/Invokes of Native.g.cs (`IosSymbols`). Ninety-nine tests in all.

**A test
has to be able to fail**, and each of these was seen red: a passage's title
written into its text (every fixture, both hosts); a field's `optional`
dropped (the-chosen, both hosts); the driver's latency offset removed (the
late-voice test); a countdown measured from `Update` rather than from when
it was due, not kept across `SetLocale`, dropped by a permit once the
story has begun, by a refused `Choose` or by a language change on a hold,
and begun with `Countdowns` off (`Countdowns`); a fix's latitude
and longitude swapped, and the player's `Now` never handed over (`Senses`);
two fields of a struct swapped (the layout test, naming
`offsetof(RippleEntry, id)`); the disposed guard removed from `Session`; a
symbol dropped from the iOS list (`IosSymbols`); the Android libraries left
out of a package (`check-android.sh`), and the iOS ones left out
(`check-ios.sh`, where the device link fails naming the missing archive).

## Traps

- **A mutation inside a struct's padding proves nothing.** Widening a byte
  that sits before eight-aligned padding changes no offset and no size, and
  the layout test rightly passes; reorder two fields to see it fail.
