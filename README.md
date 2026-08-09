# ICM platform — shared agent sessions that never leave your server

Several people work together in **one live agent conversation**, hosted on a
machine you own. No cloud service, no web frontend, and no listening port: the
platform adds nothing to `ss -tlnp`. The only way in is the SSH server that was
already there.

Anyone who prefers to work alone starts a **private session** in the same folder
instead — their own account, their own licence, their own transcript, the same
context.

> Built to pair with **[Taurus](https://github.com/astetic-dev/taurus)**, a
> desktop launcher for Claude Code agents. Taurus is the client; this is the
> server. They meet over SSH and two generated JSON files — setting this up
> required no changes to Taurus at all, which is the clearest evidence the
> boundary sits in the right place.

## Why

Giving a team shared agent conversations usually means handing the conversation
— including whatever it says about your customers' systems — to someone else's
infrastructure. For an organisation with a GDPR or EU AI Act file open, that is
the discussion you least want to have.

This runs the conversation where the work already lives. Execution, files, MCP
servers, transcripts and history all stay on one machine under your control. The
data-residency question stops being a negotiation and becomes a property of the
setup.

## How it works

A directory containing a `CLAUDE.md` **is** a work process. That single rule
means there is no list to maintain: the thing that gives an agent its context is
the same thing that makes the folder visible to the platform.

```
/srv/icm/werkprocessen/proxyupdate/
    CLAUDE.md          the context everyone shares
    history/           handover notes + archived transcripts
    PRIKBORD.md        where several agents reach each other
```

Each work process gets a named shared conversation, `<name>-shared`, running as
a single `claude` process inside a tmux session owned by a service account.
People attach to that session; they are steering the same agent, and they see
each other's output character by character.

```
$ icmctl list
WERKPROCES           SESSIE       ETIKET
proxyupdate          actief       Apache proxy security hardening

$ icmctl who proxyupdate
anna           stuurt mee   /dev/pts/5
bram           stuurt mee   /dev/pts/7  <- typte als laatste
```

Restarting does not lose the conversation: the session has a name, so it resumes
under that name rather than starting empty.

## Install

Requires a Linux host with `tmux`, `acl`, an SSH server, and Claude Code.

```sh
git clone https://github.com/astetic-dev/icm-platform.git
cd icm-platform
sudo sh install.sh --platform icm --host icm.example.internal --voorbeeld
```

Then, once:

```sh
sudo usermod -aG icm <user>     # per person; takes effect in a new session
sudo -u icm-agent -i            # then: claude, /login, confirm in a browser
```

Add a work process by creating a folder with a `CLAUDE.md` in it:

```sh
sudo icmctl init <name>
icmctl scan
```

And hand a colleague their workstation configuration:

```sh
icmctl config
```

`sudo sh uninstall.sh` removes the installation and leaves the work processes
alone; `--alles` removes those too.

## Daily use

```
icmctl list                     what exists, and what is running
icmctl who <workprocess>        who is attached, and who typed last
icmctl join <workprocess>       attach and steer
icmctl kijk <workprocess>       attach read-only
icmctl start|stop|restart <wp>  manage the shared session
icmctl scan                     rebuild the registry
icmctl doctor                   check the setup
```

Administration also works as a conversation: `_admin/` is itself a work process
with its own `CLAUDE.md`, so you can ask who is in a room or restart a session in
plain language and the agent calls `icmctl`. The platform is administered through
exactly the mechanism it offers.

## History

When a session ends, a `SessionEnd` hook copies the transcript into
`history/raw/`. It **copies and never parses** — Claude Code's documentation is
explicit that the transcript format is internal and can change on any release.

The readable record is written by the agent itself through the bundled
`/overdracht` skill: what was done, what is still open, and what the next person
should watch out for. `icmctl doctor` points out a work process where someone
worked but left no handover note.

## What it cannot do

**No per-message attribution.** Everyone types into the same input field;
keystrokes go straight to the process and tmux offers no per-client hook. The
transcript has one voice. What exists instead: a live indicator of who is
attached and who typed last, a log of attach/detach events, and a `[name]`
prefix convention. If per-message attribution is a requirement, use private
agents in a shared folder instead — see [docs/SECURITY.md](docs/SECURITY.md).

**A shared conversation is one seat.** One process is one agent on one licence.
Private sessions run on each person's own.

**Attaching means acting as the service account.** That is what steering one
agent together means. The trust boundary is group membership; read-only
observers cannot type. [docs/SECURITY.md](docs/SECURITY.md) states this in full.

**Scale is unmeasured.** The setup is proven with two accounts on one work
process. What a single server sustains under many concurrent agents is a
separate exercise.

**Linux only.** Shared sessions rely on tmux, which has no Windows equivalent
here.

## One thing worth knowing before you build on this

tmux refuses a client whose uid differs from the tmux server's. Socket
permissions do not change it — measured on tmux 3.4, a world-writable socket
still yields `access not allowed`. Multi-user attachment is therefore only
possible when every participant runs tmux under the *same* uid, which is why a
service account and one narrow sudo rule sit at the centre of the design rather
than at its edge.

## Documentation

- [docs/SECURITY.md](docs/SECURITY.md) — the trust boundary, stated plainly
- [docs/REGISTRY.md](docs/REGISTRY.md) — the contract between server and Taurus

## Licence

MIT. See [LICENSE](LICENSE).
