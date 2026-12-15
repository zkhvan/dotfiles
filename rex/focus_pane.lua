-- The history API moves focus; it can't peek or filter by direction. Remember
-- panes seen by these shortcuts instead, without moving focus to probe history.
local recent = {}
local max_recent = 256

local function remember(block_id)
  if not block_id then return end
  for i, id in ipairs(recent) do
    if id == block_id then
      table.remove(recent, i)
      break
    end
  end
  table.insert(recent, 1, block_id)
  recent[max_recent + 1] = nil
end

-- Walk up from the focused leaf. The first horizontal split we can cross is
-- the neighboring subtree, even when its panes are stacked at uneven heights.
local function neighbor(node, block_id, direction)
  if not node then return false end
  if not node.split then return node.block_id == block_id end
  local split = node.split
  local found, target = neighbor(split.before, block_id, direction)
  if found then
    if not target and split.direction == 'horizontal' and direction == 'right' then
      target = split.after
    end
    return true, target
  end
  found, target = neighbor(split.after, block_id, direction)
  if found and not target and split.direction == 'horizontal' and direction == 'left' then
    target = split.before
  end
  return found, target
end

local function collect(node, panes)
  if not node then return end
  if node.split then
    collect(node.split.before, panes)
    collect(node.split.after, panes)
  elseif node.block_id then
    panes[node.block_id] = true
  end
end

local function call(method, args)
  local result, err = rex.call(method, args)
  if err then error(err, 0) end
  return result
end

rex.action {
  name = 'focus_pane_remembered',
  title = 'Focus Pane (Remember Left and Right)',
  args = { direction = 'string' },
  repeats = true,
  run = function(ctx, args)
    local session_id = ctx.session_id
    if not session_id then return end
    local direction = args.direction
    local view = call('session.view', { session_id = session_id })
    for _, window in ipairs(view.windows or {}) do
      if window.window_id == view.active_window_id then
        local current = window.focused_block_id
        if not current then return end
        remember(current)

        if direction == 'left' or direction == 'right' then
          local tiled, floating
          for _, layer in ipairs(window.layers or {}) do
            if layer.kind == 'tiled' then
              tiled = layer.layout
            elseif layer.state ~= 'minimized' then
              floating = true
            end
          end
          if not floating then
            local _, target = neighbor(tiled, current, direction)
            if target then
              local panes = {}
              collect(target, panes)
              for _, id in ipairs(recent) do
                if panes[id] then
                  call('session.focus_block', { session_id = session_id, block_id = id })
                  remember(id)
                  return
                end
              end
            end
          end
        end
        -- Keep native navigation for up/down, floating layouts, unvisited
        -- destinations, and wrapping at an edge. The next key records its pane.
        call('session.focus_direction', { session_id = session_id, direction = direction, wrap = true })
        return
      end
    end
  end,
}
