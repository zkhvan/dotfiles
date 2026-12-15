require('swap_pane')
require('focus_pane')

rex.mode('prefix', { exclusive = true })

rex.bind('prefix/ctrl+b', 'pane.send_key', { key = 'ctrl+b' })
rex.bind('prefix/v', 'pane.split', { direction = 'right' })
rex.bind('prefix/s', 'pane.split', { direction = 'down' })
rex.bind('prefix/c', 'client.tab.new')
rex.bind('prefix/n', 'client.tab.next')
rex.bind('prefix/p', 'client.tab.previous')
rex.bind('prefix/ctrl+p', 'session.switch')
rex.bind('prefix/backspace', 'session.previous')
rex.bind('prefix/z', 'pane.zoom')
rex.bind('prefix/[', 'pane.copy_mode.enter')
rex.bind('prefix/shift+[', 'swap_pane', { previous = true })
rex.bind('prefix/shift+]', 'swap_pane', { previous = false })

for _, binding in ipairs({
  { 'h', 'left' }, { 'j', 'down' }, { 'k', 'up' }, { 'l', 'right' },
}) do
  local key, direction = binding[1], binding[2]
  rex.bind('prefix/' .. key, 'focus_pane_remembered', { direction = direction })
  rex.bind('prefix/ctrl+' .. key, 'focus_pane_remembered', { direction = direction })
  rex.bind('alt+cmd+' .. direction, 'focus_pane_remembered', { direction = direction })
end

rex.bind('prefix/r', 'client.mode.enter', { name = 'repeat' })
rex.bind('prefix/shift+h', 'pane.resize', { amount = 4, direction = 'left' })
rex.bind('prefix/shift+j', 'pane.resize', { amount = 4, direction = 'down' })
rex.bind('prefix/shift+k', 'pane.resize', { amount = 4, direction = 'up' })
rex.bind('prefix/shift+l', 'pane.resize', { amount = 4, direction = 'right' })

rex.mode('repeat', { exclusive = true })
rex.bind('repeat/enter', 'client.mode.exit')
rex.bind('repeat/escape', 'client.mode.exit')
rex.bind('repeat/shift+h', 'pane.resize', { amount = 4, direction = 'left' })
rex.bind('repeat/shift+j', 'pane.resize', { amount = 4, direction = 'down' })
rex.bind('repeat/shift+k', 'pane.resize', { amount = 4, direction = 'up' })
rex.bind('repeat/shift+l', 'pane.resize', { amount = 4, direction = 'right' })

-- Return to normal input after one shortcut; Escape cancels the mode.
rex.bind('ctrl+b', 'client.mode.enter', { name = 'prefix', once = true })
