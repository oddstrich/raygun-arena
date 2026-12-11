# Raygun Arena

After cloning, and after adding or changing a Wally package:
```
./setup.sh
```

That installs the toolchain pinned in `rokit.toml`, installs the Wally
packages, and regenerates `sourcemap.json` and the package type exports.

See [Viewmodel animations](docs/viewmodel-animations.md) for the Blender-to-Roblox export workflow and Studio setup.

## State sync

Synced state lives in Charm signals declared in `src/shared/Signals.luau`.
`SyncService` (server) and `SyncController` (client) register them under
matching keys:

- A server-wide signal (e.g. `seed`) is sent to every client under the same key.
- Per-player state lives in `Signals.getPlayerStates()`, keyed by UserId on the
  server. Each client only receives its own entry, into `Signals.Personal.getState`.

To sync a new signal, add it to `Signals.luau` and register its key on both
sides. Clients ask for state with `Packets.RequestSignals`; delta patches arrive
through `Packets.SyncSignals`.

## Included systems

- `PlayerDataService`: saved player data (DataService / ProfileStore). Owns the
  data template and sets the `DataLoaded` attribute. Hook in with
  `onLoaded` / `onRemoving` rather than overriding `DataService:onPlayerInit`.
- `MessageService` / `MessageController`: on-screen notification lines.
  `_G.MessageService.send(player, text, color?)` from the server, or
  `MessageController.show(text, color?)` on the client.
- `Tagged.luau`: tag observers (`observe`, `observeChildPart`,
  `observeDescendantPart`). Use these or `GetTagged`, never
  `CollectionService:CreateCollection`: it is a Studio beta and breaks in
  production.
- `PlotService` / `TycoonKitService`: plots tagged `Plot`, each given a clone of
  `Workspace.TycoonKit`.

