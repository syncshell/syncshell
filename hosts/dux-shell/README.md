# DMS (Dux Shell) host

The adapter for Dux Shell (DMS, formerly DankMaterialShell), stable since
Syncshell 0.2.6. It needs DMS 2.1.2 or newer and was tested on 2.2.1 with
Hyprland and niri on Arch Linux. It shares the native Syncshell worker with the other
adapters and uses DMS plugin lifecycle, `qs.DCommon.Widgets` controls and the
2.0 surface roles (`cardSurface`, `chipSurface`).

Install it from the DMS plugin registry:

```sh
dms plugins install syncshell
```

`plugin.json` is at the top of the repository, so DMS can install the
repository as it is. `xdg-utils` opens folders and the Web UI.

## Package for a manual install

From the source repository, assemble into an empty absolute directory:

```sh
bash integrations/dux-shell/assemble.sh /absolute/path/to/Syncshell
```

Assembly requires Bash, Node.js and the usual GNU file utilities. The installed
plugin does not require Node.js, a Go toolchain or install-time downloads.
It includes the Linux x86_64/aarch64 workers, assets and licenses; Syncthing
must be installed separately. No bar placement or service configuration is
changed by assembly.

For a manual DMS test, copy the complete `dist/dux-shell/` directory
to a new `Syncshell` directory inside DMS's plugin directory, normally
`~/.config/dms/plugins/`. Do not copy just the manifest. Enable Syncshell in DMS plugin settings and add its
widget to the desired bar. Check for another `syncshell` installation and
back up its settings first; never overwrite it with this package.

Nix users can import `integrations/dux-shell/home-manager.nix` alongside DMS's
Home Manager module and set `programs.syncshell-dux-shell.enable`. The recipe
assembles the same payload and registers it through DMS's plugin option. It does
not enable DMS itself, place a bar widget, manage Syncthing's service or
overwrite plugin settings. The recipe has not been built or tested on NixOS; no
NixOS support claim is made yet.

The DMS plugin manager owns enable/disable and removal. One daemon owns the
worker regardless of bar or monitor count. Both mouse buttons open the panel.
Shortcuts outside text fields are `r` (rescan), `w` (Web UI), `t` (TUI), `g`
(GUI), `p` (start/stop the authorized service), `s` (settings) and `q` (close).
Escape closes the innermost menu, confirmation or form first.

The TUI and the GUI start with DMS's own terminal and launch prefix. Which
programs they are is a Syncshell setting; one that is missing shows how to
install it.

Settings live in DMS plugin settings under the `syncshell` object, with an
explicit schema and owner. An incompatible schema or another plugin's data
is rejected without migration or overwrite. Back up another same-ID plugin
and its settings before installing this adapter; do not install both under
`syncshell`.

Lifecycle control is off until explicitly authorized in settings. The worker
must verify that the selected Syncthing instance matches that exact systemd
user unit before allowing control. Other instances remain monitorable and
manageable through the Syncthing API, without granting service authority.

## Customization map

### File names

All five panels (Omarchy, DMS, Caelestia, Illogical Impulse, Noctalia) keep
the same part of the panel in the same file under `hosts/<adapter>/ui/`;
native APIs are not interchangeable. The name starts with the part:

| Prefix           | Part                                                      |
| ---------------- | --------------------------------------------------------- |
| `SyncshellPanel` | the frame that puts the parts together                    |
| `Header`         | icon, name, switch, status and totals                     |
| `Body`           | tabs, cards, requests, forms and More                     |
| `Footer`         | actions and shortcut keys                                 |
| `Settings`       | `Menu` is short and in the panel, `Page` holds the fields |
| `SharedDialog`   | questions over the panel                                  |
| `SharedWidget`   | controls that several parts use                           |

A new file gets the same name on every host. `tests/ui-regions.test.mjs` checks
this and lists the files that only some hosts have, each with its reason.
Outside Omarchy, controllers ask a question with `requestConfirmation` and
answer yes with `acceptConfirmation`.

### This adapter

Paths below are relative to `hosts/dux-shell/`.

