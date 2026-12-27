# Vapor & Hraness Homebrew tap

This tap installs four Mac apps ([Vapor for Mac](#vapor-for-mac),
[Vapor Browser](#vapor-browser), [Yaptake](#yaptake), and
[Textmock for Mac](#textmock-for-mac)) and five command-line tools
([Vapor CLI](#vapor-cli), [Vapor Field](#vapor-field), [Vapor Grid](#vapor-grid),
[Vapor Trail](#vapor-trail),
and [Cumulus](#cumulus)).
You need [Homebrew](https://brew.sh).

For Vapor in Rex, install the [Vapor CLI](#vapor-cli). Before upgrading
from 0.7, [export any data you want from the Mac app](https://vapor.town/docs/mac-app).
Install [Vapor Browser](#vapor-browser) separately if you use its sign-ins.

If an app is in your Applications folder, `brew install --cask` stops.
Add `--adopt` only if that copy is identical to the one in the cask.

## Vapor for Mac

This cask installs the [legacy Mac app for Vapor 0.7](https://vapor.town/docs/mac-app).
It requires an Apple silicon Mac with macOS 14 or later.

```sh
brew install --cask vaportown/tap/vapor-app
open -a Vapor
```

Before uninstalling, [check whether the Browser command uses this app](https://vapor.town/docs/mac-app).
Removing the app also removes its copy of Vapor Browser.

## Vapor Browser

Give coding agents a browser profile on your Mac. Tabs in one profile
share sign-ins. [Vapor Browser](https://vapor.town/browser) opens a window
when a site needs you. The cask links the `vapor-browser` command.

```sh
brew install --cask vaportown/tap/vapor-browser
vapor-browser --version
```

## Vapor CLI

<!-- claim[vapor.install] -->
Run coding agents in Rex with the [Vapor CLI](https://vapor.town/).
This formula installs `vapor` and `vapord` on Apple silicon Macs and Linux
(`x86_64` GNU and `arm64` musl builds). For `vapor trail`,
use the [complete Vapor release](https://vapor.town/#install).

<!-- watch[vapor.install] -->
```sh
brew install vaportown/tap/vapor
vapor --version
```

<!-- claim[vapor.license] -->
The Vapor CLI uses the Functional Source License, version 1.1, with MIT as
the future license (`FSL-1.1-MIT`).

## Vapor Field

<!-- claim[field.install] -->
Use [Vapor Field](https://vapor.town/field) to see who reserved a file and
which decision applies. The formula installs `vapor-field` on Apple silicon
Macs and Linux (`x86_64` and `arm64`). It runs without a Vapor service.

<!-- watch[field.install] -->
```sh
brew install vaportown/tap/vapor-field
vapor-field --version
vapor-field find --file src/upload.rs
```

<!-- watch[field.install] -->
Run the lookup in your project. Inside a Vapor session, use
`vapor field find --file src/upload.rs` from the Vapor CLI instead.

## Vapor Grid

<!-- claim[grid.install] -->
Queue commands on macOS or Linux with [Vapor Grid](https://vapor.town/grid).
Homebrew installs the native `vapor-grid` executable. If you have Vapor,
`vapor grid hosts` uses the same command.

<!-- watch[grid.install] -->
```sh
brew install vaportown/tap/vapor-grid
vapor-grid hosts
```

<!-- watch[grid.install] -->
A fresh install lists your computer with remote checks off.
[Save a command](https://vapor.town/docs/grid#checks) to run it by name.
[Connect a Linux server](https://vapor.town/docs/grid#host) to run a check over SSH.
On Windows, use the [PowerShell installer](https://vapor.town/grid#install).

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
Standalone Trail and `vapor trail` use the same database by default. If you
use both, install the [complete Vapor release](https://vapor.town/#install)
0.7.77 or later before running `trail sync` with Trail 0.6.20. Check that
`vapor trail --version` reports 0.6.16 or later.

<!-- watch[trail.sharing] -->
Trail 0.6.16 introduced parser revision 6. After a revision 6 reader syncs a
source, Trail 0.6.15 and earlier cannot sync that source, even with `--rebuild`.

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
