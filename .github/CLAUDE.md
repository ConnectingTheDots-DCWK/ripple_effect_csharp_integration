# Publishing and releasing

What `.github/workflows/release.yml` does and what a maintainer does around it. Root: `../CLAUDE.md`.

## Publishing

- **Publishing is nuget.org's Trusted Publishing**: the release job's OIDC
  token is exchanged by `NuGet/login` for a key that lives an hour; no key is
  stored. The engines are pushed before the bindings.
- **`NuGet/login`'s `user` is the person, not the organisation.** It is
  the nuget.org account that created the trusted-publishing policy
  (`Wilielmus`), even though the policy and the packages belong to the
  `ConnectingTheDots` organisation; naming the organisation fails the token
  exchange. Set the first release's run straight.

## Releasing

1. A new engine: `tool/pin-engine.sh <version>`, then
   `tool/generate.sh`; within a contract the header, and so the diff, is
   empty.
2. `RippleVersion` in `Directory.Build.props`, and a `## <version>` section in
   `CHANGELOG.md`.
3. Green CI on main, then dispatch `release.yml` — the maintainer's to
   dispatch. It tests, stages, packs, checks the packages as a consumer and
   an Android app, pushes the engines and then the bindings to nuget.org,
   and tags and releases `v<version>` with the packages and `SHA256SUMS`.
