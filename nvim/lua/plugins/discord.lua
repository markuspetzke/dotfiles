-- Discord Rich Presence (shows the current file/project/language in Discord).
-- Set `display.show_repository = false` / `text.workspace` below to hide project names.
return {
  "vyfor/cord.nvim",
  build = ":Cord update",
  event = "VeryLazy",
  opts = {},
}
