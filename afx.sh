# afx — a CLI for coding-agent sessions (Claude Code, Codex, Gemini CLI, and Antigravity), and the
# client for artifax.dev.
# Source from .bashrc:  source ~/.local/bin/afx.sh
#
# A fork of xmarks (github.com/whbrewer/xmarks), rebranded and rebuilt as
# artifax.dev's own CLI. xmarks' single-letter commands (xs/xg/xl/...)
# become one dispatcher, `afx`, with two-word subcommands:
#
#   afx star [hash] [note...]   star/un-star (toggle). Inside a session,
#                          plain `afx star` stars it, no hash needed.
#                          Outside one, `afx star <hash>` targets any
#                          session by its `afx list` HASH; a bare
#                          `afx star` guesses the newest session for
#                          $PWD instead. Starring an already-starred
#                          session un-stars it (and clears its note).
#                          [note...] overwrites the auto summary/detail;
#                          cleared on un-star.
#   afx go [hash]          cd to its dir and resume the session (any
#                          session's HASH from `afx list`, starred or not)
#   afx list [-l|--long] [-s|--starred] [-r|--reverse] [-a|--all] [-d|--dir]
#            [-n N] [pattern]
#                          every session, oldest to newest (latest at
#                          the bottom); each row's HASH is an `afx go`
#                          shortcut, starred rows get a * beside it.
#                          Last 20 by default ($AFX_LIST_LIMIT overrides
#                          that default); sessions run from a directory
#                          literally named "tmp", or under $TMPDIR, /tmp,
#                          /var/tmp, /dev/shm or $AFX_HIDE_DIRS (colon-
#                          separated), are hidden by default
#                          too (one-shot/background runs tend to land
#                          there); -s limits to starred sessions,
#                          -d limits to sessions run from $PWD, a
#                          pattern filters (any of these lift the cap);
#                          -a shows every session, uncapped, tmp dirs
#                          included; -n N
#                          overrides the count shown either way; -l
#                          shows a git-log-style paragraph per session
#                          instead of the oneline table, newest session
#                          first (like real `git log`, unlike the
#                          oneline table above); -r reverses whichever
#                          of those is the default order
#   afx status             is this session / directory starred?
#   afx rm [-D] <hash>     permanently delete a session's row (unlike
#                          un-starring via `afx star`, this drops it from
#                          `afx list` entirely -- summary/detail/note gone
#                          for good). Asks for confirmation first. The row
#                          is bookkeeping only -- the transcript itself
#                          survives on disk and stays resumable via a bare
#                          `claude --resume <sid>` -- unless -D is also
#                          given, which deletes that transcript file too
#                          (unrecoverable; mirrors git branch's -d/-D).
#   afx find [-n N] [-r] <pattern>
#                          search every session's actual transcript --
#                          not just `afx list`'s summary/note/detail --
#                          for a real user prompt matching pattern.
#   afx jobs [-n N] [-r] [pattern]
#                          list background jobs (Bash calls made with
#                          run_in_background: true) across every session,
#                          oldest first.
#   afx push [hash] [--project <id>] [--allow-secret <finding-id>]...
#                          push a Claude Code session to artifax.dev
#                          (artifax.dev's PLAN-SESSIONS.md), then also sync
#                          this project's local memory (Claude's own
#                          auto-memory files under this dir's memory/,
#                          filtered to type: project/reference only -- see
#                          _afx_push_memory). Needs $ARTIFAX_API_TOKEN (a
#                          personal access token with the sessions:write
#                          scope -- see the artifax-publish skill for how to
#                          create one -- plus projects:write unless
#                          --project is given, plus memory:write if there's
#                          local memory to sync).
#                          --project is optional: omit it (and
#                          $ARTIFAX_PROJECT_ID) and afx first checks whether
#                          this exact session, or this directory/repo, has
#                          already been pushed before (~/.afx/session-
#                          projects.json and ~/.afx/dir-projects.json,
#                          respectively) and reuses that project if so;
#                          only a directory/repo that's never been pushed
#                          gets a fresh project of one. Either way the
#                          project used is recorded under both maps, so a
#                          later `afx push [hash]` -- from the same session
#                          or a brand-new one in the same repo -- lands back
#                          in that same project without needing --project
#                          again. Runs a
#                          client-side secret scan first and refuses to push
#                          outright on any high-confidence finding (fix the
#                          transcript, or re-run with
#                          --allow-secret <finding-id> for each finding
#                          you've reviewed and want to push anyway), then
#                          aliases every occurrence of the project's parent
#                          directory, hostname, and OS username to
#                          `<project>`/`<host-1>`/`<user>`, and truncates
#                          oversized tool output, before any of it leaves
#                          the machine. Only Claude Code sessions are
#                          supported right now. $ARTIFAX_API_URL overrides
#                          the API host (default https://artifax.dev).
#   afx pull <project-id-or-hash> [session-id-prefix] [--into <dir>]
#                          the inverse of push: pull a session back down
#                          from artifax.dev and make it resumable here,
#                          then also writes the project's memory (if the
#                          token has memory:read; skipped otherwise) into
#                          this dir's own local memory/, so a teammate
#                          pulling on a fresh machine gets the same
#                          accumulated project context available to their
#                          own future sessions, not just the raw history.
#                          Needs $ARTIFAX_API_TOKEN with the sessions:read
#                          scope. The first argument takes either a real
#                          artifax project id, OR the exact same local HASH
#                          `afx push <hash>` used -- resolved server-side
#                          via GET /api/v1/sessions to the project it lives
#                          in, so push and pull can share one identifier.
#                          session-id-prefix is a prefix of the
#                          *artifax* session id (the one `afx push`'s own
#                          "pushed: <id>" line prints), not a local
#                          `afx list` HASH -- omit it when the project has
#                          exactly one session, `afx pull` lists the
#                          candidates when there's more than one to choose
#                          from. `--into <dir>` picks where it lands
#                          (default $PWD).
#   afx cp <hash> <dest-home>
#                          copy a project's Claude Code sessions to a
#                          different local account -- e.g.
#                          `afx cp abc123 work` copies every session for
#                          that project (not just abc123) from its
#                          current CLAUDE_CONFIG_DIR into
#                          ~/.claude-work, registers it there so
#                          `claude --resume` can find it, and repoints
#                          those sessions' `afx go`/`afx list` entries at
#                          the new home. dest-home is either a literal
#                          path (works for any config dir, whatever it's
#                          named -- CLAUDE_CONFIG_DIR isn't required to
#                          follow the ~/.claude-<name> convention) or an
#                          account short name, resolved against every
#                          home afx already knows about (same accounts
#                          `afx list`'s ACCOUNT column shows), falling
#                          back to the ~/.claude(-<name>) convention only
#                          as a last resort. Unlike push/pull this never
#                          touches the network -- it's a plain
#                          same-machine copy, and the source is left in
#                          place; delete it yourself once the destination
#                          is confirmed working. Note that `afx list`
#                          only ever tracks one `home` per session, so
#                          right after a cp it shows the *destination*,
#                          even though the source's files are still
#                          sitting there untouched, just unlisted.
#   afx mv <hash> <dest-home>
#                          same as `afx cp`, but a real move: copies the
#                          project exactly like cp does, verifies every
#                          file landed byte-for-byte (`diff -rq`, not
#                          just a successful `cp` exit code), registers +
#                          repoints sessions.jsonl the same way, and only
#                          then deletes the source project directory --
#                          never before the copy verifies, so an
#                          interrupted or partial copy always leaves the
#                          original untouched rather than losing
#                          anything. Confirms first, since the delete has
#                          no undo. Use this instead of cp when you don't
#                          want an untracked, orphaned copy of the
#                          project left behind in the old account.
#
# All state lives in one file, ~/.afx/sessions.jsonl (one JSON object
# per line, one per session, override with $AFX_SESSIONS):
#   {date, session_id, dir, home, tool, reason, summary, detail, starred,
#    note, transcript}
# transcript is only ever set for tool "gemini" -- unlike Claude/Codex,
# Gemini has no formula to derive a session's transcript path from its id
# and home, so afx-gemini-sessionend stores the exact path afx go needs
# to resume it (`gemini --session-file <path>`). Antigravity ("agy") rows
# don't need it: <home>/brain/<sid>/.system_generated/logs/transcript_full.jsonl
# is a pure function of home and id, and `agy --conversation <sid>` resumes.
# date/reason/summary are auto-tracked by the hooks: the UserPromptSubmit
# hook seeds a row right after the first prompt (reason "in_progress",
# summary = that prompt's own text, no LLM call), so a session that dies
# without a clean exit -- a dropped SSH connection, say -- still shows up
# instead of vanishing entirely; SessionEnd overwrites reason/summary with
# the real outcome (a heuristic first message, patched in place with an
# LLM summary shortly after, unless AFX_AUTOSUMMARY=first). That same
# LLM pass also writes detail, a longer commit-message-style paragraph
# (what was done, key decisions, outcome) -- summary stays a short
# one-liner for the table, detail is only ever shown in `afx list -l`'s
# per-session view, since it doesn't fit a table row.
# starred/note are only ever touched by `afx star`, which toggles starred
# and clears note on un-star. note is optional free text that, when
# given, always wins over detail/summary for display; when absent,
# listings fall back to detail, then the short auto summary -- so a
# session never needs a manual description to be meaningfully listed.
# Grok ("grok") rows resume with `grok --resume <sid>` under GROK_HOME=home.
# tool is "claude", "codex", "gemini", "agy", or "grok" (default "claude") and home is
# the CLAUDE_CONFIG_DIR / CODEX_HOME / ~/.gemini / ~/.gemini/antigravity-cli
# the session lives in, so
# sessions from different accounts and tools coexist and resume
# correctly. Gemini has no env var to point it at a different home, so
# there's no multi-account support for it the way Claude/Codex have (same
# for agy).
#
# Candidate homes when guessing: $AFX_CONFIG_DIRS (colon-separated)
# else every existing ~/.claude*; $AFX_CODEX_HOMES else $CODEX_HOME
# else every existing ~/.codex*. $AFX_SUMMARY_MODEL picks the model the
# SessionEnd hook's background job uses for summary/detail (default
# haiku, the cheapest/fastest tier); see hooks/afx-claude-summarize-async.

# Resolved inside each function (not at source time): Claude Code's shell
# snapshots restore functions but not unexported variables, so a top-level
# assignment would be lost in `!` shells inside sessions.

# Portable `tac` (reverse lines): macOS/BSD has no tac, but has `tail -r`.
if command -v tac >/dev/null 2>&1; then
  _afx_tac () { tac; }
else
  _afx_tac () { tail -r; }
fi

# One-time setup: creates ~/.afx if it doesn't exist, and -- the first
# time afx ever runs on a machine that already has xmarks state -- imports
# ~/.xmarks/sessions.jsonl into ~/.afx/sessions.jsonl so switching from
# xmarks to afx doesn't lose starred sessions or history. Copies rather
# than moves: xmarks keeps working independently of afx from then on, the
# two just diverge. Cheap and idempotent -- safe to call from every
# command; once ~/.afx/sessions.jsonl exists this is just a stat check.
_afx_migrate () {
  local dir="$HOME/.afx"
  mkdir -p "$dir"
  if [ ! -e "$dir/sessions.jsonl" ] && [ -f "$HOME/.xmarks/sessions.jsonl" ]; then
    command cp -f "$HOME/.xmarks/sessions.jsonl" "$dir/sessions.jsonl"
  fi
}

_afx_claude_dirs () {
  if [ -n "${AFX_CONFIG_DIRS:-}" ]; then
    printf '%s\n' "$AFX_CONFIG_DIRS" | tr ':' '\n'
  else
    local d
    for d in "$HOME"/.claude "$HOME"/.claude-*; do
      [ -d "$d/projects" ] && printf '%s\n' "$d"
    done
  fi
}

_afx_codex_homes () {
  if [ -n "${AFX_CODEX_HOMES:-}" ]; then
    printf '%s\n' "$AFX_CODEX_HOMES" | tr ':' '\n'
  elif [ -n "${CODEX_HOME:-}" ]; then
    printf '%s\n' "$CODEX_HOME"
  else
    local d
    for d in "$HOME"/.codex "$HOME"/.codex-*; do
      [ -d "$d/sessions" ] && printf '%s\n' "$d"
    done
  fi
}

_afx_grok_homes () {
  if [ -n "${AFX_GROK_HOMES:-}" ]; then
    printf '%s\n' "$AFX_GROK_HOMES" | tr ':' '\n'
  elif [ -n "${GROK_HOME:-}" ]; then
    printf '%s\n' "$GROK_HOME"
  else
    local d
    for d in "$HOME"/.grok "$HOME"/.grok-*; do
      [ -d "$d/sessions" ] && printf '%s\n' "$d"
    done
  fi
}

# Grok keeps one directory per session:
# <home>/sessions/<url-encoded cwd>/<sid>/{chat_history.jsonl,summary.json,...}
# afx treats chat_history.jsonl as the transcript. Grok may rewrite it when it
# compacts a long conversation, so the earliest turns can drop out of it.
_afx_grok_transcript () {
  # $1 home, $2 session id. Prints nothing if there's no such session.
  find "$1/sessions" -mindepth 3 -maxdepth 3 -path "*/$2/chat_history.jsonl" -print -quit 2>/dev/null
}

_afx_is_grok () {
  case "$1" in */sessions/*/chat_history.jsonl) return 0 ;; *) return 1 ;; esac
}

# "user<US>text" / "assistant<US>text" lines for a grok transcript ($1), one
# per message, newlines flattened. What the user typed is wrapped in
# <user_query>; other user-role entries are context Grok injected itself.
_afx_grok_messages () {
  jq -r '
    def flat: gsub("[\n\r\t\u001f]"; " ") | sub("^ +"; "") | sub(" +$"; "");
    def text: if (.content | type) == "string" then .content
              else ([.content[]? | select(.type == "text") | .text] | join("\n")) end;
    if .type == "user" and .synthetic_reason == null then
      text | select(test("<user_query>"))
      | sub("^.*?<user_query>"; ""; "m") | sub("</user_query>.*$"; ""; "m")
      | "user\u001f" + flat
    elif .type == "assistant" then
      text | flat | select(length > 0) | "assistant\u001f" + .
    else empty end
  ' "$1" 2>/dev/null
}

_afx_grok_latest () {
  # Newest grok session for cwd $2 under home $1.
  local f
  while IFS= read -r f; do
    if [ "$(jq -r '.info.cwd // empty' "${f%/*}/summary.json" 2>/dev/null)" = "$2" ]; then
      printf '%s\n' "$f"; return 0
    fi
  done < <(find "$1/sessions" -mindepth 3 -maxdepth 3 -name chat_history.jsonl -exec ls -t {} + 2>/dev/null | head -200)
  return 1
}

# True when the calling shell belongs to a Grok session. Grok exports
# GROK_SESSION_ID to its tool shells, but either agent can be launched from
# the other and inherit its id, so with both set the nearer process wins.
_afx_in_grok () {
  [ -n "${GROK_SESSION_ID:-}" ] || return 1
  [ -n "${CLAUDE_CODE_SESSION_ID:-}" ] || return 0
  local pid="$$" comm
  while [ "${pid:-0}" -gt 1 ]; do
    comm="$(ps -o comm= -p "$pid" 2>/dev/null)"
    case "${comm##*/}" in
      grok*) return 0 ;;
      claude*) return 1 ;;
    esac
    pid="$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')"
  done
  return 1
}

# Fixes rows the Claude Code hooks wrote for Grok sessions (Grok also runs
# ~/.claude/settings.json hooks): tool "claude", home pointing at the
# session's updates.jsonl, summary "-". Run by make install-grok-hook.
_afx_grok_repair () {
  local f="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}" bad sid home t first n fixed=0
  [ -s "$f" ] || return 0
  bad="$(jq -r 'select((.tool // "claude") == "claude" and ((.home // "") | test("/sessions/[^/]+/[^/]+/updates\\.jsonl$")))
                | [.session_id, (.home | sub("/sessions/[^/]+/[^/]+/updates\\.jsonl$"; ""))] | join("\u001f")' "$f")"
  [ -n "$bad" ] || return 0
  command cp -f "$f" "$f.bak"
  _afx_lock "$f"
  while IFS=$'\x1f' read -r sid home; do
    t="$(_afx_grok_transcript "$home" "$sid")"
    first=""; n=0
    if [ -n "$t" ]; then
      first="$(_afx_first_msg "$t")"
      n="$(_afx_grok_messages "$t" | grep -c "^user")"
    fi
    jq -c --arg s "$sid" --arg h "$home" --arg first "$first" --argjson n "${n:-0}" '
      if .session_id == $s then
        .tool = "grok" | .home = $h | .prompts = $n
        | if $first != "" and (.summary // "-") == "-" then .summary = $first else . end
      else . end' "$f" > "$f.tmp" && command mv -f "$f.tmp" "$f" && fixed=$((fixed + 1))
  done <<<"$bad"
  _afx_unlock "$f"
  echo "afx: repaired $fixed grok session row(s) in $f (previous copy: $f.bak)"
}

_afx_proj_dir () {
  # Claude Code stores sessions under <config_dir>/projects/<munged cwd>,
  # where every non-alphanumeric character of the cwd becomes '-'.
  printf '%s/projects/%s' "$1" "$(printf '%s' "$2" | sed 's/[^A-Za-z0-9]/-/g')"
}

_afx_codex_latest () {
  # Newest codex session for cwd $2 under home $1. Codex files are date-
  # organized with no per-project dir, so scan newest-first (path order is
  # chronological) and match session_meta.cwd on line one.
  local f
  while IFS= read -r f; do
    if [ "$(head -1 "$f" | jq -r '.payload.cwd // empty' 2>/dev/null)" = "$2" ]; then
      printf '%s\n' "$f"; return 0
    fi
  done < <(find "$1/sessions" -name '*.jsonl' 2>/dev/null | sort -r | head -200)
  return 1
}

_afx_is_codex () {
  # Codex rollout files start with a session_meta record.
  head -c 200 "$1" 2>/dev/null | grep -q '"type":"session_meta"'
}

# Resolves a sessions.jsonl row's (tool, home, dir, sid) to the real
# transcript file on disk, defaulting an unset `home` the same way afx_go
# does. Used by anything that needs to read a transcript's actual content
# (afx_port, afx_export) rather than just resume it. Echoes
# "<resolved-home>\x1f<file-path>" on one line -- $home can't just be
# returned via exit status/stdout alone since callers need the defaulted
# value too (for the "not found" error message).
_afx_locate_transcript () {
  local tool="$1" home="$2" dir="$3" sid="$4" file
  if [ "$tool" = codex ]; then
    home="${home:-$HOME/.codex}"
    file="$(find "$home/sessions" -name "*$sid.jsonl" -print -quit 2>/dev/null)"
  elif [ "$tool" = grok ]; then
    home="${home:-$HOME/.grok}"
    file="$(_afx_grok_transcript "$home" "$sid")"
  else
    home="${home:-$HOME/.claude}"
    file="$(_afx_proj_dir "$home" "$dir")/$sid.jsonl"
  fi
  printf '%s\x1f%s\n' "$home" "$file"
}

_afx_hash_len () {
  # Shortest hash length (>=6) that's unique across every session id read
  # from stdin (one per line, blanks ignored). Codex's session ids are
  # time-ordered (ULID-style), so two Codex sessions started close
  # together collide at 6 hex characters far more often than Claude's
  # fully-random UUIDs do -- this extends just enough to disambiguate the
  # ids actually being displayed/looked up, instead of paying for a wider
  # HASH column unconditionally.
  local n
  n="$(jq -Rrs '
    (split("\n") | map(select(length > 0))) as $ids
    | ($ids | length) as $total
    | if $total == 0 then empty
      else
        ($ids | map(length) | max) as $maxlen
        | ([range(6; $maxlen + 1) | . as $n
            | select(($ids | map(.[0:$n]) | unique | length) == $total)] | first) // $maxlen
      end
  ' 2>/dev/null)"
  printf '%s' "${n:-6}"
}

_afx_account () {
  # Short display name for a home dir: ~/.claude-work → work; each tool's
  # standard home (~/.claude, ~/.codex, ~/.gemini, ~/.gemini/antigravity-cli) → default.
  local b; b="$(basename "$1")"
  case "$b" in
    .claude|.codex|.gemini|.grok|antigravity-cli) echo default ;;
    .claude-*) echo "${b#.claude-}" ;;
    .codex-*) echo "${b#.codex-}" ;;
    .grok-*) echo "${b#.grok-}" ;;
    *) echo "$b" ;;
  esac
}

