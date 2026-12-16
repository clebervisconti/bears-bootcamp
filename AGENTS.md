## Roblox skills
Before changing, fixing, reviewing or planning anything in this Roblox project:
1. Load every `roblox-*` skill that matches the task (for example `roblox-ui` for menus, `roblox-data` for saves, `roblox-networking` for remotes).
2. Read the whole `SKILL.md`.
Prefer the skills over memory for Roblox APIs; say which skills you loaded.

## Working agreements for agents

### Confirm before building
Before starting non-trivial work, reply with a short confirmation:
1. **Restate** the request in one or two sentences.
2. **Open decisions:** list what is undecided or assumed. Mark which items only the owner can decide and which the agent can decide.
3. **Vocabulary:** offer the domain terms or options that would help describe the goal (for example game-feel terms such as "hit feedback", "telegraph", "juice").
4. **Effort level:** say which reasoning/effort level fits. Don't default to the highest.
5. Wait for confirmation when an owner decision would change the result. Otherwise state your assumptions and proceed. In unattended runs, record the assumptions in the decision log (`docs/locked-decisions.md`).

### Parallel work
- Run agents in parallel only for **independent** work: separate files or systems, research, alternatives, bulk asset or content generation, and independent reviews.
- Keep work **single-threaded** when agents would change the same code, or when tuning feel, balance or other changes that must be judged one at a time.
- **Placement:** work that needs the local app, engine, MCP server, GUI or device (for example Roblox Studio) runs locally. Bulk generation and independent research can run in the cloud.
- Watch token, CPU and memory use. Prefer fewer, better-scoped agents over the maximum number.
- Aggregate results into one answer and verify the combined result before reporting done.

### Project memory
- [`docs/PROJECT.md`](docs/PROJECT.md): the one living design doc. It always holds the latest thinking, with images or screenshots where they help. Update it in place and don't leave stale sections. Detailed scope, roadmap and review docs stay where they are; link to them from here.
- [`docs/locked-decisions.md`](docs/locked-decisions.md): this repo's decision log. Append dated entries and never rewrite old ones; supersede them with a new entry. Don't create a separate `docs/DECISIONS.md`.
- [`docs/HANDOFF.md`](docs/HANDOFF.md): write it on every pause or handoff. Include the safe stopping point, the branch and commit pushed, where the work was left, what was verified, open issues, and the exact next step.
- On pausing: stop safely, commit and push to the working branch, then write the handoff note.

### Playtesting (games)
- After gameplay changes, play the change, capture screenshots or a short clip, and list bugs and feel notes with evidence.
- Tune one thing at a time and note the change in the decision log (`docs/locked-decisions.md`) when it sets a direction.
