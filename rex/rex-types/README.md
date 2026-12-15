# rex-types

[Rex](https://www.superlogical.com/rex/) definitions for
[Lua Language Server](https://luals.github.io/). Get completions, argument types,
return types and concise hovers while editing Rex Lua configuration and scripts.

![Neovim completing Rex bindings, server calls and session helpers](docs/completion.gif)

Includes `rex.call`, `rex.bind`, `rex.on`, `rex.wait`, `rex.action`, session and
block helpers, remote servers, layouts, client actions, processes, timers and UI.
Definitions are provided in `types/*.d.lua`; no build step is needed to use them.

Known names keep their precise types. Custom action names and newer API names
are accepted without regeneration.

## Setup

You need an editor using LuaLS. Neovim is tested; the same `.luarc.json` settings
can be used by other LuaLS clients. Python and the Rex CLI are only needed to
regenerate definitions.

Clone this repository into your Rex config directory:

```sh
cd ~/.config/rex
git clone https://github.com/jocades/rex-types.git
```

Your directory should look like this:

```text
~/.config/rex/
├── init.lua
├── .luarc.json
└── rex-types/
    ├── plugin.lua
    └── types/
```

Create `.luarc.json` in the Rex config directory, or merge these entries into
your existing file, preserving your other settings and library paths:

```json
{
  "runtime.plugin": "./rex-types/plugin.lua",
  "workspace.library": ["./rex-types/types"],
  "workspace.ignoreDir": ["rex-types"]
}
```

Restart LuaLS. If it asks to trust the workspace plugin, the file is
`rex-types/plugin.lua`. The adapter improves argument narrowing for bindings
and block calls; it transforms only the copy analyzed by LuaLS.

The ignored directory is loaded explicitly as a library, so LuaLS reads the
definitions without also analyzing repository examples and development scripts.
Paths are relative to the Rex configuration workspace; adjust them if you keep
the repository elsewhere. There is a copyable [configuration example](examples/.luarc.json).

Do not `require` the definitions or `plugin.lua` from your Rex config. These
files are editor support. You do not need to reload Rex to install them.

## Updating

Pull repository updates to get the published baseline:

```sh
git -C ~/.config/rex/rex-types pull --ff-only
```

To generate definitions for your installed Rex version, use Python 3.10+ with
Rex running and one app connected. Run this from your Rex config directory:

```sh
python3 rex-types/scripts/generate.py --output rex-types/.local/types
```

Then change `workspace.library` to `["./rex-types/.local/types"]` and restart
LuaLS. Use either the published types or your local generated types in a
workspace, so there is only one set of Rex definitions.

Generation only reads metadata and inspects Lua function values. It does not
reload configuration, invoke actions or change sessions. With multiple connected
apps, pass `--client APP_ID_OR_LABEL`. Use `--rex /path/to/rex` if needed.

### Custom actions

The published baseline contains built-in actions. You can bind or invoke a new
custom action immediately. To add its name and argument schema to the generated
definitions, first load it in Rex, then generate a local set:

```sh
python3 rex-types/scripts/generate.py \
  --include-custom-actions --output rex-types/.local/types
```

Use the local library path described above. `.local/` is gitignored, keeping your
action names and schemas out of contributions to this repository. Run the command
again after changing and loading your custom actions.

This discovers action names and argument schemas for `rex.bind` and `rex.invoke`.
It cannot infer a custom `run` callback's argument type from a runtime schema:

```lua
---@param ctx Rex.Context
---@param args {path: string}
local function open_path(ctx, args)
  print(args.path)
end

rex.action {
  name = "open_path",
  title = "Open path",
  args = { path = "string" },
  run = open_path,
}
```

### Offline generation

Run these commands from the repository root. Offline generation uses the saved
snapshot and needs no running Rex instance:

```sh
python3 scripts/generate.py --offline
python3 scripts/generate.py --check
```

`--output DIR` selects a destination. Local output directories also receive a
`rex-api.json` snapshot for subsequent `--offline` and `--check` runs. A new
offline output directory starts from the bundled snapshot. `--snapshot FILE`
selects an explicit snapshot to read or refresh.

## Compatibility and limits

The bundled snapshot was generated against:

| Component  | Tested version                        |
| ---------- | ------------------------------------- |
| Rex server | `0.1.0-preview.25`, API revision `24` |
| Rex app    | `0.1.0-preview.35`                    |
| LuaLS      | `3.18.0`                              |

Rex is evolving; regenerate locally when your installed API differs. Unknown
schema constructs and unmodeled runtime functions stop generation before files
are replaced.

- Methods with missing schemas retain dynamic `any` types. The current gaps are
  `help.all` input/output, `block.method` output and `session.help` output.
- Failed API calls can return `nil` and an error string. Check the result before
  accessing its fields; checking only the error does not always narrow it in LuaLS.
- Numeric bounds, exclusive fields and some arity/extra-field rules are validated
  by Rex at runtime.
- Permissive names also accept typos, which Rex checks at runtime. New layout
  flavors and new dot-named helpers still need regenerated definitions; their
  structured schemas stay checked.
- `ui.pick` can retain a union of its supported results. Short block-method names
  shared by creators can also retain unions; raw fully qualified `rex.call`
  methods are unambiguous.
- The adapter supports direct bindings/block calls and common remote-server
  expressions. Aliases of individual functions can get broader inference.
- LuaLS has one `runtime.plugin` setting. An existing workspace plugin must be
  combined with this adapter rather than replaced blindly.

See [how generation and the adapter work](docs/design.md) for sources and design.

## Contributing

Report your Rex server/app versions, LuaLS version and a minimal Lua example
with completion or inference issues. Include expected and actual behavior.

From the repository root:

```sh
python3 scripts/generate.py --check
python3 -m unittest discover -s tests -v
python3 scripts/check-luals.py --server lua-language-server
```

The LuaLS check runs an isolated server and never invokes Rex. Changes to generated
types should be made in the generator, template or source snapshot, followed by
`--offline`. Keep personal custom-action snapshots in `.local/`.

## License and attribution

Project code is available under the [MIT license](LICENSE). API signatures and
descriptions are derived from Rex CLI metadata and the Rex documentation linked
in [the design notes](docs/design.md). Rex is developed by Superlogical; this is
an independent community project.