# Resolves a dest-home argument (as taken by `afx cp`/`afx mv`) to an absolute
# config-dir path: a literal path always works, whatever the dir's actually
# named -- CLAUDE_CONFIG_DIR isn't required to follow the ~/.claude-<name>
# convention (e.g. ~/foo is a legal config dir). A bare word is resolved as an
# account short name against homes afx actually knows about
# (_afx_claude_dirs' enumeration, plus any .home already logged in
# sessions.jsonl, which covers an oddly-named dir afx has already seen a
# session from), not a hardcoded pattern -- only falling back to that
# pattern, as a convenience guess, when nothing real matches. Echoes the
# resolved path on success; on failure, reports why to stderr (including the
# list of known accounts) and returns 1 with nothing on stdout.
_afx_resolve_dest_home () {
  local dest_arg="$1"
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local dest_home=""
  case "$dest_arg" in
    /*) dest_home="$dest_arg" ;;
    "~"*) dest_home="${dest_arg/#\~/$HOME}" ;;
  esac

  local known_homes=""
  if [ -z "$dest_home" ]; then
    known_homes="$( { _afx_claude_dirs; [ -s "$SESSIONS_FILE" ] && jq -r 'select((.tool // "claude") == "claude") | .home' "$SESSIONS_FILE"; } | sort -u)"
    local h acct match_home=""
    while IFS= read -r h; do
      [ -n "$h" ] || continue
      acct="$(_afx_account "$h")"
      if [ "$acct" = "$dest_arg" ]; then
        if [ -n "$match_home" ] && [ "$match_home" != "$h" ]; then
          echo "afx: ambiguous account name '$dest_arg' -- matches both $match_home and $h; pass a full path instead" >&2
          return 1
        fi
        match_home="$h"
      fi
    done <<<"$known_homes"
    dest_home="$match_home"
    if [ -z "$dest_home" ]; then
      if { [ "$dest_arg" = default ] || [ "$dest_arg" = claude ]; } && [ -d "$HOME/.claude" ]; then
        dest_home="$HOME/.claude"
      elif [ -d "$HOME/.claude-$dest_arg" ]; then
        dest_home="$HOME/.claude-$dest_arg"
      fi
    fi
  fi

  if [ -z "$dest_home" ]; then
    echo "afx: no known account named '$dest_arg' -- pass a full path instead (e.g. ~/foo), or use one of the known accounts:" >&2
    printf '%s\n' "$known_homes" | while IFS= read -r h; do [ -n "$h" ] && echo "  $(_afx_account "$h")  ($h)" >&2; done
    return 1
  fi
  printf '%s\n' "$dest_home"
}

_afx_truncate () {
  # Truncate $1 to at most $2 chars total, ellipsis included, so the
  # displayed width never exceeds $2.
  local s="$1" max="$2"
  if [ "${#s}" -gt "$max" ]; then
    printf '%s...' "${s:0:$((max - 3))}"
  else
    printf '%s' "$s"
  fi
}

# Renders $1 as a double-quoted YAML flow scalar (used by afx_export's OKF
# frontmatter). A JSON string is already valid YAML double-quoted syntax --
# same backslash/quote/control-char escaping -- so jq's own string encoder
# does the job without a YAML library.
_afx_yaml_str () {
  jq -Rn --arg s "$1" '$s'
}

_afx_date_fmt () {
  # $1 = a stored "YYYY-MM-DD HH:MM" date, $2 = output format. GNU `date -d`
  # parses that directly; BSD/macOS date has no -d and needs the input
  # format spelled out via -j -f instead.
  date -d "$1" "$2" 2>/dev/null || date -j -f '%Y-%m-%d %H:%M' "$1" "$2" 2>/dev/null
}

_afx_relative_date () {
  # $1 = a stored "YYYY-MM-DD HH:MM" date, for `afx list`'s compact table
  # (`afx list -l` keeps the full timestamp). Falls back to the raw string
  # if it can't be parsed (e.g. a hand-edited row).
  local then_epoch now_epoch diff
  then_epoch="$(_afx_date_fmt "$1" +%s)" || { printf '%s' "$1"; return; }
  now_epoch="$(date +%s)"
  diff=$((now_epoch - then_epoch))
  if [ "$diff" -lt 60 ]; then
    printf 'now'
  elif [ "$diff" -lt 3600 ]; then
    printf '%dm' "$((diff / 60))"
  elif [ "$diff" -lt 86400 ]; then
    printf '%dh' "$((diff / 3600))"
  elif [ "$diff" -lt 604800 ]; then
    printf '%dd' "$((diff / 86400))"
  elif [ "$(_afx_date_fmt "$1" +%Y)" = "$(date +%Y)" ]; then
    _afx_date_fmt "$1" '+%b %d'
  else
    _afx_date_fmt "$1" '+%b %d %Y'
  fi
}

_afx_page () {
  # Page like git does: only when stdout is the terminal itself, so
  # `afx list | grep foo` or `afx list > file` still gets plain, unpaged
  # text. Honors $PAGER; falls back to `less -FRX` (-F: quit if it fits
  # one screen, -R: show color codes as color instead of garbage, -X:
  # don't clear the screen on exit) so scrollback isn't wiped; falls back
  # further to `cat` if neither is available. A bare `PAGER=less` (e.g.
  # set by /etc/profile on some systems) gets -FRX added too -- otherwise
  # it pages even single-screen output, unlike our own less fallback.
  if [ -t 1 ]; then
    if [ "${PAGER:-}" = less ]; then
      less -FRX
    elif [ -n "${PAGER:-}" ]; then
      $PAGER
    elif command -v less >/dev/null 2>&1; then
      less -FRX
    else
      cat
    fi
  else
    cat
  fi
}

_afx_display_dir () {
  # $1 = raw dir, $2 = "1" for the full ~-shortened path (`afx list -l`);
  # else just the basename, so default listings stay narrow.
  local dir="$1"
  case "$dir" in
    "$HOME") dir="~" ;;
    "$HOME"/*) dir="~${dir#"$HOME"}" ;;
  esac
  if [ "$2" != 1 ] && [ "$dir" != "~" ] && [ "$dir" != "/" ]; then
    dir="$(basename "$dir")"
  fi
  printf '%s' "$dir"
}

_afx_nearest_idx () {
  # Index into levels $2.. closest to value $1 (integer-only).
  local v="$1"; shift
  local best=0 bestd=100000 i=0 d lvl
  for lvl in "$@"; do
    d=$(( lvl - v )); [ "$d" -lt 0 ] && d=$(( -d ))
    [ "$d" -lt "$bestd" ] && { bestd=$d; best=$i; }
    i=$(( i + 1 ))
  done
  printf '%d' "$best"
}

_afx_256_nearest () {
  # Nearest xterm 256-color index for RGB $1 $2 $3 -- checks both the
  # 6x6x6 color cube (16-231) and the grayscale ramp (232-255) and picks
  # whichever lands closer, same approach terminal-color libraries use.
  # Integer-only so it needs no bc/python dependency.
  local r="$1" g="$2" b="$3" levels="0 95 135 175 215 255"
  local ri gi bi lv
  ri="$(_afx_nearest_idx "$r" $levels)"
  gi="$(_afx_nearest_idx "$g" $levels)"
  bi="$(_afx_nearest_idx "$b" $levels)"
  lv=($levels)
  local cr=${lv[ri]} cg=${lv[gi]} cb=${lv[bi]}
  local cube_index=$(( 16 + 36*ri + 6*gi + bi ))
  local cube_dist=$(( (r-cr)*(r-cr) + (g-cg)*(g-cg) + (b-cb)*(b-cb) ))

  local avg=$(( (r+g+b)/3 )) grays="" i
  for i in $(seq 0 23); do grays="$grays $(( 8 + 10*i ))"; done
  local gi2; gi2="$(_afx_nearest_idx "$avg" $grays)"
  local gray_index=$(( 232 + gi2 ))
  local gval=$(( 8 + 10*gi2 ))
  local gray_dist=$(( (r-gval)*(r-gval) + (g-gval)*(g-gval) + (b-gval)*(b-gval) ))

  if [ "$cube_dist" -le "$gray_dist" ]; then printf '%d' "$cube_index"
  else printf '%d' "$gray_index"; fi
}

_afx_fg () {
  # $1 $2 $3 = R G B. 24-bit truecolor only when $COLORTERM says the
  # terminal actually renders it -- tmux and a plain "xterm-256color"
  # TERM (still the common default, even on terminals that could do
  # better) routinely don't, and either drop \033[38;2;...m entirely or
  # render it as the wrong color, which is why AFX_PALETTE could look
  # like it wasn't doing anything. The 256-color fallback is understood
  # by effectively everything that claims 256-color support to begin with.
  case "${COLORTERM:-}" in
    truecolor|24bit) printf '\033[38;2;%d;%d;%dm' "$1" "$2" "$3" ;;
    *)                printf '\033[38;5;%dm' "$(_afx_256_nearest "$1" "$2" "$3")" ;;
  esac
}

_afx_parse_color () {
  # $1 as "#RRGGBB" / "RRGGBB" (hex) or "R,G,B" (decimal) -> prints
  # "R G B"; fails (no output) on anything else, including unset/empty,
  # so callers can `if rgb="$(_afx_parse_color "$x")"` to fall through to
  # a default.
  local c="${1//[[:space:]]/}"
  case "$c" in
    '#'[0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F])
      c="${c#'#'}"; printf '%d %d %d' "0x${c:0:2}" "0x${c:2:2}" "0x${c:4:2}" ;;
    [0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F][0-9a-fA-F])
      printf '%d %d %d' "0x${c:0:2}" "0x${c:2:2}" "0x${c:4:2}" ;;
    [0-9]*,[0-9]*,[0-9]*)
      printf '%s' "${c//,/ }" ;;
    *) return 1 ;;
  esac
}

_afx_first_msg () {
  # First real user message of a session file ($1), one line, trimmed.
  if _afx_is_grok "$1"; then
    _afx_grok_messages "$1" | sed -n $'s/^user\x1f//p'
  elif _afx_is_codex "$1"; then
    # Codex wraps each turn's user text in an item_completed event whose
    # item.type is UserMessage (not a top-level payload.type == "user_message"
    # -- that shape doesn't exist in current Codex rollouts, verified against
    # cli_version 0.149.1/0.151.0 rollout files).
    jq -r 'select(.type == "event_msg" and .payload.type == "item_completed"
                  and .payload.item.type == "UserMessage")
           | .payload.item.content[]? | select(.type == "text") | .text' "$1" 2>/dev/null
  else
    jq -r 'select(.type == "user" and .isSidechain != true)
           | .message.content
           | if type == "string" then .
             else (map(select(.type == "text") | .text) | join(" ")) end' \
        "$1" 2>/dev/null
  fi | sed 's/^[[:space:]]*//' | grep -v -e '^<' -e '^$' \
     | head -1 | tr '\t' ' ' | cut -c1-70
}

_afx_lock () {
  # Advisory lock so concurrent afx star/rm calls don't race on
  # sessions.jsonl. `mkdir` is atomic on every POSIX filesystem, unlike
  # `flock` -- which macOS doesn't ship and has no equivalent for by
  # default -- so this one primitive works on both. Waits up to ~5s for a
  # live holder; past that, assumes the holder died without cleaning up
  # (e.g. a killed shell) and reclaims the lock rather than deadlocking
  # every call after it.
  local lockdir="$1.lock.d" i=0
  while ! mkdir "$lockdir" 2>/dev/null; do
    i=$((i + 1))
    if [ "$i" -ge 50 ]; then
      rmdir "$lockdir" 2>/dev/null
      mkdir "$lockdir" 2>/dev/null
      break
    fi
    sleep 0.1
  done
}

_afx_unlock () {
  rmdir "$1.lock.d" 2>/dev/null
}

afx_star () {
  _afx_migrate
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local hash_len; hash_len="$([ -f "$SESSIONS_FILE" ] && jq -r '.session_id' "$SESSIONS_FILE" 2>/dev/null | _afx_hash_len)"
  # A hash prefix naming an existing session, given outside a session, is
  # consumed as the target; every other argument (in-session always, or
  # anything left after a hash) is note text.
  local session_id="${CLAUDE_CODE_SESSION_ID:-}" in_grok=0
  _afx_in_grok && { session_id="$GROK_SESSION_ID"; in_grok=1; }
  local arg1="${1:-}"
  local hash_arg=""
  if [ -z "$session_id" ] && [ -n "$arg1" ] && [ -s "$SESSIONS_FILE" ] \
       && jq -e --arg h "$arg1" 'select(.session_id | startswith($h))' "$SESSIONS_FILE" >/dev/null 2>&1; then
    hash_arg="$arg1"; shift
  fi
  local note="$*"
  local sid file home tool markdir="$(pwd -P)"
  if [ "$in_grok" = 1 ]; then
    tool=grok
    sid="$session_id"
    home="${GROK_HOME:-$HOME/.grok}"
    file="$(_afx_grok_transcript "$home" "$sid")"
    [ -n "$file" ] && markdir="$(jq -r '.info.cwd // empty' "${file%/*}/summary.json" 2>/dev/null)"
    markdir="${markdir:-$(pwd -P)}"
  elif [ -n "$session_id" ]; then
    # Running inside a Claude Code session (e.g. via `! afx star`): no
    # guessing, no hash needed -- always this exact session.
    # (Codex exports no session id to child shells, so no codex equivalent.)
    tool=claude
    sid="$session_id"
    home="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
    file="$(_afx_proj_dir "$home" "$(pwd -P)")/$sid.jsonl"
    # The shell may have cd'd away from the session's start dir; find the
    # session by id and mark its real cwd, so `afx go` lands in the right
    # place.
    [ -f "$file" ] \
      || file="$(find "$home/projects" -maxdepth 2 -name "$sid.jsonl" 2>/dev/null | head -1)"
    if [ -f "$file" ]; then
      markdir="$(grep -o '"cwd":"[^"]*"' "$file" | head -1 | cut -d'"' -f4)"
      markdir="${markdir:-$(pwd -P)}"
    fi
  elif [ -n "$hash_arg" ]; then
    # Target an existing session directly by its `afx list` HASH, wherever
    # it lives -- no cwd guessing needed.
    local line; line="$(jq -c --arg h "$hash_arg" 'select(.session_id | startswith($h))' "$SESSIONS_FILE" | tail -1)"
    sid="$(jq -r '.session_id' <<<"$line")"
    markdir="$(jq -r '.dir' <<<"$line")"
    home="$(jq -r '.home' <<<"$line")"
    tool="$(jq -r '.tool // "claude"' <<<"$line")"
  else
    # Newest session for this dir across all claude config dirs + codex homes.
    local d f files=()
    while IFS= read -r d; do
      files+=( "$(_afx_proj_dir "$d" "$(pwd -P)")"/*.jsonl )
    done < <(_afx_claude_dirs)
    while IFS= read -r d; do
      f="$(_afx_codex_latest "$d" "$(pwd -P)")" && files+=( "$f" )
    done < <(_afx_codex_homes)
    while IFS= read -r d; do
      f="$(_afx_grok_latest "$d" "$(pwd -P)")" && files+=( "$f" )
    done < <(_afx_grok_homes)
    file="$(ls -t "${files[@]}" 2>/dev/null | head -1)"
    [ -n "$file" ] || { echo "afx star: no claude/codex/grok sessions found for $(pwd -P)" >&2; return 1; }
    if _afx_is_grok "$file"; then
      tool=grok
      home="${file%/sessions/*}"
      sid="${file%/*}"; sid="${sid##*/}"
    elif _afx_is_codex "$file"; then
      tool=codex
      home="${file%/sessions/*}"
      sid="$(head -1 "$file" | jq -r '.payload.id')"
    else
      tool=claude
      home="${file%/projects/*}"
      sid="$(basename "$file" .jsonl)"
    fi
  fi
  # Preserve date/reason/summary/detail from any row the hooks already
  # wrote for this session -- only starred/note/dir/home/tool change here.
  # A brand-new row (no hook has run yet, or a codex session the hooks
  # never touch) falls back to the session's first message as its summary.
  local existing date reason summary detail starred existing_note
  existing="$([ -f "$SESSIONS_FILE" ] && jq -c --arg s "$sid" 'select(.session_id == $s)' "$SESSIONS_FILE" | tail -1)"
  if [ -n "$existing" ]; then
    date="$(jq -r '.date' <<<"$existing")"
    reason="$(jq -r '.reason // empty' <<<"$existing")"
    summary="$(jq -r '.summary // empty' <<<"$existing")"
    detail="$(jq -r '.detail // empty' <<<"$existing")"
    starred="$(jq -r '.starred // false' <<<"$existing")"
    existing_note="$(jq -r '.note // empty' <<<"$existing")"
  else
    date="$(date '+%F %H:%M')"
    reason=""
    summary="$(_afx_first_msg "$file")"
    detail=""
    starred=false
    existing_note=""
  fi
  # afx star toggles: starring an already-starred session un-stars it
  # instead of needing a separate command; un-starring always clears the
  # note (matching the old `xd`'s behavior), while (re-)starring keeps
  # whatever note was already there if none was typed just now.
  local new_starred=true
  [ "$starred" = true ] && new_starred=false
  if [ "$new_starred" = true ]; then
    [ -n "$note" ] || note="$existing_note"
  else
    note=""
  fi
  _afx_lock "$SESSIONS_FILE"
  {
    [ -f "$SESSIONS_FILE" ] && jq -c --arg s "$sid" 'select(.session_id != $s)' "$SESSIONS_FILE"
    jq -nc --arg date "$date" --arg sid "$sid" --arg dir "$markdir" \
      --arg home "$home" --arg tool "$tool" --arg reason "$reason" --arg summary "$summary" \
      --arg detail "$detail" --argjson starred "$new_starred" --arg note "$note" \
      '{date: $date, session_id: $sid, dir: $dir, home: $home, tool: $tool,
        reason: (if $reason == "" then null else $reason end),
        summary: (if $summary == "" then null else $summary end),
        detail: (if $detail == "" then null else $detail end),
        starred: $starred,
        note: (if $note == "" then null else $note end)}'
  } > "$SESSIONS_FILE.tmp" && command mv -f "$SESSIONS_FILE.tmp" "$SESSIONS_FILE"
  _afx_unlock "$SESSIONS_FILE"
  if [ "$new_starred" = true ]; then
    echo "starred ${sid:0:$hash_len} → $sid  [$tool/$(_afx_account "$home")]  ($markdir)"
  else
    echo "unstarred ${sid:0:$hash_len} (session kept — see afx list)"
  fi
}

afx_go () {
  _afx_migrate
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  [ -s "$SESSIONS_FILE" ] || { echo "afx go: no sessions yet" >&2; return 1; }
  local hash="${1:-}" line
  if [ -z "$hash" ]; then
    if command -v fzf >/dev/null 2>&1; then
      # Must show enough of the id that the hash fed back below (matched
      # via startswith, same as every other hash lookup) can't resolve to
      # a different session than the one picked.
      local hash_len; hash_len="$(jq -r '.session_id' "$SESSIONS_FILE" | _afx_hash_len)"
      line="$(jq -r --argjson n "$hash_len" 'select(.starred == true) | [(.session_id[0:$n]), (.note // .summary // "-"), (.summary // "-")] | @tsv' "$SESSIONS_FILE" \
        | fzf --delimiter='\t' --with-nth=1,2,3)" || return 1
      hash="$(printf '%s' "$line" | cut -f1)"
    else
      afx_list -s; printf 'usage: afx go <hash>\n' >&2; return 1
    fi
  fi
  local dir sid home tool
  # Any session's HASH resumes it, starred or not.
  line="$(jq -c --arg h "$hash" 'select(.session_id | startswith($h))' "$SESSIONS_FILE" | tail -1)"
  [ -n "$line" ] || { echo "afx go: no such session: $hash" >&2; return 1; }
  dir="$(jq -r '.dir' <<<"$line")"
  sid="$(jq -r '.session_id' <<<"$line")"
  home="$(jq -r '.home' <<<"$line")"
  tool="$(jq -r '.tool // "claude"' <<<"$line")"
  [ -d "$dir" ] || { echo "afx go: directory gone: $dir" >&2; return 1; }
  cd "$dir" || return 1
  if [ "$tool" = codex ]; then
    home="${home:-$HOME/.codex}"
    if [ -z "$(find "$home/sessions" -name "*$sid.jsonl" -print -quit 2>/dev/null)" ]; then
      echo "afx go: codex session $sid no longer exists in $home — you're in $dir" >&2
      return 1
    fi
    CODEX_HOME="$home" codex resume "$sid"
  elif [ "$tool" = grok ]; then
    home="${home:-$HOME/.grok}"
    if [ -z "$(_afx_grok_transcript "$home" "$sid")" ]; then
      echo "afx go: grok session $sid no longer exists in $home — you're in $dir" >&2
      return 1
    fi
    GROK_HOME="$home" grok --resume "$sid"
  elif [ "$tool" = agy ]; then
    # Antigravity resumes by conversation id (verified against agy 1.5.29).
    # Its transcript lives at <home>/brain/<sid>/..., which doubles as the
    # "does this session still exist" check.
    home="${home:-$HOME/.gemini/antigravity-cli}"
    if [ ! -f "$home/brain/$sid/.system_generated/logs/transcript_full.jsonl" ]; then
      echo "afx go: agy conversation $sid no longer exists in $home — you're in $dir" >&2
      return 1
    fi
    agy --conversation "$sid"
  elif [ "$tool" = gemini ]; then
    # Gemini has no formula to derive a session's transcript path from its
    # id and home the way Claude/Codex do -- afx-gemini-sessionend stores
    # the exact path on the row instead, and `--session-file` resumes it
    # directly (verified against gemini-cli 0.53.1).
    local transcript; transcript="$(jq -r '.transcript // empty' <<<"$line")"
    if [ -z "$transcript" ] || [ ! -f "$transcript" ]; then
      echo "afx go: gemini session transcript for $sid no longer exists — you're in $dir" >&2
      return 1
    fi
    gemini --session-file "$transcript"
  else
    home="${home:-$HOME/.claude}"
    if [ ! -f "$(_afx_proj_dir "$home" "$dir")/$sid.jsonl" ]; then
      # The recorded dir is where the session ENDED; claude files the
      # transcript under the dir it STARTED in, so a session that cd'd
      # elsewhere mid-run is not under $dir. Find it by id and resume
      # from its starting cwd (the first cwd in the transcript).
      local found start
      found="$(find "$home/projects" -maxdepth 2 -name "$sid.jsonl" -print -quit 2>/dev/null)"
      if [ -z "$found" ]; then
        echo "afx go: session $sid no longer exists in $home — you're in $dir" >&2
        return 1
      fi
      start="$(jq -r 'select(.cwd) | .cwd' "$found" 2>/dev/null | head -1)"
      [ -n "$start" ] && [ -d "$start" ] && cd "$start"
    fi
    CLAUDE_CONFIG_DIR="$home" claude --resume "$sid"
  fi
}

# Sets the caller's c_hash/c_mark/c_dim/c_warn/c_reset/c_invert (declare
# them local first; bash and zsh both scope dynamically, so this assigns
# the caller's copies). Shared by afx_list and afx_brief.
_afx_colors () {
  if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    # Palette: $AFX_PALETTE / $AFX_HASH_COLOR if already set in the
    # environment win; otherwise ~/.afx/settings may set them (a small
    # sourced shell file, e.g. lines reading `AFX_PALETTE=light` or
    # `AFX_HASH_COLOR=#55BAB4`); otherwise "dark". AFX_HASH_COLOR takes
    # any "#RRGGBB"/"RRGGBB"/"R,G,B" color and overrides the hash color
    # regardless of AFX_PALETTE, for picking an exact shade rather than
    # one of the two built-in palettes. The built-ins are ORNL brand
    # secondary/accent hues, chosen per palette for contrast against a
    # dark vs. light terminal background.
    [ -n "${AFX_PALETTE:-}${AFX_HASH_COLOR:-}" ] || { [ -f "$HOME/.afx/settings" ] && . "$HOME/.afx/settings"; }
    local hash_rgb
    if hash_rgb="$(_afx_parse_color "${AFX_HASH_COLOR:-}")"; then
      c_hash="$(_afx_fg $hash_rgb)"
    elif [ "${AFX_PALETTE:-dark}" = light ]; then
      c_hash="$(_afx_fg 45 105 161)"   # Infinity
    else
      c_hash="$(_afx_fg 167 251 196)"  # Mist
    fi
    if [ "${AFX_PALETTE:-dark}" = light ]; then
      c_mark="$(_afx_fg 166 33 144)"   # Plasma
    else
      c_mark="$(_afx_fg 45 105 161)"   # Infinity
    fi
    c_dim=$'\033[2m'
    c_warn="$(_afx_fg 235 93 42)"      # Spark, same in both palettes
    c_reset=$'\033[0m'
    c_invert=$'\033[7m'  # swapped fg/bg, for the table header row
  fi
}

