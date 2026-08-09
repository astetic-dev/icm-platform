# The registry — how the server tells Taurus what exists

The server is the source of truth about which work processes exist. Workstations
do not maintain a list; they ask for one. That contract is deliberately thin: two
JSON files and an SSH connection that was already there.

## A folder is a work process if it contains a CLAUDE.md

There is no separate list to maintain. `icmctl scan` walks
`werkprocessen/` and treats every directory holding a `CLAUDE.md` as a work
process. This is the whole point of context-in-folders: the thing that makes a
folder meaningful to an agent is the same thing that makes it visible to the
platform.

The name must match `[a-z0-9-]+` — it ends up in a filesystem path and in a tmux
session name.

## `icmctl scan` writes registry.json

```json
{
  "gegenereerd": "2026-08-09T02:14:31+02:00",
  "host": "icm.example.internal",
  "werkprocessen": [
    {
      "naam": "proxyupdate",
      "etiket": "Apache proxy security hardening",
      "pad": "/srv/icm/werkprocessen/proxyupdate",
      "gedeeldeSessie": "proxyupdate-shared",
      "kleur": "#7c9cff"
    }
  ]
}
```

The label is the first heading of the work process's `CLAUDE.md`, so the thing a
colleague sees in their sidebar is written by whoever owns the process — not by
an administrator maintaining a parallel list.

## `icmctl config` writes the Taurus files

Run by a user, for that user:

```
icmctl config                 both files, annotated
icmctl config hosts [keypath] just hosts.json
icmctl config projects        just projects.json
```

The SSH username is taken from `SUDO_USER` or the calling account, so each
person gets a configuration that is already correct for them. The optional key
path is the path *on the workstation*; leave it empty and ssh picks its own
identity (`~/.ssh/id_*`, or a `Host` block in `~/.ssh/config` — the tidier option
for a real rollout).

Both files go in `%APPDATA%\Taurus\` on the workstation.

### hosts.json — two entries, one machine

| id | mux | used for |
|---|---|---|
| `<platform>` | `tmux` | private sessions — Taurus brings its own tmux, so the session survives a dropped connection |
| `<platform>-shared` | `none` | shared sessions — `icm-join` brings its own tmux; a second one from Taurus would nest |

### projects.json — two entries per work process

Each work process appears twice, so the choice between shared and private is one
click rather than a setting:

```json
{
  "id": "proxyupdate-shared",
  "label": "Apache proxy security hardening (gedeeld)",
  "path": "/srv/icm/werkprocessen/proxyupdate",
  "title": "proxyupdate-shared",
  "command": "sudo -u icm-agent /srv/icm/bin/icm-join proxyupdate drive",
  "host_id": "icm-shared"
}
```

```json
{
  "id": "proxyupdate",
  "label": "Apache proxy security hardening (eigen)",
  "path": "/srv/icm/werkprocessen/proxyupdate",
  "title": "proxyupdate",
  "command": "",
  "host_id": "icm"
}
```

The shared entry uses Taurus's per-project command override; the private entry
leaves it empty and lets Taurus launch the agent the way it normally does.

## Why a file over SSH and not an HTTP API

An API would need a listening port, a firewall rule, and an authentication story
— and would deliver nothing a file over the existing SSH connection does not.
The connection is already authenticated, already audited, and already permitted
in environments where opening a port is a project of its own.

If a non-Taurus client ever needs the registry, that is the moment to reconsider,
and `registry.json` is already the right shape to serve.

## Known rough edge

A Taurus tab that uses a command override is not restored when Taurus restarts.
For a shared session the damage is mild — reattaching creates nothing new,
because the session is still running on the server and `-A` simply joins it — but
the tab does not come back on its own. Making the shared session a first-class
Taurus concept rather than a command override would fix it.
