# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the project uses [Semantic Versioning](https://semver.org/) (0.x = beta).

## [Unreleased]

## [0.4.1]

## [0.4.0]

### Added

- `contrib/needrestart/safe-upgrade.conf`: keeps needrestart from restarting, and
  so killing, `safe-upgrade.service` while it runs (for example after a libc
  upgrade). **Upgrade note:** install it if you use the systemd service.

### Changed

- `contrib/systemd/safe-upgrade.service` sets `KillMode=mixed`, so stopping the
  service lets the running apt/dpkg step finish instead of sending it SIGTERM.
  **Upgrade note:** reinstall the unit to get this.
- A read-only `/boot` now blocks every package change, not only a list of
  boot-related packages: others (`udev`, CPU microcode, ...) rebuild the initramfs
  too. **Upgrade note:** if you mount `/boot` read-only, make it writable for the
  run; the README's troubleshooting section shows how, also for the timer.

### Fixed

- A terminal hangup (for example a dropped SSH session) no longer kills the log
  writer first, which could end the run without a final status record or
  notification and block the next run.
- A second signal during cleanup can no longer leave the run record unfinished,
  which blocked the next run.
- `apt-get check` waits for the dpkg lock like the other APT calls, instead of
  failing a completed upgrade when another APT process holds it.
- `PROTECTED_PKGS` and `POST_UPGRADE_SERVICES` may span several lines. Everything
  after the first line was silently ignored, leaving those packages unprotected
  and those services unchecked.
- The kernels on disk are listed again when `/boot` is too full.
- Installing headers for the running kernel no longer reports a pending reboot on
  Debian 13 and Raspberry Pi OS.
- The package owning the running kernel's modules is also found under
  `/usr/lib/modules` (Debian 13).
- A failing `full-upgrade`, `autoremove` or dpkg repair exits 1 as documented,
  not with the exit code of apt or dpkg.
- Reboot detection recognises Debian 13 rebuilds (`6.12.115+deb13-amd64` to
  `6.12.115+deb13.1-amd64`), and kernels detected through `/lib/modules` must now
  have an initramfs if the running one has.
- Held packages are included in the package inventories.
- The probe for `--error-on` no longer runs the host's APT update hooks or
  rebuilds its package cache.
- Release tarballs include `.editorconfig` (needed by `make lint`) and
  `SECURITY.md`.
- Documentation: `PROTECTED_PKGS` replaces the default list; `--flatpak` and
  `--snap` always trigger the hook; the example hook's settings and its lack of
  snapshot cleanup; `linux-modules-*` packages exist on Ubuntu only; the umask of
  `NOTIFY_CMD`; the tools needed by `make lint` and `make test`; commands that
  failed when copied.
- All text files are checked out with LF line endings, including the systemd units.

## [0.3.0]

### Security

- Autoremove is re-simulated and re-checked against the removal guard right
  before it runs. Previously, when autoremove was the first mutation, its guard
  ran before the pre-upgrade hook and package snapshot, so APT state could
  change in between and the unchecked plan could remove protected packages or
  exceed `MAX_AUTOREMOVALS`.
- The read-only `/boot` check now also applies to autoremove, so old kernel or
  bootloader packages are no longer removed while `/boot` is read-only.
- Reboot detection on non-Debian kernel release names (for example Raspberry
  Pi OS) now also catches a kernel replaced in place under the same release
  name: a pending reboot is reported when a dpkg package owning the running
  kernel's module tree was installed after boot. DKMS/depmod rebuilds do not
  trigger it.
- An existing state directory writable by group or others is now refused, and
  the automatic-reboot timestamp is written via `mktemp`, so a planted
  `last-auto-reboot.tmp` symlink can no longer redirect a root write.
  **Upgrade note:** a looser `/var/lib/safe-upgrade` now stops the run; fix it
  once with `chmod 0750 /var/lib/safe-upgrade`.
- The log file is opened once and verified (same inode as the path, regular
  file, single link, root-owned); `chown`, `chmod` and `tee` then work through
  that descriptor instead of reopening the path, closing a symlink-swap race
  between the preflight check and logging. A missing log is created with
  `O_EXCL`, never through a symlink.
- CI: every `actions/checkout` step now sets `persist-credentials: false`.
- Tests for the security fixes below: in-place kernel reinstall via dpkg file
  lists (unit), planted `last-auto-reboot.tmp` symlink (unit), autoremove plan
  changed by the hook, hard-linked log and writable state directory
  (integration B12b–B12d). Unit tests now sandbox `DPKG_INFO_DIR` instead of
  reading the host's dpkg database.

## [0.2.1]

### Fixed (0.2.1)

- Release assets include the `Makefile` and the `contrib` directory.

## [0.2.0]

### Added (0.2.0)

- `--show-config`: prints the effective configuration (every environment
  override and the key paths) and exits. Does not require root, changes nothing,
  and never prints `PRE_UPGRADE_HOOK` / `NOTIFY_CMD` contents (only set/unset).