afx_list () {
  _afx_migrate
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local hash_len; hash_len="$([ -f "$SESSIONS_FILE" ] && jq -r '.session_id' "$SESSIONS_FILE" 2>/dev/null | _afx_hash_len)"
  local long=0 starred_only=0 reverse=0 limit="${AFX_LIST_LIMIT:-20}" limit_set=0 show_all=0 dir_only=0
  while :; do
    case "${1:-}" in
      -l|--long|--full) long=1; shift ;;
      -s|--starred) starred_only=1; shift ;;
      -r|--reverse) reverse=1; shift ;;
      -a|--all) show_all=1; shift ;;
      -d|--dir) dir_only=1; shift ;;
      -n) limit="${2:-}"
          case "$limit" in
            ''|*[!0-9]*) echo "afx list: -n requires a number" >&2; return 1 ;;
          esac
          limit_set=1; shift 2 ;;
      *) break ;;
    esac
  done
  [ -s "$SESSIONS_FILE" ] || {
    echo "afx list: no sessions yet — install the SessionEnd hook: make install-claude-hook" >&2
    return 1
  }
  # Color (like git) only for an interactive terminal, and never if the
  # user opted out with $NO_COLOR -- piping to a file or another command
  # gets plain text either way. Every colored field is wrapped the same
  # way on every row (even "-"), so the constant escape-code overhead
  # cancels out in column -t's width math instead of skewing it.
  local c_hash="" c_mark="" c_dim="" c_warn="" c_reset="" c_invert=""
  _afx_colors
  # -s (or a pattern) is already a small, deliberate subset -- no cap,
  # unless -n overrides it explicitly. Otherwise last 20 (or -n's count),
  # oldest to newest (latest at the bottom). -a lifts the cap outright.
  local pattern="${1:-}"
  local use_cap=1
  [ "$limit_set" = 0 ] && { [ "$starred_only" = 1 ] || [ -n "$pattern" ] || [ "$show_all" = 1 ] || [ "$dir_only" = 1 ]; } && use_cap=0
  local filtered
  # Sessions run from a dir literally named "tmp" (one-shot/background runs,
  # e.g. `claude -p`, tend to land there) are noise in the default view --
  # filtered out below unless -a is given as the escape hatch to see them.
  filtered="$(
    { if [ "$starred_only" = 1 ]; then jq -c 'select(.starred == true)' "$SESSIONS_FILE"
      else cat "$SESSIONS_FILE"; fi; } \
    | { [ "$show_all" = 1 ] && cat || jq -c --arg h "${AFX_HIDE_DIRS:-}:${TMPDIR:-}:/tmp:/var/tmp:/private/tmp:/dev/shm" \
        '($h | split(":") | map(select(length > 0) | rtrimstr("/"))) as $t
         | select((.dir | split("/") | last) != "tmp"
                  and .summary != "Session transcript:"
                  and (.dir as $d | $t | any(. as $p | $d == $p or ($d | startswith($p + "/"))) | not))'; } \
    | { [ "$dir_only" = 1 ] && jq -c --arg d "$(pwd -P)" --arg l "$PWD" 'select(.dir == $d or .dir == $l)' || cat; } \
    | _afx_tac \
    | { [ -n "$pattern" ] && grep -i -- "$pattern" || cat; }
  )"
  # Total (pre-cap) count, so the compact view can tell the user how much
  # more is available beyond the default 20-row window.
  local total=0
  [ -n "$filtered" ] && total="$(printf '%s\n' "$filtered" | wc -l | tr -d ' ')"
  local rows
  rows="$(printf '%s\n' "$filtered" | { [ "$use_cap" = 1 ] && head -n "$limit" || cat; } | _afx_tac)"
  # AGENT is only worth a column/line when the listed sessions actually mix
  # tools; with everything on claude (the common case) it's a no-op value.
  local show_tool=0
  [ -n "$rows" ] && [ "$(jq -sc 'any(.[]; (.tool // "claude") != "claude")' <<<"$rows")" = true ] && show_tool=1
  # Same no-op-value reasoning for ACCOUNT: only worth a column when the
  # listed sessions actually span more than one home dir. _afx_account's
  # mapping isn't expressible in jq, so resolve each row's effective home
  # (mirroring the tool-based default below) and count distinct accounts.
  local show_account=0
  if [ -n "$rows" ]; then
    local accounts
    accounts="$(printf '%s\n' "$rows" | jq -r '[(.home // ""), (.tool // "claude")] | join("\u001f")' \
      | while IFS=$'\x1f' read -r h t; do
          [ -n "$h" ] || { [ "$t" = codex ] && h="$HOME/.codex" || h="$HOME/.claude"; }
          _afx_account "$h"
        done | sort -u | wc -l | tr -d ' ')"
    [ "$accounts" -gt 1 ] && show_account=1
  fi
  # \x1f (not a literal tab) joins these fields: summary/note/reason can be
  # null, and bash's `read` collapses adjacent tab delimiters (tab counts
  # as IFS whitespace regardless of what IFS is set to) which would
  # silently shift every field after an empty one.
  local IFS=$'\x1f' date sid dir home reason summary detail note starred tool
  # $rows is oldest-to-newest. Default: compact table keeps that order
  # (newest at the bottom); -l flips it, matching real `git log`'s
  # newest-first convention. -r/--reverse flips whichever is the default
  # for the view in use (so `afx list -l -r` matches `git log --reverse`).
  local flip=0
  [ "$long" != "$reverse" ] && flip=1
  if [ "$long" = 1 ]; then
    local first=1
    { printf '%s\n' "$rows" | { [ "$flip" = 1 ] && _afx_tac || cat; } \
    | jq -r '[.date, .session_id, .dir, .home, (.reason // ""), (.summary // ""), (.detail // ""),
              (.note // ""), (.starred // false), (.tool // "")] | join("")' \
    | while read -r date sid dir home reason summary detail note starred tool; do
        tool="${tool:-claude}"
        [ -n "$home" ] || { [ "$tool" = codex ] && home="$HOME/.codex" || home="$HOME/.claude"; }
        dir="$(_afx_display_dir "$dir" 1)"
        [ "$first" = 1 ] || printf '\n'
        first=0
        printf '%ssession %s%s\n' "$c_hash" "$sid" "$c_reset"
        [ "$starred" = true ] && printf 'Starred: %syes%s\n' "$c_mark" "$c_reset"
        [ "$tool" != claude ] && printf 'Tool:    %s%s%s\n' "$c_dim" "$tool" "$c_reset"
        [ "$reason" = in_progress ] && printf 'Status:  %sin progress%s\n' "$c_warn" "$c_reset"
        printf 'Account: %s\n' "$(_afx_account "$home")"
        printf 'Dir:     %s\n' "$dir"
        printf 'Date:    %s%s%s\n' "$c_dim" "$date" "$c_reset"
        printf '\n'
        printf '%s\n' "${note:-${detail:-${summary:--}}}" | fold -s -w 76 | sed 's/^/    /'
      done
    } | _afx_page
  else
    # AGE is right-justified by hand below: `column -t -R` is a GNU
    # (util-linux) extension, not available in BSD/macOS column.
    local agewidth=3 w
    while IFS= read -r w; do
      [ "${#w}" -gt "$agewidth" ] && agewidth="${#w}"
    done <<<"$(printf '%s\n' "$rows" | jq -r '.date' | while IFS= read -r w; do _afx_relative_date "$w"; printf '\n'; done)"
    { # The header's HASH cell must carry the same escape-code byte count
      # as a data row's colored hash field ($hash_len chars + mark, wrapped
      # in c_hash/c_mark/c_reset) -- otherwise BSD/macOS `column -t`, which
      # (unlike GNU's) can't tell ANSI codes are invisible, measures the
      # header's plain "HASH" as much shorter than the data rows and pads
      # every column after it far too wide.
      local hash_header="HASH"
      [ -n "$c_hash" ] && hash_header="${c_hash}$(printf "%-${hash_len}s" HASH)${c_reset}${c_mark} ${c_reset}"
      { if [ "$show_tool" = 1 ] && [ "$show_account" = 1 ]; then
          printf '%s\tAGENT\tACCOUNT\tDIR\tSUMMARY\tPROMPTS\t%*s\n' "$hash_header" "$agewidth" AGE
        elif [ "$show_tool" = 1 ]; then
          printf '%s\tAGENT\tDIR\tSUMMARY\tPROMPTS\t%*s\n' "$hash_header" "$agewidth" AGE
        elif [ "$show_account" = 1 ]; then
          printf '%s\tACCOUNT\tDIR\tSUMMARY\tPROMPTS\t%*s\n' "$hash_header" "$agewidth" AGE
        else
          printf '%s\tDIR\tSUMMARY\tPROMPTS\t%*s\n' "$hash_header" "$agewidth" AGE
        fi
        local maxlen="${AFX_NOTE_MAXLEN:-52}"
        printf '%s\n' "$rows" | { [ "$flip" = 1 ] && _afx_tac || cat; } \
        | jq -r '[.date, .session_id, .dir, .home, (.reason // ""), (.summary // ""), (.note // ""),
                  (.starred // false), (.tool // ""), (.prompts // "")] | join("")' \
        | while read -r date sid dir home reason summary note starred tool prompts; do
            dir="$(_afx_display_dir "$dir" 0)"
            date="$(printf '%*s' "$agewidth" "$(_afx_relative_date "$date")")"
            local shown="${note:-$summary}"; shown="${shown:--}"
            prompts="${prompts:--}"
            # Starred rows get a * beside the hash, in the same color the
            # mark carries elsewhere, instead of a separate column. The
            # mark segment (star or space) is always emitted, colored
            # either way, so every row carries the same escape-code byte
            # count -- otherwise column -t's raw-byte width math (it
            # doesn't know ANSI codes aren't visible) misjudges the HASH
            # column whenever starred and unstarred rows are mixed.
            local mark=" "
            [ "$starred" = true ] && mark="*"
            local hashfield="${c_hash}${sid:0:$hash_len}${c_reset}${c_mark}${mark}${c_reset}"
            [ -n "$home" ] || { [ "${tool:-claude}" = codex ] && home="$HOME/.codex" || home="$HOME/.claude"; }
            local account="$(_afx_account "$home")"
            if [ "$show_tool" = 1 ] && [ "$show_account" = 1 ]; then
              printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
                "$hashfield" "${tool:-claude}" "$account" "$dir" "$(_afx_truncate "$shown" "$maxlen")" "$prompts" "$date"
            elif [ "$show_tool" = 1 ]; then
              printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
                "$hashfield" "${tool:-claude}" "$dir" "$(_afx_truncate "$shown" "$maxlen")" "$prompts" "$date"
            elif [ "$show_account" = 1 ]; then
              printf '%s\t%s\t%s\t%s\t%s\t%s\n' \
                "$hashfield" "$account" "$dir" "$(_afx_truncate "$shown" "$maxlen")" "$prompts" "$date"
            else
              printf '%s\t%s\t%s\t%s\t%s\n' \
                "$hashfield" "$dir" "$(_afx_truncate "$shown" "$maxlen")" "$prompts" "$date"
            fi
          done
      # -c 1000: column -t silently drops trailing columns that don't fit
      # the terminal width instead of wrapping.
      } | column -t -s"$(printf '\t')" -c 1000 \
      | { # Invert the header row (fg/bg swapped) after column -t has
          # already aligned everything -- done here, on the finished
          # text, so it can't disturb the byte-count-matching column -t
          # needs to align the HASH column on BSD/macOS (see above).
          # $c_reset ends the row's own color runs partway through, so
          # each one is followed by a fresh $c_invert to keep the swap
          # going until the row's real end.
          if [ -n "$c_invert" ]; then
            local header_line
            IFS= read -r header_line
            header_line="${header_line//"$c_reset"/$c_reset$c_invert}"
            printf '%s%s%s\n' "$c_invert" "$header_line" "$c_reset"
          fi
          cat
        }
      # Cue that the default 20-row cap is hiding older sessions -- easy
      # to forget it's there, so spell out the count and how to see more.
      if [ "$use_cap" = 1 ] && [ "$total" -gt "$limit" ]; then
        printf '%sshowing last %s of %s sessions -- afx list -a, afx list -n %s, or afx list <pattern> for more%s\n' \
          "$c_dim" "$limit" "$total" "$total" "$c_reset"
      fi
    } | _afx_page
  fi
}

# afx find <pattern>: search every session's actual transcript -- not just
# the `afx list` summary/note/detail -- for a real user prompt matching
# pattern. For "I know I asked this somewhere, which session was it?" when
# the auto-summary doesn't mention it. Two passes: a cheap raw-byte grep
# across every transcript file to shortlist candidates, then a jq parse
# of just those candidates to pull out real user-prompt text (skipping
# subagent/sidechain turns, the same schema _afx_first_msg already uses)
# and confirm the match against clean text instead of raw JSON bytes.
afx_find () {
  _afx_migrate
  local reverse=0 limit="" limit_set=0
  while :; do
    case "${1:-}" in
      -r|--reverse) reverse=1; shift ;;
      -n) limit="${2:-}"
          case "$limit" in
            ''|*[!0-9]*) echo "afx find: -n requires a number" >&2; return 1 ;;
          esac
          limit_set=1; shift 2 ;;
      --) shift; break ;;
      -*) echo "afx find: unknown option: $1" >&2; return 1 ;;
      *) break ;;
    esac
  done
  local pattern="${1:-}"
  [ -n "$pattern" ] || { echo "usage: afx find [-n N] [-r] <pattern>" >&2; return 1; }

  local c_hash="" c_mark="" c_dim="" c_reset="" c_invert=""
  if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    c_hash=$'\033[33m'
    c_mark=$'\033[36m'
    c_dim=$'\033[2m'
    c_reset=$'\033[0m'
    c_invert=$'\033[7m'
  fi

  # Every transcript file across every claude/codex home, tagged with the
  # home dir and tool it came from -- needed later for the AGENT column
  # and to know which schema to parse it with.
  local file_index
  file_index="$(
    { _afx_claude_dirs | while IFS= read -r d; do
        find "$d/projects" -name '*.jsonl' 2>/dev/null \
          | while IFS= read -r f; do printf '%s\x1f%s\x1f%s\n' "$d" claude "$f"; done
      done
      _afx_codex_homes | while IFS= read -r d; do
        find "$d/sessions" -name '*.jsonl' 2>/dev/null \
          | while IFS= read -r f; do printf '%s\x1f%s\x1f%s\n' "$d" codex "$f"; done
      done
      _afx_grok_homes | while IFS= read -r d; do
        find "$d/sessions" -mindepth 3 -maxdepth 3 -name chat_history.jsonl 2>/dev/null \
          | while IFS= read -r f; do printf '%s\x1f%s\x1f%s\n' "$d" grok "$f"; done
      done
    }
  )"
  [ -n "$file_index" ] || { echo "afx find: no session transcripts found" >&2; return 1; }

  # Pass 1: cheap raw-byte grep across every file, just to shortlist which
  # ones are even worth a jq parse -- most won't match at all. No xargs
  # -d (a GNU-only flag) so this stays portable to BSD/macOS grep.
  local candidates
  candidates="$(
    printf '%s\n' "$file_index" | while IFS=$'\x1f' read -r home tool f; do
      grep -qil -- "$pattern" "$f" 2>/dev/null && printf '%s\x1f%s\x1f%s\n' "$home" "$tool" "$f"
    done
  )"
  [ -n "$candidates" ] || { echo "afx find: no match for '$pattern'" >&2; return 1; }

  # Pass 2: parse just the candidates and pull out real user-prompt text.
  # Newlines are flattened so each hit is exactly one physical output
  # line -- raw prompt text, unlike `afx list`'s metadata fields, routinely
  # contains them.
  local hits
  hits="$(
    printf '%s\n' "$candidates" | while IFS=$'\x1f' read -r home tool f; do
      if [ "$tool" = grok ]; then
        # No per-message timestamps in chat_history.jsonl: every hit in a
        # session carries the session's last-update time.
        local sid cwd ts
        sid="${f%/*}"; sid="${sid##*/}"
        cwd="$(jq -r '.info.cwd // empty' "${f%/*}/summary.json" 2>/dev/null)"
        ts="$(jq -r '.updated_at // empty' "${f%/*}/summary.json" 2>/dev/null)"
        _afx_grok_messages "$f" | sed -n $'s/^user\x1f//p' \
          | while IFS= read -r text; do
              printf '%s\x1f%s\x1f%s\x1f%s\x1f%s\x1f%s\n' "$ts" "$sid" "$cwd" "$home" "$tool" "$text"
            done
      elif [ "$tool" = codex ]; then
        local sid cwd
        sid="$(head -1 "$f" | jq -r '.payload.session_id // empty' 2>/dev/null)"
        cwd="$(head -1 "$f" | jq -r '.payload.cwd // empty' 2>/dev/null)"
        # Same item_completed/UserMessage schema _afx_first_msg uses --
        # there is no top-level payload.type == "user_message" in current
        # Codex rollouts.
        jq -r --arg sid "$sid" --arg cwd "$cwd" --arg home "$home" --arg tool "$tool" '
          select(.type == "event_msg" and .payload.type == "item_completed"
                 and .payload.item.type == "UserMessage")
          | [.timestamp, $sid, $cwd, $home, $tool,
             ((.payload.item.content // []) | map(select(.type == "text") | .text) | join(" ")
              | gsub("[\n\r\t]"; " "))]
          | join("\u001f")' "$f" 2>/dev/null
      else
        jq -r --arg home "$home" --arg tool "$tool" '
          select(.type == "user" and .isSidechain != true)
          | [.timestamp, .sessionId, .cwd, $home, $tool,
             ((.message.content
               | if type == "string" then .
                 else (map(select(.type == "text") | .text) | join(" ")) end)
              | gsub("[\n\r\t]"; " "))]
          | join("\u001f")' "$f" 2>/dev/null
      fi
    done | grep -i -- "$pattern"
  )"
  [ -n "$hits" ] || { echo "afx find: no match for '$pattern'" >&2; return 1; }

  # One row per session: earliest matching message (truncated for
  # display) plus how many messages in that session matched -- a
  # follow-up rephrasing counts too, instead of spamming one row each.
  local grouped
  grouped="$(
    printf '%s\n' "$hits" | jq -R -s -r '
      split("\n") | map(select(length > 0) | split("\u001f"))
      | map({ts:.[0], sid:.[1], cwd:.[2], home:.[3], tool:.[4], text:.[5]})
      | group_by(.sid)
      | map(sort_by(.ts) as $g | $g[0] + {count: ($g | length)})
      | sort_by(.ts)
      | .[] | [.ts, .sid, .cwd, .home, .tool, (.count | tostring), .text] | join("\u001f")
    '
  )"

  local show_tool=0
  [ "$(printf '%s\n' "$hits" | cut -d $'\x1f' -f5 | sort -u | wc -l | tr -d ' ')" -gt 1 ] && show_tool=1

  # Starred sessions get the same * marker `afx list` gives them.
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local starred_sids=""
  [ -s "$SESSIONS_FILE" ] && starred_sids="$(jq -r 'select(.starred == true) | .session_id' "$SESSIONS_FILE" 2>/dev/null)"
  # Same hash length `afx list` uses (against the full sessions store, not
  # just what's found here) -- whatever's shown must stay resolvable by
  # `afx go`/`afx rm`, which match against sessions.jsonl.
  local hash_len; hash_len="$([ -f "$SESSIONS_FILE" ] && jq -r '.session_id' "$SESSIONS_FILE" 2>/dev/null | _afx_hash_len)"

  local total; total="$(printf '%s\n' "$grouped" | wc -l | tr -d ' ')"
  local rows="$grouped"
  [ "$limit_set" = 1 ] && rows="$(printf '%s\n' "$grouped" | tail -n "$limit")"
  [ "$reverse" = 1 ] && rows="$(printf '%s\n' "$rows" | _afx_tac)"

  local agewidth=3 w
  while IFS= read -r w; do
    [ "${#w}" -gt "$agewidth" ] && agewidth="${#w}"
  done <<<"$(printf '%s\n' "$rows" | cut -d $'\x1f' -f1 | while IFS= read -r ts; do _afx_relative_date "${ts:0:10} ${ts:11:5}"; printf '\n'; done)"

  {
    local hash_header="HASH"
    [ -n "$c_hash" ] && hash_header="${c_hash}$(printf "%-${hash_len}s" HASH)${c_reset}${c_mark} ${c_reset}"
    local maxlen="${AFX_NOTE_MAXLEN:-52}"
    { if [ "$show_tool" = 1 ]; then
        printf '%s\tAGENT\tDIR\tMATCH\t%*s\n' "$hash_header" "$agewidth" AGE
      else
        printf '%s\tDIR\tMATCH\t%*s\n' "$hash_header" "$agewidth" AGE
      fi
      printf '%s\n' "$rows" | while IFS=$'\x1f' read -r ts sid cwd home tool count text; do
        local dir="$(_afx_display_dir "$cwd" 0)"
        local age="$(printf '%*s' "$agewidth" "$(_afx_relative_date "${ts:0:10} ${ts:11:5}")")"
        local shown="$text"
        [ "$count" -gt 1 ] && shown="$shown (+$((count - 1)) more)"
        local mark=" "
        printf '%s\n' "$starred_sids" | grep -qxF -- "$sid" && mark="*"
        local hashfield="${c_hash}${sid:0:$hash_len}${c_reset}${c_mark}${mark}${c_reset}"
        if [ "$show_tool" = 1 ]; then
          printf '%s\t%s\t%s\t%s\t%s\n' \
            "$hashfield" "$tool" "$dir" "$(_afx_truncate "$shown" "$maxlen")" "$age"
        else
          printf '%s\t%s\t%s\t%s\n' \
            "$hashfield" "$dir" "$(_afx_truncate "$shown" "$maxlen")" "$age"
        fi
      done
    } | column -t -s"$(printf '\t')" -c 1000 \
    | { if [ -n "$c_invert" ]; then
          local header_line
          IFS= read -r header_line
          header_line="${header_line//"$c_reset"/$c_reset$c_invert}"
          printf '%s%s%s\n' "$c_invert" "$header_line" "$c_reset"
        fi
        cat
      }
    if [ "$limit_set" = 1 ] && [ "$total" -gt "$limit" ]; then
      printf '%sshowing last %s of %s matching sessions -- afx find -n %s '"'"'%s'"'"' for more%s\n' \
        "$c_dim" "$limit" "$total" "$total" "$pattern" "$c_reset"
    fi
  } | _afx_page
}

# afx jobs [-n N] [-r] [pattern]: list background jobs (Bash calls made
# with run_in_background: true) across every session, oldest first -- for
# "I kicked this off last night, which session was it in?" without
# needing to remember any keyword. One row per job (a session can start
# several). Requires the PostToolUse hook (make install-claude-hook) -- it's
# what populates jobs.jsonl in the first place.
afx_jobs () {
  _afx_migrate
  local reverse=0 limit="${AFX_JOBS_LIMIT:-20}" limit_set=0
  while :; do
    case "${1:-}" in
      -r|--reverse) reverse=1; shift ;;
      -n) limit="${2:-}"
          case "$limit" in
            ''|*[!0-9]*) echo "afx jobs: -n requires a number" >&2; return 1 ;;
          esac
          limit_set=1; shift 2 ;;
      --) shift; break ;;
      -*) echo "afx jobs: unknown option: $1" >&2; return 1 ;;
      *) break ;;
    esac
  done
  local pattern="${1:-}"

  local jobs="${AFX_JOBS:-$HOME/.afx/jobs.jsonl}"
  [ -s "$jobs" ] || {
    echo "afx jobs: no background jobs recorded yet -- install the PostToolUse hook: make install-claude-hook" >&2
    return 1
  }

  local c_hash="" c_mark="" c_dim="" c_reset="" c_invert=""
  if [ -t 1 ] && [ -z "${NO_COLOR:-}" ]; then
    c_hash=$'\033[33m'
    c_mark=$'\033[36m'
    c_dim=$'\033[2m'
    c_reset=$'\033[0m'
    c_invert=$'\033[7m'
  fi

  local use_cap=1
  [ "$limit_set" = 0 ] && [ -n "$pattern" ] && use_cap=0
  local filtered
  filtered="$(cat "$jobs" | _afx_tac | { [ -n "$pattern" ] && grep -i -- "$pattern" || cat; })"
  local total=0
  [ -n "$filtered" ] && total="$(printf '%s\n' "$filtered" | wc -l | tr -d ' ')"
  local rows
  rows="$(printf '%s\n' "$filtered" | { [ "$use_cap" = 1 ] && head -n "$limit" || cat; } | _afx_tac)"
  [ -n "$rows" ] || { echo "afx jobs: no match for '$pattern'" >&2; return 1; }
  [ "$reverse" = 1 ] && rows="$(printf '%s\n' "$rows" | _afx_tac)"

  # Starred sessions get the same * marker `afx list` gives them.
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local starred_sids=""
  [ -s "$SESSIONS_FILE" ] && starred_sids="$(jq -r 'select(.starred == true) | .session_id' "$SESSIONS_FILE" 2>/dev/null)"
  # Same hash length `afx list` uses -- see afx_find's comment above.
  local hash_len; hash_len="$([ -f "$SESSIONS_FILE" ] && jq -r '.session_id' "$SESSIONS_FILE" 2>/dev/null | _afx_hash_len)"

  local agewidth=3 w
  while IFS= read -r w; do
    [ "${#w}" -gt "$agewidth" ] && agewidth="${#w}"
  done <<<"$(printf '%s\n' "$rows" | jq -r '.date' | while IFS= read -r w; do _afx_relative_date "$w"; printf '\n'; done)"

  {
    local hash_header="HASH"
    [ -n "$c_hash" ] && hash_header="${c_hash}$(printf "%-${hash_len}s" HASH)${c_reset}${c_mark} ${c_reset}"
    local maxlen="${AFX_NOTE_MAXLEN:-52}"
    { printf '%s\tDIR\tCOMMAND\t%*s\n' "$hash_header" "$agewidth" AGE
      printf '%s\n' "$rows" \
      | jq -r '[.date, .session_id, .dir, (.command | gsub("[\n\r\t]"; " "))] | join("")' \
      | while IFS=$'\x1f' read -r date sid dir command; do
          dir="$(_afx_display_dir "$dir" 0)"
          local age="$(printf '%*s' "$agewidth" "$(_afx_relative_date "$date")")"
          local mark=" "
          printf '%s\n' "$starred_sids" | grep -qxF -- "$sid" && mark="*"
          local hashfield="${c_hash}${sid:0:$hash_len}${c_reset}${c_mark}${mark}${c_reset}"
          printf '%s\t%s\t%s\t%s\n' "$hashfield" "$dir" "$(_afx_truncate "$command" "$maxlen")" "$age"
        done
    } | column -t -s"$(printf '\t')" -c 1000 \
    | { if [ -n "$c_invert" ]; then
          local header_line
          IFS= read -r header_line
          header_line="${header_line//"$c_reset"/$c_reset$c_invert}"
          printf '%s%s%s\n' "$c_invert" "$header_line" "$c_reset"
        fi
        cat
      }
    if [ "$use_cap" = 1 ] && [ "$total" -gt "$limit" ]; then
      printf '%sshowing last %s of %s background jobs -- afx jobs -n %s for more%s\n' \
        "$c_dim" "$limit" "$total" "$total" "$c_reset"
    fi
  } | _afx_page
}

# afx status: is this session saved? Inside a Claude Code session
# (`! afx status`) checks that exact session; outside, shows any starred
# sessions for the current directory.
afx_status () {
  _afx_migrate
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local hash_len; hash_len="$([ -f "$SESSIONS_FILE" ] && jq -r '.session_id' "$SESSIONS_FILE" 2>/dev/null | _afx_hash_len)"
  local hits
  local session_id="${CLAUDE_CODE_SESSION_ID:-}"
  if [ -n "$session_id" ]; then
    hits="$(jq -r --arg s "$session_id" --argjson n "$hash_len" \
      'select(.session_id == $s and .starred == true) | "  " + .session_id[0:$n] + "  (" + (.note // .summary // "-") + ")"' \
      "$SESSIONS_FILE" 2>/dev/null)"
    if [ -n "$hits" ]; then
      echo "this session is starred:"; printf '%s\n' "$hits"
    else
      echo "this session is NOT starred — star it with: afx star [note...]"
      return 1
    fi
  else
    hits="$(jq -r --arg d "$(pwd -P)" --arg l "$PWD" --argjson n "$hash_len" \
      'select((.dir == $d or .dir == $l) and .starred == true) | "  " + .session_id[0:$n] + "  (" + (.note // .summary // "-") + ")"' \
      "$SESSIONS_FILE" 2>/dev/null)"
    if [ -n "$hits" ]; then
      echo "starred sessions for $(pwd -P):"; printf '%s\n' "$hits"
    else
      echo "no starred sessions for $(pwd -P)"
      return 1
    fi
  fi
}

# afx rm: permanently delete a session's row by its `afx list` HASH --
# unlike un-starring (which keeps the row, just drops the star), this
# removes it from sessions.jsonl entirely, so it's gone from `afx list`
# for good. Confirms first since there's no undo. The row is bookkeeping
# only, not the transcript itself -- the underlying .jsonl survives on disk
# untouched, resumable via a bare `claude --resume <sid>` even after
# `afx rm`, unless -D is given: mirrors git branch's -d/-D split (-d drops
# the pointer, -D also destroys the data behind it) since a plain -f would
# read as "force/skip-prompt" the way it does on every other rm, not "also
# delete more than usual".
afx_rm () {
  _afx_migrate
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local hash_len; hash_len="$([ -f "$SESSIONS_FILE" ] && jq -r '.session_id' "$SESSIONS_FILE" 2>/dev/null | _afx_hash_len)"
  local purge=0 arg1=""
  while [ $# -gt 0 ]; do
    case "$1" in
      -D) purge=1; shift ;;
      -*) echo "afx rm: unknown option $1" >&2; return 1 ;;
      *) if [ -z "$arg1" ]; then arg1="$1"; shift; else echo "afx rm: unexpected argument $1" >&2; return 1; fi ;;
    esac
  done
  [ -n "$arg1" ] || { echo "usage: afx rm [-D] <hash>  (-D also deletes the transcript file itself -- unrecoverable)" >&2; return 1; }
  [ -s "$SESSIONS_FILE" ] || { echo "afx rm: no sessions yet" >&2; return 1; }
  local line; line="$(jq -c --arg h "$arg1" 'select(.session_id | startswith($h))' "$SESSIONS_FILE" | tail -1)"
  [ -n "$line" ] || { echo "afx rm: no such session: $arg1" >&2; return 1; }
  local sid dir home tool desc
  sid="$(jq -r '.session_id' <<<"$line")"
  dir="$(jq -r '.dir' <<<"$line")"
  home="$(jq -r '.home' <<<"$line")"
  tool="$(jq -r '.tool // "claude"' <<<"$line")"
  # note/summary, not detail: matches whatever `afx list`'s compact table
  # (where this hash came from) actually showed for this row. .detail is
  # the long commit-message-style writeup meant for `afx list -l`'s
  # paragraph view, not a one-line confirmation prompt.
  desc="$(_afx_truncate "$(jq -r '.note // .summary // "-"' <<<"$line")" "${AFX_NOTE_MAXLEN:-52}")"

  # Resolved before the prompt, not after, so a session whose transcript
  # can't be located (moved, already gone, wrong tool metadata) tells the
  # user that up front rather than after they've already confirmed a purge.
  local transcript_file=""
  if [ "$purge" = 1 ]; then
    case "$tool" in
      claude) transcript_file="$(_afx_proj_dir "$home" "$dir")/$sid.jsonl" ;;
      codex) transcript_file="$(find "$home/sessions" -name "*$sid.jsonl" 2>/dev/null | head -1)" ;;
      gemini) transcript_file="$(jq -r '.transcript // empty' <<<"$line")" ;;
      agy) transcript_file="$home/brain/$sid/.system_generated/logs/transcript_full.jsonl" ;;
      grok) transcript_file="$(_afx_grok_transcript "$home" "$sid")" ;;
    esac
  fi

  local reply
  # `read -p` prints the prompt in bash, but in zsh `-p` means "read from
  # the coprocess" instead -- printing the prompt separately works the
  # same way in both.
  if [ "$purge" = 1 ]; then
    if [ -n "$transcript_file" ] && [ -f "$transcript_file" ]; then
      printf 'delete session %s (%s) AND its transcript file (%s)? this cannot be undone [y/N] ' "${sid:0:$hash_len}" "$desc" "$transcript_file"
    else
      echo "afx rm: -D given but no transcript file found for ${sid:0:$hash_len} (tool=$tool) -- only the row will be removed" >&2
      printf 'delete session %s (%s)? [y/N] ' "${sid:0:$hash_len}" "$desc"
    fi
  else
    printf 'delete session %s (%s)? [y/N] ' "${sid:0:$hash_len}" "$desc"
  fi
  read -r reply
  case "$reply" in
    y|Y|yes|YES) ;;
    *) echo "afx rm: aborted"; return 1 ;;
  esac
  _afx_lock "$SESSIONS_FILE"
  jq -c --arg s "$sid" 'select(.session_id != $s)' "$SESSIONS_FILE" > "$SESSIONS_FILE.tmp" \
    && command mv -f "$SESSIONS_FILE.tmp" "$SESSIONS_FILE"
  _afx_unlock "$SESSIONS_FILE"
  if [ -n "$transcript_file" ] && [ -f "$transcript_file" ]; then
    if [ "$tool" = agy ]; then
      # agy keeps the conversation in a db plus a brain/ dir; only its own
      # `conversations clean` removes all of it.
      AFX_IN_HOOK=1 agy conversations clean --yes "$sid" >/dev/null 2>&1 || rm -f "$transcript_file"
    elif [ "$tool" = grok ]; then
      # A grok session is a whole directory; let grok drop it from its own
      # search index too, falling back to removing the directory.
      AFX_IN_HOOK=1 GROK_HOME="$home" grok sessions delete "$sid" >/dev/null 2>&1
      [ -f "$transcript_file" ] && rm -rf "${transcript_file%/*}"
    else
      rm -f "$transcript_file"
    fi
    echo "deleted ${sid:0:$hash_len} (was: \"$desc\") and its transcript file"
  else
    echo "deleted ${sid:0:$hash_len} (was: \"$desc\")"
  fi
}

# --- afx push: push a session to artifax.dev (artifax.dev PLAN-SESSIONS.md §19/§20) ---
#
# Requires $ARTIFAX_API_TOKEN (a personal access token with the
# sessions:write scope -- see the artifax-publish skill for how to create
# one) and a target project: --project <id>, or $ARTIFAX_PROJECT_ID as a
# default. $ARTIFAX_API_URL overrides the API host (default
# https://artifax.dev), for the same Cloudflare-edge-reset fallback the
# artifax-publish skill documents.
#
# Runs gate 1 (PLAN-SESSIONS.md §20.2) before a single byte leaves the
# machine: a secret scan that refuses the push outright on any
# high-confidence finding (override one at a time with
# --allow-secret <finding-id>, printed by the scan itself), then
# path/hostname/username aliasing, then truncation of oversized tool
# output. Only Claude Code sessions are supported right now -- Codex's
# rollout format hasn't been verified against the server-side parser
# (apps/web/lib/session-transcript.ts in the artifax.dev repo), so a
# codex session is refused with a clear message rather than silently
# mis-parsed.

# The regex rule set (gitleaks-style, not exhaustive) lives in
# ~/.afx/secret-rules.json so it can be improved without reinstalling afx
# (PLAN-SESSIONS.md §20.2). Seeded once with a real starter set; never
# overwritten after that, so local edits/additions persist.
_afx_seed_secret_rules () {
  local f="$HOME/.afx/secret-rules.json"
  [ -f "$f" ] && return 0
  mkdir -p "$HOME/.afx"
  cat > "$f" <<'JSON'
{
  "version": "1",
  "rules": [
    { "id": "aws_access_key_id", "pattern": "AKIA[0-9A-Z]{16}", "ci": false, "description": "AWS access key ID" },
    { "id": "aws_secret_access_key", "pattern": "aws_secret_access_key[^A-Za-z0-9]{0,40}[A-Za-z0-9/+=]{40}", "ci": true, "description": "AWS secret access key" },
    { "id": "github_token", "pattern": "gh[pousr]_[A-Za-z0-9]{36,}", "ci": false, "description": "GitHub personal access / OAuth / app token" },
    { "id": "slack_token", "pattern": "xox[baprs]-[0-9A-Za-z-]{10,}", "ci": false, "description": "Slack token" },
    { "id": "google_api_key", "pattern": "AIza[0-9A-Za-z_-]{35}", "ci": false, "description": "Google API key" },
    { "id": "private_key_header", "pattern": "-----BEGIN (RSA |EC |OPENSSH |DSA |ENCRYPTED |)PRIVATE KEY-----", "ci": false, "description": "Private key material" },
    { "id": "generic_secret_assignment", "pattern": "(password|passwd|secret|api_key|apikey|access_token)[^A-Za-z0-9]{0,3}[:=][^A-Za-z0-9]{0,3}[\"'][^\"']{8,}[\"']", "ci": true, "description": "A password/secret/token-shaped literal assigned inline" },
    { "id": "anthropic_api_key", "pattern": "sk-ant-[A-Za-z0-9_-]{20,}", "ci": false, "description": "Anthropic API key" },
    { "id": "openai_api_key", "pattern": "sk-[A-Za-z0-9]{20,}T3BlbkFJ[A-Za-z0-9]{20,}", "ci": false, "description": "OpenAI API key" }
  ]
}
JSON
}

# Prints one "<rule_id>#<line_number>: <description>" per high-confidence
# hit not already covered by an --allow-secret id ($2...). Empty output +
# exit 0 means clean.
_afx_scan_secrets () {
  local file="$1"; shift
  local -a allowed=("$@")
  _afx_seed_secret_rules
  local rules="$HOME/.afx/secret-rules.json"
  local found=0 n i=0 rule_id pattern ci
  n="$(jq -r '.rules | length' "$rules")"
  while [ "$i" -lt "$n" ]; do
    rule_id="$(jq -r ".rules[$i].id" "$rules")"
    pattern="$(jq -r ".rules[$i].pattern" "$rules")"
    ci="$(jq -r ".rules[$i].ci" "$rules")"
    local grep_opts=(-nE)
    [ "$ci" = true ] && grep_opts+=(-i)
    while IFS=: read -r lineno _rest; do
      [ -n "$lineno" ] || continue
      local finding_id="${rule_id}#${lineno}" is_allowed=0 a
      for a in "${allowed[@]:-}"; do
        [ "$a" = "$finding_id" ] && is_allowed=1 && break
      done
      if [ "$is_allowed" = 1 ]; then
        echo "afx push: secret finding $finding_id allowed via --allow-secret" >&2
      else
        echo "$finding_id: $(jq -r ".rules[$i].description" "$rules")"
        found=1
      fi
    done < <(grep "${grep_opts[@]}" "$pattern" "$file" 2>/dev/null)
    i=$((i + 1))
  done
  return $found
}

_afx_sed_escape () {
  # Escapes a literal string for use as a sed pattern with '|' as delimiter.
  printf '%s' "$1" | sed -e 's/[\/&|]/\\&/g'
}

# Replaces every occurrence of the project's parent dir / hostname /
# OS username with <project>/<host-1>/<user> throughout $1, writing the
# result to $2 -- applied to the whole file as text (not just structured
# cwd fields), since §20.2 requires message content and tool output to be
# aliased too, not just metadata. Order matters: the longest, most
# specific token (the path prefix) goes first, generic ones last, so a
# short username that happens to be a substring of the hostname (or vice
# versa) can't clobber part of the other's replacement.
_afx_alias_paths () {
  local in="$1" out="$2" project_parent="$3" hostname="$4" osuser="$5"
  local esc_parent esc_host esc_user
  esc_parent="$(_afx_sed_escape "$project_parent")"
  esc_host="$(_afx_sed_escape "$hostname")"
  esc_user="$(_afx_sed_escape "$osuser")"
  sed -e "s|${esc_parent}|<project>|g" "$in" \
    | { [ -n "$hostname" ] && sed -e "s|${esc_host}|<host-1>|g" || cat; } \
    | { [ -n "$osuser" ] && sed -e "s|${esc_user}|<user>|g" || cat; } \
    > "$out"
}

# Truncates any tool stdout/stderr or tool_result content over $3 chars
# (default 8000, override with $AFX_PUSH_EXCERPT_CHARS) to a head+tail
# excerpt with a marker -- §20.2's "size reduction" step, run after
# aliasing so a truncated blob can't split an alias mid-token.
_afx_shrink_outputs () {
  local in="$1" out="$2" max="${3:-8000}"
  jq -c --argjson max "$max" '
    def shrink:
      if type == "string" and (length > $max) then
        (.[0:($max/2|floor)] + "\n…[truncated \((length - $max) | tostring) chars by afx push gate 1]…\n" + .[-($max/2|floor):])
      else . end;
    (if has("toolUseResult") and (.toolUseResult.stdout? != null) then .toolUseResult.stdout |= shrink else . end)
    | (if has("toolUseResult") and (.toolUseResult.stderr? != null) then .toolUseResult.stderr |= shrink else . end)
    | (if (.message.content? | type) == "array" then
        .message.content |= map(if .type == "tool_result" and (.content | type) == "string" then .content |= shrink else . end)
      else . end)
  ' "$in" > "$out"
}

# Remembers which artifax project a session was auto-created into, keyed by
# the Claude Code session id -- so re-pushing the same (grown) session
# without --project lands in the SAME project every time instead of
# scattering its revisions across a fresh project-of-one on every push.
# An explicit --project always overrides and re-records the mapping.
_afx_session_project_map_get () {
  local f="$HOME/.afx/session-projects.json"
  [ -f "$f" ] || return 0
  jq -r --arg s "$1" '.[$s] // empty' "$f" 2>/dev/null
}

_afx_session_project_map_set () {
  local f="$HOME/.afx/session-projects.json"
  mkdir -p "$HOME/.afx"
  [ -f "$f" ] || echo '{}' > "$f"
  _afx_lock "$f"
  jq --arg s "$1" --arg p "$2" '.[$s] = $p' "$f" > "$f.tmp" && command mv -f "$f.tmp" "$f"
  _afx_unlock "$f"
}

# A repo's working tree root if $1 is inside one, else $1 itself -- so pushes
# from any subdirectory of the same repo (or from the repo root every time)
# share one directory-project mapping instead of one per exact cwd.
_afx_repo_key () {
  git -C "$1" rev-parse --show-toplevel 2>/dev/null || printf '%s' "$1"
}

# Same idea as the session-id map above, but keyed by _afx_repo_key instead
# of session id -- so a brand-new session pushed from a directory/repo that's
# already been pushed from before lands in that SAME project automatically,
# rather than `afx push` auto-creating a fresh project-of-one for every
# never-before-seen session. Checked only as a fallback after the session map
# (a session explicitly re-targeted to a different project via --project
# should keep going back there, not get overridden by the dir's default).
_afx_dir_project_map_get () {
  local f="$HOME/.afx/dir-projects.json"
  [ -f "$f" ] || return 0
  jq -r --arg d "$1" '.[$d] // empty' "$f" 2>/dev/null
}

_afx_dir_project_map_set () {
  local f="$HOME/.afx/dir-projects.json"
  mkdir -p "$HOME/.afx"
  [ -f "$f" ] || echo '{}' > "$f"
  _afx_lock "$f"
  jq --arg d "$1" --arg p "$2" '.[$d] = $p' "$f" > "$f.tmp" && command mv -f "$f.tmp" "$f"
  _afx_unlock "$f"
}

# --- project memory: pushed alongside a session, pulled alongside a bundle ----------
#
# Reuses Claude Code's own local auto-memory files -- one markdown file per entry under
# <config_dir>/projects/<munged cwd>/memory/*.md, YAML frontmatter (name/description/
# metadata.type) then a body -- rather than a separate afx-owned store. Only
# metadata.type: project|reference is ever pushed: type: user|feedback describes the
# working relationship with one specific person, not a fact about the project, and
# never leaves this machine. Non-fatal on any failure here: a memory sync problem must
# never fail the session push/pull it rides alongside.

# Prints one JSON array (possibly empty, "[]") of {name,kind,description,body} built
# from every eligible *.md file in $2's memory dir. $1/$2 are the same ($home, $dir)
# pair _afx_proj_dir already takes.
_afx_memory_read_local () {
  local home="$1" dir="$2"
  local mem_dir; mem_dir="$(_afx_proj_dir "$home" "$dir")/memory"
  local entries="[]"
  [ -d "$mem_dir" ] || { printf '%s' "$entries"; return 0; }

  local f
  for f in "$mem_dir"/*.md; do
    [ -f "$f" ] || continue
    [ "$(basename "$f")" = "MEMORY.md" ] && continue

    local fm_end; fm_end="$(awk '/^---$/{c++; if(c==2){print NR; exit}}' "$f")"
    [ -n "$fm_end" ] || continue # not well-formed frontmatter: skip silently, don't fail the push

    local head; head="$(sed -n "1,${fm_end}p" "$f")"
    local name kind description
    name="$(sed -n 's/^name:[[:space:]]*//p' <<<"$head" | head -1 | sed 's/^"\(.*\)"$/\1/')"
    kind="$(sed -n 's/^[[:space:]]*type:[[:space:]]*//p' <<<"$head" | head -1)"
    description="$(sed -n 's/^description:[[:space:]]*//p' <<<"$head" | head -1 | sed 's/^"\(.*\)"$/\1/')"
    [ "$kind" = "project" ] || [ "$kind" = "reference" ] || continue
    [ -n "$name" ] || continue

    local body_start=$((fm_end + 1))
    [ -z "$(sed -n "${body_start}p" "$f")" ] && body_start=$((body_start + 1)) # skip one leading blank line, if present
    local body_file; body_file="$(mktemp)"
    tail -n "+${body_start}" "$f" > "$body_file"

    entries="$(jq -n --argjson entries "$entries" --arg name "$name" --arg kind "$kind" --arg description "$description" --rawfile body "$body_file" \
      '$entries + [{name: $name, kind: $kind, description: $description, body: $body}]')"
    rm -f "$body_file"
  done
  printf '%s' "$entries"
}