| Area                       | Files                                                                |
| -------------------------- | -------------------------------------------------------------------- |
| Bar and popout composition | `DuxShellPanel.qml`, `ui/SyncshellPanelPopup.qml`                    |
| Worker and settings        | `DuxShellService.qml`, `controllers/SettingsController.qml`          |
| Selection and drafts       | `controllers/PanelController.qml`, `models/PanelModel.js`            |
| Header and More            | `ui/Header.qml`, `ui/BodyMore.qml`                                   |
| Footer                     | `ui/FooterActions.qml`, `ui/FooterShortcutHint.qml`                  |
| Tabs                       | `ui/BodyTabFolders.qml`, `ui/BodyTabDevices.qml`                     |
| Folder/device cards        | `ui/BodyTabFoldersCard.qml`, `ui/BodyTabDevicesCard.qml`             |
| File activity              | `ui/BodyTabFoldersCardActivity.qml`                                  |
| Pending requests           | `ui/BodyPendingRequests.qml`                                         |
| Folder creation            | `ui/BodyTabFoldersAddForm.qml`                                       |
| Device creation/acceptance | `ui/BodyTabDevicesAddForm.qml`, `ui/BodyTabDevicesAcceptForm.qml`    |
| Sharing forms              | `ui/BodyTabFoldersShareForm.qml`, `ui/BodyTabDevicesFoldersForm.qml` |
| Selection and filters      | `ui/SharedWidgetDropdown.qml`, `ui/SharedWidgetMultiSelect.qml`      |
| View options               | `ui/BodyTabFoldersViewOptions.qml`                                   |
| Side forms/confirmations   | `ui/BodyFormSideCard.qml`, `ui/SharedDialogConfirm.qml`              |
| Autostart drift choice     | `ui/SharedDialogChoice.qml`                                          |
| Settings presentation      | `ui/SettingsPage.qml`, gear in `ui/FooterActions.qml`                |

`SharedWidgetMultiSelect.qml` is `SharedWidgetDropdown.qml` in its `multiple`
mode, which retains checked IDs while filtering. `SettingsPage.qml` is the page
DMS shows in its own Settings window. The DMS plugin manager owns removal, so
Omarchy's `SettingsSelfRemovalDialog` has no twin here. The panel follows
Omarchy's three parts: `Header`, a rule, the `Body*` area, and `FooterActions`,
which starts with the second rule. Control sizes come from `ui/UiConstants.js`;
the compact buttons (`SharedWidgetTextButton`, `SharedWidgetIconButton`) keep
their own wrappers because `DButton` and `DIconButton` start at 32 and 40 px.

Status colors follow `docs/status-colors.md`: Omarchy's meanings with DMS's
`success`, `warning`, `error`, `info` and `onSurfaceVariant` roles.

DMS paints one popout rectangle at the requested size, so side forms open on
their own content-sized layer surface, attached to the popout at the row
that opened them, as in Omarchy. The popout registers it as a transient
surface and releases its keyboard while a form is open; the form takes the
keyboard with a brief exclusive request, because an exclusive layer receives
all pointer input on Hyprland. A masked full-screen catcher then dismisses
outside clicks. Confirmations dim the panel and centre over it instead.

## Web UI profiles and removal

The default Web UI is left alone on first startup. Selecting Modern or DMS
theme installs a checksummed, adapter-owned profile for the verified local
Syncthing configuration. DMS palette changes update the selected DMS profile;
the imported Web UI templates remain unchanged. Explicit remote endpoints
without a local configuration do not receive filesystem profile authority.

Before removal, use **Restore Syncthing's default Web UI** in Syncshell settings
and confirm restoration of the default Web UI. Cleanup removes only the marked
`syncshell-dms-modern` and `syncshell-dms-themed` directories from Syncthing's
GUI asset directory. It leaves configuration, synchronized files and other
adapters' profiles intact. Then remove the plugin: `dms plugins uninstall
syncshell` for an install made through DMS, or delete the copied `Syncshell`
directory for a manual install, which DMS lists as "not in registry" and does
not uninstall.

DMS has no guaranteed hook for direct directory deletion. If the plugin was
already removed, select Syncthing's default Web UI first, then remove only
those two profile directories after checking their `.syncshell-profile.json`
owner is `dms`. Alternatively, re-enable this adapter and use its cleanup
action. Do not remove the enclosing GUI asset directory.
