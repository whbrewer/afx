# afx

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Shell: bash | zsh](https://img.shields.io/badge/shell-bash%20%7C%20zsh-89e051.svg)](#install)
[![Requires: jq](https://img.shields.io/badge/requires-jq-orange.svg)](#install)

artifax.dev's CLI: bashmarks-style bookmarks for coding-agent sessions
(Claude Code, Codex CLI, Gemini CLI, Antigravity CLI, and Grok) — save a mark, later jump back with one
command that cd's into the directory *and* resumes the exact session —
plus the client for pushing/pulling sessions to and from artifax.dev.

A fork of [xmarks](https://github.com/whbrewer/xmarks), rebranded and
rebuilt as one `afx` dispatcher: `xs`/`xg`/`xl`/`xd` become
`afx star`/`afx go`/`afx list`/`afx rm`, and so on. See `DESIGN.md` for
why. xmarks itself is no longer actively maintained; its short single-word
commands remain available for anyone already using them.

## Install

```bash
make install
echo 'source ~/.local/bin/afx.sh' >> ~/.bashrc
```

`make install` puts `afx.sh` plus the `afx` executable into `~/.local/bin`
(override with `PREFIX=...`); `make uninstall` removes them. The `afx`
executable exists because shells inside a Claude Code session
(`! afx ...`) never read `.bashrc`; in interactive shells the sourced
`afx` function shadows it. Only the function form can leave your shell in
the target session's directory after `afx go` — the binary version resumes
fine but can't do that for its parent shell — which is why the `source`
line above is still worth adding (put it above your bashrc's "not
interactive" guard).

**`make install` alone does not track any sessions.** `afx star`/`afx go`/
`afx rm` work right away, but the journal `afx list` reads from
(`~/.afx/sessions.jsonl`) only fills in once you also register the
SessionEnd/UserPromptSubmit hooks for whichever coding agent(s) you use —
run `make install-claude-hook` for Claude Code, `install-codex-hook` for
Codex, `install-gemini-hook` for Gemini CLI, `install-agy-hook` for Antigravity CLI (`agy`), `install-grok-hook` for Grok, or `make install-hooks` for
all three at once; see "Session journal" below for what each one does.
`make install` prints this same reminder when it finishes.

Requires `jq` (for first-message previews). `fzf` is optional — if
present, `afx go` with no argument opens a fuzzy picker.

Sourcing `afx.sh` also registers tab completion — press `<TAB>` after
`afx` to complete a subcommand, then `<TAB>` again to complete an existing
session's HASH for subcommands that take one (`star`/`go`/`rm`/`push`).
Under bash this needs no separate step. Under zsh it needs the completion
system loaded first — if `afx <TAB>` doesn't do anything, add this to
`~/.zshrc` *before* the `source ~/.local/bin/afx.sh` line:

```bash
autoload -Uz compinit && compinit
```

Already using xmarks? The first time any `afx` command runs, it imports
`~/.xmarks/sessions.jsonl` into `~/.afx/sessions.jsonl` (a one-time copy,
not a move) if `~/.afx` doesn't exist yet — so starred sessions and
history carry over, and xmarks keeps working independently of afx from
then on.

Want the old one-letter feel back? `afx-aliases.sh` maps xmarks' letters
onto the matching `afx` subcommand (`xs` to `afx star`, `xg` to `afx go`,
and so on, per DESIGN.md's verb table), so `make install` plus:

```bash
source ~/.local/bin/afx.sh
source ~/.local/bin/afx-aliases.sh
```

gets you `xl`/`xg`/etc. again, just pointed at afx. Source it after
`afx.sh` (and after `xmarks.sh`, if that's still sourced too) since these
are plain aliases and the last `alias xg=...`/`function xg ()` to run
wins the name.

## Usage

```bash
afx star [hash] [note...]   # star/un-star (toggle). Inside a session, plain
                      # `afx star` stars it, no hash needed. Outside one,
                      # `afx star <hash>` targets any session by its
                      # `afx list` HASH; a bare `afx star` guesses the
                      # newest session for the current dir instead.
                      # Starring an already-starred session un-stars it
                      # (and clears its note). [note...] is optional and,
                      # when given, always overwrites whatever description
                      # (auto or previous) was showing; it's cleared on
                      # un-star.
afx go [hash]         # cd there and resume the session (any session's
                      # HASH from `afx list`, starred or not)
afx list [-l|--long] [-s|--starred] [-r|--reverse] [-a|--all] [-d|--dir] [-n N] [pattern]
                      # every session, oldest to newest (latest at the bottom);
                      # last 20 by default. Sessions run from a dir literally
                      # named "tmp" are hidden by default too (one-shot/
                      # background runs tend to land there). -s limits to
                      # starred sessions; -d limits to sessions run from the
                      # current dir; a pattern filters by substring (any of
                      # these lift the cap); -a shows every session,
                      # uncapped, tmp dirs included; -n N overrides the
                      # count shown either way. -l is a git-log-style
                      # paragraph view (full hash, dir, untruncated summary),
                      # newest session first, instead of the oneline table.
                      # -r reverses whichever of those is the default order
afx status            # is this session/dir starred? (inside a session: `! afx status`)
afx rm <hash>         # permanently delete a session's row (asks for
                      # confirmation first). Unlike un-starring via
                      # `afx star`, the row is gone from `afx list` for good.
afx find [-n N] [-r] <pattern>  # search every session's actual transcript --
                      # not just `afx list`'s summary/note/detail -- for a real
                      # user prompt matching pattern. For "I know I asked
                      # this somewhere, which session was it?" One row
                      # per matching session (earliest match, oldest
                      # first, uncapped by default, same HASH `afx go`
                      # takes, starred rows marked the same way as
                      # `afx list`); a session with more than one matching
                      # message shows "(+N more)". -n caps the count, -r
                      # reverses the order. Two passes under the hood: a
                      # raw grep across every transcript file to shortlist
                      # candidates cheaply, then a jq parse of just those
                      # to match against clean prompt text instead of raw
                      # JSON bytes (so a hit inside a tool-call payload or
                      # assistant reply doesn't count).
afx jobs [-n N] [-r] [pattern]  # list background jobs (Bash calls run with
                      # run_in_background: true) across every session,
                      # oldest first -- for "I kicked this off last night,
                      # which session was it in?" without needing to
                      # remember any keyword. One row per job (a session
                      # can start several); same HASH/star conventions as
                      # `afx list`/`afx find`. A pattern filters by
                      # substring against the command. Needs the
                      # PostToolUse hook (below) -- it's what populates
                      # the job list in the first place.
afx push [hash] [--project <id>] [--allow-secret <finding-id>]...
                      # push a Claude Code session to artifax.dev, for
                      # sharing/collaboration/reproducibility (see
                      # artifax.dev's PLAN-SESSIONS.md), then also syncs
                      # this project's local memory -- Claude's own
                      # auto-memory files under this dir's memory/,
                      # filtered to type: project/reference only (a
                      # user/feedback entry describes the working
                      # relationship with one specific person, not a fact
                      # about the project, and never leaves this machine).
                      # Needs $ARTIFAX_API_TOKEN (a personal access token
                      # with the sessions:write scope -- see the
                      # artifax-publish skill for how to create one --
                      # plus projects:write unless --project is given,
                      # plus memory:write if there's local memory to sync).
                      # --project is optional: omit it (and
                      # $ARTIFAX_PROJECT_ID) and afx first checks whether
                      # this exact session, or this directory/repo, has
                      # already been pushed before
                      # (~/.afx/session-projects.json and
                      # ~/.afx/dir-projects.json, respectively) and reuses
                      # that project if so; only a directory/repo that's
                      # never been pushed gets a fresh project of one.
                      # Either way the project used is recorded under both
                      # maps, so a later `afx push [hash]` -- from the same
                      # session or a brand-new one in the same repo --
                      # lands back in that same project without needing
                      # --project again. Runs a
                      # client-side secret scan first and refuses to push
                      # outright on any high-confidence finding -- fix the
                      # transcript, or re-run with
                      # --allow-secret <finding-id> (printed by the
                      # refusal) for each finding you've reviewed and want
                      # to push anyway. Then aliases every occurrence of
                      # the project's parent directory, hostname, and OS
                      # username to `<project>`/`<host-1>`/`<user>`, and
                      # truncates oversized tool output, before any of it
                      # leaves the machine. Only Claude Code sessions are
                      # supported right now -- Codex support is a
                      # documented follow-up, not a silent gap.
                      # `$ARTIFAX_API_URL` overrides the API host (default
                      # `https://artifax.dev`).
afx pull <project-id-or-hash> [session-id-prefix] [--into <dir>]
                      # the inverse of push: pull a session back down from
                      # artifax.dev and make it resumable here, then also
                      # writes the project's memory (if the token has
                      # memory:read) into this dir's own local memory/, so
                      # a teammate pulling on a fresh machine gets the same
                      # accumulated project context available to their own
                      # future sessions. Needs $ARTIFAX_API_TOKEN with the
                      # sessions:read scope.
                      # The first argument takes either a real artifax
                      # project id, or the exact same local HASH `afx push
                      # <hash>` used -- resolved server-side to the project
                      # it lives in, so push and pull can share one value:
                      # `afx push 2f4afa` then, elsewhere, `afx pull 2f4afa`.
                      # session-id-prefix is a prefix of the *artifax*
                      # session id (the one `afx push`'s own "pushed: <id>"
                      # line prints), not a local `afx list` HASH -- omit
                      # it when the project has exactly one session,
                      # `afx pull` lists the candidates when there's more
                      # than one to choose from. `--into <dir>` picks
                      # where it lands (default $PWD); every path aliased
                      # to `<project>` at push time gets rewritten to that
                      # real directory -- the original pusher's actual
                      # path was never uploaded in the first place, so
                      # this is the puller's own choice, not a
                      # restoration. Registers the directory in
                      # `.claude.json` so `claude --resume` can actually
                      # find it and adds an `afx go`-able row to
                      # `~/.afx/sessions.jsonl` if the session isn't
                      # already tracked locally. Only `claude_code`
                      # sessions with a resumable local session id can be
                      # pulled right now.
afx port <hash> --to claude|codex [--dump] [--out <file>]
                      # hand a session off to the *other* tool -- port a
                      # Claude Code session into a fresh Codex one, or vice
                      # versa. Not a real resume: the two tools' session
                      # formats aren't compatible (Claude's `thinking` blocks
                      # carry an opaque `signature`, Codex's `reasoning`
                      # items carry `encrypted_content` -- neither survives
                      # outside its own vendor's API), so there's no shared
                      # state to actually continue. Instead this reads the
                      # source transcript, renders the human-visible turns
                      # (text, tool calls/results -- reasoning/thinking
                      # dropped) as one markdown document, and starts the
                      # target tool in the same directory with that as its
                      # opening prompt -- a briefing for a fresh session, not
                      # a continuation of the old one. `--dump` prints the
                      # rendered handoff instead of launching anything (for
                      # inspecting it first, or piping it elsewhere);
                      # `--out <file>` also (or only) writes it to a file. A
                      # transcript longer than `$AFX_PORT_MAXCHARS` (default
                      # 100000) is trimmed from the middle, keeping the
                      # original ask and the most recent turns intact.
                      # Refuses when the source session is already the
                      # target tool -- use `afx go` for that, it's a real
                      # resume.
afx export <hash> [--format okf] [--out <bundle-dir>]
                      # write a session out as an Open Knowledge Format (OKF
                      # v0.2, https://github.com/GoogleCloudPlatform/open-knowledge-format)
                      # bundle -- a directory of markdown-plus-YAML-frontmatter
                      # "concept" docs meant for catalogs, search indexes, and
                      # knowledge-management tools (Obsidian, MkDocs), not for
                      # resuming a conversation. A separate verb from `afx port`
                      # for exactly that reason: there's no tool to launch, and
                      # the output is a directory tree, not one string. Both
                      # flags are optional: `okf` is the only `--format` today
                      # so it's the default, and `--out` defaults to
                      # `$AFX_OKF_DIR` or `~/.afx/okf` -- one bundle everything
                      # lands in unless a call opts into somewhere else, the
                      # same pattern `$AFX_SESSIONS`/`$AFX_JOBS` already use.
                      # Shares the same transcript rendering `afx port` uses,
                      # wrapped in a concept doc (`type: Coding Agent Session`,
                      # a `generated`/`sources` provenance block, and the
                      # rendered conversation as the body) written to
                      # `<bundle-dir>/sessions/<sid>.md`. Safe to re-run --
                      # re-exporting the same session overwrites its doc in
                      # place rather than duplicating it, and `<bundle-dir>/
                      # index.md` is regenerated from every session exported
                      # into that directory so far, so repeated exports into
                      # the same `--out` build up one growing bundle. `title`/
                      # `description` prefer `afx star`'s note or the
                      # SessionEnd hook's auto-summary/detail over anything
                      # this command would otherwise have to invent.
```

The best way to star a session is from *inside* it:

```
! afx star the one where we designed the pact schema
```

Shells spawned by Claude Code export `CLAUDE_CODE_SESSION_ID`, so this stars
the exact session — no guessing, no hash needed. Run outside a session,
`afx star <hash>` targets any session directly by its `afx list` HASH; a
bare `afx star` falls back to the most recent session for the current
directory, across all tools and accounts. The `[note...]` is optional — if
you skip it, `afx list` falls back to the session's auto-generated
summary/detail once one exists (see below), so a session never needs a
manual description to show up meaningfully.

All state lives in one file, `~/.afx/sessions.jsonl` (one JSON object
per line, one per session, override with `$AFX_SESSIONS`). Starring
a session with `afx star` doesn't create a separate record — it just sets
`starred`/`note` on that session's existing row, alongside the
`date`/`reason`/`summary`/`detail` fields the hooks already track (see
below). If a session's transcript is gone, `afx go` still cd's to the
directory and warns.

## Session journal: auto-summaries on exit (and before)

`make install-claude-hook` registers a `SessionEnd` hook and a `UserPromptSubmit`
hook in every `~/.claude*` settings.json (each backed up to `.bak` first).
When a Claude Code session ends, the SessionEnd hook updates that
session's row with the real outcome: `reason`, an auto-generated
`summary`, and a longer `detail` — by default it asks haiku via
`claude -p` for both in one call: `summary` is ≤12 words for the
`afx list` table columns, `detail` is a 2-4 sentence commit-message-style
paragraph (what was done, key decisions, outcome) shown in `afx list -l`'s
per-session view (a few seconds, a fraction of a cent per session).
Override the model with `AFX_SUMMARY_MODEL` (any `--model` value
`claude -p` accepts) or set `AFX_AUTOSUMMARY=first` to skip the LLM
entirely and use the session's first user message as `summary` (`detail`
stays unset in that case). Starred sessions keep their `name`/`note`
untouched — this only ever updates `date`/`reason`/`summary`/`detail`.

The UserPromptSubmit hook writes an earlier, cheaper version of that same
update the moment the *first* prompt is sent — no LLM call, just that
prompt's own text (truncated) as the summary, with `reason` set to
`in_progress`. This exists for sessions that never reach a clean exit —
an SSH connection dropping partway through, say — which would otherwise
vanish entirely; the first prompt is usually the best one-line summary of
the session's intent anyway. If SessionEnd does fire afterward, it
overwrites `reason`/`summary` with the real outcome as usual — never two
rows for one session. Later prompts in the same session are a no-op for
this hook (it exits as soon as it sees a row already exists).

Browse everything with `afx list` (oldest to newest, latest at the
bottom; last 20 by default) or `afx list <pattern>` to filter by
substring, uncapped. `-n <N>` overrides the count shown either way —
`afx list -n 5` for just the last 5, `afx list -s -n 3` for the 3 most
recent starred sessions. Every row gets a HASH column (the first 6
characters of its session id) that `afx go <hash>` resumes directly — so
a session never needs an `afx star` at all to be one command away — and
starred rows get a `*` beside their hash. `afx list -s`/`--starred`
narrows the same listing to just starred sessions. `afx list -d`/`--dir`
narrows it to sessions whose directory matches `$PWD` exactly — for "what
have I run from here?" after `cd`-ing somewhere. The default view is a
`git log --oneline`-style table: it hides ACCOUNT, shows just the dir's
basename, shortens SUMMARY to keep things narrow (preferring the
manual note over the auto-summary when a session has one), and trails
with an AGE column (`3h`, `2d`, falling back to `Jul 20` or `Jul 20
2025` past a week — kubectl's `AGE` convention) instead of a full
timestamp, plus a PROMPTS column: how many real user prompts that
session had. `afx list -l`/`--long` is `git log`-style instead — one
paragraph block per session, newest first (like real `git log`, the
reverse of the oneline table's oldest-first order), with the full
session id, account, full path, the exact `Date:`, and the note if set,
else the longer LLM-generated `detail`, else the short `summary`, wrapped
like a commit body. `-r`/`--reverse` flips whichever of those is the
default order for the view in use — `afx list -r` puts the newest
session at the top of the table, `afx list -l -r` matches real
`git log --reverse` and puts the oldest session first. Like git, both
views color the hash (and mark) and page through `$PAGER`/`less` when
run at a terminal — plain, unpaged text otherwise (piping to a file or
another command), and `NO_COLOR=1` turns colors off. Colors are drawn
from ORNL's brand palette and come in a `dark` variant (default, for a
dark terminal background) and a `light` one; set `AFX_PALETTE=light` in
the environment, or add the same line to `~/.afx/settings` (a small
shell file sourced automatically, if present), to switch. Want an exact
shade instead of one of the two built-ins? Set `AFX_HASH_COLOR` the same
way, to `#RRGGBB`, `RRGGBB`, or `R,G,B` — it overrides just the hash
color, regardless of `AFX_PALETTE`. True 24-bit color is only used when
`$COLORTERM` is `truecolor`/`24bit`; otherwise every color (built-in or
custom) is rendered as the nearest of xterm's standard 256 colors, which
basically every terminal claiming 256-color support handles correctly.
`make uninstall-claude-hook` removes all three hooks.

The SessionEnd hook itself always returns in well under a second: it
writes the heuristic summary synchronously, then — if an LLM summary is
wanted — launches a fully detached background job (`afx-claude-summarize-async`,
via `setsid`) that asks the LLM and patches the row in place once it's
ready. This matters because SessionEnd hooks get killed if they run too
long; a stalled or failed LLM call just leaves the heuristic summary in
place — the hook itself never waits on it.

### Codex

`make install-codex-hook` registers the same `SessionEnd` and
`UserPromptSubmit` behavior for Codex, in every `~/.codex*` `hooks.json`
(each backed up to `.bak` first, same as `install-claude-hook`). Codex sessions
then show up in `afx list`/`afx star`/`afx go` automatically, the same way
Claude Code sessions already do, instead of needing a manual `afx star`
run from a plain shell right after the session ends (see "Multiple
accounts and tools" below for that fallback). The async recap asks Codex
itself for the summary/detail, via `codex exec --ephemeral` (so the recap
call never persists its own rollout file or shows up in `afx list`);
`AFX_SUMMARY_MODEL` overrides its model the same way, but — unlike
Claude's default of `haiku`, a stable cheap-tier alias every account has —
there's no equivalent universal alias for `codex exec -m`, so leaving
`AFX_SUMMARY_MODEL` unset just uses whatever model is already configured
in `config.toml`. `make uninstall-codex-hook` removes both hooks.
Installing a new hook changes what Codex will run non-interactively, so
expect a one-time prompt to trust it the next time an interactive Codex
session hits it.

There's no Codex equivalent of the `PostToolUse`/background-job hook
below — Codex's shell tool has no `run_in_background`-style flag to key
off of, so `afx jobs` stays Claude Code-only.

### Gemini

`make install-gemini-hook` registers the equivalent hooks for Gemini CLI
in `~/.gemini/settings.json` (backed up to `.bak` first). Gemini has no
`UserPromptSubmit` event; its `BeforeAgent` event ("after user submits a
prompt, before planning") is the equivalent and carries the same
`prompt`/`session_id`/`transcript_path`/`cwd` fields. `make
uninstall-gemini-hook` removes both hooks. Gemini's own hook-trust model
only warns about *project*-level hooks (`./.gemini/settings.json`); a
user-level hook like this one runs immediately, no first-use prompt.

Two real differences from Claude/Codex, both because Gemini's session
storage doesn't give afx a formula to reconstruct a transcript path from
just a session id and home the way `<claude-home>/projects/<munged-cwd>/
<sid>.jsonl` or `<codex-home>/sessions/<date>/*<sid>.jsonl` do:

- The row also stores the exact `transcript_path` the hook reported, and
  `afx go` resumes a Gemini session with `gemini --session-file <path>`
  instead of an id-based resume.
- There's no plain-shell `afx star` fallback and no `afx find` support for
  Gemini sessions — both need to locate a session transcript from just its
  cwd, and Gemini's session files don't record cwd anywhere outside the
  hook payload itself. A Gemini session only shows up in `afx list` if the
  hook was installed and running when it happened.

There's also no equivalent of `codex exec --ephemeral` for the async
recap: Gemini CLI has no flag to skip persisting a session, so
`afx-gemini-summarize-async`'s own `gemini -p ... --output-format json`
call does leave behind a small throwaway session file (harmless — the
same `AFX_IN_HOOK` recursion guard every hook uses keeps it out of
`afx list`, it's just not fully invisible the way Codex's recap call is).
Gemini also has no `run_in_background`-style tool flag, so — same as
Codex — `afx jobs` doesn't cover it, and there's no per-account home
override to support multiple Gemini accounts the way `CLAUDE_CONFIG_DIR`/
`CODEX_HOME` do.

### Antigravity (`agy`)

`make install-agy-hook` registers an `afx` entry in
`~/.gemini/config/hooks.json` (backed up to `.bak` first; other named hooks
in the file are left alone). `make uninstall-agy-hook` removes it. agy hooks
are a different system from Gemini CLI's `settings.json` hooks, and agy has
neither `SessionEnd` nor `UserPromptSubmit`, so:

- `PreInvocation` seeds the row after the first prompt (reason
  `in_progress`). It fires before *every* model call, so the hook acts only
  when `invocationNum` is 0 and no row exists yet.
- `Stop` (the end of each turn) writes the real row, and rewrites it after
  every turn. The LLM recap is debounced: it runs after the first turn and
  then on every 5th prompt, not every turn. A session that dies mid-turn
  keeps its `in_progress` row.

Hooks run synchronously on agy's critical path, so both have short timeouts
and always print `{}` (agy parses hook output as strict protojson).
Subagent conversations (`rootConversationId` differing from
`conversationId`) are skipped.

Unlike Gemini CLI, agy's transcript path is a pure function of home and
conversation id (`<home>/brain/<id>/.system_generated/logs/
transcript_full.jsonl`, where home is `~/.gemini/antigravity-cli`), so rows
store no `transcript` field. `afx go` resumes with `agy --conversation
<id>`, and `afx rm -D` deletes through `agy conversations clean`. The async
recap uses `agy -p ... --output-format json` and deletes its own throwaway
conversation afterwards. As with Gemini, there's no plain-shell `afx star`
fallback, no `afx jobs`, no multi-account support, and `afx port`/
`afx export`/`afx push` don't read agy transcripts yet.

### Grok

`make install-grok-hook` writes `hooks/afx.json` in every `~/.grok*` home,
registering `UserPromptSubmit`, `SessionEnd`, and `PostToolUse` (background
commands, for `afx jobs`). `make uninstall-grok-hook` removes it. Grok only
runs your hooks in folders you have trusted.

Grok also runs the hooks in `~/.claude/settings.json`. afx's Claude hooks
exit at once under Grok, and `install-grok-hook` repairs rows they mislabeled
before (the previous journal is kept as `sessions.jsonl.bak`).

`afx go` resumes with `GROK_HOME=<home> grok --resume <id>`, and `star`,
`find`, `rm -D`, `port` (both directions), and `export` work. They read each
session's `chat_history.jsonl`, which Grok may rewrite when it compacts a
long conversation. The recap runs `grok --prompt-file` at low reasoning effort
and deletes its throwaway session; set `AFX_GROK_SUMMARY_MODEL` to choose its
model. `AFX_GROK_HOMES` or `GROK_HOME` override which homes are searched.
`afx push`/`cp`/`mv`/`scp`/`rsync` remain Claude Code only.

## Campaigns: where everything stands (`afx brief`)

Sessions pile up fast, but the work behind them usually falls into a few
long-running campaigns. `afx brief` is the morning view: for each campaign,
the sessions touched recently that are still open, newest first, with each
one's open to-dos and the HASH that `afx go` resumes.

```bash
afx campaign add turbulence MaxEnt sampling and SICKLE --dir ~/turbulence
afx campaign add exadigit ExaDigiT and RAPS --dir ~/exa --dir ~/latex/hpc-oda-26
afx campaign classify          # one-time backfill of older sessions (LLM, ~4 at a time)
afx brief                      # last 14 days; -d DAYS, -c NAME, -n N per campaign, -a with done
afx brief --for agent          # only to-dos an agent can finish and check alone (--agent)
afx brief --for human          # only to-dos that need you: decisions, approvals, people (--human)
```

```
exadigit  ExaDigiT and RAPS  last 1h · 2 open, 0 done
  active   90cbeed  1h    hpc-cooling-surrogate   Audited Frontier HPC telemetry; identified...
      → agent: Verify Sun et al. 2024 DOI and Figshare cooling records directly
      → you: Decide whether to re-download the missing Frontier telemetry
  waiting  9726979  18h   raps                    Integrating the live shell into RAPS
```

A session's campaign is, in order: its `afx tag`, the campaign whose
`--dir` it ran under (longest match wins), the LLM's guess, otherwise
`unfiled`. Campaigns are resolved when `afx brief` runs, never stored, so
adding a campaign or a dir regroups every past session at once. The
unfiled section lists its most common directories, which tells you which
campaign or `--dir` to add next.

- `afx tag [hash] <campaign>` files a session by hand, for when the
  directory gets it wrong (afx work done from inside a science repo, say).
  Use `afx tag <hash> none` to hide a session from `afx brief` and
  `afx tag <hash> -` to clear a tag. Inside a session, `! afx tag <campaign>`
  tags that session.
- `afx close [hash...]` marks sessions done so they stop showing as open.
  If you resume a closed session and end it again, it gets re-classified.
- `afx campaign list | rm <name> | edit` manage the registry,
  `~/.afx/campaigns.json` (`$AFX_CAMPAIGNS`).

State and to-dos come from the Claude SessionEnd hook's async job, which
also makes a second LLM call ($AFX_SUMMARY_MODEL, haiku by default; or
any command in `$AFX_CLASSIFY_CMD` that reads a prompt on stdin). That
call returns a headline, a campaign guess, a state (`active`, `waiting`,
`blocked` or `done`) and up to three open to-dos, each tagged `agent`
(a coding agent can finish it alone and the result is easy to check) or
`human` (a decision, approval, email, access, or long output to read;
also the default when the model is unsure). Sessions classified before
tagging existed show untagged to-dos, which `--for` leaves out until
`afx campaign classify --redo` tags them. They go into
`~/.afx/meta.jsonl` (`$AFX_META`), keyed by session id, together with
the machine's hostname. `sessions.jsonl` is left alone on purpose,
because every hook that rewrites a row there spells out its fields.
`AFX_AUTOCLASSIFY=0` turns this off. Codex and Gemini sessions aren't
classified at exit yet; they still group by directory, and
`afx campaign classify` picks them up.

The hostname is recorded for cross-machine use: a session from another
machine shows `@host` after its summary. Syncing journals between
machines is the next step and isn't built yet.

## Python environment map (`afx env`)

The same project lives at different paths, and needs a different venv or
conda env, on every machine you work from. That does not belong in a repo's
CLAUDE.md, so afx keeps it per machine in `~/.afx/envs.jsonl` (one JSON
object per line: `name`, `python`, `activate`, `repos`, `notes`; never synced).

```bash
afx env discover                 # find venvs (pyvenv.cfg) and conda envs under $HOME
afx env discover --write         # ...and register them (a project's .venv is named
                                 # after the project and mapped to its directory)
afx env discover --prune         # list registered envs whose python is gone; with
                                 # --write, remove them (combine: --prune --write)
afx env add <name> <python> [--repo <dir>]... [--activate <cmd>] [--notes <text>]
afx env list [--json]
afx env which [--dir|--activate|--json] [name|path]   # default: $PWD
afx env rm <name>
```

`afx env which` picks the env whose `--repo` directory is the longest prefix
of the path, so a subdirectory of a mapped repo resolves to it. The
interpreter path is stored as given and never symlink-resolved (a venv's
`python` points outside the venv).

To make agents actually follow it, `make install-env-hook` (Claude Code
only, opt-in, not part of `install-hooks`) registers a PreToolUse hook that
refuses a bare `python`/`pip`/`pytest` in a mapped directory and tells the
agent which interpreter to use. It stays silent when no env is mapped or the
command already picks one (the env's bin dir, an `activate` script, or
`uv`/`conda`/`mamba`/`poetry`/`pixi run`). The same target installs a small
`afx-env` skill into each `~/.claude*/skills/` so the agent knows to run
`afx env which`. `make uninstall-env-hook` removes both.

In a repo's CLAUDE.md, nothing machine-specific is needed.

## Background job tracking

`make install-claude-hook` also registers a `PostToolUse` hook, matched to just
the `Bash` tool so it's a no-op for every other tool call. It fires after
every Bash call and, when that call was made with `run_in_background:
true`, appends a row (`date`, `session_id`, `dir`, `command`) to
`~/.afx/jobs.jsonl` (override with `$AFX_JOBS`) — a foreground command is
never logged. This is for "I kicked something off last night across four
or five sessions, which one was it?": browse the log with `afx jobs`
(see Usage above), which resumes into the right session the same way
`afx list`/`afx find` do — no need to remember any wording, since the
hook already recorded it as it happened. Like the SessionEnd hook, this
always returns immediately (PostToolUse fires after the tool result is
already back with Claude, so there's nothing to block).

## Multiple accounts and tools

Each row records which tool it belongs to (`claude` or `codex`) and the
home dir its session lives in (`CLAUDE_CONFIG_DIR` / `CODEX_HOME`, e.g.
`~/.claude-personal` vs `~/.claude-work`). `afx go` dispatches accordingly —
`CLAUDE_CONFIG_DIR=... claude --resume` or `CODEX_HOME=... codex resume` —
so sessions from every account and both tools share one file, and
`afx list` shows an ACCOUNT column for each (plus an AGENT column, but
only when starred sessions from both `claude` and `codex` actually
coexist — otherwise it's dropped as a repeated no-op value).

When saving from inside a Claude Code session, the session's own id and
config dir are used (Codex doesn't export a session id to child shells, so
there's no Codex equivalent). With `make install-codex-hook` installed,
Codex sessions get a row written automatically as they happen — the same
as Claude Code — so this manual guessing is only needed for a Codex
session that ended before the hook was installed, or when running without
the hook at all. When guessing from a plain shell, `afx star`
searches every existing `~/.claude*` and `~/.codex*` home and takes the
newest session for the current dir, whichever tool it came from. Codex has
no per-project session layout, so its side of the search scans recent
rollout files for a matching `cwd`. Restrict or reorder candidates with
`AFX_CONFIG_DIRS` / `AFX_CODEX_HOMES` (colon-separated).
