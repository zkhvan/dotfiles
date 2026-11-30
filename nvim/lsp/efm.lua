--- @brief
---
--- https://github.com/mattn/efm-langserver
---
--- General purpose Language Server that can use specified error message format generated from specified command.
---
--- Requires at minimum EFM version [v0.0.38](https://github.com/mattn/efm-langserver/releases/tag/v0.0.38) to support
--- launching the language server on single files.
---
--- Note: In order for neovim's built-in language server client to send the appropriate `languageId` to EFM, **you must
--- specify `filetypes` in your call to `vim.lsp.config`**. Otherwise the server will be launch on the `BufEnter` instead
--- of the `FileType` autocommand, and the `filetype` variable used to populate the `languageId` will not yet be set.
---
--- ```lua
--- vim.lsp.config('efm', {
---   filetypes = { 'python','cpp','lua' }
---   settings = ..., -- You must populate this according to the EFM readme
--- })
--- ```

-- Adapted from efmls-configs-nvim/lua/efmls-configs/linters/actionlint.lua
local actionlint = {
  prefix = 'actionlint',
  lintSource = 'efm/actionlint',
  lintCommand = 'actionlint -no-color -oneline -stdin-filename "${INPUT}" -',
  lintStdin = true,
  lintAfterOpen = true,
  lintFormats = {
    '%f:%l:%c: %.%#: SC%n:%trror:%m',
    '%f:%l:%c: %.%#: SC%n:%tarning:%m',
    '%f:%l:%c: %.%#: SC%n:%tnfo:%m',
    '%f:%l:%c: %m',
  },
}

return {
  cmd = { 'efm-langserver' },
  filetypes = { 'yaml' },
  -- Only attach to GitHub workflow files (actionlint errors on other yaml)
  root_dir = function(bufnr, on_dir)
    local parent = vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr))
    if vim.endswith(parent, '/.github/workflows') then
      on_dir(vim.fs.dirname(vim.fs.dirname(parent)))
    end
  end,
  init_options = { documentFormatting = false },
  settings = {
    rootMarkers = { '.git/' },
    languages = {
      yaml = { actionlint },
    },
  },
}
