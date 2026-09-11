After cloning or adding packages:
```
rokit install
wally install
rojo sourcemap default.project.json --output sourcemap.json && \
  wally-package-types --sourcemap sourcemap.json Packages/
```

`rokit install` fetches the toolchain pinned in `rokit.toml`. Without it the
`rojo`/`wally` shims point at versions that aren't on disk and fail with
`No such file or directory (os error 2)`.

The last two commands are chained with `&&` on purpose: `wally-package-types`
exits 0 even when it can't read the sourcemap, so an unchained `rojo` failure
would pass silently and leave the package type exports stale.

## State sync

Server and client state lives in Charm atoms declared in `src/shared/Atoms.luau`:

- `Atoms.Shared.*` is replicated to every client under the same key.
- `Atoms.Player.*` holds a `{ [Player]: T }` map. Each client only receives its own entry, and reads it the same way the server does: `Atoms.Player.Data()[player]`.

Adding an atom to either table is enough to sync it. `AtomsSyncService` (server) subscribes clients when they fire `Packets.RequestAtoms`, streams delta patches through `Packets.SyncAtoms`, and drops a player's entries when they leave; `AtomSyncController` (client) applies the patches.
