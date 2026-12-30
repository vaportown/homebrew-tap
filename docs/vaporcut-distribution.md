# Maintain the Yaptake cask for VaporCut

The website selects the active signed app release. The Homebrew cask keeps
the token `yaptake` and the catalog path `catalog/yaptake.json` when the app
changes its name to VaporCut. Mirroring a public archive leaves the selected
release and the updater unchanged.

## Automatic cask updates

`tools/yaptake-cask.mjs` reads `/release.json` and `/appcast.xml` twice at the
current app’s origin to detect a concurrent update. It checks the archive URL,
checksum, length, signature, platform, app version, and build. It refuses an
older version or build and a different archive for the same version and build.

While the cask installs Yaptake, refreshes start at `https://yaptake.com`.
For the first VaporCut update, that site and `https://vaporcut.com` must
identify the same release with a newer build. The archive must match
`https://vaporcut.com/downloads/SHA256/VaporCut-VERSION.zip` exactly.
Subsequent refreshes use only `https://vaporcut.com`. The generator and CI
refuse a return to Yaptake even with a higher build number.

Homebrew livecheck reads both version fields from that appcast with its
[XML strategy](https://docs.brew.sh/Brew-Livecheck#xml-strategy-block). Builds
can share the same app version while their download hash paths differ, so the
cask retains the build number when checking for updates.

When enabled, the daily **Update Yaptake** workflow updates
`catalog/yaptake.json` and generates `Casks/yaptake.rb`. It opens a pull
request and requests protected auto-merge for
that exact head. Required checks validate the generators, download and verify
the archive and its Sparkle signature, then exercise normal Homebrew installation
and uninstall on a disposable macOS 26 Apple Silicon runner. Both app names
use the same Sparkle public key, Developer ID team, and `com.yapwing.app`
bundle identifier. CI checks the installed app’s feed and verifies the app
and command signatures. For `VaporCut.app`, it runs both `vaporcut --help`
and `yaptake --help` through Homebrew’s links to the same signed helper.
Uninstall must remove those links and preserve both project formats and
preferences. CI runs the strict online Homebrew audit only for the casks
the change updates, so a new release
of another app in this tap cannot block a Yaptake update.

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
node tools/yaptake-cask.mjs --refresh
node --test test/*.test.mjs
node tools/yaptake-cask.mjs --check
```

Review and deliver the generated changes through the normal pull request path.
Never edit a cask checksum by hand.

## Return a workflow to pause

During an approved one-time release, choose a window well away from the
scheduled times. For a temporarily enabled workflow, save the run ID that
GitHub returns. Use the matching command below with that numeric ID.
It follows an existing manual run on `main` and restores the pause.

```sh
python3 tools/yaptake-pause-after-run.py mirror RUN_ID
python3 tools/yaptake-pause-after-run.py update RUN_ID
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

When enabled, the **Mirror Yaptake archives** workflow runs every two hours
and accepts the `yaptake-release-active` repository event. It copies the active public archive
and its checksum and package manifest. The first migration also uses the
reviewed `catalog/yaptake-history.json` seed, which accounts for every historical
public download path. The seed contains public content hashes and lengths;
it contains no provider file or deployment identifiers.

To preserve a signed candidate before activation, copy its full lowercase archive
SHA-256 from `https://yaptake.com/downloads.json`. With workflow dispatch access
to the tap, run:

```sh
gh workflow run mirror-yaptake.yml --repo vaportown/homebrew-tap --ref main -f staged-sha256="$sha256"
```

The same selection is available locally as
`python3 tools/yaptake-mirrors.py --staged-sha256 "$sha256"` with the scoped
App token described below. This selection admits exactly the matching public ZIP,
checksum and package manifest. The publisher checks their hashes and lengths
against the public inventory and verifies the signing and notarization receipt.
An identical catalog entry completes immediately, including after the
website redirects these addresses to the immutable release. The active
website download, updater and cask continue to follow the active signed feed.

A release tag includes the full app version, build number and archive SHA-256:
`yaptake-VERSION-BUILD-SHA256`. It has exactly three assets. Existing Yapwing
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
python3 tools/yaptake-mirrors.py --preflight
```

Supply the short-lived App token in `YAPTAKE_RELEASE_TOKEN`; do not print it or
put it in a command argument. The repository owner enables and verifies GitHub
immutable releases once before running the migration. Checking that setting
requires administrator access; the publisher does not request that scope.
Every actual release must independently return `immutable: true` before use.

The first migration is the **Mirror Yaptake archives** workflow with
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

After the first migration, Yaptake's site build reads this bounded catalog and
verifies the published immutable release and asset identities. It keeps every existing
`/downloads/SHA256/FILENAME` address as a permanent redirect to its exact asset
in this tap. The archive bytes, native signatures and updater signatures stay
the same. The site independently checks that its active release and full live
download history did not change before production promotion. GitHub and its
asset CDN serve the download; the website's privacy notice names that host.

GitHub documents [immutable release behavior](https://docs.github.com/en/code-security/concepts/supply-chain-security/immutable-releases)
and its [release asset limits](https://docs.github.com/en/repositories/releasing-projects-on-github/about-releases#storage-and-bandwidth-quotas).
These mirrors contain compiled app distributions under
[Yaptake's terms](https://yaptake.com/terms); they do not publish the app's source.
