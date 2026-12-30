# Maintain the VaporCut cask

The website selects the active signed app release. Mirroring a public archive
leaves the selected release and the updater unchanged.

VaporCut was called Yaptake, and its cask was `yaptake` until December 2026.
See [how an install made under that name moves](#move-an-install-from-the-yaptake-cask)
and [which names stay `yaptake`](#names-that-stay-yaptake).

## Automatic cask updates

`tools/vaporcut-cask.mjs` reads `https://vaporcut.com/release.json` and
`https://vaporcut.com/appcast.xml` twice to detect a concurrent update. It
checks the archive URL, checksum, length, signature, platform, app version, and
build. The URL must match
`https://vaporcut.com/downloads/SHA256/VaporCut-VERSION.zip` exactly. The
generator refuses an older version or build and a different archive for the
same version and build.

Homebrew livecheck reads both version fields from that appcast with its
[XML strategy](https://docs.brew.sh/Brew-Livecheck#xml-strategy-block). Builds
can share the same app version while their download hash paths differ, so the
cask retains the build number when checking for updates.

When enabled, the daily **Update VaporCut** workflow updates
`catalog/vaporcut.json` and generates `Casks/vaporcut.rb`. It opens a pull
request and requests protected auto-merge for
that exact head. Required checks validate the generators, download and verify
the archive and its Sparkle signature, then exercise normal Homebrew installation
and uninstall on a disposable macOS 26 Apple Silicon runner. The app keeps the
Sparkle public key, Developer ID team, and `com.yapwing.app` bundle identifier
it had as Yaptake. CI checks the installed app’s feed and verifies the app
and command signatures. It runs `vaporcut --help` and `yaptake --help` through
Homebrew’s links to the same signed helper, and it checks that Homebrew
resolves the old cask name to `vaporcut`.
Uninstall must remove those links and preserve both project formats and
preferences. CI runs the strict online Homebrew audit only for the casks
the change updates, so a new release
of another app in this tap cannot block a VaporCut update. That audit also
checks `cask_renames.json`.

Configure the organization-owned distribution GitHub App once, selecting only
this repository for its installation token. The workflow uses
`DISTRIBUTION_APP_ID` and `DISTRIBUTION_APP_PRIVATE_KEY`, with Contents:write and
Pull requests:write. It has no personal-token or `GITHUB_TOKEN` fallback.

Both writing workflows run only on this exact repository's protected `main`
ref. Before a write, `tools/check-app-authority.mjs` uses a two-minute in-memory
App JWT to read the App and installation authority, verifies the approved
Hraness owner, App ID, slug and installation, then reads the minted token's
repository scope and requires this one public tap. It stores no token. The
App-token action revokes its installation token at job cleanup. Pinned Actions
have a weekly Dependabot update path.

A manual refresh uses Node 24 and the same generator. The focused cask tests
also use Ruby with REXML:

```sh
node tools/vaporcut-cask.mjs --refresh
node --test test/*.test.mjs
node tools/vaporcut-cask.mjs --check
```

Review and deliver the generated changes through the normal pull request path.
Never edit a cask checksum by hand.

## Move an install from the yaptake cask

[`cask_renames.json`](../cask_renames.json) maps `yaptake` to `vaporcut`.
Homebrew reads it [during updates and `brew migrate`](https://docs.brew.sh/Rename-A-Formula#casks)
and renames its record of the install. The app, its data, and its command
links stay in place.

Homebrew loads this cask only after you trust it, and
[trust doesn’t follow a rename](https://docs.brew.sh/Tap-Trust). On a Mac that
trusts all of `vaportown/tap`, `brew update` moves the install without another
command. Anywhere else, run these commands once, in this order:

```sh
brew update
brew trust --cask vaportown/tap/vaporcut
brew migrate --cask vaportown/tap/vaporcut
```

An install from `hraness/tap`, the earlier address of this tap, takes the same
commands. `brew update` changes the address and drops the trust that belonged
to it, also for your other apps from `hraness/tap`. Until you trust each one
again, `brew upgrade` skips it without a message, and
`brew list --cask --versions` stops with `Refusing to load cask`. Run the
`brew trust` command in that message.

`brew migrate` prints `Migrating cask yaptake to vaporcut` when it moves the
install. If it prints nothing, check `brew list --cask --versions`. The steps on
this page were tested on 2026-12-29 with Homebrew 7.0.24 and the signed releases
0.1.10, 0.3.1, and 0.4.0.

### The app renamed itself

An app installed as `Yaptake.app` (0.1.10 or earlier) becomes `VaporCut.app`
after it updates itself and you quit it. Homebrew keeps looking for
`Yaptake.app`. The `yaptake` command then points to a missing file,
`brew list --cask --versions` shows the last version Homebrew installed, and
`brew upgrade` skips the app.

Run the three commands above first. Then let Homebrew take over the app and link
`vaporcut` and `yaptake` again:

```sh
brew reinstall --cask --adopt vaportown/tap/vaporcut
```

`--adopt` leaves the app unchanged. Homebrew then shows the cask’s version, even
if the app is older. To update the app, choose Check for Updates… in its menu.

Without `--adopt`, the command stops with `It seems there is already an App at`
and removes Homebrew’s record. The app stays in place. To record it again, run
`brew install --cask --adopt vaportown/tap/vaporcut`.

### hraness/tap is still listed

`brew tap` lists `hraness/tap` when Homebrew didn’t follow this tap to its
current address. `brew update` can then stop with
`Refusing automatic redirect from hraness/tap`. `brew migrate` stops with
`This command requires the tap vaportown/tap`, or prints nothing and leaves the
install as it was.

If `brew tap` doesn’t list `vaportown/tap`, you don’t have to reinstall. Run
`brew untrust vaportown/tap`, then the three commands above. Otherwise, follow
the steps below.

Reinstall the app from the current address. Projects and preferences stay in
place. Remove the old install and the old address first:

```sh
brew uninstall --cask yaptake
brew untap hraness/tap
```

If you installed other apps or tools from `hraness/tap`, `brew untap` lists them
and asks before it uninstalls them. Press `n`. Reinstall each one from the
current address, then run `brew untap hraness/tap` again. For Vapor Browser:

```sh
brew uninstall --cask vapor-browser
brew install --cask vaportown/tap/vapor-browser
```

Don’t skip `brew untap`. While `brew tap` lists `hraness/tap`, `brew update`
keeps stopping and Homebrew finds no updates for those apps. Don’t add
`--force`, which uninstalls them without asking.

Then install VaporCut:

```sh
brew install --cask --adopt vaportown/tap/vaporcut
```

`--adopt` takes over a `VaporCut.app` that is already in your Applications
folder. An app that [renamed itself](#the-app-renamed-itself) stays there when
you uninstall the `yaptake` cask.

If Homebrew refuses to load an untrusted cask, run the `brew trust` command in
its message and repeat the step.

### Two records of vaporcut

`brew list --cask --versions` shows `vaporcut` twice if you installed or
upgraded it before `brew migrate`. The app works, but a folder for the old name
is left over. `brew migrate` doesn’t remove it, and neither does the
`brew reinstall` command that `brew doctor` suggests.

List the folder’s files:

```sh
find "$(brew --caskroom)/yaptake" -type f
```

If it holds only `.metadata/config.json` and `.metadata/INSTALL_RECEIPT.json`,
remove it:

```sh
rm -r "$(brew --caskroom)/yaptake"
```

## Names that stay yaptake

Published records and installed copies use these names. Keep them.

| Name | What uses it |
| :--- | :--- |
| Release tags `yaptake-VERSION-BUILD-SHA256`, the `yaptake-downloads` branch, and the `product` value in its `yaptake-downloads.json` | VaporCut’s site build and download check accept only this form, for new mirrors too |
| Archive names that start with `Yaptake-` or `Yapwing-` | Each published archive keeps its name and checksum |
| The `yaptake` command | Scripts and agent settings from before the rename |
| Bundle identifier `com.yapwing.app` and the app data folder `Yaptake` | The app finds its preferences and data there |

Two files stay only until their reader moves:

- `.github/workflows/mirror-yaptake.yml` starts `mirror-vaporcut.yml`.
  VaporCut’s release steps run it by that name.
- `docs/yaptake-distribution.md` points here. VaporCut’s site guide links to it.

## Return a workflow to pause

During an approved one-time release, choose a window well away from the
scheduled times. For a temporarily enabled workflow, save the run ID that
GitHub returns. Use the matching command below with that numeric ID.
It follows an existing manual run on `main` and restores the pause. It refuses
a run that was started through `mirror-yaptake.yml`.

```sh
python3 tools/vaporcut-pause-after-run.py mirror RUN_ID
python3 tools/vaporcut-pause-after-run.py update RUN_ID
```

GitHub can acknowledge a dispatch before creating a job. Disabling the
workflow immediately can leave a run marked queued with no jobs. The
command waits up to eight minutes for the run, then checks that it is still
the latest run before pausing. It checks the pause again even when the
disable request fails. If the command stops early, inspect the workflow and
confirm its final state in GitHub. A pause alone does not confirm publication.

If a job is running, follow that run to completion. If there are no jobs,
check the run attempt, check suite, draft releases, tags and catalog for
partial results before deciding whether to replace the run. Keep the
original ID. A queued status alone cannot tell you whether a job started.
Only request a replacement with the same exact staged hash and permission
to do so. Never replace a published asset.

## Immutable archive mirrors

Each VaporCut archive belongs to `https://vaporcut.com`. Older Yaptake and
Yapwing archives keep their exact addresses on `https://yaptake.com`.
The original feed and inventory paths remain available to installed copies.
The tap keeps one catalog and one immutable tag namespace across these names.

When enabled, the **Mirror VaporCut archives** workflow runs every two hours
and accepts the `vaporcut-release-active` repository event. It copies the active public archive
and its checksum and package manifest. The first migration also uses the
reviewed `catalog/vaporcut-history.json` seed, which accounts for every historical
public download path. The seed contains public content hashes and lengths;
it contains no provider file or deployment identifiers.

To preserve a signed candidate before activation, copy its full lowercase archive
SHA-256 from `https://vaporcut.com/downloads.json`. With workflow dispatch access
to the tap, run:

```sh
gh workflow run mirror-vaporcut.yml --repo vaportown/homebrew-tap --ref main -f staged-sha256="$sha256"
```

The same selection is available locally as
`python3 tools/vaporcut-mirrors.py --staged-sha256 "$sha256"` with the scoped
App token described below. This selection admits exactly the matching public ZIP,
checksum and package manifest. The publisher checks their hashes and lengths
against the public inventory and verifies the signing and notarization receipt.
An identical catalog entry completes immediately, including after the
website redirects these addresses to the immutable release. The active
website download, updater and cask continue to follow the active signed feed.

A release tag includes the full app version, build number and archive SHA-256:
`yaptake-VERSION-BUILD-SHA256`, for VaporCut archives too. It has exactly three
assets. Existing Yapwing
filenames remain unchanged. The `private` suffix on archives finalized before
2026-11-16 describes their Developer ID signing channel; these files were
already public downloads and keep their names. Later Yaptake archives use
`Yaptake-VERSION.zip`. VaporCut archives use `VaporCut-VERSION.zip`.
Each archive has matching `.sha256` and `.manifest.json` files.

The publisher streams one file at a time in 64 KiB chunks. It checks the source
Content-Length, SHA-256 and, when supplied by the history seed, SHA-1 content
hash. It stages no ZIP on disk. It uploads only to an owned draft, checks the
remote asset digest and size, publishes, then requires `immutable: true` and a
second exact asset readback before recording the release. It never uses a
`latest` URL, replaces a published asset or chooses the app's active release.

The existing release-tagger App supplies a token scoped to this one public tap
with Contents:read for workflow preflight and Contents:write for publishing. Configure `RELEASE_TAGGER_APP_ID` and
`RELEASE_TAGGER_PRIVATE_KEY` for the workflow. A preflight verifies that the
installation token selects this exact public repository, without publishing:

```sh
python3 tools/vaporcut-mirrors.py --preflight
```

Supply the short-lived App token in `VAPORCUT_RELEASE_TOKEN`; do not print it or
put it in a command argument. The repository owner enables and verifies GitHub
immutable releases once before running the migration. Checking that setting
requires administrator access; the publisher does not request that scope.
Every actual release must independently return `immutable: true` before use.

The first migration is the **Mirror VaporCut archives** workflow with
`include-history` selected. It is safe to repeat. The publisher resumes verified draft assets, rehashes a source after a lost
acknowledgement and retries only an exact empty starter asset in its owned draft.
A conflicting source hash stops publication; an interruption never changes the
active website download. Inspect conflicting evidence before retrying. Do not
delete or replace any published asset.

Verified records are conditionally appended to `yaptake-downloads.json` on the
`yaptake-downloads` data branch. Each file records its original path, hashes,
length, exact asset URL and GitHub asset ID. Concurrent writers reread and merge
on conflict; an identical record is a stable no-op. The publisher never forces
a branch, removes a record or writes to protected `main`.

After the first migration, VaporCut's site build reads this bounded catalog and
verifies the published immutable release and asset identities. It keeps every existing
`/downloads/SHA256/FILENAME` address as a permanent redirect to its exact asset
in this tap. The archive bytes, native signatures and updater signatures stay
the same. The site independently checks that its active release and full live
download history did not change before production promotion. GitHub and its
asset CDN serve the download; the website's privacy notice names that host.

GitHub documents [immutable release behavior](https://docs.github.com/en/code-security/concepts/supply-chain-security/immutable-releases)
and its [release asset limits](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases#storage-and-bandwidth-quotas).
These mirrors contain compiled app distributions under
[VaporCut's terms](https://vaporcut.com/terms); they do not publish the app's source.
