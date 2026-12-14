# Development

Use [mise](https://mise.jdx.dev/) to install the locked development and CI tools.
Run these commands from the repository root:

```shell
mise trust
mise install
```

The default and `ci-stable` mise profiles track stable Go via their lockfiles.
The `ci-minimum` profile still tests Go **1.27.4**, the module's minimum.

The SDK, audio backends and internal Go tools share the root module.
Each [example](../_examples/README.md) has its own module and a local replacement
pointing to the root SDK; root `go test ./...` does not include those modules.

The committed `go.work` lists the SDK and all example modules so Dependabot can
update and tidy them together through its single root-directory configuration.
When adding an example module, also add it to `go.work`; an ordinary test checks
that the workspace covers every discovered example.

All mise tasks set `GOWORK=off`, and the example dispatcher also disables workspace
mode. Tests, lint and builds therefore validate each module's own dependencies;
the workspace cannot hide missing requirements. Strict `go mod tidy -diff` checks
remain enabled. To synchronize dependencies manually, run `go work sync` outside
mise with workspace mode enabled, then run `mise format` to tidy all modules.
Finally, run `go list -m all` with workspace mode enabled to refresh the committed
`go.work.sum` for the final dependency graph.

## Common tasks

| Command | Purpose |
| --- | --- |
| `mise format` | Format Go sources and tidy modules |
| `mise lint` | Check Go, modules, examples and workflows |
| `mise test` | Run ordinary SDK tests and all example-module tests |
| `mise test:e2e` | Run Go integration tests with external services |
| `mise test:fuzz` | Run bounded fuzz campaigns |
| `mise build:examples` | Build examples under `var/bin/examples` |
| `mise run --skip-tools tools:update` | Refresh the mise tool lockfiles without installing tools |
| `mise example:ls` | List runnable examples |
| `mise example player --help` | Show player options without opening audio |
| `mise check:full` | Run lint, ordinary/E2E tests, fuzzing and vulnerability checks |

List all tasks with `mise tasks`. CI runs the same tasks through mise.

## Tool updates

The [mise update workflow](../.github/workflows/update-mise-dependencies.yml)
runs weekly on `main` and can also be started manually from `main`. It opens
a pull request when one of the three mise lockfiles changes. It never updates
`go.mod`, `go.work` or Go module dependencies; those are managed separately.

To enable pull request creation, install a GitHub App on this repository with
write access to contents and pull requests. In the `mise-dependency-updates`
environment, restrict deployment branches to `main` and configure the App client
ID as the `MISE_UPDATE_APP_CLIENT_ID` variable and its private key as the
`MISE_UPDATE_APP_PRIVATE_KEY` secret. The App token lets the update PR trigger
normal CI, unlike the default Actions token.

## Tests and dependencies

Ordinary tests run without build tags and need no Python, containers or physical
devices. E2E tests use the single `e2e` tag and `TestE2E...` names; package
`TestMain` owns service setup and cleanup once per package.

Go E2E helpers bootstrap the pinned Python reference environments automatically;
no separate Python setup or manual service startup is needed. Initial bootstrap
needs network access to download tools and dependencies.

The official harness server launch shim preloads PyAV and NumPy before the
unchanged upstream adapter starts its timed clip; cold imports must not consume
its 250-ms playback lead. The local runner binding allows up to 60 seconds for
server/client adapter readiness instead of the upstream ten seconds: cold DLL
imports on Windows can exceed the latter before any server logging starts.
Only readiness-file waits get this startup budget. Scenario execution remains
bounded by 30 seconds, other waits are untouched, and no ready files or verdicts
are fabricated. Missing readiness and cancellation still fail the run.
Both adapters bind port zero themselves. The server launch seam publishes the
actual aiohttp listener port before the original scenario writes registry and
readiness URLs; the Go client already publishes its listener address. No port is
probed and released ahead of startup. The shim's version-pinned binding and
loopback-only address validation have a real-listener regression.

The reference server's stream control response reports encoded/enqueued samples,
not SDK receipt or rendering. Codec checks wait for the full decoded sample count
before checking format, exact hashes and padding; a gated decoder exercises
delivery after the control response without relying on a fixed settle sleep.
Out-of-band stream commands also wait for availability/format declarations to
reach the independent server, rather than relying on local state publication.

Arbitration scenarios fence the test actor after an encrypted goodbye write
until the independent peer has decoded its reason, before allowing teardown.
A delayed-reader regression verifies that a local write is not counted as peer
receipt. The separate close-before-reader-start case remains unfenced. These
checks do not claim guaranteed delivery after the SDK's best-effort TCP close.

The paced transport campaign waits for a complete eight-exchange startup burst
and a same-direction actor marker before starting its short clip. If more clock
replies arrive during the marker, it fences the next completed burst. It
advertises a one-second encoding/delivery lead, not a low-latency target, and requires the
reference's complete decoded sample count (including encoder padding). Pacing,
connection-drop and cancellation assertions are unchanged. Failure diagnostics
capture clock/encoded/decoded counters before closing the session or proxy.

Playback lifecycle scenarios separately allow up to
15 seconds for fresh decoded and nonzero output, then measure the full sustained
phase with new counters. Before stopping/flushing, they wait at most another
15 seconds for the required output progress, rather than equating server-side
transport drain with device playback. Startup time cannot satisfy the progress
threshold; missing output still fails. These are software progress checks, not
latency guarantees.

Discovery E2E tests need a running Linux Podman or Docker engine; on Windows/macOS,
start its Linux VM first. Multicast stays inside isolated container networks,
not on the host LAN. The optional live time-filter comparison needs a
GCC/Clang-compatible C++17 compiler (`CXX`, or `c++`, `g++`, `clang++`).

Race detection needs a C toolchain: GCC on Linux, Xcode Command Line Tools on
macOS, or MinGW-w64 on Windows. Production native audio does not require a C
compiler or audio development headers; see [audio setup](audio.md) for runtime
libraries and device access.

Optional flags and a focused E2E selection:

```shell
mise test --race
mise test --coverage
mise test:e2e -- -run '^TestE2EReferenceCore'
```

`--coverage` enables race detection and writes SDK coverage to root `profile.cov`
(`profile.e2e.cov` for E2E); it does not collect coverage from the independent
example-module child processes.

## Optional hardware tests

Copy [`.env.example`](../.env.example) to Git-ignored root `.env` and set only the
devices you intend to use. The Go E2E helper reads these four keys as literal
values; existing process variables win, including explicitly empty values.
This file is test configuration, not application or SDK configuration.

| Key | Meaning |
| --- | --- |
| `SENDSPIN_TEST_PLAYBACK_DEVICE` | Explicit native output device; playback only |
| `SENDSPIN_TEST_CAPTURE_DEVICE` | Explicit native input/capture endpoint |
| `SENDSPIN_TEST_AUDIO_BACKEND` | Optional `alsa`, `pipewire`, `wasapi` or `coreaudio` |
| `SENDSPIN_TEST_REFERENCE_WAV` | Optional reference WAV; otherwise generated |

Missing required device values skip the corresponding hardware test before it
opens hardware; invalid supplied configuration fails, without default-device
fallback. Playback does not authorize microphone capture, and loopback needs both
device IDs. Tests never change host mixers, gains, defaults or routing.

## Further reading

[SDK usage](usage.md) · [Audio setup](audio.md) ·
[Examples](../_examples/README.md) · [Releasing](releasing.md)
