# Security

## What a pet can and can't do
Each chat message runs Claude Code headless (`claude -p`) on your Mac:
- **Tools:** only `Read`, `Grep`, `Glob`, `WebSearch` and `WebFetch` (`--tools`). There is no shell, no file editing and no subagents.
- **Settings:** `--setting-sources local --strict-mcp-config`, so your personal Claude Code settings, plugins, hooks and MCP servers are not loaded.
- The app passes your project paths to Claude Code with `--add-dir`. When memory sharing is on it also adds the PetKit support directory. These paths help Claude locate files and do not create a filesystem sandbox.
- **Guard:** a `PreToolUse` hook (`<Pet> --guard`) runs before every tool use. It blocks:
  - any tool other than the five above
  - reading `.env` files, SSH/AWS/GPG/kube config, key and certificate files, credential and token files, the Keychain folder, and Claude Code's own credentials

  It matches paths and fails closed, but it's best effort: a determined prompt injection might find a secret with an unusual name. **Only point pets at folders you'd be comfortable sending to Claude.**

## Your data
- What you type, and the files the pet reads to answer, are sent to Anthropic like any Claude Code session.
- Memory is stored locally in `~/Library/Application Support/PetKit/memory.jsonl` (file mode 600), keeping the newest 500 exchanges. Pets with sharing enabled include recent exchanges in prompts sent to Claude. Disable this with `"shareMemory": false` and start a new conversation to clear the previous context.
- An optional long-lived token (from `connect-claude.command`) is stored only in your login Keychain. It is never written to disk by PetKit.

## Reporting a problem
Please open a GitHub issue. For anything sensitive, use GitHub's private vulnerability reporting on this repository, not a public issue.
