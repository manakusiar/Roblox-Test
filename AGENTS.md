# Working on Roblox Test

## Suggestions

Before suggesting any feature, style, element, or other change, verify that it is feasible in the current environment. Include a concrete example of how it will look or behave and outline how to implement it, including relevant dependencies and limitations.

## Finding context

- Start with a symbol or feature search. For example, `rg -l -g '*.luau' LoadoutRules src tests` locates the module's consumers. Read matching functions, their callers and relevant tests. Widen the search when behavior crosses modules or the first results are incomplete.
- Look in `src/shared` for rules and definitions, `src/server` for authority and persistence, and `src/client` for input and presentation. Check `default.project.json` for Studio instance paths. Look up design intent in the matching topic under `docs/`.
- Search large files by symbol or property first. Open relevant model XML, art and reference images directly when investigating visuals. Default ripgrep searches skip Obsidian internals and the generated Rojo sourcemap. Use `rg --no-ignore` with a specific path when investigating those files.
- Reuse findings within a task. After edits, inspect the diff and revisit affected callers. For handoffs, record file paths, decisions, checks and unresolved issues instead of pasting files or successful logs. Include the relevant diagnostic when a check fails.

## Checking changes

Run checks appropriate to the affected behavior. Ability logic has `luau tests/abilities.luau` from the repository root. Progression has `tests/progression.luau` for the Studio Edit command bar. The README gives the Rojo build workflow. Verify input, visuals and client/server interactions in Studio when those behaviors change.
