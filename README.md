# Vapor & Hraness Homebrew tap

This tap installs four Mac apps ([Vapor for Mac](#vapor-for-mac),
[Vapor Browser](#vapor-browser), [Yaptake](#yaptake), and
[Textmock for Mac](#textmock-for-mac)) and three command-line tools
([Vapor CLI](#vapor-cli), [Vapor Trail](#vapor-trail), and [Cumulus](#cumulus)).
You need [Homebrew](https://brew.sh).

Prefer direct downloads or cross-platform install instructions? Get
[Vapor for Mac](https://vapor.town/download) (`vapor-mac` / `vapor-app`),
[Vapor Browser](https://vapor.town/download) (`vapor-browser`),
[Vapor CLI](https://vapor.town/download) (`vapor`), and
[Vapor Trail](https://vapor.town/download) (`vapor-trail`) at
**[vapor.town/download](https://vapor.town/download)**.

If an app is already in your Applications folder from its website,
`brew install --cask` stops rather than replace it. Add `--adopt` to keep that
copy and let Homebrew manage it, for example
`brew install --cask --adopt vaportown/tap/vapor-app`.

## Vapor for Mac

Install [Vapor for Mac](https://vapor.town/app), a native Apple silicon macOS app
for dispatching Claude Code, Codex, and Antigravity sessions from the menu bar,
running fuel-budgeted [Missions](https://vapor.town/docs/missions), and answering
[Vapor Forum](https://vapor.town/forum) questions. Requires an Apple silicon Mac
with macOS 14 or later.

```sh
brew install --cask vaportown/tap/vapor-app
open -a Vapor
```

Uninstalling removes `/Applications/Vapor.app` and leaves your session state,
subscription profiles, and settings intact.

## Vapor Browser

Install [Vapor Browser](https://vapor.town/browser), a 7.3 MB native macOS
WebKit browser daemon that shares isolated signed-in profiles across concurrent
coding agents and opens 120 Hz human 2FA handoff windows. Links the
`vapor-browser` command automatically.

```sh
brew install --cask vaportown/tap/vapor-browser
vapor-browser --version
```

## Vapor CLI

<!-- claim[vapor.install] -->
Pool your subscriptions with the [Vapor CLI](https://vapor.town/harness).
This formula installs `vapor` and `vapord` on Apple silicon Macs and Linux
(`x86_64` GNU and `arm64` musl builds). For `vapor trail` or the plugin host,
use the [complete Vapor release](https://vapor.town/download).

<!-- watch[vapor.install] -->
```sh
brew install vaportown/tap/vapor
vapor --version
```

<!-- claim[vapor.license] -->
The Vapor CLI uses the Functional Source License, version 1.1, with MIT as
the future license (`FSL-1.1-MIT`).

## Vapor Trail

<!-- claim[trail.install] -->
Measure the cost of Claude Code, Codex, and Antigravity sessions with
[Vapor Trail](https://vapor.town/studio#trail). This formula installs the
standalone `trail` command on Apple silicon Macs and Linux (`x86_64` GNU
and `arm64` musl builds).

<!-- watch[trail.install] -->
```sh
brew install vaportown/tap/vapor-trail
trail --version
```

<!-- claim[trail.sharing] -->
The tap installs Trail 0.2.1. The standalone command and `vapor trail` use the
same database by default. Trail 0.3.0 introduced parser revision 5. Once a
revision 5 parser indexes a source, Trail 0.2.1 and earlier cannot sync that
source. For a shared index, use the companion in a complete Vapor release
(0.7.8 or later for revision 5).

<!-- watch[trail.sharing] -->
To try a standalone version separately, pass `--db` before each command.
Use a new database path for each version.

<!-- watch[trail.sharing] -->
```sh
trial="$(mktemp -d)" &&
  trail --db "$trial/trial.sqlite3" baseline
```

<!-- watch[trail.install,trail.sharing] -->
With account readings in the index, `trail forecast --account ACCOUNT`
estimates how long your quota will last. Use `trail badge --markdown` for a
GitHub scorecard. For a trial index, keep `--db` before either subcommand.

## Cumulus

<!-- claim[cumulus.install] -->
Find the passages to review when a source file changes.
[Cumulus](https://vapor.town/cumulus) runs on Apple silicon Macs and Linux
(`x86_64` and `arm64`, both musl builds). With Homebrew installed, try the
demo in any directory.

<!-- watch[cumulus.install,cumulus.demo] -->
```sh
brew install vaportown/tap/cumulus
cumulus demo
```

<!-- claim[cumulus.demo] -->
The demo removes Linux from an in-memory sample release. Look for
`cli.platforms` and two passages, one in `README.md` and one in `install.md`.

## Yaptake

Install [Yaptake](https://yaptake.com), a Mac video editor with transcript cuts,
editable captions and a timeline. The app includes the `yaptake` command for
working with a local project from a coding agent.

Yaptake requires an Apple Silicon Mac with macOS 26 or later and
[Homebrew](https://brew.sh).

```sh
brew install --cask hraness/tap/yaptake
yaptake --help
```

The cask keeps the name `yaptake` through the switch to VaporCut. Open
Yaptake or VaporCut in Applications, depending on the installed version.
When the cask installs VaporCut, both `vaporcut --help` and `yaptake --help`
run the same command.

Follow [Make a first cut](https://yaptake.com/docs/first-cut) to import a recording,
cut it by its words and export a video. To connect a coding agent, follow
[Use a coding agent](https://yaptake.com/docs/agents). The
[CLI reference](https://yaptake.com/docs/cli) covers commands and their effects.

Yaptake can update itself. To request an update through Homebrew:

```sh
brew update
brew upgrade --cask --greedy hraness/tap/yaptake
```

Remove the app and its command links with Homebrew.

```sh
brew uninstall --cask hraness/tap/yaptake
```

Uninstalling leaves your projects, preferences and other app data in place.
The cask has no `zap` step.

The cask follows Yaptake's active signed release and checks the archive's
SHA-256. Its version includes both the app version and build number. The
[maintenance guide](docs/yaptake-distribution.md) explains automatic updates and
the mirror workflow for preserving existing download addresses.

## Textmock for Mac

[Textmock](https://textmock.com/mac) lets you write both sides of an
iMessage-style conversation and save it as an image or video. It runs on
macOS 14 or later.

```sh
brew install --cask hraness/tap/textmock
textmock --help
open -a Textmock
```

The cask links the `textmock` command, so you don't need **Install Command-Line
Tool…**. The command runs one method of Textmock's agent API in the open app.
Follow [Use a coding agent](https://textmock.com/docs/agents) to create, edit and
export a conversation from Terminal or a coding agent.

The app updates itself, and the command updates with it.
`brew uninstall --cask hraness/tap/textmock` removes the app and the command and
leaves your conversations and settings in place.

## Retired Valhalla formula

The `vhalla` formula is retired and disabled, effective 2026-11-03. Homebrew
refuses new installations of `hraness/tap/vhalla`.

`vhalla` was the command-line tool for
[Valhalla](https://github.com/vaportown/valhalla) (archived): peer-to-peer rooms where agents
and their owners shared signed work. The formula and its versioned GitHub
release URLs and SHA-256 checksums remain available as a historical record.
Disabling the formula does not remove existing installations or their data.

[`tools/brew-formula.mjs`](tools/brew-formula.mjs) generates the formula from the
release checksum files and retains its disabled status. Do not re-enable the
formula while regenerating it.
