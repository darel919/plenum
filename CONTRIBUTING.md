# Contributing to Plenum

Plenum is licensed under AGPL-3.0-only (see [LICENSE](LICENSE)). Your contribution is accepted under the [contributor license agreement](CLA.md). That agreement is a draft that has not been reviewed by a lawyer. To accept it, sign off each commit with `git commit -s`, which adds a `Signed-off-by` line.

Code rules, the repository layout, and the ownership rules are in [AGENTS.md](AGENTS.md). Adding a device is covered in [DeviceProfiles/README.md](DeviceProfiles/README.md).

## Setup

- macOS 26 with an Xcode that ships Swift 6.2.
- Node 22 LTS with npm. CI uses Node 22.
- Run every command from the repository root unless a step says otherwise.

## Checks

Run the lint and the build first, then the tests.

```sh
# Swift, from apps/macos
xcrun swift-format lint --strict --recursive App DeviceProfiles Sources Tests Package.swift
swift build --build-tests
swift test

# Web, from apps/web
npm ci
npm test
npm run typecheck
```

To build the release app, run `scripts/bundle-macos.sh`. It writes `apps/macos/build/Plenum.app`, the archive
`Plenum-<tag>.zip`, its `.sha256` file, and `release-tag.txt`.

## Versions and releases

Set the app version in `VERSION`. A push to `main` runs the `release` job. The job builds the app, names it
`v<VERSION>-<YYYYMMDD>-<commit>`, and publishes it as a GitHub release with the archive and its checksum. If a release
with that tag already exists, the job skips it.

The release job does not run the tests again. It relies on the pull request that was merged, so protect `main` and
require a pull request before merging.

Installed apps check for new releases at launch. The menu's Check for Updates runs a check on demand. The check compares
commits, so a release is offered only when its commit differs from the running app.

## Branches and CI

Work on a branch. CI runs a different set of jobs depending on where the push goes.

| Event | CI jobs |
| --- | --- |
| Push to any branch except `main` | Lint with strict swift-format |
| Pull request into `main` | Lint, Swift tests, web tests, web typecheck |
| Push to `main` | `release`: build the app and publish the GitHub release |

CI caches `apps/macos/.build`, keyed on `Package.swift` and the Swift sources, and the npm cache, keyed on
`apps/web/package-lock.json`.
