-- Layers: AeroSpace owns alt, Rex owns ctrl+hjkl and the ctrl+b prefix,
-- tabs/splits stay on Rex's cmd defaults (cmd+t, cmd+d, cmd+1..9, shift+cmd+[ ]).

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
  rex.bind("ctrl+" .. key, function(ctx, ev)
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
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })
rex.bind("ctrl+b>ctrl+h", "pane.send_key", { key = "ctrl+h" })
rex.bind("ctrl+b>ctrl+j", "pane.send_key", { key = "ctrl+j" })
rex.bind("ctrl+b>ctrl+k", "pane.send_key", { key = "ctrl+k" })
rex.bind("ctrl+b>ctrl+l", "pane.send_key", { key = "ctrl+l" })
rex.bind("ctrl+b>r", "client.mode.enter", { name = "resize" })
rex.bind("ctrl+b>m", "client.mode.enter", { name = "move" })
rex.bind("ctrl+b>z", "pane.zoom")
rex.bind("ctrl+b>=", "pane.balance")
rex.bind("ctrl+b>,", "client.tab.rename")
rex.bind("ctrl+b>shift+r", "client.config.reload")

-- resize / move modes: hjkl or arrows, esc or enter to leave
rex.mode("resize", { exclusive = true })
rex.mode("move", { exclusive = true })
for _, pair in ipairs({ { "h", "left" }, { "j", "down" }, { "k", "up" }, { "l", "right" },
                        { "left", "left" }, { "down", "down" }, { "up", "up" }, { "right", "right" } }) do
  rex.bind("resize/" .. pair[1], "pane.resize", { direction = pair[2] })
  rex.bind("move/" .. pair[1], "pane.move", { direction = pair[2] })
end
rex.bind("resize/enter", "client.mode.exit")
rex.bind("move/enter", "client.mode.exit")

-- Claude Code: newline without sending
rex.bind("shift+enter", "pane.send_key", { key = "alt+enter" })
