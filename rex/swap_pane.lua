local function collect_panes(node, panes)
  if not node then
    return
  elseif node.block_id then
    panes[#panes + 1] = node.block_id
  elseif node.split then
    collect_panes(node.split.before, panes)
    collect_panes(node.split.after, panes)
  end
end

rex.action {
  name = 'swap_pane',
  title = 'Swap Pane with Neighbor in Pane Order',
  args = { previous = 'boolean' },
  run = function(ctx, args)
    if not ctx.session_id then return end
    local view, err = rex.call('session.view', { session_id = ctx.session_id })
    if err then error(err, 0) end

    for _, window in ipairs(view.windows or {}) do
      if window.window_id == view.active_window_id then
        local block_id = ctx.block_id or window.focused_block_id
        for _, layer in ipairs(window.layers or {}) do
          local panes = {}
          collect_panes(layer.layout, panes)
          for i, pane in ipairs(panes) do
            if pane == block_id then
              if #panes < 2 then return end
              local step = args.previous and -1 or 1
              local neighbor = panes[(i - 1 + step) % #panes + 1]
              local _, swap_err = rex.call('session.swap_blocks', {
                session_id = ctx.session_id,
                block_id = pane,
                other_block_id = neighbor,
              })
              if swap_err then error(swap_err, 0) end
              return
            end
          end
        end
        return
      end
    end
  end,
}
