# Pi bridge: local and SSH targets

`zkhvan.pi_bridge` sends the current selection (or current line) to an existing
Pi TUI. The `nvim-bridge` Pi extension must be installed and loaded on the machine
running Pi. Both transports use that extension's existing registry, ping protocol,
and Node socket client; no ACP or tmux configuration is required.

## Automatic discovery

The default setup needs no project-specific configuration:

```lua
require('zkhvan.pi_bridge').setup({})
```

Discovery order:

1. Use the most specific matching explicit override, if any.
2. If an ancestor `mutagen.yml` or `mutagen.yaml` exists, use Mutagen-derived SSH
   discovery.
3. Otherwise, discover Pi locally using the nearest Git root. Outside a Git
   repository, use Neovim's startup directory when it contains the anchor path,
   or the anchor's directory otherwise.

Start local Pi at that project root; registry matching is exact. Missing local
sessions and multiple matching sessions report errors rather than guessing.
A present but invalid/unmatched Mutagen config, missing `yq`, or a failed remote
connection **does not** trigger local fallback. An explicit override can bypass
Mutagen when needed.

## Explicit local Pi

To pin a local project root or bypass Mutagen for a particular project:

```lua
require('zkhvan.pi_bridge').setup({
  overrides = {
    {
      transport = 'local',
      host_root = '/Users/zkhvan/projects/my-project',
    },
  },
})
```

Start Pi in that project directory. Local mode reads the registry on the Neovim
machine and invokes the registered Node client directly, without SSH. The target
root defaults to the canonical `host_root`; `vm_root` can optionally specify a
different local target root. Registry matching uses the exact canonical target
root, so Pi must register that root, not a subdirectory.

## Remote Pi without Mutagen

Existing SSH overrides work unchanged (`transport = 'ssh'` is optional):

```lua
require('zkhvan.pi_bridge').setup({
  overrides = {
    {
      host_root = '/Users/zkhvan/projects/my-project',
      vm_root = '/home/user/projects/my-project',
      ssh_endpoint = 'my-sandbox',
    },
  },
})
```

`vm_root` must be the canonical remote project root. SSH still uses multiplexed
connections. The bridge maps paths but does not synchronize files.

## Mutagen and mixed setups

With no matching override, existing Mutagen-derived SSH discovery remains in
use wherever an ancestor config exists; otherwise local discovery runs. You can
list both local and remote projects in `overrides`; the most specific
matching host root wins, and explicit overrides always take precedence over
Mutagen. Avoid a broad local override covering projects you want Mutagen to
handle.

Existing mappings calling `send_prompt()` or `send_editor()` need no changes.
The optional note opens in a multiline floating buffer:

- **Enter** adds a newline in insert mode.
- **`:w`** or **Ctrl-S** submits the note (an empty note also submits).
- **Ctrl-C** cancels without sending.
- **Esc** leaves insert mode for normal Vim editing; **Esc** again or **q** in
  normal mode cancels. Closing the window also cancels.

The configured mappings are `<leader>aps` (send) and `<leader>api` (insert into
Pi's input without submitting), in normal and visual modes.

Use `:PiBridgeInfo` to inspect the target (`endpoint: local` for local mode), and
`:PiBridgeRetarget` to explicitly switch projects. Each Neovim session retains
its target lock. Multiple live Pi sessions for the same root still produce an
ambiguity error rather than guessing a recipient.

This remains a Neovim → Pi integration; reverse editor commands are not added.

## Regression tests

From the repository root:

```sh
nvim --headless -u NONE -l nvim/tests/pi_bridge.lua
nvim --headless -u NONE -l nvim/tests/pi_prompt.lua
```

The tests mock process execution to check local and SSH discovery/delivery,
Mutagen discovery, automatic local discovery, shell quoting, lock reuse,
missing-socket recovery, ambiguous-session rejection, and refusal to fall back
on broken/unmatched Mutagen configs or missing remote sessions. Prompt tests cover
multiline and empty submission via `:w` and Ctrl-S, cancellation, and window/buffer cleanup. They do not require a running Pi or SSH
server.
