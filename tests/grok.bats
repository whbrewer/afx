#!/usr/bin/env bats
# Grok hooks and transcript handling against a sandboxed $HOME. The payloads
# mirror what grok 1.0.122 sends; AFX_AUTOSUMMARY=first keeps the LLM recap
# (a real `grok` call) out of the tests.

setup() {
  export HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$HOME/.afx" "$HOME/bin" "$HOME/proj"
  export AFX_SESSIONS="$HOME/.afx/sessions.jsonl" AFX_JOBS="$HOME/.afx/jobs.jsonl"
  export AFX_AUTOSUMMARY=first
  unset AFX_IN_HOOK GROK_HOOK_EVENT GROK_HOME GROK_SESSION_ID CLAUDE_CODE_SESSION_ID AFX_GROK_HOMES
  cp "$BATS_TEST_DIRNAME/../afx.sh" "$BATS_TEST_DIRNAME"/../hooks/afx-grok-* \
     "$BATS_TEST_DIRNAME"/../hooks/afx-claude-* "$HOME/bin/"
  SID="01a2bfe4-0119-7fd1-8871-06e686eb1baf"
  DIR="$HOME/.grok/sessions/enc/$SID"
  mkdir -p "$DIR"
  cat > "$DIR/chat_history.jsonl" <<'JSONL'
{"type":"system","content":"you are grok"}
{"type":"user","content":[{"type":"text","text":"<user_info>\nOS: linux\n</user_info>"}]}
{"type":"user","content":[{"type":"text","text":"<user_query>\nfix the parser\nplease\n</user_query>"}]}
{"type":"assistant","content":"","tool_calls":[{"id":"c1","name":"read_file","arguments":"{}"}]}
{"type":"tool_result","tool_call_id":"c1","content":"ok"}
{"type":"assistant","content":"Done, parser fixed."}
JSONL
  jq -nc --arg d "$HOME/proj" --arg s "$SID" \
    '{info:{id:$s,cwd:$d},updated_at:"2026-12-29T03:00:00Z"}' > "$DIR/summary.json"
  . "$HOME/bin/afx.sh"
}

_payload() {
  jq -nc --arg s "$SID" --arg tp "$DIR/updates.jsonl" --arg cwd "$HOME/proj" \
    '{session_id:$s, transcript_path:$tp, cwd:$cwd, prompt:"fix the parser", reason:"shutdown",
      isBackgrounded:false, toolResult:{type:"BackgroundTaskStarted", task_id:"t1"}, tool_input:{command:"sleep 60"}}'
}

@test "userpromptsubmit then sessionend: one grok row" {
  "$HOME/bin/afx-grok-userpromptsubmit" <<<"$(_payload)"
  [ "$(jq -r .reason "$AFX_SESSIONS")" = in_progress ]
  "$HOME/bin/afx-grok-sessionend" <<<"$(_payload)"
  [ "$(wc -l < "$AFX_SESSIONS")" -eq 1 ]
  [ "$(jq -r .tool "$AFX_SESSIONS")" = grok ]
  [ "$(jq -r .home "$AFX_SESSIONS")" = "$HOME/.grok" ]
  [ "$(jq -r .prompts "$AFX_SESSIONS")" = 1 ]
  [ "$(jq -r .summary "$AFX_SESSIONS")" = "fix the parser please" ]
}

@test "posttooluse: records a backgrounded command" {
  "$HOME/bin/afx-grok-posttooluse" <<<"$(_payload)"
  [ "$(jq -r .command "$AFX_JOBS")" = "sleep 60" ]
  [ "$(jq -r .home "$AFX_JOBS")" = "$HOME/.grok" ]
}

@test "claude hooks stand down when grok runs them" {
  export GROK_HOOK_EVENT=session_end
  "$HOME/bin/afx-claude-userpromptsubmit" <<<"$(_payload)"
  "$HOME/bin/afx-claude-sessionend" <<<"$(_payload)"
  [ ! -f "$AFX_SESSIONS" ]
}

@test "star inside grok marks that session" {
  export GROK_SESSION_ID="$SID"
  cd "$HOME"
  run afx star keep
  [ "$status" -eq 0 ]
  [ "$(jq -r .tool "$AFX_SESSIONS")" = grok ]
  [ "$(jq -r .dir "$AFX_SESSIONS")" = "$HOME/proj" ]
}

@test "star from a plain shell, then port and find read the transcript" {
  cd "$HOME/proj"
  run afx star
  [ "$status" -eq 0 ]
  run afx port "${SID:0:8}" --to claude --dump
  [[ "$output" == *"fix the parser"* ]]
  [[ "$output" == *'**Tool result** (`read_file`)'* ]]
  [[ "$output" != *"user_info"* ]]
  run afx find parser
  [ "$status" -eq 0 ]
  [[ "$output" == *"${SID:0:6}"* ]]
}

@test "go resumes with grok --resume under the row's GROK_HOME" {
  "$HOME/bin/afx-grok-sessionend" <<<"$(_payload)"
  grok() { echo "GROK_HOME=$GROK_HOME $*"; }
  run afx go "${SID:0:8}"
  [ "$output" = "GROK_HOME=$HOME/.grok --resume $SID" ]
}

@test "repair: fixes a row the claude hook wrote for a grok session" {
  jq -nc --arg s "$SID" --arg h "$DIR/updates.jsonl" \
    '{session_id:$s, tool:"claude", home:$h, summary:"-", prompts:0, starred:true}' > "$AFX_SESSIONS"
  run _afx_grok_repair
  [ "$status" -eq 0 ]
  [ "$(jq -r .tool "$AFX_SESSIONS")" = grok ]
  [ "$(jq -r .home "$AFX_SESSIONS")" = "$HOME/.grok" ]
  [ "$(jq -r .summary "$AFX_SESSIONS")" = "fix the parser please" ]
  [ "$(jq -r .starred "$AFX_SESSIONS")" = true ]
}
