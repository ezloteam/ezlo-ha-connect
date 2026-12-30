# Ezlo HA Connect

Ezlo HA Connect puts Ezlo's [QuicHarc](https://github.com/ezloteam/homeassistant-quicharc)
integration into Home Assistant, for Ezlo remote access. The Ezlo app installs
and runs it for you while it sets up remote access; you don't need to start it
yourself.

## What it does

When it starts, it:

1. copies the QuicHarc release it was built with into
   `/config/custom_components/quicharc`, checking every file against the
   release's checksums;
2. keeps the QuicHarc it replaces, if any, in `/config/.ezlo-ha-connect/previous`;
3. stops.

Home Assistant loads QuicHarc at its next restart, and the Ezlo app then sets
QuicHarc up with your Ezlo account. Started again with the same version, it
changes nothing.

## What it can reach

Only Home Assistant's configuration folder, which it needs to write QuicHarc
into. It has no access to Home Assistant's or Supervisor's API, opens no ports
and doesn't use the host network. It downloads nothing when it runs: QuicHarc
is downloaded and checked when the app is built.

## Removing it

Once QuicHarc is set up, you can uninstall Ezlo HA Connect; QuicHarc stays. To
remove QuicHarc itself, delete its integration in Settings → Devices & services
and then the `custom_components/quicharc` folder.
