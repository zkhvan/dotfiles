-- Run: nvim --headless -u NONE -l nvim/tests/pi_prompt.lua
local prompt = assert(loadfile('nvim/lua/zkhvan/pi_prompt.lua'))()
-- Keep a second editor window so a quit regression fails an assertion instead
-- of exiting Neovim before the test can report it.
local other_win = vim.api.nvim_get_current_win()
vim.cmd.vsplit()
local original_win = vim.api.nvim_get_current_win()
local original_buf = vim.api.nvim_get_current_buf()

local function scenario(lines, action, expected)
  local calls, value = 0, nil
  prompt.open({ prompt = 'Message to pi (optional): ' }, function(text)
    calls = calls + 1
    value = text
  end)
  local win = vim.api.nvim_get_current_win()
  local buf = vim.api.nvim_get_current_buf()
  assert(win ~= original_win)
  assert(vim.bo[buf].buftype == 'acwrite')
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  if action == 'close' then
    vim.api.nvim_win_close(win, true)
  elseif action:sub(1, 1) == '<' then
    local mapping = vim.fn.maparg(action, 'i', false, true)
    assert(type(mapping.callback) == 'function')
    mapping.callback()
  else
    vim.cmd.stopinsert()
    vim.cmd(action)
  end
  assert(vim.wait(1000, function() return calls > 0 end), 'callback must run')
  vim.wait(10, function() return false end)
  assert(calls == 1, 'callback must run exactly once')
  assert(value == expected, 'wrong submitted text')
  assert(not vim.api.nvim_win_is_valid(win), 'prompt window must close')
  assert(not vim.api.nvim_buf_is_valid(buf), 'scratch buffer must be removed')
  assert(vim.api.nvim_win_is_valid(other_win), 'other editor window must remain open')
  assert(vim.api.nvim_win_is_valid(original_win), 'original editor window must remain open')
  assert(vim.api.nvim_get_current_win() == original_win)
  assert(vim.api.nvim_get_current_buf() == original_buf)
end

local ok, err = xpcall(function()
  scenario({ 'explain this', '', 'including edge cases' }, '<C-s>', 'explain this\n\nincluding edge cases')
  scenario({ '' }, '<C-s>', '')
  scenario({ 'saved note', '', 'with multiple lines' }, 'write', 'saved note\n\nwith multiple lines')
  scenario({ '' }, 'write', '')
  scenario({ 'write and quit' }, 'wq', 'write and quit')
  scenario({ '' }, 'wq', '')
  scenario({ 'forced write and quit' }, 'wq!', 'forced write and quit')
  scenario({ 'save and exit' }, 'xit', 'save and exit')
  scenario({ 'discard this' }, '<C-c>', nil)
  scenario({ 'discard this too' }, 'close', nil)
end, debug.traceback)
if not ok then
  io.stderr:write(err .. '\n')
  vim.cmd('cquit 1')
end
print('pi_prompt: 10 scenarios passed')
vim.cmd('qa!')
