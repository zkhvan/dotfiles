-- Multiline optional-note input for the Pi bridge.
local M = {}

--- @param opts { prompt: string }
--- @param callback fun(text: string?) nil means cancelled; empty text submits
function M.open(opts, callback)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = 'acwrite'
  vim.api.nvim_buf_set_name(buf, 'pi-note://' .. buf)
  vim.bo[buf].bufhidden = 'wipe'
  vim.bo[buf].swapfile = false
  local width = math.max(1, math.min(90, vim.o.columns - 4))
  local height = math.max(1, math.min(10, vim.o.lines - 6))
  local win = vim.api.nvim_open_win(buf, true, {
    relative = 'editor',
    style = 'minimal',
    border = 'rounded',
    width = width,
    height = height,
    row = math.max(0, math.floor((vim.o.lines - height - 2) / 2)),
    col = math.max(0, math.floor((vim.o.columns - width - 2) / 2)),
    title = ' ' .. opts.prompt .. ' ',
    title_pos = 'left',
    footer = ' Enter: newline | :w / :wq / Ctrl-S: submit | Ctrl-C: cancel ',
    footer_pos = 'left',
  })
  vim.wo[win].wrap = true

  local finished = false
  local function finish(text)
    if finished then
      return
    end
    finished = true
    if vim.api.nvim_get_current_win() == win then
      vim.cmd.stopinsert()
    end
    if vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_close(win, true)
    end
    callback(text)
  end

  local function submit()
    finish(table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n'))
  end
  local function cancel()
    finish(nil)
  end
  vim.api.nvim_create_autocmd('BufWriteCmd', {
    buffer = buf,
    callback = function()
      local text = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), '\n')
      vim.bo[buf].modified = false
      -- Let :wq close the prompt before cleaning up; closing it here would
      -- make the remaining quit act on the editor window underneath.
      vim.schedule(function()
        finish(text)
      end)
    end,
  })
  local map_opts = { buffer = buf, silent = true, nowait = true }
  vim.keymap.set({ 'n', 'i' }, '<C-s>', submit, map_opts)
  vim.keymap.set({ 'n', 'i' }, '<C-c>', cancel, map_opts)
  vim.keymap.set('n', '<Esc>', cancel, map_opts)
  vim.keymap.set('n', 'q', cancel, map_opts)
  vim.api.nvim_create_autocmd('WinClosed', {
    pattern = tostring(win),
    once = true,
    callback = function()
      -- A write may already have queued submission. Let that finish first.
      vim.schedule(cancel)
    end,
  })
  vim.cmd.startinsert()
end

return M