# Pushes whatever _afx_memory_read_local finds for ($home, $dir) into project $2.
_afx_push_memory () {
  local api_url="$1" project_id="$2" home="$3" dir="$4"
  local entries; entries="$(_afx_memory_read_local "$home" "$dir")"
  local n; n="$(jq 'length' <<<"$entries")"
  [ "$n" -gt 0 ] || return 0

  echo "afx push: pushing $n memory entries..."
  local resp status
  resp="$(curl -sS -w '\n%{http_code}' -X POST "$api_url/api/v1/projects/$project_id/memory" \
    -H "Authorization: Bearer $ARTIFAX_API_TOKEN" -H "Content-Type: application/json" \
    -d "$(jq -n --argjson entries "$entries" '{entries: $entries}')")"
  status="$(tail -1 <<<"$resp")"
  resp="$(sed '$d' <<<"$resp")"
  if [ "$status" = 200 ]; then
    echo "afx push: memory synced: $(jq -r '[.items[] | "\(.name):\(.status)"] | join(", ")' <<<"$resp")"
  else
    echo "afx push: memory push failed ($status): $resp -- session itself still pushed fine" >&2
  fi
}

# Writes every entry in $1 (a bundle response's .memory array, already fetched by the
# caller -- no separate request needed) into $3's local memory dir under $2, recreating
# each file's frontmatter and appending an index line to MEMORY.md if one isn't there
# already (never touches an existing index line, matching _afx_register_claude_project's
# own "never disturb what's already there" care).
_afx_pull_memory () {
  local bundle_resp="$1" home="$2" dir="$3" project_id="$4"
  local count; count="$(jq '.memory | length' <<<"$bundle_resp" 2>/dev/null || echo 0)"
  [ "$count" -gt 0 ] || return 0

  local mem_dir; mem_dir="$(_afx_proj_dir "$home" "$dir")/memory"
  mkdir -p "$mem_dir"
  local index_file="$mem_dir/MEMORY.md"
  [ -f "$index_file" ] || : > "$index_file"

  local i name description kind body modified
  for ((i = 0; i < count; i++)); do
    name="$(jq -r ".memory[$i].name" <<<"$bundle_resp")"
    kind="$(jq -r ".memory[$i].kind" <<<"$bundle_resp")"
    body="$(jq -r ".memory[$i].body" <<<"$bundle_resp")"
    modified="$(jq -r ".memory[$i].updated_at" <<<"$bundle_resp")"
    description="$(jq -r ".memory[$i].description" <<<"$bundle_resp")"
    local description_escaped="${description//\"/\\\"}"

    {
      printf -- '---\n'
      printf 'name: %s\n' "$name"
      printf 'description: "%s"\n' "$description_escaped"
      printf 'metadata: \n'
      printf '  node_type: memory\n'
      printf '  type: %s\n' "$kind"
      printf '  originSessionId: pulled-from-artifax-project-%s\n' "$project_id"
      printf '  modified: %s\n' "$modified"
      printf -- '---\n'
      printf '\n'
      printf '%s\n' "$body"
    } >"$mem_dir/$name.md"

    if ! grep -qF "($name.md)" "$index_file" 2>/dev/null; then
      printf -- '- [%s](%s.md) — %s\n' "$(tr '-' ' ' <<<"$name")" "$name" "$description" >>"$index_file"
    fi
  done
  echo "afx pull: pulled $count memory entries into $mem_dir"
}

