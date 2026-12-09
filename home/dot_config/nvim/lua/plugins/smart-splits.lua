-- Seamless Ctrl+hjkl navigation between nvim windows and terminal panes.
-- In Rex: Rex passes Ctrl+hjkl to nvim (see ~/.config/rex/init.lua), and at the EDGE
-- of an nvim window smart-splits asks Rex to move focus to the neighbouring pane.
-- In Zellij: vim-zellij-navigator forwards Ctrl+hjkl into nvim, and at the edge
-- smart-splits runs `zellij action move-focus`.
local rex_nav = require("rex_nav")

return {
  {
    "mrjones2014/smart-splits.nvim",
    opts = rex_nav.active and {
      multiplexer_integration = false,
      at_edge = function(ctx)
        rex_nav.focus(ctx.direction)
      end,
    } or {
      -- required: zellij is not auto-detected
      multiplexer_integration = "zellij",
      at_edge = "wrap",
    },
    keys = {
      -- override LazyVim's default <C-w>hjkl
      { "<C-h>", function() require("smart-splits").move_cursor_left() end, desc = "Window/pane left" },
      { "<C-j>", function() require("smart-splits").move_cursor_down() end, desc = "Window/pane down" },
      { "<C-k>", function() require("smart-splits").move_cursor_up() end, desc = "Window/pane up" },
      { "<C-l>", function() require("smart-splits").move_cursor_right() end, desc = "Window/pane right" },
    },
  },
  {
    -- The snacks explorer is a floating window, which smart-splits doesn't move out of.
    -- It sits on the left edge, so Ctrl+h goes to the Rex pane on the left and
    -- Ctrl+l to the editor window. Ctrl+j/k stay snacks' list up/down.
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          explorer = {
            actions = {
              nav_pane_left = function()
                rex_nav.focus("left")
              end,
              nav_editor = function(picker)
                if picker.main and vim.api.nvim_win_is_valid(picker.main) then
                  vim.api.nvim_set_current_win(picker.main)
                else
                  rex_nav.focus("right")
                end
              end,
            },
            win = {
              list = {
                keys = {
                  ["<c-h>"] = "nav_pane_left",
                  ["<c-l>"] = "nav_editor",
                },
              },
            },
          },
        },
      },
    },
  },
}
