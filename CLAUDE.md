@AGENTS.md

## Claude Code notes

- **Greenfield: no legacy support.** Never preserve old save formats, migrations, compatibility shims or superseded code paths. Replace systems outright, rewriting from scratch when that gives the better design. See "Greenfield project" in AGENTS.md.
- **Don't load the design docs.** Never `@`-import or read `GAME_DESIGN.md` or `DESIGN_PASS.md` in full. Search the headings, then read only the section you need, and only when the task requires it.
- Serena's GDScript tools only work while the Godot editor's language server is running (port 6008). Otherwise use the built-in Read, Edit and Bash tools.
- Before reporting a change as done, run the relevant tests from AGENTS.md and report any failures with their output.
