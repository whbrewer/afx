# afx — bashmarks-style install.
#   make install     install to ~/.local/bin (override with PREFIX=...)
#   make uninstall   remove it
#   make test        run the bats test suite (tests/*.bats)

PREFIX ?= $(HOME)/.local
BINDIR  = $(PREFIX)/bin

# Uses a system `bats` if already on PATH (e.g. installed via a package
# manager); otherwise falls back to `npx bats`, which fetches bats-core
# on demand without adding a package.json to this bash-only repo.
BATS := $(shell command -v bats 2>/dev/null || echo "npx --yes bats")

test:
	$(BATS) tests/

install:
	install -d $(BINDIR)
	install -m 644 afx.sh $(BINDIR)/afx.sh
	install -m 755 afx $(BINDIR)/afx
	install -m 644 afx-aliases.sh $(BINDIR)/afx-aliases.sh
	@echo ''
	@echo 'Installed to $(BINDIR).'
	@echo 'For the full `afx go` (one that leaves your shell in the'
	@echo 'starred session''s directory), add this to your ~/.bashrc —'
	@echo 'above the "not interactive" guard, so that `! afx ...` also'
	@echo 'works inside Claude Code sessions:'
	@echo ''
	@echo '  source $(BINDIR)/afx.sh'
	@echo ''
	@echo 'zsh users: tab completion for afx needs the completion system'
	@echo 'loaded first. If your ~/.zshrc doesn'"'"'t already do this, add it'
	@echo 'before the `source` line above:'
	@echo ''
	@echo '  autoload -Uz compinit && compinit'
	@echo ''
	@echo '----------------------------------------------------------------'
	@echo 'NOTE: this only installs the CLI -- `afx star`/`go`/`rm` work now,'
	@echo 'but `afx list` stays empty until you also install a hook. Run the'
	@echo 'installer for whichever coding agent(s) you use:'
	@echo ''
	@echo '  make install-claude-hook   # Claude Code'
	@echo '  make install-codex-hook    # Codex'
	@echo '  make install-gemini-hook   # Gemini CLI'
	@echo '  make install-agy-hook      # Antigravity CLI (agy)'
	@echo '  make install-grok-hook     # Grok'
	@echo '  make install-hooks         # all five'
	@echo ''
	@echo 'Optional: `afx env` maps repos to Python environments per machine.'
	@echo 'To make Claude Code use the mapped interpreter instead of bare'
	@echo 'python/pip/pytest (opt-in; it can block commands):'
	@echo ''
	@echo '  make install-env-hook'
	@echo '  afx env discover --write   # then register this machine'"'"'s envs'
	@echo '----------------------------------------------------------------'

uninstall:
	rm -f $(BINDIR)/afx.sh $(BINDIR)/afx $(BINDIR)/afx-aliases.sh

# Register the SessionEnd, UserPromptSubmit, and PostToolUse (Bash-only)
# hooks in every ~/.claude* settings.json (backs each up to
# settings.json.bak first). Browse the journal with `afx list`, background
# jobs with `afx jobs`.
install-claude-hook:
	install -m 755 hooks/afx-claude-sessionend $(BINDIR)/afx-claude-sessionend
	install -m 755 hooks/afx-claude-summarize-async $(BINDIR)/afx-claude-summarize-async
	install -m 755 hooks/afx-claude-userpromptsubmit $(BINDIR)/afx-claude-userpromptsubmit
	install -m 755 hooks/afx-claude-posttooluse $(BINDIR)/afx-claude-posttooluse
	@for d in $(HOME)/.claude $(HOME)/.claude-*; do \
	  [ -d $$d ] || continue; \
	  s=$$d/settings.json; [ -f $$s ] || echo '{}' > $$s; \
	  cp $$s $$s.bak; \
	  jq --arg cmd "$(BINDIR)/afx-claude-sessionend" --arg cmd2 "$(BINDIR)/afx-claude-userpromptsubmit" \
	     --arg cmd3 "$(BINDIR)/afx-claude-posttooluse" \
	     '.hooks.SessionEnd = ((.hooks.SessionEnd // []) | map(select((.hooks[0].command // "") != $$cmd))) + [{"hooks": [{"type": "command", "command": $$cmd}]}] | .hooks.UserPromptSubmit = ((.hooks.UserPromptSubmit // []) | map(select((.hooks[0].command // "") != $$cmd2))) + [{"hooks": [{"type": "command", "command": $$cmd2}]}] | .hooks.PostToolUse = ((.hooks.PostToolUse // []) | map(select((.hooks[0].command // "") != $$cmd3))) + [{"matcher": "Bash", "hooks": [{"type": "command", "command": $$cmd3}]}]' \
	    $$s.bak > $$s.new && mv $$s.new $$s && echo "hooks registered in $$s"; \
	done

