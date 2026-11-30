-- Run from the repository root:
-- nvim --headless -u NONE -l nvim/tests/pi_bridge.lua
local original = { system = vim.system, notify = vim.notify, prompt = package.loaded['zkhvan.pi_prompt'] }
local original_cwd = vim.fn.getcwd()
local root = vim.fn.tempname() .. " project's files"
vim.fn.mkdir(root, 'p')
root = vim.fn.resolve(root)
vim.fn.writefile({ 'first line', 'second line' }, root .. '/example.lua')
vim.fn.writefile({ 'sync: {}' }, root .. '/mutagen.yml')

local function quote(s)
  return "'" .. s:gsub("'", "'\\''") .. "'"
end

local function scenario(kind, delivery_error, candidate_count)
  candidate_count = candidate_count or 1
  local bridge = assert(loadfile(original_cwd .. '/nvim/lua/zkhvan/pi_bridge.lua'))()
  local is_local = kind == 'local' or kind == 'auto-local'
  local is_mutagen = kind:find('mutagen', 1, true) ~= nil
  if kind == 'auto-local' then
    vim.fn.delete(root .. '/mutagen.yml')
  else
    vim.fn.writefile({ 'sync: {}' }, root .. '/mutagen.yml')
  end
  local endpoint = 'test-sandbox'
  local target_root = is_local and root or '/remote/project'
  local node = "/tools/node's directory/node"
  local client = "/extension's directory/client.js"
  local socket = '/runtime/pi socket'
  local messages, sends, reads, pings, yq_calls = {}, 0, 0, 0, 0

  vim.notify = function(message)
    messages[#messages + 1] = message
  end
  package.loaded['zkhvan.pi_prompt'] = {
    open = function(_, callback)
      callback('explain this\nincluding edge cases')
    end,
  }
  vim.system = function(cmd, opts, callback)
    local result = { code = 0, stdout = '', stderr = '' }
    local command
    if cmd[1] == 'yq' then
      assert(is_mutagen, 'explicit overrides must bypass Mutagen')
      yq_calls = yq_calls + 1
      if kind == 'mutagen-invalid' then
        result.stdout = 'invalid JSON'
      elseif kind == 'mutagen-missing-yq' then
        error('yq: executable not found')
      else
        result.stdout = vim.json.encode({ {
          name = 'project', alpha = kind == 'mutagen-unmatched' and 'other' or '.', beta = endpoint .. ':project',
        } })
      end
    else
      if is_local then
        assert(cmd[1] ~= 'ssh', 'local mode must never invoke SSH')
        command = cmd[1] == 'sh' and cmd[3] or nil
      else
        assert(cmd[1] == 'ssh', 'remote mode must use SSH')
        assert(cmd[#cmd - 1] == endpoint)
        assert(vim.tbl_contains(cmd, 'ControlMaster=auto'))
        command = cmd[#cmd]
      end
      if command and command:find('uid=$', 1, true) then
        reads = reads + 1
        local entries = {}
        for i = 1, candidate_count do
          entries[#entries + 1] = vim.json.encode({
            root = target_root, node = node, client = client, socket = socket, pid = 100 + i,
          })
        end
        result.stdout = table.concat(entries, '\n') .. '\n'
      elseif command and command:find('pwd -P', 1, true) then
        assert(is_mutagen)
        result.stdout = target_root .. '\n'
      else
        if is_local then
          assert(vim.deep_equal(cmd, { node, client, socket }), 'local client must receive literal argv')
        else
          assert(command == table.concat({ quote(node), quote(client), quote(socket) }, ' '), 'SSH argv quoting')
        end
        local request = vim.json.decode(opts.stdin)
        if request.op == 'ping' then
          pings = pings + 1
          result.stdout = vim.json.encode({ ok = true, pid = 100 + ((pings - 1) % candidate_count) + 1 }) .. '\n'
        else
          assert(request.op == 'send')
          sends = sends + 1
          assert(request.mode == 'editor')
          assert(request.text:find('Location: ' .. target_root .. '/example.lua, line 1', 1, true))
          assert(request.text:find('explain this\nincluding edge cases', 1, true))
          assert(request.text:find('> first line', 1, true))
          result.stdout = vim.json.encode(delivery_error
            and { ok = false, error = { code = 'socket_missing', message = 'gone' } }
            or { ok = true, delivery = 'editor' }) .. '\n'
        end
      end
    end
    if callback then
      callback(result)
    end
    return { wait = function() return result end }
  end

  local opts = { control_path = '/tmp/pi-bridge-test-%C' }
  if kind == 'local' or kind == 'ssh' then
    opts.overrides = { is_local
      and { transport = 'local', host_root = root }
      or { host_root = root, vm_root = target_root, ssh_endpoint = endpoint } }
  end
  bridge.setup(opts)
  bridge.send_editor()
  vim.wait(100, function() return #messages > 0 end)
  if kind == 'mutagen-invalid' or kind == 'mutagen-missing-yq' or kind == 'mutagen-unmatched' then
    assert(sends == 0 and reads == 0, 'bad Mutagen config must not fall back to local')
    local output = table.concat(messages, '\n')
    assert(output:find(kind == 'mutagen-unmatched' and 'no Mutagen mapping' or 'could not read Mutagen config', 1, true))
    return
  end
  if candidate_count == 0 then
    assert(sends == 0)
    assert(table.concat(messages, '\n'):find('no pi session registered', 1, true))
    return
  end
  if candidate_count > 1 then
    assert(sends == 0, 'ambiguous targets must not receive a message')
    assert(table.concat(messages, '\n'):find('matching pi sessions', 1, true))
    return
  end
  assert(sends == 1, table.concat(messages, '\n'))
  assert(reads == 1)
  bridge.send_editor()
  vim.wait(100, function() return #messages > 1 end)
  assert(sends == 2)
  assert(reads == (delivery_error and 2 or 1), 'lock should be cached, or rediscovered after a missing socket')
  bridge.info()
  local output = table.concat(messages, '\n')
  assert(output:find('endpoint     : ' .. (is_local and 'local' or endpoint), 1, true))
  if kind == 'mutagen' then
    assert(yq_calls > 0, 'Mutagen discovery must still run without overrides')
  end
end

local ok, err = xpcall(function()
  vim.cmd.cd(root)
  vim.cmd.edit(vim.fn.fnameescape(root .. '/example.lua'))
  scenario('local')
  scenario('ssh')
  scenario('mutagen')
  scenario('local', true)
  scenario('ssh', true)
  scenario('local', false, 2)
  scenario('ssh', false, 2)
  scenario('auto-local')
  scenario('auto-local', false, 2)
  scenario('auto-local', false, 0)
  scenario('mutagen-invalid')
  scenario('mutagen-missing-yq')
  scenario('mutagen-unmatched')
  scenario('mutagen', false, 0)
  vim.fn.mkdir(root .. '/.git', 'p')
  vim.fn.mkdir(root .. '/nested', 'p')
  vim.cmd.cd(root .. '/nested')
  scenario('auto-local') -- Git root wins over the nested startup directory.
end, debug.traceback)
vim.system, vim.notify = original.system, original.notify
package.loaded['zkhvan.pi_prompt'] = original.prompt
vim.cmd.cd(original_cwd)
vim.fn.delete(root, 'rf')
if not ok then
  io.stderr:write(err .. '\n')
  vim.cmd('cquit 1')
end
print('pi_bridge: 15 scenarios passed')
vim.cmd('qa!')
