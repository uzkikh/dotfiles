-- Layers: AeroSpace owns alt, Rex owns ctrl+hjkl and the ctrl+b prefix,
-- tabs/splits stay on Rex's cmd defaults (cmd+t, cmd+d, cmd+1..9, shift+cmd+[ ]).
-- Keys are written as physical codes ([KeyH], [Comma]) so they also work on the
-- Russian layout; plain "h" matches whatever key types "h" in the active layout.

-- ctrl+h/j/k/l: inside vim/nvim the key goes to the editor, elsewhere it moves
-- focus between Rex panes. Returning nothing passes the key to the program.
local editors = { nvim = true, vim = true, vi = true, view = true }

local function in_editor(ctx)
  local ok, p = pcall(rex.call, "com.superlogical.terminal.process",
    { session_id = ctx.session_id, block_id = ctx.block_id, args = {} })
  if not ok or type(p) ~= "table" or type(p.foreground) ~= "table" then
    return true -- unknown: let the key through rather than break typing
  end
  return editors[p.foreground.name] == true
end

for key, dir in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+[Key" .. key:upper() .. "]", function(ctx, ev)
    if in_editor(ctx) then
      return
    end
    -- ctx has no client_id in key handlers on this Rex build, so move focus on
    -- the server side instead of asking the client.
    rex.call("session.focus_direction", { session_id = ctx.session_id, direction = dir })
    return true
  end)
end

-- ctrl+b prefix for rare actions and for sending the keys taken above
rex.bind("ctrl+[KeyB]>ctrl+[KeyB]", "pane.send_key", { key = "ctrl+b" })
rex.bind("ctrl+[KeyB]>ctrl+[KeyH]", "pane.send_key", { key = "ctrl+h" })
rex.bind("ctrl+[KeyB]>ctrl+[KeyJ]", "pane.send_key", { key = "ctrl+j" })
rex.bind("ctrl+[KeyB]>ctrl+[KeyK]", "pane.send_key", { key = "ctrl+k" })
rex.bind("ctrl+[KeyB]>ctrl+[KeyL]", "pane.send_key", { key = "ctrl+l" })
rex.bind("ctrl+[KeyB]>[KeyR]", "client.mode.enter", { name = "resize" })
rex.bind("ctrl+[KeyB]>[KeyM]", "client.mode.enter", { name = "move" })
rex.bind("ctrl+[KeyB]>[BracketLeft]", "pane.copy_mode.enter")
rex.bind("ctrl+[KeyB]>[KeyZ]", "pane.zoom")
rex.bind("ctrl+[KeyB]>[Equal]", "pane.balance")
rex.bind("ctrl+[KeyB]>[Comma]", "client.tab.rename")
rex.bind("ctrl+[KeyB]>shift+[KeyR]", "client.config.reload")

-- next/previous cover floating panes too; ctrl+hjkl picks by geometry and
-- does not reach them reliably
rex.bind("ctrl+[KeyB]>[KeyN]", function(ctx)
  rex.call("session.focus_next_pane", { session_id = ctx.session_id })
  return true
end)
rex.bind("ctrl+[KeyB]>[KeyP]", function(ctx)
  rex.call("session.focus_previous_pane", { session_id = ctx.session_id })
  return true
end)

-- ctrl+b f: scratchpad on the window's first floating layer. Creates it if
-- missing, minimizes it when focused, otherwise shows and focuses it.
local function find_window(view, block_id)
  for _, w in ipairs(view.windows or {}) do
    for _, layer in ipairs(w.layers or {}) do
      for _, b in ipairs(layer.blocks or {}) do
        if b.block_id == block_id then
          return w
        end
      end
    end
  end
  for _, w in ipairs(view.windows or {}) do
    if w.window_id == view.active_window_id then
      return w
    end
  end
end

rex.bind("ctrl+[KeyB]>[KeyF]", function(ctx)
  local view = rex.call("session.view", { session_id = ctx.session_id })
  local w = find_window(view, ctx.block_id)
  if not w then
    return true
  end

  local float
  for _, layer in ipairs(w.layers or {}) do
    if layer.kind == "floating" then
      float = layer
      break
    end
  end

  if not float then
    rex.call("session.new_layer", {
      session_id = ctx.session_id,
      window_id = w.window_id,
      bounds = { 0.1, 0.1, 0.8, 0.8 },
      layout = { block = { flavor = "com.superlogical.terminal.shell" } },
      focus = true,
    })
    return true
  end

  local focused_inside = false
  for _, b in ipairs(float.blocks or {}) do
    if b.block_id == w.focused_block_id then
      focused_inside = true
    end
  end

  if focused_inside and float.state ~= "minimized" then
    rex.call("session.set_layer_state",
      { session_id = ctx.session_id, layer_id = float.layer_id, state = "minimized" })
  else
    rex.call("session.set_layer_state",
      { session_id = ctx.session_id, layer_id = float.layer_id, state = "normal", focus = true })
  end
  return true
end)

-- resize / move modes: hjkl or arrows, esc or enter to leave
rex.mode("resize", { exclusive = true })
rex.mode("move", { exclusive = true })
for _, pair in ipairs({ { "[KeyH]", "left" }, { "[KeyJ]", "down" }, { "[KeyK]", "up" }, { "[KeyL]", "right" },
                        { "left", "left" }, { "down", "down" }, { "up", "up" }, { "right", "right" } }) do
  rex.bind("resize/" .. pair[1], "pane.resize", { direction = pair[2] })
  rex.bind("move/" .. pair[1], "pane.move", { direction = pair[2] })
end
rex.bind("resize/enter", "client.mode.exit")
rex.bind("move/enter", "client.mode.exit")

-- Claude Code: newline without sending
rex.bind("shift+enter", "pane.send_key", { key = "alt+enter" })