afx_push () {
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local hash_arg="" project_id="${ARTIFAX_PROJECT_ID:-}" project_explicit=0
  local -a allow_secrets=()
  while [ $# -gt 0 ]; do
    case "$1" in
      --project) project_id="$2"; project_explicit=1; shift 2 ;;
      --allow-secret) allow_secrets+=("$2"); shift 2 ;;
      -*) echo "afx push: unknown option $1" >&2; return 1 ;;
      *) if [ -z "$hash_arg" ]; then hash_arg="$1"; shift; else echo "afx push: unexpected argument $1" >&2; return 1; fi ;;
    esac
  done
  [ -n "$project_id" ] && project_explicit=1

  [ -n "${ARTIFAX_API_TOKEN:-}" ] || { echo "afx push: \$ARTIFAX_API_TOKEN not set (needs the sessions:write scope, plus projects:write if you don't pass --project): see the artifax-publish skill" >&2; return 1; }
  local c
  for c in jq curl gzip sha256sum; do
    command -v "$c" >/dev/null 2>&1 || { echo "afx push: $c is required" >&2; return 1; }
  done

  local api_url="${ARTIFAX_API_URL:-https://artifax.dev}"
  local session_id="${CLAUDE_CODE_SESSION_ID:-}"
  local sid file home tool
  if [ -n "$session_id" ] && [ -z "$hash_arg" ]; then
    tool=claude; sid="$session_id"; home="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
    file="$(_afx_proj_dir "$home" "$(pwd -P)")/$sid.jsonl"
    [ -f "$file" ] || file="$(find "$home/projects" -maxdepth 2 -name "$sid.jsonl" 2>/dev/null | head -1)"
  elif [ -n "$hash_arg" ]; then
    [ -s "$SESSIONS_FILE" ] || { echo "afx push: no sessions recorded yet" >&2; return 1; }
    local line; line="$(jq -c --arg h "$hash_arg" 'select(.session_id | startswith($h))' "$SESSIONS_FILE" | tail -1)"
    [ -n "$line" ] || { echo "afx push: no session matching hash $hash_arg" >&2; return 1; }
    sid="$(jq -r '.session_id' <<<"$line")"; home="$(jq -r '.home' <<<"$line")"; tool="$(jq -r '.tool // "claude"' <<<"$line")"
    file="$(_afx_proj_dir "$home" "$(jq -r '.dir' <<<"$line")")/$sid.jsonl"
  else
    echo "afx push: run \`! afx push\` inside a session, or pass a HASH from \`afx list\`" >&2; return 1
  fi
  [ "$tool" = claude ] || { echo "afx push: only Claude Code sessions are supported right now (this is $tool): codex support is a documented follow-up" >&2; return 1; }
  [ -f "$file" ] || { echo "afx push: transcript file not found: $file" >&2; return 1; }

  local cwd_dir; cwd_dir="$(grep -o '"cwd":"[^"]*"' "$file" | head -1 | cut -d'"' -f4)"
  [ -n "$cwd_dir" ] || cwd_dir="$(pwd -P)"
  local project_parent; project_parent="$(dirname "$cwd_dir")"
  local hostname_val; hostname_val="$(hostname 2>/dev/null || echo "")"
  local osuser_val; osuser_val="$(whoami 2>/dev/null || echo "")"
  local dir_key; dir_key="$(_afx_repo_key "$cwd_dir")"

  # Pulled up front (used both for auto-project naming below and the push
  # metadata later) rather than computed twice.
  local existing prompt_count end_reason summary detail
  existing="$([ -f "$SESSIONS_FILE" ] && jq -c --arg s "$sid" 'select(.session_id == $s)' "$SESSIONS_FILE" | tail -1)"
  prompt_count="$(jq -r '.prompts // empty' <<<"${existing:-null}" 2>/dev/null)"
  end_reason="$(jq -r '.reason // empty' <<<"${existing:-null}" 2>/dev/null)"
  summary="$(jq -r '.summary // empty' <<<"${existing:-null}" 2>/dev/null)"
  detail="$(jq -r '.detail // empty' <<<"${existing:-null}" 2>/dev/null)"

  if [ "$project_explicit" != 1 ]; then
    project_id="$(_afx_session_project_map_get "$sid")"
    if [ -n "$project_id" ]; then
      echo "afx push: reusing project $project_id from a previous push of this session"
    else
      project_id="$(_afx_dir_project_map_get "$dir_key")"
      [ -n "$project_id" ] && echo "afx push: reusing project $project_id already on record for $dir_key"
    fi
  fi

  echo "afx push: pushing ${sid:0:6} ($cwd_dir)${project_id:+ to project $project_id}"

  echo "afx push: gate 1: scanning for secrets..."
  local secret_report; secret_report="$(_afx_scan_secrets "$file" "${allow_secrets[@]:-}")"
  if [ -n "$secret_report" ]; then
    echo "afx push: refused: high-confidence secret findings:" >&2
    echo "$secret_report" | sed 's/^/  /' >&2
    echo "afx push: fix these, or re-run with --allow-secret <finding-id> for each one you've reviewed and want to push anyway" >&2
    return 1
  fi

  local tmpdir; tmpdir="$(mktemp -d)"
  # bash's function-return trap is RETURN; zsh has no RETURN pseudo-signal,
  # but special-cases an EXIT trap set inside a function to fire on that
  # function's return instead of on shell exit. Must be set right here (not
  # via a helper function), or in zsh it fires when the helper returns.
  if [ -n "${ZSH_VERSION:-}" ]; then trap 'rm -rf "$tmpdir"' EXIT
  else trap 'rm -rf "$tmpdir"' RETURN
  fi
  echo "afx push: gate 1: aliasing paths/host/user..."
  _afx_alias_paths "$file" "$tmpdir/aliased.jsonl" "$project_parent" "$hostname_val" "$osuser_val"
  echo "afx push: gate 1: shrinking large tool outputs..."
  _afx_shrink_outputs "$tmpdir/aliased.jsonl" "$tmpdir/shrunk.jsonl" "${AFX_PUSH_EXCERPT_CHARS:-8000}"

  # No project given, and none on record for this session: create a
  # project of one, same default the web /publish flow already applies to
  # a plain artifact publish (apps/web/lib/publish.ts's createProjectOfOne)
  # -- a session never HAS to be filed under an existing project first.
  if [ -z "$project_id" ]; then
    echo "afx push: no project on record: creating a project of one..."
    local proj_title proj_summary create_resp create_status
    proj_title="${summary:-$(basename "$cwd_dir")}"
    [ -n "$proj_title" ] || proj_title="session ${sid:0:6}"
    proj_summary="Auto-created by afx push for Claude Code session ${sid:0:6}."
    create_resp="$(curl -sS -w '\n%{http_code}' -X POST "$api_url/api/v1/projects" \
      -H "Authorization: Bearer $ARTIFAX_API_TOKEN" -H "Content-Type: application/json" \
      -d "$(jq -nc --arg t "$proj_title" --arg s "$proj_summary" '{title:$t, summary:$s}')")"
    create_status="$(tail -1 <<<"$create_resp")"
    create_resp="$(sed '$d' <<<"$create_resp")"
    if [ "$create_status" != 201 ]; then
      if [ "$create_status" = 000 ]; then
        echo "afx push: couldn't reach $api_url at all -- curl never got an HTTP response (connection reset/timeout/TLS failure)" >&2
        echo "afx push: this looks like a network-level block (e.g. a firewall or proxy dropping this connection), not an API or token-scope error -- try a different network, or check whether this network requires an https_proxy" >&2
      else
        echo "afx push: couldn't auto-create a project ($create_status): $create_resp" >&2
        echo "afx push: pass --project <id> explicitly, or check your token has the projects:write scope" >&2
      fi
      return 1
    fi
    project_id="$(jq -r '.id' <<<"$create_resp")"
    echo "afx push: created project $project_id ($proj_title)"
  fi

  # -n (no name/timestamp): plain `gzip -c` embeds the source file's mtime in the gzip
  # header, and $tmpdir is fresh every run (mktemp -d above) -- so byte-identical
  # decompressed content hashed differently on every push, defeating both the server's
  # upload dedup (POST /api/v1/uploads' "have_it" check) and PLAN-SESSIONS.md §19.4's
  # unchanged-revision check.
  gzip -cn "$tmpdir/shrunk.jsonl" > "$tmpdir/transcript.jsonl.gz"
  local sha256 byte_size
  sha256="$(sha256sum "$tmpdir/transcript.jsonl.gz" | cut -d' ' -f1)"
  byte_size="$(wc -c < "$tmpdir/transcript.jsonl.gz" | tr -d ' ')"
  echo "afx push: transcript aliased+shrunk+gzipped: $byte_size bytes, sha256 ${sha256:0:12}..."

  echo "afx push: requesting upload slot..."
  local upload_resp upload_status
  upload_resp="$(curl -sS -w '\n%{http_code}' -X POST "$api_url/api/v1/uploads" \
    -H "Authorization: Bearer $ARTIFAX_API_TOKEN" -H "Content-Type: application/json" \
    -d "$(jq -nc --arg sha "$sha256" --argjson sz "$byte_size" '{kind:"session_transcript", sha256:$sha, byte_size:$sz, content_encoding:"gzip"}')")"
  upload_status="$(tail -1 <<<"$upload_resp")"
  upload_resp="$(sed '$d' <<<"$upload_resp")"
  if [ "$upload_status" != 200 ]; then
    echo "afx push: upload request failed ($upload_status): $upload_resp" >&2
    return 1
  fi
  local upload_kind; upload_kind="$(jq -r '.status' <<<"$upload_resp")"
  if [ "$upload_kind" = upload ]; then
    local put_url; put_url="$(jq -r '.upload_url' <<<"$upload_resp")"
    echo "afx push: uploading..."
    local put_status; put_status="$(curl -sS -o /dev/null -w '%{http_code}' -X PUT "$put_url" -H "Content-Type: application/gzip" --data-binary "@$tmpdir/transcript.jsonl.gz")"
    if [ "$put_status" != 200 ]; then
      echo "afx push: upload PUT failed ($put_status)" >&2
      return 1
    fi
  else
    echo "afx push: server already has this content (dedup): skipping upload"
  fi

  echo "afx push: pushing session metadata..."
  local push_body; push_body="$(jq -nc \
    --arg source "claude_code" --arg extid "$sid" --arg host "$hostname_val" --arg user "$osuser_val" \
    --arg summary "$summary" --arg detail "$detail" --arg end_reason "$end_reason" \
    --arg cwd_alias "<project>/$(basename "$cwd_dir")" --argjson prompt_count "${prompt_count:-null}" \
    --arg sha "$sha256" --argjson sz "$byte_size" \
    '{source: $source, external_id: $extid,
      host: (if $host == "" then null else {hostname: $host, os_user: $user} end),
      summary: (if $summary == "" then null else $summary end),
      detail: (if $detail == "" then null else $detail end),
      end_reason: (if $end_reason == "" then null else $end_reason end),
      cwd_alias: $cwd_alias, prompt_count: $prompt_count,
      transcript_sha256: $sha, byte_size: $sz}')"

  local push_resp push_status
  push_resp="$(curl -sS -w '\n%{http_code}' -X POST "$api_url/api/v1/projects/$project_id/sessions" \
    -H "Authorization: Bearer $ARTIFAX_API_TOKEN" -H "Content-Type: application/json" -d "$push_body")"
  push_status="$(tail -1 <<<"$push_resp")"
  push_resp="$(sed '$d' <<<"$push_resp")"

  # Record (or reconfirm) which project this session lives in -- including
  # when --project was explicit, so a LATER omitted push reuses whatever
  # was last actually used rather than the map going stale.
  if [ "$push_status" = 200 ] || [ "$push_status" = 201 ]; then
    _afx_session_project_map_set "$sid" "$project_id"
    _afx_dir_project_map_set "$dir_key" "$project_id"
  fi

  case "$push_status" in
    200) echo "afx push: unchanged: server already has this exact revision ($(jq -r '.id' <<<"$push_resp"), revision $(jq -r '.revision' <<<"$push_resp"))" ;;
    201) echo "afx push: pushed: $(jq -r '.id' <<<"$push_resp") revision $(jq -r '.revision' <<<"$push_resp") ($(jq -r '.message_count' <<<"$push_resp") messages, $(jq -r '.event_count' <<<"$push_resp") events)" ;;
    409) echo "afx push: diverged: the server's copy of this session has grown differently than yours. $(jq -r '.error.message' <<<"$push_resp")" >&2; return 1 ;;
    *) echo "afx push: push failed ($push_status): $push_resp" >&2; return 1 ;;
  esac

  # Session push succeeded (the two return-1 cases above never reach here): also sync
  # this project's local memory, same command, no separate step.
  _afx_push_memory "$api_url" "$project_id" "$home" "$cwd_dir"
}

# --- afx pull: pull a session from artifax.dev and make it resumable here (§22 phase S2) ---
#
# Unlike afx go/star/rm/push's HASH argument (a local afx session_id
# prefix), afx pull's arguments are artifax's own identifiers: a project
# id (required) and, optionally, a prefix of the artifax session id GET
# .../bundle returns (afx push's own "pushed: <id>" line is exactly that
# id). No local data source lists these, so afx pull gets no tab
# completion.
#
# Registers the pull target in .claude.json's projects map -- validated necessary the
# hard way earlier in this project's own history (PLAN-SESSIONS.md §22.1 risk 1):
# `claude --resume` refuses to find a session whose jsonl is correctly placed under
# ~/.claude/projects/<munged>/ if the directory it resolves to was never registered
# there, even though the file itself is right where it looks.

# Registers $2 (an absolute dir) in $1's (a CLAUDE_CONFIG_DIR) .claude.json projects map
# if not already present. Never touches an existing entry -- pulling into a directory
# that already has real Claude Code history/config must not disturb it.
_afx_register_claude_project () {
  local home="$1" dir="$2"
  local f="$home/.claude.json"
  [ -f "$f" ] || echo '{}' > "$f"
  _afx_lock "$f"
  jq --arg d "$dir" '.projects[$d] //= {
    allowedTools: [], mcpContextUris: [], mcpServers: {},
    enabledMcpjsonServers: [], disabledMcpjsonServers: [],
    hasTrustDialogAccepted: true,
    hasClaudeMdExternalIncludesApproved: false,
    hasClaudeMdExternalIncludesWarningShown: false
  }' "$f" > "$f.tmp" && command mv -f "$f.tmp" "$f"
  _afx_unlock "$f"
}

# Gives a pulled session an `afx go`-able row -- the same shape the UserPromptSubmit hook
# itself writes -- so `afx go <hash>` works right away instead of needing a manual
# `claude --resume` first. Always upserts, never insert-only: a session pulled a second
# time (e.g. into a different --into dir, or under a different CLAUDE_CONFIG_DIR) must
# have dir/home refreshed to match where it actually landed THIS time, or `afx go` would
# keep resolving to a stale, possibly wrong, location from an earlier pull. starred/note
# survive the upsert untouched (pulled straight from whatever row already existed, same
# as `afx star`'s own read-before-write care) so a re-pull can never silently erase either.
_afx_sessions_row_upsert () {
  local f="$1" date sid dir home tool reason summary
  date="$2"; sid="$3"; dir="$4"; home="$5"; tool="$6"; reason="$7"; summary="$8"
  mkdir -p "$(dirname "$f")"
  [ -f "$f" ] || : > "$f"
  local existing starred note detail
  existing="$(jq -c --arg s "$sid" 'select(.session_id == $s)' "$f" 2>/dev/null | tail -1)"
  starred="$(jq -r '.starred // false' <<<"${existing:-null}" 2>/dev/null)"
  note="$(jq -r '.note // empty' <<<"${existing:-null}" 2>/dev/null)"
  detail="$(jq -r '.detail // empty' <<<"${existing:-null}" 2>/dev/null)"
  _afx_lock "$f"
  {
    jq -c --arg s "$sid" 'select(.session_id != $s)' "$f" 2>/dev/null
    jq -nc --arg date "$date" --arg sid "$sid" --arg dir "$dir" --arg home "$home" \
      --arg tool "$tool" --arg reason "$reason" --arg summary "$summary" \
      --argjson starred "${starred:-false}" --arg note "$note" --arg detail "$detail" \
      '{date:$date, session_id:$sid, dir:$dir, home:$home, tool:$tool, reason:$reason,
        summary:(if $summary=="" then null else $summary end),
        detail:(if $detail=="" then null else $detail end),
        starred:$starred, note:(if $note=="" then null else $note end), prompts:null}'
  } > "$f.tmp" && command mv -f "$f.tmp" "$f"
  _afx_unlock "$f"
}

