After cloning or adding packages:
```
wally install
rojo sourcemap default.project.json --output sourcemap.json
wally-package-types --sourcemap sourcemap.json Packages/
```

## State sync

Server and client state lives in Charm atoms declared in `src/shared/Atoms.luau`:

- `Atoms.Shared.*` is replicated to every client under the same key.
- `Atoms.Player.*` holds a `{ [Player]: T }` map. Each client only receives its own entry, and reads it the same way the server does: `Atoms.Player.Data()[player]`.

Adding an atom to either table is enough to sync it. `AtomsSyncService` (server) subscribes clients when they fire `Packets.RequestAtoms`, streams delta patches through `Packets.SyncAtoms`, and drops a player's entries when they leave; `AtomSyncController` (client) applies the patches.