# Opt-in PreToolUse hook (Claude Code only): in a directory mapped by
# `afx env`, refuse bare python/pip/pytest and point the agent at the mapped
# interpreter. Separate from install-claude-hook (and not part of
# install-hooks) because it can block commands, not just log them.
install-env-hook:
	install -m 755 hooks/afx-claude-pretooluse $(BINDIR)/afx-claude-pretooluse
	@for d in $(HOME)/.claude $(HOME)/.claude-*; do \
	  [ -d $$d ] || continue; \
	  mkdir -p $$d/skills/afx-env && cp skills/afx-env/SKILL.md $$d/skills/afx-env/SKILL.md; \
	done
	@for d in $(HOME)/.claude $(HOME)/.claude-*; do \
	  [ -d $$d ] || continue; \
	  s=$$d/settings.json; [ -f $$s ] || echo '{}' > $$s; \
	  cp $$s $$s.bak; \
	  jq --arg cmd "$(BINDIR)/afx-claude-pretooluse" \
	     '.hooks.PreToolUse = ((.hooks.PreToolUse // []) | map(select((.hooks[0].command // "") != $$cmd))) + [{"matcher": "Bash", "hooks": [{"type": "command", "command": $$cmd}]}]' \
	    $$s.bak > $$s.new && mv $$s.new $$s && echo "env hook registered in $$s"; \
	done

uninstall-env-hook:
	@for d in $(HOME)/.claude $(HOME)/.claude-*; do rm -rf $$d/skills/afx-env; done
	@for d in $(HOME)/.claude $(HOME)/.claude-*; do \
	  s=$$d/settings.json; [ -f $$s ] || continue; \
	  cp $$s $$s.bak; \
	  jq --arg cmd "$(BINDIR)/afx-claude-pretooluse" \
	     '.hooks.PreToolUse = ((.hooks.PreToolUse // []) | map(select((.hooks[0].command // "") != $$cmd)))' \
	    $$s.bak > $$s.new && mv $$s.new $$s && echo "env hook removed from $$s"; \
	done

uninstall-claude-hook:
	@for d in $(HOME)/.claude $(HOME)/.claude-*; do \
	  s=$$d/settings.json; [ -f $$s ] || continue; \
	  cp $$s $$s.bak; \
	  jq --arg cmd "$(BINDIR)/afx-claude-sessionend" --arg cmd2 "$(BINDIR)/afx-claude-userpromptsubmit" \
	     --arg cmd3 "$(BINDIR)/afx-claude-posttooluse" \
	     '.hooks.SessionEnd = ((.hooks.SessionEnd // []) | map(select((.hooks[0].command // "") != $$cmd))) | .hooks.UserPromptSubmit = ((.hooks.UserPromptSubmit // []) | map(select((.hooks[0].command // "") != $$cmd2))) | .hooks.PostToolUse = ((.hooks.PostToolUse // []) | map(select((.hooks[0].command // "") != $$cmd3)))' \
	    $$s.bak > $$s.new && mv $$s.new $$s && echo "hooks removed from $$s"; \
	done
	rm -f $(BINDIR)/afx-claude-sessionend $(BINDIR)/afx-claude-summarize-async $(BINDIR)/afx-claude-userpromptsubmit $(BINDIR)/afx-claude-posttooluse

# Register the SessionEnd and UserPromptSubmit hooks in every ~/.codex*
# hooks.json (backs each up to hooks.json.bak first). No PostToolUse/jobs
# equivalent: Codex's shell tool has no run_in_background-style flag to
# key off of, so `afx jobs` stays Claude Code-only. Codex will prompt to
# trust the new hooks the first time an interactive session hits them
# after this runs.
install-codex-hook:
	install -m 755 hooks/afx-codex-sessionend $(BINDIR)/afx-codex-sessionend
	install -m 755 hooks/afx-codex-summarize-async $(BINDIR)/afx-codex-summarize-async
	install -m 755 hooks/afx-codex-userpromptsubmit $(BINDIR)/afx-codex-userpromptsubmit
	@for d in $(HOME)/.codex $(HOME)/.codex-*; do \
	  [ -d $$d ] || continue; \
	  h=$$d/hooks.json; [ -f $$h ] || echo '{}' > $$h; \
	  cp $$h $$h.bak; \
	  jq --arg cmd "$(BINDIR)/afx-codex-sessionend" --arg cmd2 "$(BINDIR)/afx-codex-userpromptsubmit" \
	     '.hooks.SessionEnd = ((.hooks.SessionEnd // []) | map(select((.hooks[0].command // "") != $$cmd))) + [{"hooks": [{"type": "command", "command": $$cmd, "timeout": 3}]}] | .hooks.UserPromptSubmit = ((.hooks.UserPromptSubmit // []) | map(select((.hooks[0].command // "") != $$cmd2))) + [{"hooks": [{"type": "command", "command": $$cmd2}]}]' \
	    $$h.bak > $$h.new && mv $$h.new $$h && echo "codex hooks registered in $$h"; \
	done