afx_pull () {
  local project_id="" session_prefix="" into_dir=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --into) into_dir="$2"; shift 2 ;;
      -*) echo "afx pull: unknown option $1" >&2; return 1 ;;
      *) if [ -z "$project_id" ]; then project_id="$1"; shift;
         elif [ -z "$session_prefix" ]; then session_prefix="$1"; shift;
         else echo "afx pull: unexpected argument $1" >&2; return 1; fi ;;
    esac
  done
  [ -n "$project_id" ] || { echo "afx pull: usage: afx pull <project-id-or-hash> [session-id-prefix] [--into <dir>]" >&2; return 1; }
  [ -n "${ARTIFAX_API_TOKEN:-}" ] || { echo "afx pull: \$ARTIFAX_API_TOKEN not set (needs the sessions:read scope)" >&2; return 1; }
  local c
  for c in jq curl gunzip; do
    command -v "$c" >/dev/null 2>&1 || { echo "afx pull: $c is required" >&2; return 1; }
  done

  local api_url="${ARTIFAX_API_URL:-https://artifax.dev}"

  # A real artifax project id is a 26-char uppercase Crockford-base32 ULID. Anything
  # else is treated as a local session-hash prefix -- the exact same value `afx push
  # <hash>` already accepts -- and resolved server-side via GET /api/v1/sessions to the
  # project it lives in. This is what lets `afx push xyz123` and, on another machine,
  # `afx pull xyz123` use the literal same identifier: no project id to copy anywhere.
  if ! [[ "$project_id" =~ ^[0-9A-HJKMNP-TV-Z]{26}$ ]]; then
    local hash_arg="$project_id"
    echo "afx pull: $hash_arg doesn't look like a project id -- resolving as a session hash..."
    local lookup_resp lookup_status
    lookup_resp="$(curl -sS -w '\n%{http_code}' "$api_url/api/v1/sessions?external_id_prefix=$project_id" -H "Authorization: Bearer $ARTIFAX_API_TOKEN")"
    lookup_status="$(tail -1 <<<"$lookup_resp")"
    lookup_resp="$(sed '$d' <<<"$lookup_resp")"
    if [ "$lookup_status" != 200 ]; then
      echo "afx pull: couldn't resolve $hash_arg ($lookup_status): $lookup_resp" >&2
      return 1
    fi
    local distinct_projects match_count
    distinct_projects="$(jq -r '[.items[].project_id] | unique | .[]' <<<"$lookup_resp")"
    if [ -z "$distinct_projects" ]; then
      match_count=0
    else
      match_count="$(wc -l <<<"$distinct_projects" | tr -d ' ')"
    fi
    if [ "$match_count" -eq 0 ]; then
      echo "afx pull: no session found matching hash $hash_arg (or you don't have access to its project)" >&2
      return 1
    elif [ "$match_count" -gt 1 ]; then
      echo "afx pull: hash $hash_arg matches sessions in more than one project you can see -- use the full project id instead:" >&2
      echo "$distinct_projects" >&2
      return 1
    fi
    project_id="$distinct_projects"
    echo "afx pull: resolved $hash_arg -> project $project_id"
  fi

  echo "afx pull: fetching bundle for project $project_id..."
  local bundle_resp bundle_status
  bundle_resp="$(curl -sS -w '\n%{http_code}' "$api_url/api/v1/projects/$project_id/bundle" -H "Authorization: Bearer $ARTIFAX_API_TOKEN")"
  bundle_status="$(tail -1 <<<"$bundle_resp")"
  bundle_resp="$(sed '$d' <<<"$bundle_resp")"
  if [ "$bundle_status" != 200 ]; then
    echo "afx pull: couldn't fetch bundle ($bundle_status): $bundle_resp" >&2
    return 1
  fi

  local session_count; session_count="$(jq '.sessions | length' <<<"$bundle_resp")"
  if [ "$session_count" -eq 0 ]; then
    echo "afx pull: no sessions in project $project_id" >&2
    return 1
  fi

  local matches
  if [ -n "$session_prefix" ]; then
    matches="$(jq -c --arg p "$session_prefix" '[.sessions[] | select(.id | startswith($p))]' <<<"$bundle_resp")"
  else
    matches="$(jq -c '.sessions' <<<"$bundle_resp")"
  fi
  local match_count; match_count="$(jq 'length' <<<"$matches")"

  if [ "$match_count" -eq 0 ]; then
    echo "afx pull: no session matching '$session_prefix' in this project" >&2
    return 1
  elif [ "$match_count" -gt 1 ]; then
    echo "afx pull: multiple sessions match: pick one by id prefix:" >&2
    jq -r '.[] | "  " + .id[0:12] + "  " + .source + "  " + (.summary // "(no summary)")' <<<"$matches" >&2
    return 1
  fi

  local one; one="$(jq -c '.[0]' <<<"$matches")"
  local sid_artifax external_id source_val summary download_url
  sid_artifax="$(jq -r '.id' <<<"$one")"
  external_id="$(jq -r '.external_id // empty' <<<"$one")"
  source_val="$(jq -r '.source' <<<"$one")"
  summary="$(jq -r '.summary // empty' <<<"$one")"
  download_url="$(jq -r '.download_url' <<<"$one")"

  [ "$source_val" = claude_code ] || { echo "afx pull: only claude_code sessions can be resumed right now (this is $source_val)" >&2; return 1; }
  [ -n "$external_id" ] || { echo "afx pull: this session has no external_id (pushed without a resumable local session): nothing to resume" >&2; return 1; }

  [ -n "$into_dir" ] || into_dir="$PWD"
  case "$into_dir" in /*) ;; *) into_dir="$PWD/$into_dir" ;; esac
  mkdir -p "$into_dir"
  into_dir="$(cd "$into_dir" && pwd)"

  echo "afx pull: pulling session ${sid_artifax:0:12} into $into_dir..."
  local tmpdir; tmpdir="$(mktemp -d)"
  # See the matching comment in afx_push: must set this trap right here,
  # not via a helper function, or zsh fires it when the helper returns.
  if [ -n "${ZSH_VERSION:-}" ]; then trap 'rm -rf "$tmpdir"' EXIT
  else trap 'rm -rf "$tmpdir"' RETURN
  fi
  curl -sS -o "$tmpdir/transcript.jsonl.gz" "$download_url" || { echo "afx pull: download failed" >&2; return 1; }
  gunzip -c "$tmpdir/transcript.jsonl.gz" > "$tmpdir/transcript.jsonl"

  # Rewrite the <project> placeholder (afx push's own gate-1 aliasing) to the REAL local dir
  # chosen HERE -- not the original pusher's real path, which was never uploaded at all.
  sed -e "s|<project>|$(printf '%s' "$into_dir" | sed 's/[\/&|]/\\&/g')|g" "$tmpdir/transcript.jsonl" > "$tmpdir/rewritten.jsonl"

  local claude_home="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
  local proj_dir; proj_dir="$(_afx_proj_dir "$claude_home" "$into_dir")"
  mkdir -p "$proj_dir"
  command cp -f "$tmpdir/rewritten.jsonl" "$proj_dir/$external_id.jsonl"

  _afx_register_claude_project "$claude_home" "$into_dir"

  local afx_sessions="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  _afx_sessions_row_upsert "$afx_sessions" "$(date '+%F %H:%M')" "$external_id" "$into_dir" "$claude_home" claude pulled_from_artifax "$summary"

  # bundle_resp was already fetched above to find this session -- its .memory array (if
  # the token has memory:read; empty otherwise) rides along, no extra request needed.
  _afx_pull_memory "$bundle_resp" "$claude_home" "$into_dir" "$project_id"

  echo "afx pull: pulled. resume with:"
  echo "  cd $into_dir && claude --resume $external_id"
  echo "  (or: afx go ${external_id:0:6})"
}

# --- afx cp: copy a project's Claude Code sessions to a different local account ---
#
# Unlike push/pull (which go through artifax.dev and move one session at a time),
# this is a same-machine copy: Claude Code sessions live under
# <config_dir>/projects/<munged cwd>/, keyed by account (CLAUDE_CONFIG_DIR) --
# migrating a project between accounts (e.g. ~/.claude-work -> ~/.claude-personal)
# means copying that whole directory -- every session for that dir, not just the
# one identified by <hash> -- to the destination home, then registering it in the
# destination's .claude.json (see the comment above _afx_register_claude_project:
# claude --resume refuses to find a transcript that's correctly placed but never
# registered there).
#
# A copy, not a verified move: the source is left untouched. afx has no
# copy-verify-then-delete primitive here, deliberately -- these transcripts aren't
# under version control (unlike git mv's rename, there's no history to fall back
# on if a bad destination or interrupted copy silently lost something), so
# deleting the source is left to the caller once they've confirmed the
# destination actually resumes.
afx_cp () {
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local hash_arg="${1:-}" dest_arg="${2:-}"
  [ -n "$hash_arg" ] && [ -n "$dest_arg" ] \
    || { echo "usage: afx cp <hash> <dest-home>  (dest-home: a known account name, or any literal path)" >&2; return 1; }
  [ -s "$SESSIONS_FILE" ] || { echo "afx cp: no sessions yet" >&2; return 1; }

  local line; line="$(jq -c --arg h "$hash_arg" 'select(.session_id | startswith($h))' "$SESSIONS_FILE" | tail -1)"
  [ -n "$line" ] || { echo "afx cp: no such session: $hash_arg" >&2; return 1; }
  local dir src_home tool sid
  sid="$(jq -r '.session_id' <<<"$line")"
  dir="$(jq -r '.dir' <<<"$line")"
  src_home="$(jq -r '.home' <<<"$line")"
  tool="$(jq -r '.tool // "claude"' <<<"$line")"
  [ "$tool" = claude ] || { echo "afx cp: only Claude Code sessions are supported right now (this is $tool)" >&2; return 1; }
  src_home="${src_home:-$HOME/.claude}"

  local dest_home; dest_home="$(_afx_resolve_dest_home "$dest_arg")" || return 1
  [ -d "$dest_home" ] || { echo "afx cp: $dest_home doesn't exist -- create the account first (run \`claude\` once with CLAUDE_CONFIG_DIR=$dest_home set)" >&2; return 1; }
  [ "$dest_home" != "$src_home" ] || { echo "afx cp: source and destination are the same account ($src_home)" >&2; return 1; }

  local src_proj_dir dest_proj_dir
  src_proj_dir="$(_afx_proj_dir "$src_home" "$dir")"
  [ -d "$src_proj_dir" ] || { echo "afx cp: no project directory found: $src_proj_dir" >&2; return 1; }
  dest_proj_dir="$(_afx_proj_dir "$dest_home" "$dir")"

  local n; n="$(find "$src_proj_dir" -maxdepth 1 -name '*.jsonl' 2>/dev/null | wc -l | tr -d ' ')"
  echo "afx cp: copying $n session(s) for $dir"
  echo "  $src_proj_dir"
  echo "  -> $dest_proj_dir"
  mkdir -p "$dest_proj_dir"
  command cp -a "$src_proj_dir/." "$dest_proj_dir/" || { echo "afx cp: copy failed" >&2; return 1; }

  _afx_register_claude_project "$dest_home" "$dir"

  # Every afx-tracked session for this project (not just $hash_arg) now resumes
  # from the destination -- matching afx_pull's own precedent of always pointing
  # `home` at wherever a session most recently, verifiably, landed. The source
  # copy on disk is untouched either way; only the bookkeeping moves.
  _afx_lock "$SESSIONS_FILE"
  jq -c --arg d "$dir" --arg sh "$src_home" --arg dh "$dest_home" \
    'if .dir == $d and .home == $sh and (.tool // "claude") == "claude" then .home = $dh else . end' \
    "$SESSIONS_FILE" > "$SESSIONS_FILE.tmp" && command mv -f "$SESSIONS_FILE.tmp" "$SESSIONS_FILE"
  _afx_unlock "$SESSIONS_FILE"

  echo "afx cp: done. source left untouched at $src_proj_dir"
  echo "afx cp: verify, then delete the source yourself once you're sure:"
  echo "  CLAUDE_CONFIG_DIR=$dest_home claude --resume $sid   # or: afx go ${hash_arg}"
  echo "  rm -rf $src_proj_dir"
}

# --- afx mv: move a project's Claude Code sessions to a different local account ---
#
# What afx_cp does, plus the piece it deliberately leaves out: sessions.jsonl
# only ever tracks one `home` per session_id, so afx_cp already repoints the
# listing at the destination -- leaving the source's files sitting on disk,
# untracked by `afx list`, forever (until someone remembers to clean them up
# by hand). That's not really "keeping a copy", it's an orphan. This is the
# verified version of the same operation: copy, confirm every file actually
# landed byte-for-byte (`diff -rq`, not just a successful `cp` exit code),
# register + repoint exactly like afx_cp, and only then delete the source --
# never before the copy is verified, so an interrupted or partial copy always
# leaves the original intact rather than losing anything.
afx_mv () {
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local hash_arg="${1:-}" dest_arg="${2:-}"
  [ -n "$hash_arg" ] && [ -n "$dest_arg" ] \
    || { echo "usage: afx mv <hash> <dest-home>  (dest-home: a known account name, or any literal path)" >&2; return 1; }
  [ -s "$SESSIONS_FILE" ] || { echo "afx mv: no sessions yet" >&2; return 1; }

  local line; line="$(jq -c --arg h "$hash_arg" 'select(.session_id | startswith($h))' "$SESSIONS_FILE" | tail -1)"
  [ -n "$line" ] || { echo "afx mv: no such session: $hash_arg" >&2; return 1; }
  local dir src_home tool sid
  sid="$(jq -r '.session_id' <<<"$line")"
  dir="$(jq -r '.dir' <<<"$line")"
  src_home="$(jq -r '.home' <<<"$line")"
  tool="$(jq -r '.tool // "claude"' <<<"$line")"
  [ "$tool" = claude ] || { echo "afx mv: only Claude Code sessions are supported right now (this is $tool)" >&2; return 1; }
  src_home="${src_home:-$HOME/.claude}"

  local dest_home; dest_home="$(_afx_resolve_dest_home "$dest_arg")" || return 1
  [ -d "$dest_home" ] || { echo "afx mv: $dest_home doesn't exist -- create the account first (run \`claude\` once with CLAUDE_CONFIG_DIR=$dest_home set)" >&2; return 1; }
  [ "$dest_home" != "$src_home" ] || { echo "afx mv: source and destination are the same account ($src_home)" >&2; return 1; }

  local src_proj_dir dest_proj_dir
  src_proj_dir="$(_afx_proj_dir "$src_home" "$dir")"
  [ -d "$src_proj_dir" ] || { echo "afx mv: no project directory found: $src_proj_dir" >&2; return 1; }
  dest_proj_dir="$(_afx_proj_dir "$dest_home" "$dir")"

  local n; n="$(find "$src_proj_dir" -maxdepth 1 -name '*.jsonl' 2>/dev/null | wc -l | tr -d ' ')"
  local reply
  printf 'move %s session(s) for %s from %s to %s (deletes the source once the copy is verified)? [y/N] ' \
    "$n" "$dir" "$(_afx_account "$src_home")" "$(_afx_account "$dest_home")"
  read -r reply
  case "$reply" in
    y|Y|yes|YES) ;;
    *) echo "afx mv: aborted"; return 1 ;;
  esac

  echo "afx mv: copying $n session(s) for $dir"
  echo "  $src_proj_dir"
  echo "  -> $dest_proj_dir"
  mkdir -p "$dest_proj_dir"
  command cp -a "$src_proj_dir/." "$dest_proj_dir/" || { echo "afx mv: copy failed -- source left untouched" >&2; return 1; }

  echo "afx mv: verifying..."
  if ! diff -rq "$src_proj_dir" "$dest_proj_dir" >/dev/null 2>&1; then
    echo "afx mv: verification failed -- destination doesn't match source byte-for-byte" >&2
    echo "afx mv: source left untouched at $src_proj_dir; the partial copy at $dest_proj_dir was NOT removed -- inspect before retrying" >&2
    return 1
  fi

  _afx_register_claude_project "$dest_home" "$dir"

  _afx_lock "$SESSIONS_FILE"
  jq -c --arg d "$dir" --arg sh "$src_home" --arg dh "$dest_home" \
    'if .dir == $d and .home == $sh and (.tool // "claude") == "claude" then .home = $dh else . end' \
    "$SESSIONS_FILE" > "$SESSIONS_FILE.tmp" && command mv -f "$SESSIONS_FILE.tmp" "$SESSIONS_FILE"
  _afx_unlock "$SESSIONS_FILE"

  rm -rf "$src_proj_dir"
  echo "afx mv: done. $n session(s) moved to $dest_proj_dir, source removed"
}

# --- afx port: cross-tool session handoff (Claude Code <-> Codex) ---
#
# Unlike afx cp/mv (same tool, different account -- a byte-for-byte copy of
# the real transcript, still natively resumable), afx port crosses tools.
# There is no shared session format to copy: Claude's `thinking` blocks
# carry a `signature` and Codex's `reasoning` items carry `encrypted_content`,
# both opaque outside their own vendor's API, so the model's actual internal
# state never survives the jump either direction. What afx port does instead
# is read the source transcript, render just the human-visible turns (text
# and tool calls/results, skipping reasoning/thinking) as one markdown
# document, and hand that to the other tool as its opening prompt -- a
# briefing, not a real resume. The target session starts fresh (no cache,
# no tool schema carried over) but has the prior conversation to work from.

# Renders a Claude Code transcript ($1) to markdown: one heading per user/
# assistant turn, tool calls/results inlined and labeled by tool name.
# Sidechain (subagent) turns are skipped -- they're not part of the main
# conversation a handoff should carry. `thinking` blocks are skipped too --
# see the afx_port comment above for why they can't travel anyway.
_afx_port_render_claude () {
  jq -s -r '
    def trunc(n): if (length > n) then (.[0:n] + "...[truncated]") else . end;
    ( [ .[] | select(.type=="assistant") | (.message.content // [])[]?
        | select(.type=="tool_use") | {(.id): .name} ] | add // {} ) as $tm
    | .[]
    | select(.isSidechain != true)
    | select(.type=="user" or .type=="assistant")
    | .type as $role
    | (.message.content) as $c
    | ( if ($c|type)=="string" then [{type:"text", text:$c}] else $c end ) as $blocks
    | $blocks[]?
    | if .type=="text" then
        "### " + (if $role=="user" then "User" else "Assistant" end) + "\n\n" + (.text|trunc(4000)) + "\n"
      elif .type=="tool_use" then
        "**Tool call:** `" + .name + "`\n```\n" + (.input|tostring|trunc(1000)) + "\n```\n"
      elif .type=="tool_result" then
        ( if (.content|type)=="string" then .content
          else ([ (.content // [])[]? | select(.type=="text") | .text ] | join("\n"))
          end ) as $rt
        | "**Tool result** (`" + ($tm[.tool_use_id] // "tool") + "`):\n```\n" + ($rt|trunc(1500)) + "\n```\n"
      else empty end
  ' "$1"
}

# Same, for a Codex rollout file ($1). Codex's own record types (verified
# against cli_version 0.151.0 -- see the afx_find comment on how fast this
# schema drifts): `response_item` payloads of type message/function_call/
# function_call_output carry the actual conversation; `event_msg` entries
# duplicate that same content for the TUI's own use and are skipped here to
# avoid rendering everything twice. `developer`-role messages (environment/
# permissions boilerplate, AGENTS.md injections) are skipped as noise.
_afx_port_render_codex () {
  jq -s -r '
    def trunc(n): if (length > n) then (.[0:n] + "...[truncated]") else . end;
    ( [ .[] | select(.type=="response_item") | .payload
        | select(.type=="function_call")
        | {(.call_id): (if .namespace then (.namespace + "." + .name) else .name end)} ] | add // {} ) as $tm
    | .[]
    | select(.type=="response_item")
    | .payload as $p
    | if $p.type=="message" and ($p.role=="user" or $p.role=="assistant") then
        ( [ ($p.content // [])[]? | select(.type=="input_text" or .type=="output_text") | .text ] | join("\n") ) as $text
        | if ($text|length) > 0 then
            "### " + (if $p.role=="user" then "User" else "Assistant" end) + "\n\n" + ($text|trunc(4000)) + "\n"
          else empty end
      elif $p.type=="function_call" then
        "**Tool call:** `" + (if $p.namespace then ($p.namespace + "." + $p.name) else $p.name end) + "`\n```\n" + ($p.arguments|trunc(1000)) + "\n```\n"
      elif $p.type=="function_call_output" then
        "**Tool result** (`" + ($tm[$p.call_id] // "tool") + "`):\n```\n" + (($p.output // "")|trunc(1500)) + "\n```\n"
      elif $p.type=="reasoning" and (($p.summary // []) | length) > 0 then
        "_reasoning: " + (($p.summary | map(.text // (.|tostring)) | join(" ")) | trunc(500)) + "_\n"
      else empty end
  ' "$1"
}

# Same, for a grok chat_history.jsonl ($1).
_afx_port_render_grok () {
  jq -s -r '
    def trunc(n): if (length > n) then (.[0:n] + "...[truncated]") else . end;
    def text: if (.content | type) == "string" then .content
              else ([.content[]? | select(.type == "text") | .text] | join("\n")) end;
    ( [ .[] | select(.type=="assistant") | .tool_calls[]? | {(.id): .name} ] | add // {} ) as $tm
    | .[]
    | if .type=="user" and .synthetic_reason == null then
        text | select(test("<user_query>"))
        | sub("^.*?<user_query>\\s*"; ""; "m") | sub("\\s*</user_query>.*$"; ""; "m")
        | "### User\n\n" + trunc(4000) + "\n"
      elif .type=="assistant" then
        ( text | select(length > 0) | "### Assistant\n\n" + trunc(4000) + "\n" ),
        ( .tool_calls[]? | "**Tool call:** `" + .name + "`\n```\n" + (.arguments|tostring|trunc(1000)) + "\n```\n" )
      elif .type=="tool_result" then
        "**Tool result** (`" + ($tm[.tool_call_id] // "tool") + "`):\n```\n" + (text|trunc(1500)) + "\n```\n"
      else empty end
  ' "$1"
}

_afx_port_render () {
  if [ "$1" = grok ]; then
    _afx_port_render_grok "$2"
  elif [ "$1" = codex ]; then
    _afx_port_render_codex "$2"
  else
    _afx_port_render_claude "$2"
  fi
}

afx_port () {
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local hash_arg="" to="" dump=0 out_file=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --to) to="${2:-}"; shift 2 ;;
      --dump) dump=1; shift ;;
      --out) out_file="${2:-}"; shift 2 ;;
      -*) echo "afx port: unknown option: $1" >&2; return 1 ;;
      *) if [ -z "$hash_arg" ]; then hash_arg="$1"; shift; else echo "afx port: unexpected argument: $1" >&2; return 1; fi ;;
    esac
  done
  case "$to" in
    claude|codex|grok) ;;
    "") echo "usage: afx port <hash> --to claude|codex|grok [--dump] [--out <file>]" >&2; return 1 ;;
    *) echo "afx port: --to must be claude, codex or grok (this is $to)" >&2; return 1 ;;
  esac
  [ -n "$hash_arg" ] || { echo "usage: afx port <hash> --to claude|codex|grok [--dump] [--out <file>]" >&2; return 1; }
  [ -s "$SESSIONS_FILE" ] || { echo "afx port: no sessions yet" >&2; return 1; }

  local line; line="$(jq -c --arg h "$hash_arg" 'select(.session_id | startswith($h))' "$SESSIONS_FILE" | tail -1)"
  [ -n "$line" ] || { echo "afx port: no such session: $hash_arg" >&2; return 1; }
  local dir sid home tool
  dir="$(jq -r '.dir' <<<"$line")"
  sid="$(jq -r '.session_id' <<<"$line")"
  home="$(jq -r '.home' <<<"$line")"
  tool="$(jq -r '.tool // "claude"' <<<"$line")"

  case "$tool" in
    claude|codex|grok) ;;
    *) echo "afx port: source tool '$tool' isn't supported yet (only claude/codex/grok transcripts can be read)" >&2; return 1 ;;
  esac
  [ "$tool" != "$to" ] || { echo "afx port: session $hash_arg is already a $tool session -- use \`afx go $hash_arg\` to resume it natively" >&2; return 1; }

  local resolved file
  resolved="$(_afx_locate_transcript "$tool" "$home" "$dir" "$sid")"
  IFS=$'\x1f' read -r home file <<<"$resolved"
  [ -n "$file" ] && [ -f "$file" ] || { echo "afx port: transcript file not found for $hash_arg (looked in $home)" >&2; return 1; }

  local transcript
  transcript="$(_afx_port_render "$tool" "$file")" || { echo "afx port: failed to parse transcript" >&2; return 1; }
  [ -n "$transcript" ] || { echo "afx port: transcript came out empty -- nothing to hand off" >&2; return 1; }

  # Keeps both ends of a long transcript (the original ask, and the most
  # recent turns) rather than truncating from the tail only -- the part
  # most worth losing on a long session is the noisy middle.
  local maxchars="${AFX_PORT_MAXCHARS:-100000}"
  if [ "${#transcript}" -gt "$maxchars" ]; then
    local elided=$(( ${#transcript} - maxchars )) keep_head=$((maxchars / 4)) keep_tail=$((maxchars * 3 / 4))
    transcript="${transcript:0:$keep_head}

...[afx port: $elided characters elided from the middle of this transcript -- it ran long; override with \$AFX_PORT_MAXCHARS]...

${transcript: -$keep_tail}"
  fi

  local payload
  payload="$(cat <<EOF
This is a handoff from a $tool coding-agent session, produced by \`afx port\`
-- not a true resume (the two tools' internal reasoning/session state
isn't portable across each other), just the visible conversation so far.
Use it as background context and continue the work described below.

---

$transcript
EOF
)"

  if [ -n "$out_file" ]; then
    printf '%s\n' "$payload" > "$out_file" || return 1
    echo "afx port: wrote handoff to $out_file" >&2
  fi

  if [ "$dump" = 1 ]; then
    printf '%s\n' "$payload"
    return 0
  fi

  [ -d "$dir" ] || { echo "afx port: directory gone: $dir" >&2; return 1; }
  cd "$dir" || return 1
  echo "afx port: handing off ${sid:0:8} ($tool) to $to in $dir" >&2
  if [ "$to" = codex ]; then
    codex "$payload"
  elif [ "$to" = grok ]; then
    grok "$payload"
  else
    claude "$payload"
  fi
}

# --- afx export: write a session out as an Open Knowledge Format bundle ---
#
# OKF (https://github.com/GoogleCloudPlatform/open-knowledge-format, v0.2)
# is a directory of markdown-plus-YAML-frontmatter "concept" documents --
# built for data catalogs, not for resuming a conversation, which is why
# this is a separate verb from afx_port rather than another `--to` value:
# there's no tool to launch, and the output is a directory tree (a concept
# doc per session plus a root index.md), not one string. It reuses the same
# _afx_locate_transcript/_afx_port_render pipeline afx_port does -- only
# the last step (wrap the rendered turns in an OKF concept doc instead of a
# handoff prompt) differs.
#
# Every export upserts $out_dir/sessions/<sid>.md (safe to re-run after a
# session grows -- same sid, same file, latest content) and regenerates
# $out_dir/index.md from a small bookkeeping sidecar,
# $out_dir/.afx/sessions.json (not a concept doc itself -- OKF only reserves
# index.md/log.md, so a non-.md file is invisible to any OKF consumer),
# rather than trying to parse OKF frontmatter back out of every existing
# concept doc on each run. A per-directory log.md (OKF section 9) is a
# natural follow-up once there's a real need for it; skipped for now to
# avoid maintaining text-surgery code with no consumer yet.
#
# `--format`/`--out` are both optional: `okf` is the only format today, so
# it's the default; `--out` defaults to $AFX_OKF_DIR or ~/.afx/okf, one
# bundle everything lands in unless a call opts into somewhere else -- the
# same $AFX_*-overridable-default pattern as $AFX_SESSIONS/$AFX_JOBS.
afx_export () {
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local hash_arg="" format="" out_dir=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --format) format="${2:-}"; shift 2 ;;
      --out) out_dir="${2:-}"; shift 2 ;;
      -*) echo "afx export: unknown option: $1" >&2; return 1 ;;
      *) if [ -z "$hash_arg" ]; then hash_arg="$1"; shift; else echo "afx export: unexpected argument: $1" >&2; return 1; fi ;;
    esac
  done
  [ -n "$format" ] || format=okf
  case "$format" in
    okf) [ -n "$out_dir" ] || out_dir="${AFX_OKF_DIR:-$HOME/.afx/okf}" ;;
    *) echo "afx export: --format must be okf (this is $format) -- that's the only format supported right now" >&2; return 1 ;;
  esac
  [ -n "$hash_arg" ] || { echo "usage: afx export <hash> [--format okf] [--out <bundle-dir>]  (default --out: \$AFX_OKF_DIR or ~/.afx/okf)" >&2; return 1; }
  [ -s "$SESSIONS_FILE" ] || { echo "afx export: no sessions yet" >&2; return 1; }

  local line; line="$(jq -c --arg h "$hash_arg" 'select(.session_id | startswith($h))' "$SESSIONS_FILE" | tail -1)"
  [ -n "$line" ] || { echo "afx export: no such session: $hash_arg" >&2; return 1; }
  local dir sid home tool
  dir="$(jq -r '.dir' <<<"$line")"
  sid="$(jq -r '.session_id' <<<"$line")"
  home="$(jq -r '.home' <<<"$line")"
  tool="$(jq -r '.tool // "claude"' <<<"$line")"
  case "$tool" in
    claude|codex|grok) ;;
    *) echo "afx export: source tool '$tool' isn't supported yet (only claude/codex/grok transcripts can be read)" >&2; return 1 ;;
  esac

  local resolved file
  resolved="$(_afx_locate_transcript "$tool" "$home" "$dir" "$sid")"
  IFS=$'\x1f' read -r home file <<<"$resolved"
  [ -n "$file" ] && [ -f "$file" ] || { echo "afx export: transcript file not found for $hash_arg (looked in $home)" >&2; return 1; }

  local transcript
  transcript="$(_afx_port_render "$tool" "$file")" || { echo "afx export: failed to parse transcript" >&2; return 1; }
  [ -n "$transcript" ] || { echo "afx export: transcript came out empty -- nothing to export" >&2; return 1; }

  # title/description prefer a human's own words (afx star's note, or the
  # LLM-written summary/detail from the SessionEnd hook) over anything
  # this command would have to invent itself.
  local note summary detail
  note="$(jq -r '.note // empty' <<<"$line")"
  summary="$(jq -r '.summary // empty' <<<"$line")"
  detail="$(jq -r '.detail // empty' <<<"$line")"
  local title="${note:-$summary}"
  [ -n "$title" ] || title="$(_afx_first_msg "$file")"
  [ -n "$title" ] || title="$tool session ${sid:0:8}"
  local desc="${detail:-$summary}"
  [ -n "$desc" ] || desc="Exported $tool coding-agent session from $dir"

  # generated.by uses OKF's <producer>/<version> actor convention (section
  # 7) -- the coding-agent tool and its own version, since that's what
  # actually produced the conversation this concept doc transcribes.
  local version gen_by gen_at
  if [ "$tool" = grok ]; then
    # chat_history.jsonl records neither the CLI version nor timestamps.
    gen_by="grok/unknown"
  elif [ "$tool" = codex ]; then
    version="$(head -1 "$file" | jq -r '.payload.cli_version // empty' 2>/dev/null)"
    gen_by="codex/${version:-unknown}"
  else
    version="$(jq -r 'select(.version != null) | .version' "$file" 2>/dev/null | head -1)"
    gen_by="claude-code/${version:-unknown}"
  fi
  gen_at="$(jq -r 'select(.timestamp != null) | .timestamp' "$file" 2>/dev/null | tail -1)"
  [ "$tool" = grok ] && gen_at="$(jq -r '.updated_at // empty' "${file%/*}/summary.json" 2>/dev/null)"
  [ -n "$gen_at" ] || gen_at="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

  mkdir -p "$out_dir/sessions" "$out_dir/.afx" || { echo "afx export: couldn't create $out_dir" >&2; return 1; }

  # resource/sources both point at the real transcript file via a file://
  # URI -- honest provenance (this is what the doc was generated from), but
  # it's only resolvable on this machine, unlike OKF's own external-URL
  # examples. afx_* prefixed keys are extension fields (section 4.1
  # explicitly allows producer-defined keys); consumers that don't
  # recognize them are required to ignore them, not reject the doc.
  local resource_uri="file://$file"
  local doc_path="$out_dir/sessions/$sid.md"
  {
    echo "---"
    echo "type: Coding Agent Session"
    echo "title: $(_afx_yaml_str "$title")"
    echo "description: $(_afx_yaml_str "$desc")"
    echo "resource: $(_afx_yaml_str "$resource_uri")"
    printf 'tags: [session, %s]\n' "$tool"
    printf 'generated: { by: %s, at: %s }\n' "$(_afx_yaml_str "$gen_by")" "$(_afx_yaml_str "$gen_at")"
    echo "sources:"
    echo "  - id: transcript"
    echo "    resource: $(_afx_yaml_str "$resource_uri")"
    echo "    title: $(_afx_yaml_str "$tool session transcript")"
    printf 'afx_session_id: %s\n' "$(_afx_yaml_str "$sid")"
    printf 'afx_tool: %s\n' "$(_afx_yaml_str "$tool")"
    printf 'afx_dir: %s\n' "$(_afx_yaml_str "$dir")"
    echo "---"
    echo
    echo "# Transcript"
    echo
    printf '%s\n' "$transcript"
  } > "$doc_path"

  # index.md (section 8) is regenerated from this sidecar on every export
  # rather than parsed back out of existing concept docs' YAML frontmatter
  # -- simpler and idempotent, and the sidecar isn't itself a concept doc
  # (see the afx_export comment above).
  local sidecar="$out_dir/.afx/sessions.json"
  [ -f "$sidecar" ] || echo '{}' > "$sidecar"
  jq --arg sid "$sid" --arg title "$title" --arg desc "$desc" --arg tool "$tool" --arg at "$gen_at" --arg path "sessions/$sid.md" \
    '.[$sid] = {title:$title, description:$desc, tool:$tool, generated_at:$at, path:$path}' \
    "$sidecar" > "$sidecar.tmp" && command mv -f "$sidecar.tmp" "$sidecar"

  {
    echo "---"
    echo 'okf_version: "0.2"'
    echo "---"
    echo
    echo "# Sessions"
    echo
    jq -r '
      to_entries
      | sort_by(.value.generated_at) | reverse
      | .[]
      | "* [" + .value.title + "](" + .value.path + ") - " + .value.description
    ' "$sidecar"
  } > "$out_dir/index.md"

  echo "afx export: wrote $doc_path"
  echo "afx export: updated $out_dir/index.md"
}

# --- afx scp / afx rsync: migrate a project's Claude Code sessions to another --
# --- machine over SSH, instead of via artifax.dev -------------------------------
#
# Same idea as afx cp/mv (copy a project's whole session directory so every
# session for it, not just <hash>, comes along -- see the afx_cp comment for
# why), but the destination is a different machine reached over SSH instead
# of a different local account. Unlike push/pull, this never touches
# artifax.dev at all: no API token, no server-side dedup, no gate-1 secret
# scan (that gate exists because a push leaves your machine for a third
# party's storage -- an scp/rsync to a host you already have SSH access to
# doesn't).
#
# Registration (the .claude.json project entry + a sessions.jsonl row, so
# `claude --resume`/`afx go` work immediately on the far side) can't happen
# from here: it has to run ON the destination, so both commands shell out
# over SSH to the exact same `afx` binary (see ./afx, the 9-line
# non-interactive wrapper) that's required to already be installed and on
# $PATH there -- afx_register_remote below is what that SSH call runs.
#
# A copy, not a verified move, same as afx_cp: the source is left on this
# machine untouched. Verifying byte-for-byte across a network the way
# afx_mv's local `diff -rq` does would need a second round-trip anyway, so
# confirming the far side actually resumes -- then deleting the source -- is
# left to the caller.

# Invoked over SSH by afx scp/afx rsync once the files have landed on the
# destination -- never run this by hand. Mirrors what afx_pull already does
# locally after downloading a bundle.
afx_register_remote () {
  local home="${1:-}" dir="${2:-}" sid="${3:-}" tool="${4:-claude}" reason="${5:-migrated}"
  [ -n "$home" ] && [ -n "$dir" ] && [ -n "$sid" ] \
    || { echo "afx _register-remote: usage: afx _register-remote <home> <dir> <sid> [tool] [reason]" >&2; return 1; }
  _afx_register_claude_project "$home" "$dir"
  _afx_sessions_row_upsert "${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}" "$(date '+%F %H:%M')" \
    "$sid" "$dir" "$home" "$tool" "$reason" ""
  echo "afx _register-remote: registered ${sid:0:12} for $dir under $home"
}

afx_scp () {
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local hash_arg="${1:-}" remote_arg="${2:-}"
  [ -n "$hash_arg" ] && [ -n "$remote_arg" ] \
    || { echo "usage: afx scp <hash> <user@host>[:<dest-home>]  (dest-home: the remote Claude config dir; default: $HOME/.claude on the remote)" >&2; return 1; }
  [ -s "$SESSIONS_FILE" ] || { echo "afx scp: no sessions yet" >&2; return 1; }
  local c; for c in ssh scp jq; do
    command -v "$c" >/dev/null 2>&1 || { echo "afx scp: $c is required" >&2; return 1; }
  done

  local line; line="$(jq -c --arg h "$hash_arg" 'select(.session_id | startswith($h))' "$SESSIONS_FILE" | tail -1)"
  [ -n "$line" ] || { echo "afx scp: no such session: $hash_arg" >&2; return 1; }
  local dir src_home tool sid
  sid="$(jq -r '.session_id' <<<"$line")"
  dir="$(jq -r '.dir' <<<"$line")"
  src_home="$(jq -r '.home' <<<"$line")"
  tool="$(jq -r '.tool // "claude"' <<<"$line")"
  [ "$tool" = claude ] || { echo "afx scp: only Claude Code sessions are supported right now (this is $tool)" >&2; return 1; }
  src_home="${src_home:-$HOME/.claude}"

  local ssh_target="$remote_arg" dest_home=""
  case "$remote_arg" in
    *:*) ssh_target="${remote_arg%%:*}"; dest_home="${remote_arg#*:}" ;;
  esac

  local src_proj_dir
  src_proj_dir="$(_afx_proj_dir "$src_home" "$dir")"
  [ -d "$src_proj_dir" ] || { echo "afx scp: no project directory found: $src_proj_dir" >&2; return 1; }

  echo "afx scp: checking afx is reachable on $ssh_target..."
  local remote_home
  remote_home="$(ssh -o ConnectTimeout=10 "$ssh_target" 'command -v afx >/dev/null 2>&1 && printf %s "$HOME"')" \
    || { echo "afx scp: couldn't confirm afx is installed and on \$PATH on $ssh_target (or the SSH connection itself failed) -- afx scp requires afx already set up on the destination machine" >&2; return 1; }

  # dest-home is the remote Claude config dir, not the remote $HOME: default to
  # $HOME/.claude there (the local path rarely exists remotely) and expand a
  # leading ~, which the remote shell never sees as an unquoted word.
  case "$dest_home" in
    "") dest_home="${remote_home:-$HOME}/.claude" ;;
    "~"|"~/") dest_home="$remote_home/.claude" ;;
    "~/"*) dest_home="$remote_home/${dest_home#"~/"}" ;;
  esac

  # dir is the source machine's absolute project path (e.g. /Users/w1b/Projects/x);
  # registering that same string on a box whose $HOME differs (macOS /Users vs
  # Linux /home) would point Claude Code at a directory that doesn't exist over
  # there, so remap dir's home-dir prefix to the destination's $HOME when they differ.
  local dest_dir="$dir"
  if [ -n "$remote_home" ] && [ "$remote_home" != "$HOME" ]; then
    case "$dir" in
      "$HOME"/*) dest_dir="$remote_home${dir#"$HOME"}" ;;
    esac
  fi
  [ "$dest_dir" = "$dir" ] || echo "afx scp: remote \$HOME is $remote_home (local is $HOME) -- remapping project dir: $dir -> $dest_dir"

  local dest_proj_dir dest_parent
  dest_proj_dir="$(_afx_proj_dir "$dest_home" "$dest_dir")"
  dest_parent="$(dirname "$dest_proj_dir")"

  ssh "$ssh_target" "$(printf 'mkdir -p %q' "$dest_parent")" \
    || { echo "afx scp: couldn't create $dest_parent on $ssh_target" >&2; return 1; }

  local n; n="$(find "$src_proj_dir" -maxdepth 1 -name '*.jsonl' 2>/dev/null | wc -l | tr -d ' ')"
  echo "afx scp: copying $n session(s) for $dir"
  echo "  $src_proj_dir"
  echo "  -> $ssh_target:$dest_proj_dir"
  # target dest_proj_dir itself (not "into" dest_parent/) -- when dest_dir's
  # remapped basename differs from src_proj_dir's, copying "into" a directory
  # would keep the source's basename instead of renaming to match dest_dir.
  scp -pr "$src_proj_dir" "$ssh_target:$dest_proj_dir" || { echo "afx scp: transfer failed" >&2; return 1; }

  echo "afx scp: registering on $ssh_target..."
  local remote_cmd; remote_cmd="$(printf 'afx _register-remote %q %q %q %q %q' \
    "$dest_home" "$dest_dir" "$sid" "$tool" "scp_from_$(hostname 2>/dev/null || echo unknown)")"
  if ! ssh "$ssh_target" "$remote_cmd"; then
    echo "afx scp: transfer succeeded but remote registration failed -- the files are already at $dest_proj_dir on $ssh_target; run this by hand there:" >&2
    echo "  $remote_cmd" >&2
    return 1
  fi

  echo "afx scp: done. resume on $ssh_target with:"
  echo "  ssh -t $ssh_target 'cd $dest_dir && CLAUDE_CONFIG_DIR=$dest_home claude --resume $sid'"
  echo "afx scp: source left untouched at $src_proj_dir"
  echo "afx scp: verify it resumes over there, then delete the source yourself once you're sure:"
  echo "  rm -rf $src_proj_dir"
}

afx_rsync () {
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
  local hash_arg="${1:-}" remote_arg="${2:-}"
  [ -n "$hash_arg" ] && [ -n "$remote_arg" ] \
    || { echo "usage: afx rsync <hash> <user@host>[:<dest-home>]  (dest-home: the remote Claude config dir; default: $HOME/.claude on the remote)" >&2; return 1; }
  [ -s "$SESSIONS_FILE" ] || { echo "afx rsync: no sessions yet" >&2; return 1; }
  local c; for c in ssh rsync jq; do
    command -v "$c" >/dev/null 2>&1 || { echo "afx rsync: $c is required" >&2; return 1; }
  done

  local line; line="$(jq -c --arg h "$hash_arg" 'select(.session_id | startswith($h))' "$SESSIONS_FILE" | tail -1)"
  [ -n "$line" ] || { echo "afx rsync: no such session: $hash_arg" >&2; return 1; }
  local dir src_home tool sid
  sid="$(jq -r '.session_id' <<<"$line")"
  dir="$(jq -r '.dir' <<<"$line")"
  src_home="$(jq -r '.home' <<<"$line")"
  tool="$(jq -r '.tool // "claude"' <<<"$line")"
  [ "$tool" = claude ] || { echo "afx rsync: only Claude Code sessions are supported right now (this is $tool)" >&2; return 1; }
  src_home="${src_home:-$HOME/.claude}"

  local ssh_target="$remote_arg" dest_home=""
  case "$remote_arg" in
    *:*) ssh_target="${remote_arg%%:*}"; dest_home="${remote_arg#*:}" ;;
  esac

  local src_proj_dir
  src_proj_dir="$(_afx_proj_dir "$src_home" "$dir")"
  [ -d "$src_proj_dir" ] || { echo "afx rsync: no project directory found: $src_proj_dir" >&2; return 1; }

  echo "afx rsync: checking afx is reachable on $ssh_target..."
  local remote_home
  remote_home="$(ssh -o ConnectTimeout=10 "$ssh_target" 'command -v afx >/dev/null 2>&1 && printf %s "$HOME"')" \
    || { echo "afx rsync: couldn't confirm afx is installed and on \$PATH on $ssh_target (or the SSH connection itself failed) -- afx rsync requires afx already set up on the destination machine" >&2; return 1; }

  # dest-home is the remote Claude config dir, not the remote $HOME: default to
  # $HOME/.claude there (the local path rarely exists remotely) and expand a
  # leading ~, which the remote shell never sees as an unquoted word.
  case "$dest_home" in
    "") dest_home="${remote_home:-$HOME}/.claude" ;;
    "~"|"~/") dest_home="$remote_home/.claude" ;;
    "~/"*) dest_home="$remote_home/${dest_home#"~/"}" ;;
  esac

  # dir is the source machine's absolute project path (e.g. /Users/w1b/Projects/x);
  # registering that same string on a box whose $HOME differs (macOS /Users vs
  # Linux /home) would point Claude Code at a directory that doesn't exist over
  # there, so remap dir's home-dir prefix to the destination's $HOME when they differ.
  local dest_dir="$dir"
  if [ -n "$remote_home" ] && [ "$remote_home" != "$HOME" ]; then
    case "$dir" in
      "$HOME"/*) dest_dir="$remote_home${dir#"$HOME"}" ;;
    esac
  fi
  [ "$dest_dir" = "$dir" ] || echo "afx rsync: remote \$HOME is $remote_home (local is $HOME) -- remapping project dir: $dir -> $dest_dir"

  local dest_proj_dir
  dest_proj_dir="$(_afx_proj_dir "$dest_home" "$dest_dir")"

  ssh "$ssh_target" "$(printf 'mkdir -p %q' "$dest_proj_dir")" \
    || { echo "afx rsync: couldn't create $dest_proj_dir on $ssh_target" >&2; return 1; }

  local n; n="$(find "$src_proj_dir" -maxdepth 1 -name '*.jsonl' 2>/dev/null | wc -l | tr -d ' ')"
  echo "afx rsync: copying $n session(s) for $dir"
  echo "  $src_proj_dir"
  echo "  -> $ssh_target:$dest_proj_dir"
  # trailing slashes on both sides: sync src's *contents* into dest_proj_dir
  # itself (rather than "into" it as a nested subdir) -- works whether or not
  # dest_dir's remapped basename matches src_proj_dir's, and stays incremental
  # across re-runs since dest_proj_dir doesn't move between them.
  rsync -az "$src_proj_dir/" "$ssh_target:$dest_proj_dir/" || { echo "afx rsync: transfer failed" >&2; return 1; }

  echo "afx rsync: registering on $ssh_target..."
  local remote_cmd; remote_cmd="$(printf 'afx _register-remote %q %q %q %q %q' \
    "$dest_home" "$dest_dir" "$sid" "$tool" "rsync_from_$(hostname 2>/dev/null || echo unknown)")"
  if ! ssh "$ssh_target" "$remote_cmd"; then
    echo "afx rsync: transfer succeeded but remote registration failed -- the files are already at $dest_proj_dir on $ssh_target; run this by hand there:" >&2
    echo "  $remote_cmd" >&2
    return 1
  fi

  echo "afx rsync: done. resume on $ssh_target with:"
  echo "  ssh -t $ssh_target 'cd $dest_dir && CLAUDE_CONFIG_DIR=$dest_home claude --resume $sid'"
  echo "afx rsync: source left untouched at $src_proj_dir"
  echo "afx rsync: verify it resumes over there, then delete the source yourself once you're sure:"
  echo "  rm -rf $src_proj_dir"
}

# --- afx env: a per-machine map of Python environments ------------------------
#
# The same project lives at different paths, and needs a different venv or
# conda env, on every machine you work from -- facts that don't belong in a
# repo's CLAUDE.md. This keeps them in ~/.afx/envs.jsonl (never synced, like
# sessions.jsonl): one JSON object per line,
#   {name, python, activate, repos: [dir...], notes}
# `afx env which` resolves $PWD (or a name/path) to an interpreter by the
# longest matching repo dir; the afx-claude-pretooluse hook uses that to
# stop an agent from running bare `python`/`pip` in a mapped project.

_afx_env_file () {
  printf '%s' "${AFX_ENVS:-$HOME/.afx/envs.jsonl}"
}

# Absolute, physical path of a directory (or of a file's directory). A path
# that doesn't exist yet is just made tilde-free with no trailing slash.
_afx_env_abspath () {
  local p="$1"
  case "$p" in
    "~") p="$HOME" ;;
    "~/"*) p="$HOME/${p#\~/}" ;;
  esac
  if [ -d "$p" ]; then (cd "$p" && pwd -P)
  elif [ -e "$p" ]; then (cd "$(dirname "$p")" && pwd -P)
  else printf '%s\n' "${p%/}"
  fi
}

_afx_env_by_name () {
  local f; f="$(_afx_env_file)"
  [ -s "$f" ] || return 1
  local rec
  rec="$(jq -sc --arg n "$1" 'map(select(.name == $n)) | last // empty' "$f" 2>/dev/null)"
  [ -n "$rec" ] || return 1
  printf '%s\n' "$rec"
}

# Resolve a name, else a path (default $PWD), to a compact JSON record.
# Path matching picks the env whose repo dir is the longest prefix of it.
_afx_env_find () {
  local arg="${1:-$PWD}" f rec p
  f="$(_afx_env_file)"
  [ -s "$f" ] || return 1
  rec="$(_afx_env_by_name "$arg")" || rec=""
  if [ -z "$rec" ]; then
    p="$(_afx_env_abspath "$arg")"
    rec="$(jq -sc --arg p "$p" '
      [ .[] | . as $e | (.repos // [])[]
        | select(. as $r | $p == $r or ($p | startswith($r + "/")))
        | {len: length, e: $e} ]
      | sort_by(.len) | last // empty | .e' "$f" 2>/dev/null)"
  fi
  [ -n "$rec" ] || return 1
  printf '%s\n' "$rec"
}

# Replace (or append) the row for $2's name in the registry; $1 is the file.
_afx_env_upsert () {
  local f="$1" rec="$2" name tmp
  name="$(jq -r '.name' <<<"$rec")"
  mkdir -p "$(dirname "$f")"
  _afx_lock "$f"
  tmp="$f.tmp.$$"
  { [ -s "$f" ] && jq -c --arg n "$name" 'select(.name != $n)' "$f"; printf '%s\n' "$rec"; } > "$tmp" \
    && command mv -f "$tmp" "$f"
  _afx_unlock "$f"
}

_afx_env_add () {
  local usage="usage: afx env add <name> [<python>] [--repo <dir>]... [--activate <cmd>] [--notes <text>]"
  local name="" py="" act="" notes="" repos="" have_act=0 have_notes=0
  while [ $# -gt 0 ]; do
    case "$1" in
      --repo) [ $# -ge 2 ] || { echo "afx env: $usage" >&2; return 1; }
              repos="$repos$(_afx_env_abspath "$2")"$'\n'; shift 2 ;;
      --activate) [ $# -ge 2 ] || { echo "afx env: $usage" >&2; return 1; }
                  act="$2"; have_act=1; shift 2 ;;
      --notes) [ $# -ge 2 ] || { echo "afx env: $usage" >&2; return 1; }
               notes="$2"; have_notes=1; shift 2 ;;
      -*) echo "afx env add: unknown option: $1" >&2; return 1 ;;
      *) if [ -z "$name" ]; then name="$1"
         elif [ -z "$py" ]; then py="$1"
         else echo "afx env: $usage" >&2; return 1
         fi
         shift ;;
    esac
  done
  [ -n "$name" ] || { echo "afx env: $usage" >&2; return 1; }
  local old; old="$(_afx_env_by_name "$name")" || old=""
  if [ -z "$py" ]; then
    [ -n "$old" ] || { echo "afx env: $usage" >&2; return 1; }
    py="$(jq -r '.python' <<<"$old")"
  else
    # Not resolved with readlink: a venv's python is a symlink to the base
    # interpreter, and following it would leave the venv.
    case "$py" in
      "~/"*) py="$HOME/${py#\~/}" ;;
      /*) ;;
      *) py="$PWD/$py" ;;
    esac
  fi
  [ -x "$py" ] || { echo "afx env add: not an executable file: $py" >&2; return 1; }
  local rec
  rec="$(jq -nc --arg name "$name" --arg py "$py" --arg act "$act" --arg notes "$notes" \
    --arg repos "$repos" --argjson old "${old:-null}" \
    --argjson ha "$have_act" --argjson hn "$have_notes" '
    ($old // {}) as $o
    | { name: $name, python: $py,
        activate: (if $ha == 1 then (if $act == "" then null else $act end) else ($o.activate // null) end),
        repos: ((($o.repos // []) + ($repos | split("\n") | map(select(length > 0)))) | unique),
        notes: (if $hn == 1 then (if $notes == "" then null else $notes end) else ($o.notes // null) end) }')" \
    || return 1
  _afx_env_upsert "$(_afx_env_file)" "$rec"
  echo "afx env: $name -> $py"
}

_afx_env_rm () {
  local name="${1:-}" f
  [ -n "$name" ] || { echo "usage: afx env rm <name>" >&2; return 1; }
  f="$(_afx_env_file)"
  _afx_env_by_name "$name" >/dev/null || { echo "afx env rm: no such env: $name" >&2; return 1; }
  local tmp="$f.tmp.$$"
  _afx_lock "$f"
  jq -c --arg n "$name" 'select(.name != $n)' "$f" > "$tmp" && command mv -f "$tmp" "$f"
  _afx_unlock "$f"
  echo "afx env: removed $name"
}

_afx_env_list () {
  local f; f="$(_afx_env_file)"
  if [ "${1:-}" = "--json" ]; then
    [ -s "$f" ] && cat "$f"
    return 0
  fi
  [ -s "$f" ] || { echo "afx env: no environments registered (try: afx env discover)" >&2; return 0; }
  local name py repos
  while IFS=$'\t' read -r name py repos; do
    [ -x "$py" ] || py="$py (missing)"
    printf '%-20s %s%s\n' "$name" "$py" "${repos:+  [$repos]}"
  done < <(jq -r '[.name, .python, ((.repos // []) | join(", "))] | @tsv' "$f")
}

_afx_env_which () {
  local mode=python arg=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --activate) mode=activate; shift ;;
      --json) mode=json; shift ;;
      --dir) mode=dir; shift ;;
      -*) echo "afx env which: unknown option: $1" >&2; return 1 ;;
      *) arg="$1"; shift ;;
    esac
  done
  local rec; rec="$(_afx_env_find "$arg")" \
    || { echo "afx env which: no environment mapped for ${arg:-$PWD}" >&2; return 1; }
  case "$mode" in
    json) printf '%s\n' "$rec" ;;
    activate) jq -r '.activate // empty' <<<"$rec" ;;
    dir) jq -r '.python | sub("/bin/[^/]*$"; "")' <<<"$rec" ;;
    *) jq -r '.python' <<<"$rec" ;;
  esac
}

# Find virtualenvs (pyvenv.cfg) and conda envs (conda-meta) under the given
# roots (default $HOME) and print them as registrable candidates; --write
# registers them; --prune also drops registered envs whose interpreter is gone
# (listed only, unless --write). A project-local .venv/venv is named after its project and
# mapped to the project dir; any other env is named after its own dir.
_afx_env_discover () {
  local write=0 prune=0 roots="" hit envdir base parent name repo py seen=""
  while [ $# -gt 0 ]; do
    case "$1" in
      --write) write=1; shift ;;
      --prune) prune=1; shift ;;
      -*) echo "afx env discover: unknown option: $1" >&2; return 1 ;;
      *) roots="$roots$1"$'\n'; shift ;;
    esac
  done
  [ -n "$roots" ] || roots="$HOME"$'\n'
  if [ "$prune" -eq 1 ]; then
    local f pname ppy
    f="$(_afx_env_file)"
    if [ -s "$f" ]; then
      while IFS=$'\t' read -r pname ppy; do
        [ -x "$ppy" ] && continue
        if [ "$write" -eq 1 ]; then _afx_env_rm "$pname" >/dev/null && echo "afx env discover: pruned $pname ($ppy is missing)"
        else echo "afx env discover: would prune $pname ($ppy is missing)"
        fi
      done < <(jq -r '[.name, .python] | @tsv' "$f")
    fi
  fi
  local found
  found="$(
    while IFS= read -r r; do
      [ -n "$r" ] || continue
      find -H "$r" -maxdepth 6 \( -name .git -o -name node_modules -o -name .cache -o -name site-packages \
        -o -name .nvm -o -name .npm -o -name snap -o -name Trash \) -prune \
        -o \( -name pyvenv.cfg -o -name conda-meta \) -print 2>/dev/null
    done <<<"$roots" | sort -u
  )"
  if [ -z "$found" ]; then
    echo "afx env discover: nothing found under: $(printf '%s' "$roots" | paste -sd' ' -)" >&2
    echo "  envs may live on a project or scratch filesystem; pass roots, e.g. afx env discover /lustre/orion/<proj>/<user>" >&2
    return 0
  fi
  while IFS= read -r hit; do
    envdir="$(dirname "$hit")"
    py="$envdir/bin/python"
    if [ ! -x "$py" ]; then
      if [ -L "$py" ]; then echo "afx env discover: skipped $envdir (bin/python is a broken link to $(readlink "$py"); base interpreter not installed or module not loaded)" >&2
      else echo "afx env discover: skipped $envdir (no executable bin/python)" >&2
      fi
      continue
    fi
    base="$(basename "$envdir")"
    repo=""
    case "$base" in
      .venv|venv|env|.env) parent="$(dirname "$envdir")"; name="$(basename "$parent")"; repo="$parent" ;;
      *) name="$base" ;;
    esac
    case "$seen" in *$'\n'"$name"$'\n'*) name="$name-2" ;; esac
    seen="$seen"$'\n'"$name"$'\n'
    if [ "$write" -eq 1 ]; then
      if jq -e --arg p "$py" 'select(.python == $p)' "$(_afx_env_file)" >/dev/null 2>&1; then
        echo "afx env discover: already registered: $py"
        continue
      fi
      if [ -n "$repo" ]; then _afx_env_add "$name" "$py" --repo "$repo"
      else _afx_env_add "$name" "$py"
      fi
    else
      printf '%-20s %s%s\n' "$name" "$py" "${repo:+  [$repo]}"
    fi
  done <<<"$found"
  [ "$write" -eq 1 ] || echo "(run with --write to register these)" >&2
}

afx_env () {
  local sub="${1:-}"
  [ $# -gt 0 ] && shift
  case "$sub" in
    add) _afx_env_add "$@" ;;
    rm) _afx_env_rm "$@" ;;
    list|ls|"") _afx_env_list "$@" ;;
    which) _afx_env_which "$@" ;;
    discover) _afx_env_discover "$@" ;;
    *) echo "afx env: unknown subcommand: $sub (add, rm, list, which, discover)" >&2; return 1 ;;
  esac
}

# ==================== campaigns ====================
#
# A campaign is a long-running line of work (a science campaign, a paper,
# a tool) that many sessions, across days and machines, contribute to.
# Two files, both under ~/.afx:
#
#   campaigns.json ($AFX_CAMPAIGNS): the registry, one object keyed by
#     campaign name: {"<name>": {"title": "...", "dirs": ["~/x", ...]}}.
#     A session run from one of a campaign's dirs (or anywhere under one)
#     belongs to it; the longest matching dir wins across campaigns.
#   meta.jsonl ($AFX_META): one row per session, kept apart from
#     sessions.jsonl on purpose -- every hook and command that rewrites a
#     sessions.jsonl row spells out its fields, so a field added there
#     would be silently dropped by the next rewrite. Fields:
#       {session_id, host, campaign, campaign_guess, title, state, next,
#        updated}
#     campaign is only ever set by `afx tag` ("none" hides the session
#     from `afx brief`); campaign_guess/title/state/next come from
#     _afx_classify's LLM pass, run by the Claude SessionEnd hook's async
#     job and by `afx campaign classify` for older sessions. state is
#     done | in-progress | waiting | blocked; next is the session's open
#     to-dos as it left them, each {do, by} where by is "agent" (a coding
#     agent can finish and check it alone) or "human" (needs a decision,
#     approval, a person or access); rows from before by existed hold
#     plain strings, which brief shows untagged. title is a short headline brief shows in
#     place of the first-prompt summary.
#
# A session's campaign is, in order: its `afx tag`, its dir's campaign,
# the LLM's guess, else "unfiled". Resolved at read time, never stored,
# so editing the registry regroups every past session at once.

_afx_campaigns_file () { printf '%s' "${AFX_CAMPAIGNS:-$HOME/.afx/campaigns.json}"; }
_afx_meta_file () { printf '%s' "${AFX_META:-$HOME/.afx/meta.jsonl}"; }
_afx_host () { printf '%s' "${AFX_HOST:-$(hostname -s 2>/dev/null || hostname)}"; }

_afx_campaigns_json () {
  local f; f="$(_afx_campaigns_file)"
  if [ -s "$f" ]; then jq -c '.' "$f"; else echo '{}'; fi
}

_afx_days_ago () {
  # $1 days before now, in sessions.jsonl's own "YYYY-MM-DD HH:MM" format
  # (which sorts as a plain string).
  date -d "-$1 days" '+%F %H:%M' 2>/dev/null || date -v-"$1"d '+%F %H:%M'
}

# Resolves a HASH prefix to a full session id (newest matching row);
# with no hash, falls back to the current session inside one.
_afx_resolve_sid () {
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}" sid
  if [ -z "$1" ]; then
    _afx_in_grok && { printf '%s' "$GROK_SESSION_ID"; return 0; }
    [ -n "${CLAUDE_CODE_SESSION_ID:-}" ] || return 1
    printf '%s' "$CLAUDE_CODE_SESSION_ID"
    return 0
  fi
  [ -s "$SESSIONS_FILE" ] || return 1
  sid="$(jq -r --arg h "$1" 'select(.session_id | startswith($h)) | .session_id' "$SESSIONS_FILE" | tail -1)"
  [ -n "$sid" ] || return 1
  printf '%s' "$sid"
}

# $1 session id, $2 a JSON object merged into that session's meta row
# (created if missing). Fills in host the first time a row is written.
_afx_meta_upsert () {
  local f; f="$(_afx_meta_file)"
  _afx_lock "$f"
  {
    [ -f "$f" ] && jq -c --arg s "$1" 'select(.session_id != $s)' "$f"
    { [ -f "$f" ] && jq -c --arg s "$1" 'select(.session_id == $s)' "$f" | tail -1; } \
      | jq -sc --arg s "$1" --argjson p "$2" --arg host "$(_afx_host)" --arg now "$(date '+%F %H:%M')" \
          '((.[0] // {session_id: $s}) + $p) | .host //= $host | .updated = $now'
  } > "$f.tmp" && command mv -f "$f.tmp" "$f"
  _afx_unlock "$f"
}

# $1 session id, $2 text describing the session (a transcript tail, or a
# stored summary/detail). Asks an LLM ($AFX_CLASSIFY_CMD, a shell command
# reading the prompt on stdin; default `claude -p` on $AFX_SUMMARY_MODEL)
# for its campaign, state and open to-dos, and stores them in meta.jsonl.
# Prints "<campaign or -> <state>" on success; returns 1, storing
# nothing, if the call fails or its reply doesn't parse.
_afx_classify () {
  local sid="$1" text="$2" camps menu prompt out json
  camps="$(_afx_campaigns_json)"
  menu="$(jq -r 'to_entries[] | "- \(.key): \(.value.title // "") (dirs: \((.value.dirs // []) | join(", ")))"' <<<"$camps")"
  prompt="You are filing one coding-agent work session for a researcher who works on a few long-running campaigns across several machines.

Campaigns (name: title, directories):
${menu:-(none registered yet)}

Session:
$text

Reply with only a JSON object, no prose, no code fence:
{\"title\": \"<what this session worked on, at most 10 words>\", \"campaign\": \"<one campaign name from the list, or null if none clearly fits>\", \"state\": \"done\" or \"in-progress\" or \"waiting\" or \"blocked\", \"next\": [{\"do\": \"...\", \"by\": \"agent\" or \"human\"}]}
state: \"done\" if the work wrapped up with nothing left to do; \"waiting\" if something long-running (a job, a training run, a build, someone's review) has to finish first; \"blocked\" if it needs something from another person or system before it can continue; otherwise \"in-progress\".
next: 0 to 3 short, concrete, imperative to-dos still open as the session left things, each under 15 words; [] if done.
by: \"agent\" only if a coding agent on this machine could finish the step alone (run commands or tests, edit code or config, read files or logs, rebuild) and the result is easy to check (a test passes, a file exists, a number); \"human\" if it needs a decision or judgment call, an approval, contacting someone, credentials or access the agent lacks, physical action, or carefully reading long output. When unsure, \"human\"."
  local scratch="${TMPDIR:-/tmp}/afx-summary/tmp"
  mkdir -p "$scratch" 2>/dev/null || scratch="${TMPDIR:-/tmp}"
  out="$(cd "$scratch" && printf '%s\n' "$prompt" \
    | AFX_IN_HOOK=1 timeout "${AFX_CLASSIFY_TIMEOUT:-60}" \
        sh -c "${AFX_CLASSIFY_CMD:-claude -p --model ${AFX_SUMMARY_MODEL:-haiku}}" 2>/dev/null)"
  # Models wrap JSON in a code fence or a sentence often enough that
  # parsing has to tolerate both: keep only the outermost {...}.
  out="$(printf '%s' "$out" | tr '\n' ' ' | sed 's/^[^{]*//; s/[^}]*$//')"
  json="$(jq -c --argjson c "$camps" '
    select(type == "object")
    | {title: (if (.title | type) == "string" then (.title | gsub("\\s+"; " ") | .[0:100]) else null end),
       state: (if (.state | IN("done", "in-progress", "waiting", "blocked")) then .state else "in-progress" end),
       next: ([.next[]?
               | if type == "string" then {do: ., by: null}
                 elif type == "object" and (.do | type) == "string" then {do, by}
                 else empty end
               | .do |= (gsub("\\s+"; " ") | .[0:160])
               | .by |= (if IN("agent", "human") then . else "human" end)] | .[0:3]),
       campaign_guess: (.campaign as $k | if ($k | type) == "string" and ($c | has($k)) then $k else null end)}
  ' <<<"$out" 2>/dev/null)"
  [ -n "$json" ] || return 1
  _afx_meta_upsert "$sid" "$json"
  jq -r '"\(.campaign_guess // "-") \(.state)"' <<<"$json"
}

