require('zkhvan.editor').space(2)

-- GitHub Actions: `gf` / `<C-w>f` on a `uses:` line jumps to the action/workflow
if vim.api.nvim_buf_get_name(0):find('/%.github/') then
  ---@param open 'edit'|'split'
  ---@param fallback string normal-mode keys to run when not on a `uses:` line
  local function goto_action(open, fallback)
    local uses = vim.api.nvim_get_current_line():match('uses:%s*[\'"]?([^\'"%s#]+)')
    if not uses then
      return vim.cmd('normal! ' .. vim.keycode(fallback))
    end

    -- Local action/reusable workflow, relative to the repo root
    if uses:sub(1, 2) == './' then
      local root = vim.fs.root(0, '.git') or vim.fn.getcwd()
      local path = vim.fs.joinpath(root, uses:sub(3))
      if vim.fn.isdirectory(path) == 1 then
        for _, name in ipairs({ 'action.yml', 'action.yaml' }) do
          local file = vim.fs.joinpath(path, name)
          if vim.uv.fs_stat(file) then
            return vim.cmd[open](vim.fn.fnameescape(file))
          end
        end
      elseif vim.uv.fs_stat(path) then
        return vim.cmd[open](vim.fn.fnameescape(path))
      end
      return vim.notify('Not found: ' .. path, vim.log.levels.WARN)
    end

    -- Remote action: owner/repo[/path]@ref -> open on GitHub
    local repo, subpath, ref = uses:match('^([^/@]+/[^/@]+)/?([^@]*)@(.+)$')
    if repo then
      local url = ('https://github.com/%s/tree/%s/%s'):format(repo, ref, subpath)
      return vim.ui.open(url)
    end

    vim.cmd('normal! ' .. vim.keycode(fallback))
  end

  vim.keymap.set('n', 'gf', function()
    goto_action('edit', 'gf')
  end, { buffer = true, desc = 'Go to GitHub action' })
  vim.keymap.set('n', '<C-w>f', function()
    goto_action('split', '<C-w>f')
  end, { buffer = true, desc = 'Go to GitHub action (split)' })
end