uninstall-codex-hook:
	@for d in $(HOME)/.codex $(HOME)/.codex-*; do \
	  h=$$d/hooks.json; [ -f $$h ] || continue; \
	  cp $$h $$h.bak; \
	  jq --arg cmd "$(BINDIR)/afx-codex-sessionend" --arg cmd2 "$(BINDIR)/afx-codex-userpromptsubmit" \
	     '.hooks.SessionEnd = ((.hooks.SessionEnd // []) | map(select((.hooks[0].command // "") != $$cmd))) | .hooks.UserPromptSubmit = ((.hooks.UserPromptSubmit // []) | map(select((.hooks[0].command // "") != $$cmd2)))' \
	    $$h.bak > $$h.new && mv $$h.new $$h && echo "codex hooks removed from $$h"; \
	done
	rm -f $(BINDIR)/afx-codex-sessionend $(BINDIR)/afx-codex-summarize-async $(BINDIR)/afx-codex-userpromptsubmit

# Register the SessionEnd and BeforeAgent hooks (Gemini's UserPromptSubmit
# equivalent) in ~/.gemini/settings.json (backed up to .bak first). Only
# ~/.gemini itself -- unlike Claude/Codex, Gemini CLI has no env var to
# point it at a different home, so there's nothing to scan for multiple
# accounts. No PostToolUse/jobs equivalent (same reasoning as Codex), and
# no afx-star-from-a-plain-shell fallback either: Gemini's session files
# don't record cwd anywhere the hook payload isn't the one telling us --
# see README's "Session journal" section for the full explanation.
install-gemini-hook:
	install -m 755 hooks/afx-gemini-sessionend $(BINDIR)/afx-gemini-sessionend
	install -m 755 hooks/afx-gemini-summarize-async $(BINDIR)/afx-gemini-summarize-async
	install -m 755 hooks/afx-gemini-beforeagent $(BINDIR)/afx-gemini-beforeagent
	@d=$(HOME)/.gemini; \
	s=$$d/settings.json; [ -d $$d ] || mkdir -p $$d; [ -f $$s ] || echo '{}' > $$s; \
	cp $$s $$s.bak; \
	jq --arg cmd "$(BINDIR)/afx-gemini-sessionend" --arg cmd2 "$(BINDIR)/afx-gemini-beforeagent" \
	   '.hooks.SessionEnd = ((.hooks.SessionEnd // []) | map(select((.hooks[0].command // "") != $$cmd))) + [{"hooks": [{"type": "command", "command": $$cmd}]}] | .hooks.BeforeAgent = ((.hooks.BeforeAgent // []) | map(select((.hooks[0].command // "") != $$cmd2))) + [{"hooks": [{"type": "command", "command": $$cmd2}]}]' \
	  $$s.bak > $$s.new && mv $$s.new $$s && echo "gemini hooks registered in $$s"

uninstall-gemini-hook:
	@d=$(HOME)/.gemini; \
	s=$$d/settings.json; [ -f $$s ] || exit 0; \
	cp $$s $$s.bak; \
	jq --arg cmd "$(BINDIR)/afx-gemini-sessionend" --arg cmd2 "$(BINDIR)/afx-gemini-beforeagent" \
	   '.hooks.SessionEnd = ((.hooks.SessionEnd // []) | map(select((.hooks[0].command // "") != $$cmd))) | .hooks.BeforeAgent = ((.hooks.BeforeAgent // []) | map(select((.hooks[0].command // "") != $$cmd2)))' \
	  $$s.bak > $$s.new && mv $$s.new $$s && echo "gemini hooks removed from $$s"
	rm -f $(BINDIR)/afx-gemini-sessionend $(BINDIR)/afx-gemini-summarize-async $(BINDIR)/afx-gemini-beforeagent

