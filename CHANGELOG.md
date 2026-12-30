# Changelog

Notable changes to Syncshell and its shell adapters are documented here.

## Unreleased

## 0.3.1 - 2026-12-30

- Noctalia: the file name after "File syncing..." stays in place; until now it
  moved with the dots
- README: pictures of the panel in every shell and of the Linux app, and what is
  stable, beta or alpha

## 0.3.0 - 2026-12-30

- "Share folder" keeps a share that was added elsewhere while the form was open;
  until now "Save sharing" removed that device again without a word. On Omarchy,
  Caelestia and Illogical Impulse, the other shells already did
- README: pictures of Web UI 0.2.1

## 0.2.9 - 2026-12-30

- Dux Shell: on niri a form takes the keyboard right away; until now the keys
  went to the window behind until you clicked into the form
- Dux Shell: install from the shell's plugin registry with
  `dms plugins install syncshell`
- update the bundled Web UI to 0.2.1: the number of sync conflicts on the tab
  and on every folder card, and a smaller download
- Omarchy: "Cleanly remove" leaves no empty folders behind
- record the four demo videos in the README again with the current panel

## 0.2.8 - 2026-12-30

- an open Web UI tab in the shell's colors follows a new palette in Dux Shell,
  Noctalia, Caelestia and Illogical Impulse too; until now only on Omarchy
- Dux Shell: dim behind dialogs with the theme's own color
- say what a click on a device's name does: it opens the Web UI
- bring the Dux Shell and Noctalia guides up to date

## 0.2.7 - 2026-12-29

- Dux Shell: wait up to a minute for the next event instead of asking Syncthing
  every second; changes still show at once
- Dux Shell: the bar icon follows the "Widget colors" setting, and notifications
  go through the shell's own `dms notify`
- Dux Shell: name `xdg-utils` as a dependency, it opens the Web UI

## 0.2.6 - 2026-12-29

- move the Dux Shell (DMS) and Noctalia adapters from beta to stable, tested on
  Dux Shell 2.2.1 and Noctalia 5.8.0
- update the bundled Web UI to 0.1.9: a file tree with the state of every file,
  17 languages, and saves that send only what was changed
