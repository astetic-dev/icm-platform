# Security model

This document states plainly what the platform grants, to whom, and why. It is
short on purpose: if you cannot hold the trust boundary in your head, you cannot
reason about it.

## The one thing to understand

**Joining a shared session means acting as the service account on that server.**

This is not a bug or a shortcut. It is what "several people driving one agent"
means: there is one process, and everyone attached types into it. The agent's
file access, its shell commands, and its network reach are those of the service
account, and every participant steers them.

The trust boundary is therefore **membership of the platform group**. Add
someone to that group and you have given them the ability to act as the service
account in any work process. Nothing finer-grained is available while the shared
session remains a single process.

Participants who should only watch get `icmctl kijk <workprocess>`, which
attaches read-only. They cannot type.

## Why sudo is involved

tmux refuses a client whose uid differs from the tmux server's. Measured on
tmux 3.4: even with the socket at `srw-rw-rw-`, a second account gets

```
access not allowed
```

Socket permissions do not change this. So multi-user attachment is only possible
if every participant runs tmux under the *same* uid, and `sudo` is the only
clean way to arrange that. The rule is deliberately narrow:

```
%icm ALL=(icm-agent) NOPASSWD: /srv/icm/bin/icm-join
```

One group, one command, one target account. Group members gain no other rights,
and every join is recorded by sudo.

## Why `bin/` is root-owned

`icm-join` is the sudo target. If a group member could rewrite that file, they
could run arbitrary code as the service account. It is installed `root:root
0755` and `icmctl doctor` checks this on every run.

The same reasoning applies to each work process's `.claude/settings.json`: it
defines a `SessionEnd` hook, which is code that runs for *everyone* who opens
that folder — including colleagues running their own private sessions. That file
is installed `root:icm 0644` so only an administrator can change it, and
`doctor` flags it if it becomes writable by others.

## Input validation

Every work process name is validated against `[a-z0-9-]+` *before* it is used to
build a path or a tmux target. A name that fails is rejected, not sanitised. The
directory must also contain a `CLAUDE.md`, which keeps `icm-join` pointed at
folders the platform manages rather than anywhere on disk.

## Workspace trust

Claude Code asks whether you trust a folder the first time it starts there, and
waits for an answer. For a shared session that is fatal: the first visitor meets
a question they did not expect, and until it is answered the session does
nothing.

`icm-join` answers it, but only for directories under the platform's own
`werkprocessen/` tree that contain a `CLAUDE.md` — both already enforced above.
Each automatic answer is written to `run/<workprocess>/audit.log`. Set
`ICM_AUTOTRUST=0` in `icm.conf` to answer it yourself instead.

## What the platform does not open

No listening ports. The only network entry point is the SSH server that was
already there; the shared session is reached over a Unix domain socket. Verify
with `ss -tlnp` after installing — the platform adds nothing to that list.

## Attribution, honestly

In a shared session everyone types into the same input field. Keystrokes go
straight to the process, and tmux offers no hook to mark them per client. The
transcript therefore has a single voice, and **per-message attribution is not
available**.

What exists instead:

- a live indicator of who is attached and whose client was last active
- `history/aanwezigheid.log`, recording who attached and detached, and when
- a convention, stated in each work process's `CLAUDE.md`, to prefix messages
  with `[name]`, and an instruction to the agent to ask when it matters

If per-message attribution is a requirement, the shared session is the wrong
shape for that work: give each person their own agent in the same folder and let
them coordinate through `PRIKBORD.md`.

## Reporting a problem

Open an issue on the repository. Do not include transcripts, hostnames, or
customer data in the report.
