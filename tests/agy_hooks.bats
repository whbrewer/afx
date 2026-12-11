#!/usr/bin/env bats
# Tests for hooks/afx-agy-preinvocation and hooks/afx-agy-stop against a
# sandboxed $HOME, feeding them payloads shaped like agy 1.5.29's real
# camelCase hook input. AFX_AUTOSUMMARY=first keeps the LLM recap (a real
# `agy -p` call) out of the tests.

setup() {
  export HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME/.afx"
  export AFX_SESSIONS="$HOME/.afx/sessions.jsonl"
  export AFX_AUTOSUMMARY=first
  unset AFX_IN_HOOK
  mkdir -p "$HOME/bin"
  cp "$BATS_TEST_DIRNAME/../afx.sh" "$BATS_TEST_DIRNAME/../hooks/afx-agy-preinvocation" \
     "$BATS_TEST_DIRNAME/../hooks/afx-agy-stop" "$HOME/bin/"
  AGYHOME="$HOME/.gemini/antigravity-cli"
  SID="11111111-2222-3333-4444-555555555555"
  TP="$AGYHOME/brain/$SID/.system_generated/logs/transcript_full.jsonl"
  mkdir -p "$(dirname "$TP")" "$HOME/proj"
  cat > "$TP" <<'JSONL'
{"step_index":0,"source":"USER_EXPLICIT","type":"USER_INPUT","content":"<USER_REQUEST>\nfix the parser\n</USER_REQUEST>\n<ADDITIONAL_METADATA>\nnow\n</ADDITIONAL_METADATA>"}
{"step_index":1,"source":"MODEL","type":"PLANNER_RESPONSE","content":"Done, parser fixed."}
JSONL
}

_payload() { # $1 event, $2 invocationNum
  jq -nc --arg sid "$SID" --arg tp "$TP" --arg cwd "$HOME/proj" --arg ev "$1" --argjson n "${2:-0}" \
    '{conversationId:$sid, rootConversationId:$sid, transcriptPath:$tp, cwd:$cwd,
      hookEventName:$ev, invocationNum:$n, lastUserInput:"fix the parser"}'
}

@test "preinvocation: seeds an in_progress agy row from the first prompt" {
  run "$HOME/bin/afx-agy-preinvocation" <<<"$(_payload PreInvocation 0)"
  [ "$status" -eq 0 ]
  [ "$output" = "{}" ]
  [ "$(jq -r .tool "$AFX_SESSIONS")" = agy ]
  [ "$(jq -r .reason "$AFX_SESSIONS")" = in_progress ]
  [ "$(jq -r .summary "$AFX_SESSIONS")" = "fix the parser" ]
  [ "$(jq -r .home "$AFX_SESSIONS")" = "$AGYHOME" ]
  [ "$(jq -r .dir "$AFX_SESSIONS")" = "$HOME/proj" ]
}

@test "preinvocation: ignores follow-up model calls within a turn" {
  run "$HOME/bin/afx-agy-preinvocation" <<<"$(_payload PreInvocation 2)"
  [ "$output" = "{}" ]
  [ ! -f "$AFX_SESSIONS" ]
}

@test "preinvocation: ignores subagent conversations" {
  run "$HOME/bin/afx-agy-preinvocation" <<<"$(_payload PreInvocation 0 | jq -c '.rootConversationId = "other"')"
  [ "$output" = "{}" ]
  [ ! -f "$AFX_SESSIONS" ]
}

@test "stop: writes a stop row using the unwrapped first prompt, counting prompts" {
  run "$HOME/bin/afx-agy-stop" <<<"$(_payload Stop)"
  [ "$status" -eq 0 ]
  [ "$output" = "{}" ]
  [ "$(jq -r .reason "$AFX_SESSIONS")" = stop ]
  [ "$(jq -r .summary "$AFX_SESSIONS")" = "fix the parser" ]
  [ "$(jq -r .prompts "$AFX_SESSIONS")" = 1 ]
}

@test "stop: preserves starred/note and replaces (not duplicates) the seeded row" {
  "$HOME/bin/afx-agy-preinvocation" <<<"$(_payload PreInvocation 0)" >/dev/null
  jq -c '.starred = true | .note = "keep me"' "$AFX_SESSIONS" > "$AFX_SESSIONS.t" && mv "$AFX_SESSIONS.t" "$AFX_SESSIONS"
  "$HOME/bin/afx-agy-stop" <<<"$(_payload Stop)" >/dev/null
  [ "$(wc -l < "$AFX_SESSIONS")" -eq 1 ]
  [ "$(jq -r .starred "$AFX_SESSIONS")" = true ]
  [ "$(jq -r .note "$AFX_SESSIONS")" = "keep me" ]
  [ "$(jq -r .reason "$AFX_SESSIONS")" = stop ]
}

@test "hooks: AFX_IN_HOOK makes both a no-op that still prints {}" {
  export AFX_IN_HOOK=1
  run "$HOME/bin/afx-agy-stop" <<<"$(_payload Stop)"
  [ "$output" = "{}" ]
  run "$HOME/bin/afx-agy-preinvocation" <<<"$(_payload PreInvocation 0)"
  [ "$output" = "{}" ]
  [ ! -f "$AFX_SESSIONS" ]
}
