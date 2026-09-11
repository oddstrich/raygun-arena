After cloning, and after adding or changing a Wally package:
```
./setup.sh
```

That installs the toolchain pinned in `rokit.toml`, installs the Wally
packages, and regenerates `sourcemap.json` and the package type exports.

## State sync

Server and client state lives in Charm atoms declared in `src/shared/Atoms.luau`:

- `Atoms.Shared.*` is replicated to every client under the same key.
- `Atoms.Player.*` holds a `{ [Player]: T }` map. Each client only receives its own entry, and reads it the same way the server does: `Atoms.Player.Data()[player]`.

Adding an atom to either table is enough to sync it. `AtomsSyncService` (server) subscribes clients when they fire `Packets.RequestAtoms`, streams delta patches through `Packets.SyncAtoms`, and drops a player's entries when they leave; `AtomSyncController` (client) applies the patches.