afx_campaign () {
  _afx_migrate
  local sub="${1:-}"
  [ $# -gt 0 ] && shift
  case "$sub" in
    add) _afx_campaign_add "$@" ;;
    rm) _afx_campaign_rm "$@" ;;
    list|ls|"") _afx_campaign_list "$@" ;;
    edit) _afx_campaign_edit "$@" ;;
    classify) _afx_campaign_classify "$@" ;;
    *) echo "afx campaign: unknown subcommand: $sub (add, rm, list, edit, classify)" >&2; return 1 ;;
  esac
}

# afx campaign add <name> [title...] [--dir <dir>]...
# Re-adding an existing name updates its title (when given) and appends
# any new dirs.
_afx_campaign_add () {
  local name="" title="" dirs=() d
  while [ $# -gt 0 ]; do
    case "$1" in
      --dir) [ -n "${2:-}" ] || { echo "afx campaign add: --dir needs a directory" >&2; return 1; }
             d="$2"
             case "$d" in "~"|"~/"*|/*) ;; *) d="$(cd "$d" 2>/dev/null && pwd -P)" || { echo "afx campaign add: no such directory: $2" >&2; return 1; } ;; esac
             case "$d" in "$HOME") d="~" ;; "$HOME"/*) d="~${d#"$HOME"}" ;; esac
             dirs+=("${d%/}"); shift 2 ;;
      -*) echo "afx campaign add: unknown option $1" >&2; return 1 ;;
      *) if [ -z "$name" ]; then name="$1"; else title="${title:+$title }$1"; fi; shift ;;
    esac
  done
  case "$name" in
    ''|none|unfiled|-*|*[!A-Za-z0-9._-]*)
      echo "usage: afx campaign add <name> [title...] [--dir <dir>]...  (name: letters, digits, . _ -; not none/unfiled)" >&2; return 1 ;;
  esac
  local f; f="$(_afx_campaigns_file)"
  local new
  new="$(_afx_campaigns_json | jq -c --arg n "$name" --arg t "$title" --args '
    .[$n] = ((.[$n] // {}) as $o
             | $o + {title: (if $t == "" then ($o.title // $n) else $t end),
                     dirs: ((($o.dirs // []) + $ARGS.positional) | unique)})
  ' "${dirs[@]}")" || return 1
  printf '%s\n' "$new" | jq '.' > "$f.tmp" && command mv -f "$f.tmp" "$f"
  jq -r --arg n "$name" '"\($n): \(.[$n].title)  [\(.[$n].dirs | join(", "))]"' <<<"$new"
}

_afx_campaign_rm () {
  [ -n "${1:-}" ] || { echo "usage: afx campaign rm <name>" >&2; return 1; }
  local f; f="$(_afx_campaigns_file)"
  [ "$(_afx_campaigns_json | jq --arg n "$1" 'has($n)')" = true ] || { echo "afx campaign rm: no such campaign: $1" >&2; return 1; }
  _afx_campaigns_json | jq --arg n "$1" 'del(.[$n])' > "$f.tmp" && command mv -f "$f.tmp" "$f"
  echo "removed campaign $1 (sessions tagged to it keep their tag; \`afx tag <hash> -\` clears one)"
}

_afx_campaign_edit () {
  local f; f="$(_afx_campaigns_file)"
  [ -s "$f" ] || echo '{}' > "$f"
  "${VISUAL:-${EDITOR:-vi}}" "$f" || return 1
  jq -e 'type == "object"' "$f" >/dev/null 2>&1 || { echo "afx campaign edit: $f is no longer a JSON object -- fix it before the next afx brief" >&2; return 1; }
}

# The jq definitions afx brief and afx campaign list share for resolving
# each session's campaign. Expects $home, $hide, $camps and $meta (an
# array of meta rows) to be bound. Scratch-dir sessions (the same ones
# afx list hides by default) are dropped unless tagged or inside a
# registered campaign dir.
_afx_campaign_jq_defs () {
  cat <<'JQ'
def expand: if . == "~" then $home elif startswith("~/") then $home + .[1:] else . end;
def under($p): . == $p or startswith($p + "/");
def dircamp: . as $d
  | [$camps | to_entries[] | .key as $k | (.value.dirs // [])[] | expand | rtrimstr("/")
     | . as $p | select($d | under($p)) | {k: $k, n: ($p | length)}] | max_by(.n) | .k;
def hidden: ($hide | split(":") | map(select(length > 0) | rtrimstr("/"))) as $t
  | (.dir | split("/") | last) == "tmp" or .summary == "Session transcript:"
    or (.dir as $d | $t | any(. as $p | $d | under($p)));
def resolved: ($meta | map({key: .session_id, value: .}) | from_entries) as $M
  | map(($M[.session_id] // {}) as $m | (.dir | dircamp) as $dc
        | . + {m: $m, dc: $dc, camp: ($m.campaign // $dc // $m.campaign_guess // "unfiled")})
  | map(select(.camp != "none" and (.m.campaign != null or .dc != null or (hidden | not))));
JQ
}

_afx_campaign_list () {
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}" meta
  meta="$(_afx_meta_file)"
  local camps; camps="$(_afx_campaigns_json)"
  [ "$camps" != '{}' ] || { echo "no campaigns yet: afx campaign add <name> [title...] --dir <dir>" >&2; return 1; }
  jq -rn --argjson camps "$camps" --arg home "$HOME" \
     --arg hide "${AFX_HIDE_DIRS:-}:${TMPDIR:-}:/tmp:/var/tmp:/private/tmp:/dev/shm" \
     --slurpfile s <([ -f "$SESSIONS_FILE" ] && cat "$SESSIONS_FILE") \
     --slurpfile meta <([ -f "$meta" ] && cat "$meta") \
     "$(_afx_campaign_jq_defs)"'
    ($s | resolved | group_by(.camp) | map({key: .[0].camp, value: .}) | from_entries) as $g
    | $camps | to_entries[]
    | ($g[.key] // []) as $rows
    | "\(.key)\t\(.value.title // "")\t\($rows | length) sessions\t\(if ($rows | length) > 0 then "last " + ($rows | map(.date) | max) else "-" end)\t\((.value.dirs // []) | join(", "))"
  ' | column -t -s $'\t'
}

# afx campaign classify [-n N] [--days D] [--redo] [--dry-run]
# Backfills meta.jsonl for sessions that ended before the SessionEnd hook
# classified anything (or with --redo, every session in range), from each
# row's stored summary/detail -- the transcript itself isn't re-read.
_afx_campaign_classify () {
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}" meta
  meta="$(_afx_meta_file)"
  local days=60 limit=500 redo=0 dry=0 jobs="${AFX_CLASSIFY_JOBS:-4}"
  while [ $# -gt 0 ]; do
    case "$1" in
      -n) limit="${2:-}"; shift 2 ;;
      --days) days="${2:-}"; shift 2 ;;
      --redo) redo=1; shift ;;
      --dry-run) dry=1; shift ;;
      *) echo "usage: afx campaign classify [-n N] [--days D] [--redo] [--dry-run]" >&2; return 1 ;;
    esac
  done
  case "$limit$days" in *[!0-9]*|'') echo "afx campaign classify: -n and --days take numbers" >&2; return 1 ;; esac
  [ -s "$SESSIONS_FILE" ] || { echo "afx campaign classify: no sessions yet" >&2; return 1; }
  local hash_len; hash_len="$(jq -r '.session_id' "$SESSIONS_FILE" | _afx_hash_len)"
  local todo
  todo="$(jq -c -n --argjson camps "$(_afx_campaigns_json)" --arg home "$HOME" --arg since "$(_afx_days_ago "$days")" \
     --arg hide "${AFX_HIDE_DIRS:-}:${TMPDIR:-}:/tmp:/var/tmp:/private/tmp:/dev/shm" \
     --argjson redo "$redo" --argjson limit "$limit" \
     --slurpfile s "$SESSIONS_FILE" --slurpfile meta <([ -f "$meta" ] && cat "$meta") \
     "$(_afx_campaign_jq_defs)"'
    $s | resolved
    | map(select(.date >= $since and ($redo == 1 or .m.state == null)))
    | sort_by(.date) | reverse | .[0:$limit][]
    | {session_id, text: "directory: \(.dir)\ndate: \(.date)\nsummary: \(.note // .summary // "")\nrecap: \(.detail // "(none)")"}')"
  local count=0
  [ -n "$todo" ] && count="$(printf '%s\n' "$todo" | wc -l | tr -d ' ')"
  if [ "$dry" = 1 ] || [ "$count" = 0 ]; then
    echo "$count session(s) to classify (last $days days$([ "$redo" = 1 ] && echo ', including already-classified'))"
    return 0
  fi
  echo "classifying $count session(s), $jobs at a time..." >&2
  # A subshell, so the background jobs below don't print job-control
  # notices in an interactive shell.
  (
    local i=0 line sid text res
    while IFS= read -r line; do
      sid="$(jq -r '.session_id' <<<"$line")"
      text="$(jq -r '.text' <<<"$line")"
      {
        if res="$(_afx_classify "$sid" "$text")"; then
          printf '%s  %s\n' "${sid:0:$hash_len}" "$res"
        else
          printf '%s  (failed)\n' "${sid:0:$hash_len}" >&2
        fi
      } &
      i=$((i + 1))
      [ $((i % jobs)) -eq 0 ] && wait
    done <<<"$todo"
    wait
  )
}

# afx tag [hash] <campaign|none|->
# Files a session under a campaign, overriding both its dir and the LLM's
# guess. "none" keeps it out of afx brief altogether; "-" clears the tag.
# Inside a session, a bare `afx tag <campaign>` tags that session.
afx_tag () {
  _afx_migrate
  local hash="" camp sid
  case $# in
    1) camp="$1" ;;
    2) hash="$1"; camp="$2" ;;
    *) echo "usage: afx tag [hash] <campaign|none|->" >&2; return 1 ;;
  esac
  sid="$(_afx_resolve_sid "$hash")" || { echo "afx tag: no such session: ${hash:-(not inside a session; pass a hash)}" >&2; return 1; }
  case "$camp" in
    -) _afx_meta_upsert "$sid" '{"campaign": null}'; echo "untagged ${sid:0:8}" ;;
    none) _afx_meta_upsert "$sid" '{"campaign": "none"}'; echo "${sid:0:8} hidden from afx brief" ;;
    *) [ "$(_afx_campaigns_json | jq --arg n "$camp" 'has($n)')" = true ] \
         || { echo "afx tag: no such campaign: $camp (afx campaign list; afx campaign add $camp ...)" >&2; return 1; }
       _afx_meta_upsert "$sid" "$(jq -nc --arg c "$camp" '{campaign: $c}')"
       echo "tagged ${sid:0:8} → $camp" ;;
  esac
}

# afx close [hash...]
# Marks sessions done and drops their open to-dos, so afx brief stops
# listing them. Resuming one and ending it again re-classifies it.
afx_close () {
  _afx_migrate
  local h sid rc=0
  [ $# -gt 0 ] || set -- ""
  for h in "$@"; do
    if sid="$(_afx_resolve_sid "$h")"; then
      _afx_meta_upsert "$sid" '{"state": "done", "next": []}'
      echo "closed ${sid:0:8}"
    else
      echo "afx close: no such session: ${h:-(not inside a session; pass a hash)}" >&2; rc=1
    fi
  done
  return "$rc"
}

# afx brief [-d DAYS] [-n N] [-c CAMPAIGN] [-a] [--for agent|human]
# Where every campaign stands: the sessions touched in the last DAYS days
# (default 14) that are still open, newest first, with each one's open
# to-dos and the HASH `afx go` resumes; campaigns with nothing in that
# window are listed as quiet. -n caps sessions per campaign (default 4),
# -c shows one campaign only, -a includes sessions marked done. --for
# keeps only to-dos tagged for an agent or for you (and the sessions that
# have one); untagged to-dos from older rows are left out of both until
# `afx campaign classify --redo` tags them.
afx_brief () {
  _afx_migrate
  local SESSIONS_FILE="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}" meta
  meta="$(_afx_meta_file)"
  local days=14 per=4 only="" show_done=0 for=""
  while [ $# -gt 0 ]; do
    case "$1" in
      -d|--days) days="${2:-}"; shift 2 ;;
      -n) per="${2:-}"; shift 2 ;;
      -c|--campaign) only="${2:-}"; shift 2 ;;
      -a|--all) show_done=1; shift ;;
      --for) for="${2:-}"; shift 2 ;;
      --for=*) for="${1#--for=}"; shift ;;
      --agent) for=agent; shift ;;
      --human) for=human; shift ;;
      *) echo "usage: afx brief [-d DAYS] [-n N] [-c CAMPAIGN] [-a] [--for agent|human]" >&2; return 1 ;;
    esac
  done
  case "$for" in ''|agent|human) ;; *) echo "afx brief: --for takes agent or human" >&2; return 1 ;; esac
  case "$days$per" in *[!0-9]*|'') echo "afx brief: -d and -n take numbers" >&2; return 1 ;; esac
  [ -s "$SESSIONS_FILE" ] || { echo "afx brief: no sessions yet; install the SessionEnd hook: make install-claude-hook" >&2; return 1; }
  local c_hash="" c_mark="" c_dim="" c_warn="" c_reset="" c_invert=""
  _afx_colors
  local hash_len; hash_len="$(jq -r '.session_id' "$SESSIONS_FILE" | _afx_hash_len)"
  jq -rn --argjson camps "$(_afx_campaigns_json)" --arg home "$HOME" \
     --arg hide "${AFX_HIDE_DIRS:-}:${TMPDIR:-}:/tmp:/var/tmp:/private/tmp:/dev/shm" \
     --arg since "$(_afx_days_ago "$days")" --arg now "$(date '+%F %H:%M')" --argjson days "$days" \
     --argjson per "$per" --arg only "$only" --argjson show_done "$show_done" --arg for "$for" \
     --argjson n "$hash_len" --arg host "$(_afx_host)" \
     --arg ch "$c_hash" --arg cm "$c_mark" --arg cd "$c_dim" --arg cw "$c_warn" --arg cr "$c_reset" \
     --slurpfile s "$SESSIONS_FILE" --slurpfile meta <([ -f "$meta" ] && cat "$meta") \
     "$(_afx_campaign_jq_defs)"'
    def epoch: try (strptime("%Y-%m-%d %H:%M") | mktime) catch null;
    def rel: epoch as $e | ($now | epoch) as $now_e | if $e == null then "?" else (($now_e - $e) / 60 | floor) as $m
      | if $m < 60 then "\($m)m" elif $m < 1440 then "\($m / 60 | floor)h" else "\($m / 1440 | floor)d" end end;
    def pad($w): tostring | . + ([range(0; $w - length)] | map(" ") | join(""));
    def trunc($w): gsub("\\s+"; " ") | if length > $w then .[0:$w - 3] + "..." else . end;
    def steps: (.m.next // []) | map(if type == "string" then {do: ., by: null} else . end)
      | if $for == "" then . else map(select(.by == $for)) end;
    def isopen: (.m.state // "") != "done";
    def keep: $for == "" or (steps | length) > 0;
    def state: (.m.state // "?") | if . == "in-progress" then "active" else . end;
    def scolor: if . == "blocked" then $cw elif . == "waiting" then $cm elif . == "done" or . == "?" then $cd else "" end;
    def dirname: .dir | if . == $home then "~" else split("/") | last end;
    def row: state as $st
      | "  \($st | scolor)\($st | pad(7))\($cr)  \($ch)\(.session_id[0:$n])\($cr)  \(.date | rel | pad(4))  \(dirname | trunc(22) | pad(22))  \(.note // .m.title // .summary // "-" | trunc(56))"
        + (if (.m.host // $host) != $host then "  \($cd)@\(.m.host)\($cr)" else "" end),
        (steps[] | "      → \(if .by == null then "" else "\($cd)\(if .by == "human" then "you" else "agent" end):\($cr) " end)\(.do)");
    ($s | resolved) as $all
    | ($all | group_by(.camp) | map({camp: .[0].camp, rows: (sort_by(.date) | reverse)})
       | map(. + {last: .rows[0].date, win: [.rows[] | select(.date >= $since)]})
       | map(select($only == "" or .camp == $only))) as $groups
    | ($groups | map(select(.camp != "unfiled" and (.win | length) > 0)) | sort_by(.last) | reverse) as $active
    | ([$groups[] | select(.camp == "unfiled") | .win[]]) as $unfiled
    | "\($cd)afx brief: last \($days) days on \($host) (\($all | map(select(.date >= $since)) | length) sessions)\($cr)",
      ( $active[]
        | (.win | map(select(isopen))) as $open
        | (.win | map(select(isopen | not))) as $closed
        | (if $show_done == 1 then .win else $open end | map(select(keep))) as $shown
        | "",
          "\($cm)\(.camp)\($cr)  \($camps[.camp].title // "")  \($cd)last \(.last | rel) · \($open | length) open, \($closed | length) done\($cr)",
          ($shown[0:$per][] | row),
          (if ($shown | length) > $per then "  \($cd)+\(($shown | length) - $per) more (afx brief -c \(.camp) -n 99)\($cr)" else empty end) ),
      ( [$groups[] | select(.camp != "unfiled" and (.win | length) == 0)] as $q
        | ($camps | keys | map(select(. as $k | ($only == "" or $k == $only) and ($groups | map(.camp) | index($k) | not)))) as $never
        | if ($q | length) + ($never | length) > 0 then
            "", "\($cd)quiet: \(([$q[] | "\(.camp) (\(.last | rel))"] + [$never[] | "\(.) (no sessions)"]) | join(", "))\($cr)"
          else empty end ),
      ( if ($unfiled | length) > 0 then
          "",
          "\($cm)unfiled\($cr)  \($cd)\($unfiled | length) sessions; afx tag <hash> <campaign>, or afx campaign add <name> --dir <dir>\($cr)",
          ($unfiled | map(.dir | if startswith($home) then "~" + .[($home | length):] else . end)
           | group_by(.) | map({d: .[0], c: length}) | sort_by(-.c) | .[0:5]
           | "  \($cd)top dirs: \(map("\(.d) (\(.c))") | join(", "))\($cr)"),
          ($unfiled | map(select(isopen and keep))[0:$per][] | row)
        else empty end ),
      ( ($all | map(select(.date >= $since and .m.state == null)) | length) as $u
        | if $u > 0 then "", "\($cd)\($u) session(s) in range not classified yet (no state/next): afx campaign classify\($cr)" else empty end )
  ' | _afx_page
}

afx_help () {
  cat <<'EOF'
afx — a CLI for coding-agent sessions (Claude Code, Codex, Gemini CLI, Antigravity, and Grok), and the
client for artifax.dev.

  afx star [hash] [note...]   star/un-star the current (or given) session
  afx go [hash]                cd to its dir and resume the session
  afx list [opts] [pattern]    list every session (see afx list --help)
  afx status                   is this session/dir starred?
  afx rm [-D] <hash>            permanently delete a session's row (-D also deletes the transcript file)
  afx find [-n N] [-r] <pat>   search transcripts for a real user prompt
  afx jobs [-n N] [-r] [pat]   list background jobs started from a session
  afx push [hash] [opts]       push a session to artifax.dev
  afx pull <project-id-or-hash> [opts]  pull a session back down from artifax.dev
  afx cp <hash> <dest-home>    copy a project's sessions to another local account
  afx mv <hash> <dest-home>    move (verified copy + delete source) a project's sessions
  afx port <hash> --to <tool>  hand a session off to the other tool (claude, codex, grok)
  afx scp <hash> <user@host>[:home]    migrate a project's sessions to another machine over scp
  afx rsync <hash> <user@host>[:home]  same, over rsync (incremental/resumable transfer)
  afx env <add|rm|list|which|discover>  per-machine map of Python environments (see README)
  afx brief [-d DAYS] [-c NAME] [-a]   where each campaign stands: open sessions, to-dos, hashes
            [--for agent|human]          only to-dos an agent can finish alone, or ones that need you
  afx campaign <add|rm|list|edit|classify>  register campaigns (name, title, dirs); backfill state
  afx tag [hash] <campaign|none|->      file a session under a campaign (none hides it, - clears)
  afx close [hash...]                   mark sessions done so afx brief stops listing them
  afx export <hash> [--format okf] [--out <dir>]  write a session to an Open Knowledge Format bundle (default --out: ~/.afx/okf)

Every session's HASH (from `afx list`) is a shortcut for star/go/rm/push/cp/mv/port/scp/rsync/export.
Run `source afx.sh` from .bashrc/.zshrc for `afx go` to actually cd your
shell; see the README for full details and every option.
EOF
}

# afx: single dispatcher for every subcommand above.
afx () {
  local cmd="${1:-}"
  [ $# -gt 0 ] && shift
  case "$cmd" in
    star) afx_star "$@" ;;
    go) afx_go "$@" ;;
    list) afx_list "$@" ;;
    status) afx_status "$@" ;;
    rm) afx_rm "$@" ;;
    find) afx_find "$@" ;;
    jobs) afx_jobs "$@" ;;
    push) afx_push "$@" ;;
    pull) afx_pull "$@" ;;
    cp) afx_cp "$@" ;;
    mv) afx_mv "$@" ;;
    port) afx_port "$@" ;;
    scp) afx_scp "$@" ;;
    rsync) afx_rsync "$@" ;;
    export) afx_export "$@" ;;
    env) afx_env "$@" ;;
    brief) afx_brief "$@" ;;
    campaign) afx_campaign "$@" ;;
    tag) afx_tag "$@" ;;
    close) afx_close "$@" ;;
    _register-remote) afx_register_remote "$@" ;;
    help|--help|-h|"") afx_help ;;
    *) echo "afx: unknown command: $cmd (see: afx help)" >&2; return 1 ;;
  esac
}

# Tab completion: first word completes a subcommand; a second word
# completes a session HASH for the subcommands that take one.
_afx_complete () {
  local cur="${COMP_WORDS[COMP_CWORD]}"
  if [ "$COMP_CWORD" -eq 1 ]; then
    COMPREPLY=( $(compgen -W "star go list status rm find jobs push pull cp mv port scp rsync export env brief campaign tag close help" -- "$cur") )
    return 0
  fi
  case "${COMP_WORDS[1]}" in
    star|go|rm|push|cp|mv|port|scp|rsync|export|tag|close)
      local f="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
      [ -r "$f" ] || return 0
      local n; n="$(jq -r '.session_id' "$f" 2>/dev/null | _afx_hash_len)"
      local hashes; hashes="$(jq -r --argjson n "$n" '.session_id[0:$n]' "$f" 2>/dev/null)"
      COMPREPLY=( $(compgen -W "$hashes" -- "$cur") )
      ;;
  esac
}
if [ -n "$BASH_VERSION" ]; then
  complete -F _afx_complete afx
fi

# Same completion for plain zsh (no bashcompinit): needs the zsh
# completion system already loaded (`autoload -Uz compinit && compinit`
# in .zshrc) -- if compdef isn't defined yet, this silently does nothing,
# same as the bash guard above.
if [ -n "$ZSH_VERSION" ] && typeset -f compdef >/dev/null 2>&1; then
  _afx_complete_zsh () {
    if [ "$CURRENT" -eq 2 ]; then
      compadd star go list status rm find jobs push pull cp mv port scp rsync export env brief campaign tag close help
      return
    fi
    case "${words[2]}" in
      star|go|rm|push|cp|mv|port|scp|rsync|export|tag|close)
        local f="${AFX_SESSIONS:-$HOME/.afx/sessions.jsonl}"
        [ -r "$f" ] || return 0
        local n; n="$(jq -r '.session_id' "$f" 2>/dev/null | _afx_hash_len)"
        local -a hashes
        hashes=($(jq -r --argjson n "$n" '.session_id[0:$n]' "$f" 2>/dev/null))
        compadd -- "${hashes[@]}"
        ;;
    esac
  }
  compdef _afx_complete_zsh afx
fi
