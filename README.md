# Ezlo HA Connect

A Home Assistant app repository with one app, **Ezlo HA Connect**. It installs
Ezlo's [QuicHarc](https://github.com/ezloteam/homeassistant-quicharc)
integration, so the Ezlo apps can set up Ezlo remote access on a Home Assistant
without anyone copying files by hand.

## Why it exists

Home Assistant's API can set up an integration once its files are on disk, but
it has no call that puts a custom integration into `custom_components`. On Home
Assistant OS and Supervised installations, Supervisor can install and run an
app, and an app can be allowed to write into Home Assistant's config folder.

So the Ezlo app, signed in as a Home Assistant administrator, asks Supervisor to:

1. add this repository to its app store, as
   `https://github.com/ezloteam/ezlo-ha-connect`;
2. install Ezlo HA Connect (Supervisor builds it on the Home Assistant machine,
   downloading the pinned QuicHarc release and checking it);
3. start it: it copies QuicHarc into `custom_components`, prints
   `EZLO_CONNECT_RESULT {json}` as its last log line, and stops.

The Ezlo app reads that line, restarts Home Assistant to load QuicHarc, then
runs QuicHarc's own setup with the user's Ezlo account over Home Assistant's API.

The line's marker keeps the app's first name, `EZLO_CONNECT_RESULT`: the Ezlo
apps look for exactly that.

## Layout

| Path | What it is |
|---|---|
| `repository.yaml` | Makes this a Supervisor app repository ("Ezlo"). |
| `ezlo_ha_connect/config.yaml` | The app's manifest: version (the QuicHarc version it installs), architectures, `startup: once`, and its only permission, the config folder. |
| `ezlo_ha_connect/Dockerfile` | Built by Supervisor: Alpine pinned by digest, plus the pinned QuicHarc release from GitHub, checked against `SHA256SUMS`. |
| `ezlo_ha_connect/SHA256SUMS` | The checksum of every file in that QuicHarc release's `custom_components/quicharc`. |
| `ezlo_ha_connect/install.sh` | What the app does when it runs: copy, check, swap in with a rename (keeping the previous QuicHarc), report. |
| `ezlo_ha_connect/DOCS.md`, `CHANGELOG.md` | Shown in Home Assistant on the app's Documentation and Changelog tabs. |
| `scripts/pin-quicharc.sh` | Pins a QuicHarc release: version and checksums. |
| `scripts/serve-local.sh` | Serves this working tree to a test Home Assistant, to try a change before pushing it. |
| `tests/` | `install.sh`'s outcomes in Alpine, and the build for both architectures. |

Requirements: Home Assistant OS or Supervised, on aarch64 or amd64.

## Security

- **What the app can do:** write into Home Assistant's config folder, nothing
  else. No Home Assistant or Supervisor API, no ports, no host network. It
  downloads nothing when it runs.
- **What it installs:** exactly the pinned QuicHarc release. The build fails if
  any file differs from `SHA256SUMS`, is missing or is extra, and the base image
  is pinned by digest. Each run checks its copy again before swapping it in.
- **Who can push here matters.** Write access to the config folder amounts to
  full control of a Home Assistant: the folder holds its credentials, and
  integrations run as Home Assistant's own code. Whoever can push to this
  repository can ship that to every Home Assistant that added it. Keep write
  access to a few people, protect `main` with required reviews, and require
  two-factor sign-in.
- **It stays on the Home Assistant.** The Ezlo app leaves this repository in
  the app store and Ezlo HA Connect installed. A new version shows as an update
  there; it runs only when someone updates and starts it (`boot: manual`), as
  the Ezlo app does when it sets up remote access again.
- **Never rename, delete or transfer the repository without a plan.** Home
  Assistants keep its address; whoever later holds that address would be trusted.
- Nothing secret is kept here: no keys, tokens or private addresses.

## Pinning a QuicHarc release

```sh
scripts/pin-quicharc.sh 0.2.44   # downloads v0.2.44 from GitHub, writes SHA256SUMS and the version
tests/run.sh                     # install tests, then builds for amd64 and arm64
```

Add the release to `ezlo_ha_connect/CHANGELOG.md`, then commit. Home Assistants
that have Ezlo HA Connect see the new version as an update.

## Testing

`tests/run.sh` needs Docker. It runs `install.sh` against fake folders in
Alpine (first install, same version, update, a changed copy, a copy that fails
its checksums, no config folder), then builds the app for both architectures.

To try a change on a test Home Assistant before pushing it:

```sh
scripts/serve-local.sh   # prints git://<this Mac>/ezlo-ha-connect; Ctrl-C to stop
```

and give the Ezlo app's Debug build that address
(`-ezloConnectRepository git://<this Mac>/ezlo-ha-connect`). Anyone on the local
network can clone it while it runs: use a trusted network and stop it after.