- open the settings file on Omarchy 4.6 again, and both files of "Manual port"
  in an editor window each (syncshell/syncshell#147)
- open the Web UI in your default browser, not in the program for HTML files
- open folders that Syncthing keeps as `~/name` in Dux Shell and Illogical
  Impulse
- keep Omarchy's lists, filters and forms on the screen with the bar at the
  bottom, left or right; the filters open beside their button when there is no
  room below, in Illogical Impulse and Caelestia too
- title the panel "Syncshell (BACKEND: SYNCTHING)" and copy an ID with one button
  of sign and word in every shell
- show a change as done when Syncthing carried it out but answered too late,
  instead of "request timed out"
- notice within about 5 seconds, instead of up to a minute, that Syncthing was
  stopped or crashed outside the panel
- leave nothing selected when the selected folder or device is gone, so that the
  next click cannot hit another one
- refuse a directory whose name ends in a space; until now the space was cut off
  and another directory was taken
- Dux Shell: saving a folder's sharing keeps what changed elsewhere meanwhile,
  a question does not act on a folder that was replaced behind it, and keys
  typed into an open list no longer reach the panel, where `p` stops Syncthing
- look remote sharing states up in the background instead of during a refresh,
  small folders first and without the 8 s response-header cutoff: a large
  folder no longer keeps other folders at "Remote acceptance unconfirmed", its
  own shares settle once Syncthing answers, and pausing or resuming a folder no
  longer waits up to 5 seconds for those lookups (omarchy-QOL/syncshell#142)
- stop re-querying remote sharing after every local configuration save; shares
  whose folder was paused or unshared are still asked again when they return,
  and stale lookup answers from before an event, disconnect, or reset are
  dropped
- say "Syncthing is starting" for up to 30 seconds after the service was
  started, instead of a red "could not connect to Syncthing"; a crash, a wrong
  API key and another device still show as errors at once
- name the tab that has the button in two hints: sharing a folder without any
  remote device, and a device without shared folders
- show the hint for a device without shared folders in Dux Shell, Caelestia and
  Illogical Impulse too, and hide it in Noctalia while its form is open
- show the sender of a folder request on the right in Noctalia's open list, as in
  the closed one and in Omarchy
- reach the view options of the Dux Shell folder list with Tab again
- show the hover text of a request in the Folders tab of the Caelestia panel also
  while a device request waits in the other tab
- make the copy sign in the cards of Caelestia and Illogical Impulse as large as the
  sign before the name, as in the other shells
- say "Syncing paused" for a paused folder in the Dux Shell, Caelestia and
  Illogical Impulse panels also while Syncthing is stopped, instead of "0 files",
  and keep the number of folders on Caelestia's tab then
- make the copy sign and "device ID" one button in the Illogical Impulse header,
  closer together and in one color, as in the other shells
- show the link to "More" in a broken folder's card in the color and size of the
  error beside it in Dux Shell and Illogical Impulse, and add it in Caelestia; a
  second click closes "More" again, as in Omarchy
- show only the hint in the share form of Illogical Impulse and Noctalia while
  there is no remote device, as in the other shells
- put the footer's buttons in one row in every shell, with their keys: "[w]ebUI",
  "[T]UI", "[G]UI", "Rescan all folders" and the settings; "Refresh Sync.status"
  is gone, as the panel follows Syncthing live and the rescan also covers
  folders with errors
- look for a missing Syncthing again by itself in Dux Shell, Caelestia and
  Illogical Impulse
- say at the top of the Dux Shell, Caelestia and Illogical Impulse panels that
  Syncthing is not installed, in the warning color, instead of a red connection
  error
- replace the empty list and card in the Dux Shell and Caelestia panels with one
  line while there are no folders, as in the other shells
- show a dash instead of zeros or old numbers for folders, devices and tracked
  files in every panel while Syncthing is not connected
- keep this device's name and its ID button in the Dux Shell, Caelestia and
  Illogical Impulse panels while Syncthing is stopped, and show "This device"
  without a button until the ID is known
- without Syncthing, show the exclamation mark in the bar and the panel, hide the
  service switch and ignore `p` in every shell, even when its service file is
  still there; Illogical Impulse shows the pause icon while Syncthing is stopped
- notice a new Syncthing installation within 15 seconds instead of up to 60
- say "Syncthing started" in the Dux Shell, Caelestia and Illogical Impulse
  panels only once Syncthing is connected, no longer beside "is starting"
- rule off the header and the footer in the Caelestia panel, and drop the line
  inside "More" in the Dux Shell, Caelestia and Illogical Impulse panels, as in
  Omarchy
- grey out "Web UI" in the Omarchy and Noctalia panels while Syncthing is not
  connected, as in the other shells
- align the numbers in the Illogical Impulse header to the right, as in the other
  shells
- show a sign and a dash in the Illogical Impulse installation row instead of a
  second "not found"
- show the installation hint under "More" in the Dux Shell, Caelestia and
  Illogical Impulse panels in the muted color; the warning is at the top
- give "More" in the Illogical Impulse panel its arrow
- shorten the line for a missing Syncthing to "Open More for help." in every shell
  but Omarchy, so that it fits on one line
- set the counts in the Dux Shell and Caelestia headers off from the line above,
  and the title in the Dux Shell from its icon
- mute the line for an empty folder tab in the Illogical Impulse panel
- dim the keys r, w and p in the last line of every panel while Syncthing is not
  installed
- hang the Illogical Impulse panel as close to the bar as the shell's own popups;
  the bar was counted twice
- close the gap above "More" in the Dux Shell, Caelestia and Illogical Impulse
  panels when a tab has no card
- show the service switch in the Caelestia panel for a packaged Syncthing service,
  once control is allowed: the configuration path is now optional, as in the
  other shells
- give the same installation hint in every shell but Omarchy, without the
  advice to refresh, which is no longer needed
- accept a folder request for a folder that is already configured: the panel
  asks whether to share the existing folder with the offering device and does
  so on Share, instead of opening an Add form that could only fail with "folder
  ID is already configured"; such requests are marked with a yellow info glyph
  whose hover text explains it
- let a failed action's message expire after 10 seconds in the Omarchy and
  Illogical Impulse panels, like a notice, instead of staying until the next
  action
- stop showing an idle folder that still needs items as syncing: the sync
  arrows and "Sync in progress" now mean a transfer that ends by itself
- show a folder that waits for you as OUT OF SYNC with the exclamation icon
  and "1 folder out of sync": a send-only folder with remote changes to
  override, or a receive-only folder with local changes to revert
- show a folder whose remaining items no connected device has as WAITING,
  with the plain icon and "1 folder waiting for a device"
- Omarchy: Return in "Folder ID" with an empty directory no longer adds the
  whole home directory; it now follows the same rule as the button
- Omarchy: a refused "Add folder" no longer replaces the folder on show with
  the ID of a folder that does not exist
- Omarchy: "Cancel" in "Create directory?" keeps the "Add folder" form and its
  text by mouse too, as it already did by keyboard
- Omarchy: a double-click on "Cleanly remove" no longer answers the question it
  opens, which removed the plugin and its settings
- Omarchy: a question opens with its safe answer selected also right under a
  resting pointer, where Return could remove a device
- Omarchy: nothing behind an open question reacts to the mouse, and a click
  beside "Remove Syncthing plugin?" cancels instead of pressing what lies there
- Omarchy: a resting pointer no longer takes the keyboard cursor when a question
  closes above it, where Return then opened something else
- a list that opens under a resting pointer keeps its own row, where Return could
  choose another folder or device: Omarchy selects only with a moving pointer,
  Dux and Noctalia, like the others, only with a click
- Omarchy: the settings menu ends below "Back" without an empty strip
- start the TUI and the GUI from the panel of every shell, or other programs that
  the settings name; a button without its program is dim, says why and shows the
  command that installs it, and the settings show the one that removes it. The
  panel stays open and leaves the keyboard to the program

## 0.2.5 - 2026-12-06

- stop redundant Syncthing queries that kept it busy on large folders:
  `FolderSummary`, `StateChanged`, `FolderErrors` and `FolderCompletion` events
  are now applied from their payloads instead of reloading everything
- coalesce structural events into at most one reload every 5 seconds
- query remote sharing only at first load, after configuration changes and
  missed events, and otherwise follow `FolderCompletion` events
- move the Dux Shell (DMS), Illogical Impulse, Caelestia, Noctalia and Waybar
  adapters from alpha to beta
- show the Omarchy panel's data under replacement bars such as Station, until
  Omarchy gives their widgets a service lookup (omacom/omarchy#11796)
- show the Omarchy footer shortcut keys such as `[r]` in the theme yellow,
  like other Omarchy plugin footers
- remember the folder sort and filters across restarts: Omarchy writes them to
  the new `[view]` section of `settings.toml` when the view options or the
  panel close; files without it keep the defaults
- edit Omarchy's `settings.toml` in place from one parser: saves keep your
  comments, quoting, CRLF line endings and symlinks, and a hand edit made
  while the panel is open is no longer overwritten
- bundle the core with Go 1.27.3
- support Omarchy 4.5 on Apple Silicon Macs (M1, M2, M3 and MacBook Neo) with
  the bundled aarch64 core; verify that it maps on 16K- and 64K-page kernels,
  pin the x86_64 and aarch64 instruction-set baselines, and test it on a
  native ARM CI runner
- ask Syncthing to rescan a directory only once while that rescan is still
  running, so repeated index updates during a pull cannot pile up requests
- keep the syncing file name visible during bulk syncs: the core no longer
  stalls for up to minutes on lookups and rescans for files Syncthing already
  reported, and the Omarchy folder card no longer rebuilds on each update
- fit the monochrome icons' view box to the mark so the Omarchy 4.5 bar no
  longer shrinks them below its built-in icons
- replace the experimental DMS adapter with native folder, device, sharing
  and invitation workflows
- target DMS 2.1.2 (Dux Shell) or later: `qs.DCommon.Widgets` controls, the
  2.0 surface roles and the 2.1 button variants, so dialogs follow the theme
  like the shell's own; DMS 1.6 and 2.0 are no longer supported
- show the DMS footer shortcut keys in the theme's warning color, as in
  Omarchy, with twice the gap between them
- rename the DMS adapter to `hosts/dux-shell` and `integrations/dux-shell`
  after the shell's rename; the plugin id and `dms` command are unchanged
- add adapter-owned Modern and DMS-themed Web UI profiles with explicit
  cleanup, and require explicit authority for Syncthing service control
- assemble a reproducible DMS package with bundled Linux workers and a Nix
  recipe, without installing tools or changing bar placement
- find a Syncthing installed after the shell started on the next refresh,
  without a shell restart
- keep a rejected folder request rejected: the folder is added to the
  device's ignored folders, so the next cluster config does not bring it back
- decide a Web UI theme change by the theme read after Syncthing's GUI restart
- bring Illogical Impulse to the Dux standard: Omarchy's header, cards, forms,
  dialogs, keyboard model and notices, a grouped settings page, and optional
  Syncthing config and service unit settings
- pick a pending folder invitation in the Dux and Caelestia add-folder forms,
  and open the settings file from the Dux, Caelestia and Illogical Impulse
  settings
- add an autostart button to the Dux settings page
- target Noctalia 5.6 (plugin API 56): the panel follows its page up to 580 px
  and grows to 760 px for the More section
- let Caelestia forms replace the panel page, group its settings, and show a
  state chip matching the card action in Caelestia and Dux
- read "More" and "Less" word first with the chevron after, in Omarchy,
  Noctalia, Dux and Caelestia

## 0.2.4 - 2026-10-19

- render external adapter text literally and escape desktop notifications and
  Waybar tooltips
- distinguish confirmed and unconfirmed shares in the device-sharing form
- preserve sharing selections during device-state refreshes
- clean up QML variable scope, property access, and lint diagnostics

## 0.2.3 - 2026-10-19

- qualify Omarchy palette references for compatibility with Omarchy 4.0.5 and Qt
  6.12
- fix nested submenu dismissal and preserve unsaved folder-sharing selections
  during background refreshes

## 0.2.2 - 2026-10-06

- render unaccepted remote-device names as plain text in Illogical Impulse and
  Waybar dismissal confirmations

## 0.2.1 - 2026-10-05

- render pending remote-device names as plain text in the Illogical Impulse and
  Waybar adapters

## 0.2.0 - 2026-10-05

- bundle a Linux aarch64 core for Apple Silicon Macs running Omarchy
- update the bundled Web UI to 0.1.4 with refreshed management flows, improved
  contrast, keyboard focus, and native Omarchy palette handling
- use the bundled Go core for Waybar configuration during installation and
  removal, eliminating the Python dependency
- keep one or two folders visible as cards and use a stable compact selector for
  larger collections, including paused and unshared folders
- add direct fuzzy folder search with status dots, result counts, filtering, and
  sorting without changing the selected folder as the view changes
- explain folder and device statuses through delayed full-row dropdown tooltips
- navigate panel actions and nested folder view controls with arrow or Vim keys,
  while Escape or `q` dismisses one layer at a time
- open folder and device setup, acceptance, sharing, and management forms in
  anchored side cards so the main panel stays in place
- keep background status refreshes from showing feedback reserved for manual
  refreshes
- refresh the preview and demo videos for file activity, folder management,
  themes and icons, and device management
- restore bar hover tooltips with Omarchy's current plugin API; thanks to
  [@sherajdev](https://github.com/sherajdev) for reporting, diagnosing, and
  verifying the fix in
  [#103](https://github.com/omarchy-QOL/syncshell/issues/103)

## 0.1.9 - 2026-09-21

- add remote-device discovery and setup to the Omarchy panel, including nearby
  and pending devices
- add folder-sharing controls for new and existing folders and safe local
  removal of configured devices and folder shares
- configure incoming folder offers and confirm creation of missing local
  directories, including paths starting with `~`
- confirm folder link changes and device removal before applying them
- allow clean plugin removal when Syncthing is stopped, disabled, or absent
- report only remote devices in connection totals and use Syncthing's Device ID
  terminology
- refine panel dropdowns, status indicators, action placement, and installation
  feedback
- keep folder controls inert during targeted and all-folder rescans and handle
  paused folders and long-running scans consistently

## 0.1.8 - 2026-09-13

- detect SyncThingy Flatpak installations, adapted to the Go core from
  [@whelanh](https://github.com/whelanh)'s contribution in
  [#48](https://github.com/omarchy-QOL/syncshell/pull/48); preserve native
  discovery precedence, validate config/TLS, and guard native service controls
- fix themed bar icon contrast and rendering at the host size, contributed by
  [@baranskyi](https://github.com/baranskyi) in
  [#47](https://github.com/omarchy-QOL/syncshell/pull/47)
- stop zero-work `sync-preparing` transitions from flashing as active syncing,
  contributed by [@dawez](https://github.com/dawez) in
  [#101](https://github.com/omarchy-QOL/syncshell/pull/101)

- connect local conflict folder opening and guarded renaming to the desktop
  user, without changing permissions or replacing an existing destination
- label conflict resolution as beta and use a themed Syncshell header

- add a Preact Web UI with grouped folders/devices, notifications and API-based
  conflict discovery and rescans
- refine the 400-pixel panel action area, keep current and planned interface
  entries visible, standardize tooltips and acknowledge status refreshes
- migrate older plugin settings with a preview and an exact backup while
  preserving valid preferences, comments, permissions and managed symlinks
- show folder error details and theme the selected Web UI address
- stop the rescan wait with an error when Syncthing becomes unavailable
- report rejected service actions immediately and keep their errors visible
- enforce the core crash-retry limit without blocking initial installation
  recovery, and disable unavailable actions after the core stops
- check existing tilde folder paths for overlap using Syncthing's own home
  directory; require absolute paths when their location cannot be determined
- resume file activity when Syncthing's event sequence resets on reconnect while
  preserving unread events from a surviving daemon
- match Syncthing home and config directory options consistently so service
  controls cannot target another instance through short option spellings
- replace the QML Syncthing engine with one parent-bound native Go core
- fix issue 45 by treating healthy external Syncthing instances as online
  without exposing controls for an unrelated inactive user service
- bundle one reproducible static Linux x86_64 executable with a public JSONL
  protocol and keep the panel's credentials, REST, events and lifecycle in Go
- make accepted single and global rescans visible immediately with rotating,
  inert controls and explicit optimistic folder state
- keep long-running accepted rescans from surfacing a false request timeout
- wait until targeted folders leave scanning before reporting rescan completion,
  so notices and the all-folders control follow the last folder rather than the
  HTTP accept
- show the bar sync overlay as soon as a plugin rescan is busy, not only after
  snapshot scanning arrives
- distinguish plain `SCANNING` from concurrent `SCAN+SYNC` during an accepted
  rescan
- require a shell restart after updating to load the current plugin while
  preserving settings and bar placement

## 0.1.7 - 2026-08-31

- reconcile configured and systemd user-service startup states without changing
  the independent runtime start and stop controls (thanks @renews for reporting)
- add a configurable interval for detecting external systemd state changes
- add per-folder and all-folder rescans, a clearer host ID copy control, and
  remembered local host identity while Syncthing is stopped

## 0.1.6 - 2026-08-22

- Make live and indexed file activity accurate for additions, deletions,
  concurrent changes, and active folders.
- Refine folder management with pending offers, copyable Syncthing IDs, and
  explicit link, unlink, and forget actions.
- Add versioned icon preferences, live Omarchy Web UI theming, and clean plugin
  removal that can preserve settings.
- Refresh the preview and add four focused demo videos.

## 0.1.5 - 2026-08-20

- Add an optional theme-colored bar icon while keeping the Syncthing artwork as
  the default (@davidszp, @ilyaZar).

## 0.1.4 - 2026-08-16

- Support Syncthing installations with TLS enabled for the local API.
- Clarify installation state and simplify plugin instructions.

## 0.1.3 - 2026-08-15

- Add a demo video and improve the documentation.

## 0.1.2 - 2026-08-15

- Add folder management to the bar panel.

## 0.1.1 - 2026-08-14

- Keep Syncthing package management explicit and monitor existing installs.
- Show live file activity and refresh status after synchronization.

## 0.1.0 - 2026-08-12

- Initial release.
