# ACADEX maintenance mode

ACADEX has a branded maintenance screen at `maintenance.html`. The main page checks `maintenance.json` before showing the app. When `enabled` is true, visitors are redirected to the maintenance screen; it displays the configured checkback time in West Africa Time (Lagos) and a live countdown. It polls for the flag and automatically returns visitors to ACADEX when maintenance is disabled.

## Before an upgrade

1. Edit `maintenance.json`.
2. Set `enabled` to `true`.
3. Set `checkback` to the expected end time in ISO 8601 with the Lagos offset, for example `2026-11-28T19:00:00+01:00`.
4. Commit and wait for GitHub Pages to publish the maintenance flag before starting the upgrade.

## After the upgrade

Set `enabled` back to `false`, commit, and wait for GitHub Pages to publish. Visitors on the maintenance page are automatically sent back to the main site when the flag becomes false.

## Current setting

Maintenance mode is disabled by default so the public site remains available outside planned upgrades. The configured checkback time is a fallback and should be changed for each maintenance window.