- `contrib/hooks/pre-upgrade-snapshot.sh`: a tested LVM/btrfs rollback-snapshot
  hook example, with input validation and a `SNAPSHOT_DRY_RUN=1` mode, plus
  `tests/hooks.bats` covering it.
- CLI test asserting the Debian/Ubuntu-only guard: on a system without
  `apt-get`, the script refuses cleanly with a clear message.
- CI job running the offline integration tests against a real Raspberry Pi OS
  arm64 userland (via `arm-runner-action`/qemu-user), covering genuine
  `apt`/`dpkg`/`apt-mark` behaviour and the Pi `/boot` + `/lib/modules` layout.
  The job runs on the host kernel, so the Pi reboot-detection path is not
  exercised there (it remains covered by the `FAKE_KERNEL` unit tests).
- Reboot detection for kernels with non-Debian release names (for example
  Raspberry Pi OS, `6.6.51+rpt-rpi-v8`): the script now compares the
  `/lib/modules` directories and reports a pending reboot when a newer kernel
  of the same flavor is installed, or when the running kernel's modules were
  replaced in place. Debian/Ubuntu behavior is unchanged.
- Nine unit tests covering the new fallback (newer, older, replaced in place,
  other flavor, version sort, no `/lib/modules`, precedence of
  `/run/reboot-required`, Debian-style kernels unaffected).
- `contrib/systemd/` with a ready-to-install service, weekly timer and an
  example `/etc/default/safe-upgrade` environment file.
- `SECURITY.md` and GitHub private vulnerability reporting.
- Issue forms for bug reports and feature requests; blank issues are disabled
  and security reports are redirected to private reporting.
- CI job and `tests/integration/systemd-test.sh`: the script's service checks
  and the shipped `contrib/systemd` units are now tested against a real systemd
  (Ubuntu 22.04/24.04, amd64 and arm64).

### Changed (0.2.0)

- Documentation now states the scope plainly: the core is an apt/dpkg upgrader
  (Debian/Ubuntu and close derivatives) and will not become a generic
  multi-distro tool, because its safety comes from being apt-specific. The
  optional `--flatpak`/`--snap` refreshes are best-effort extras with no guards.
  For security-only updates it continues to point at `unattended-upgrades`.
- `contrib/systemd/safe-upgrade.default` now documents every supported
  environment override (commented), so the config file is self-describing.
- `make lint` and the CI lint step now also ShellCheck `systemd-test.sh` and the
  contrib snapshot hook; `make test` and the CI unit-test jobs now run
  `tests/hooks.bats`.
- CI now also tests on Ubuntu 26.04 (amd64 and arm64) across the unit, systemd
  and Docker integration matrices, and the Docker integration adds an
  `ubuntu:26.04` image. `make integration` picks it up by default too.
- Automatic reboot (`--reboot`, and `NOTIFY_ON=attention` notifications) can
  now trigger on Raspberry Pi OS after a kernel update; previously no reboot
  was ever detected there.
- The provided systemd service starts with `--no-reboot`; switch to `--reboot`
  once you trust the setup.
- CI jobs are pinned to `ubuntu-24.04` instead of `ubuntu-latest`, so a runner
  image change cannot break lint or releases unexpectedly.
- README: systemd section now points to `contrib/systemd/`; the Raspberry Pi
  limitation was narrowed to firmware (EEPROM/bootloader) updates, which still
  have no reliable marker.

### Fixed (0.2.0)

- Documentation: corrected the `systemd-test.sh` path in the repository layout,
  removed a stray editing artifact in the reboot-handling section, de-duplicated
  the systemd scheduling commands, and aligned the CI table's runner labels with
  the pinned `ubuntu-24.04` jobs.
- Removed a dead no-op line from `refresh_package_lists`, and an unused loop
  variable in `systemd-test.sh` flagged once it was added to ShellCheck.

### Dependencies

- `actions/checkout` updated from v4 to v7 (Dependabot).

## [0.1.0]

### Added (0.1.0)

- Initial public release of `safe-upgrade.sh`: guarded `apt-get full-upgrade`
  with removal guards, protected packages, lazy rollback hook, lock handling,
  crash detection, post-upgrade service checks, reboot handling and
  notifications.
- Documentation (`README.md`).
- Test suite: bats unit and CLI tests, and container-based end-to-end tests
  (real `apt-get` plus a scripted fake `apt-get`).
- GitHub Actions: lint, test matrix (amd64 and arm64), Docker integration on
  Debian 12/13 and Ubuntu 22.04/24.04, weekly scheduled run, tag-triggered
  release.

[Unreleased]: https://github.com/Jeffeek/safe-upgrade/compare/v0.4.1...HEAD
[0.4.1]: https://github.com/Jeffeek/safe-upgrade/compare/v0.4.0...v0.4.1
[0.4.0]: https://github.com/Jeffeek/safe-upgrade/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/Jeffeek/safe-upgrade/compare/v0.2.1...v0.3.0
[0.2.1]: https://github.com/Jeffeek/safe-upgrade/compare/v0.2.0...v0.2.1
[0.2.0]: https://github.com/Jeffeek/safe-upgrade/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/Jeffeek/safe-upgrade/releases/tag/v0.1.0