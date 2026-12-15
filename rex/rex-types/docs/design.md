# Sources and design

One Python generator writes seven `types/*.d.lua` files from
`schemas/rex-api.json` and the maintained `scripts/rex-core.lua.in` template.
The generator uses only the Python standard library.

## Sources

Live discovery reads:

- `rex api list --json`: server methods and JSON Schemas.
- `rex block types --json`: creators, block methods, block events and options.
- `rex actions --json` and `rex -C APP actions --json`: server/client actions.
- `rex do`: a read-only inspection of Lua function values and the installed
  session-helper whitelist, with an explicitly selected session when needed.

Config-defined Lua actions are excluded by default. `--include-custom-actions`
adds loaded actions to a separate output directory. Action source-file locations
are omitted from saved snapshots.

Some APIs cannot be reconstructed from schemas. Lua-only declarations, the
documented server/session events and recursive input layouts are maintained from:

- [Rex Lua API](https://www.superlogical.com/rex/docs/reference/lua)
- [Rex events](https://www.superlogical.com/rex/docs/reference/events)
- [Rex UI](https://www.superlogical.com/rex/docs/customize/custom-ui)

## Declaration style

Methods use repeated `---@field name fun(...)` annotations in a single class
block. The root `Rex` class inherits small API classes for calls, actions and
events; namespaces inherit their own groups. `Rex.RemoteServer` reuses
`Rex.ServerCalls`, avoiding a duplicate list of raw-call signatures.

Action, raw server-call, event and block-call APIs end with generic fallbacks.
Their name aliases include known literals and `string`, keeping name suggestions
without requiring regeneration before using a new name. Known signatures retain
precise arguments and results, including diagnostics for invalid known arguments.
`rex.on` uses only a bare-string fallback: its required callback keeps the known
event suggestions available, while an alias companion duplicates those suggestions.
`rex.wait` needs both the name alias and a bare-string companion. LuaLS filters
literal-bearing callback signatures for unknown names, so the bare-string path
supplies a generic `Rex.Context` and `Rex.DynamicEvent` to new callbacks and filters.
As in the original definitions, separately declared handlers can need explicit
parameter annotations. Dynamically typed event-name variables may retain unions
of known callback types; annotate the handler for a specific generic context.

The same flexibility applies to custom log-level and icon names. Fixed value
domains such as pane directions remain checked. Namespace indexers and a broad
layout-flavor union were tested and rejected: they hid errors in known APIs or
known options. New helper fields and flavor schemas still require generation.

Each method has one short shared description. LuaLS can display the first field's
description for all signatures. Argument and result fields keep their detailed
documentation, while the JSON snapshot retains full method descriptions and
validation notes. Only the callable `rex.exec` table uses `@overload`.

All definitions begin with `---@meta`. They describe globals supplied by Rex and
must never be executed. File naming follows [LuaLS definition-file conventions](https://luals.github.io/wiki/definition-files/).

## LuaLS adapter

In LuaLS 3.18.0, repeated fields narrow `rex.call(method, args)` correctly.
Another literal before the action/method name can still confuse selection:
`rex.bind(key, action, args)` and `rex.block.call(creator, method, args)`.
This can mix unrelated table fields and hide invalid values.

`plugin.lua` uses LuaLS's `OnSetText` hook to normalize the key/creator expression
in the analyzed copy. The original expressions remain checked as strings. It handles
direct calls, local remote-server aliases and direct remote-server chains,
skipping comments, strings and generated metadata.

The generated `Rex.Internal.CreatorSelector` returns a plain string for a known
creator, preserving method-based narrowing. An unknown creator gets a private
discriminator so a custom creator's `format` method cannot borrow the terminal
creator's result type. This lookup follows the active generated definitions;
the adapter contains no hardcoded creator inventory. Generic block arguments
use inline record aliases: nominal classes here widened known block results
in LuaLS 3.18.0.

No file on disk or Rex runtime input is changed. The plugin is ordinary Lua code
loaded by LuaLS and can trigger LuaLS's workspace trust prompt. See the official
[plugin documentation](https://luals.github.io/wiki/plugins/).

## Checks

`generate.py --check` renders the saved snapshot and compares every generated
file without writes or CLI calls. Python tests exercise schema translation,
public snapshot filtering and generation in another directory.
`check-luals.py` starts an isolated LuaLS instance, loads `tests/inference.lua`,
and checks its hover and diagnostic markers plus name/argument completions.
Event-name completion checks inspect the raw list for duplicates before using a set.
The fixture covers known APIs, unknown names, dynamic names and the creator
name collision described above. CI uses the same checks and needs no Rex
server or private credentials.