# Antigravity CLI (agy). Hooks live in a hooks.json (not settings.json)
# whose top-level keys are named hooks; the global one is
# ~/.gemini/config/hooks.json. afx owns just the "afx" entry, so anything
# else in the file is preserved (backed up to .bak first). agy has no
# SessionEnd/UserPromptSubmit: PreInvocation (fires before every model call;
# the hook only acts on the first of a turn) seeds the row, and Stop (end of
# each turn) keeps it current -- see README's "Session journal" section.
# Handlers run synchronously on agy's critical path, hence the short timeouts.
install-agy-hook:
	install -m 755 hooks/afx-agy-stop $(BINDIR)/afx-agy-stop
	install -m 755 hooks/afx-agy-summarize-async $(BINDIR)/afx-agy-summarize-async
	install -m 755 hooks/afx-agy-preinvocation $(BINDIR)/afx-agy-preinvocation
	@d=$(HOME)/.gemini/config; \
	h=$$d/hooks.json; [ -d $$d ] || mkdir -p $$d; [ -f $$h ] || echo '{}' > $$h; \
	cp $$h $$h.bak; \
	jq --arg cmd "$(BINDIR)/afx-agy-stop" --arg cmd2 "$(BINDIR)/afx-agy-preinvocation" \
	   '.afx = {"PreInvocation": [{"type": "command", "command": $$cmd2, "timeout": 5}], "Stop": [{"type": "command", "command": $$cmd, "timeout": 10}]}' \
	  $$h.bak > $$h.new && mv $$h.new $$h && echo "agy hooks registered in $$h"

uninstall-agy-hook:
	@h=$(HOME)/.gemini/config/hooks.json; [ -f $$h ] || exit 0; \
	cp $$h $$h.bak; \
	jq 'del(.afx)' $$h.bak > $$h.new && mv $$h.new $$h && echo "agy hooks removed from $$h"
	rm -f $(BINDIR)/afx-agy-stop $(BINDIR)/afx-agy-summarize-async $(BINDIR)/afx-agy-preinvocation

# Grok. afx owns ~/.grok*/hooks/afx.json outright, so there is nothing to
# merge or back up. Grok also runs ~/.claude/settings.json hooks, so the
# Claude hook scripts (if installed) are refreshed to the versions that stand
# down under Grok, and rows they mislabeled earlier are repaired.
install-grok-hook:
	install -d $(BINDIR)
	install -m 644 afx.sh $(BINDIR)/afx.sh
	install -m 755 hooks/afx-grok-sessionend $(BINDIR)/afx-grok-sessionend
	install -m 755 hooks/afx-grok-summarize-async $(BINDIR)/afx-grok-summarize-async
	install -m 755 hooks/afx-grok-userpromptsubmit $(BINDIR)/afx-grok-userpromptsubmit
	install -m 755 hooks/afx-grok-posttooluse $(BINDIR)/afx-grok-posttooluse
	@for h in sessionend userpromptsubmit posttooluse; do \
	  [ ! -f $(BINDIR)/afx-claude-$$h ] || install -m 755 hooks/afx-claude-$$h $(BINDIR)/afx-claude-$$h; \
	done
	@for d in $(HOME)/.grok $(HOME)/.grok-*; do \
	  [ -d $$d ] || continue; \
	  mkdir -p $$d/hooks; \
	  jq -n --arg end "$(BINDIR)/afx-grok-sessionend" --arg prompt "$(BINDIR)/afx-grok-userpromptsubmit" \
	     --arg post "$(BINDIR)/afx-grok-posttooluse" \
	     '{hooks: {SessionEnd: [{hooks: [{type: "command", command: $$end}]}], UserPromptSubmit: [{hooks: [{type: "command", command: $$prompt}]}], PostToolUse: [{matcher: "Bash", hooks: [{type: "command", command: $$post}]}]}}' \
	    > $$d/hooks/afx.json && echo "grok hooks registered in $$d/hooks/afx.json"; \
	done
	@bash -c '. $(BINDIR)/afx.sh && _afx_grok_repair'

uninstall-grok-hook:
	@for d in $(HOME)/.grok $(HOME)/.grok-*; do rm -f $$d/hooks/afx.json; done
	rm -f $(BINDIR)/afx-grok-sessionend $(BINDIR)/afx-grok-summarize-async $(BINDIR)/afx-grok-userpromptsubmit $(BINDIR)/afx-grok-posttooluse

# Convenience wrappers for anyone running more than one coding agent --
# register (or remove) all five tools' hooks in one shot.
install-hooks: install-claude-hook install-codex-hook install-gemini-hook install-agy-hook install-grok-hook

uninstall-hooks: uninstall-env-hook uninstall-claude-hook uninstall-codex-hook uninstall-gemini-hook uninstall-agy-hook uninstall-grok-hook

.PHONY: install uninstall install-env-hook uninstall-env-hook install-claude-hook uninstall-claude-hook install-codex-hook uninstall-codex-hook install-gemini-hook uninstall-gemini-hook install-agy-hook uninstall-agy-hook install-grok-hook uninstall-grok-hook install-hooks uninstall-hooks test
