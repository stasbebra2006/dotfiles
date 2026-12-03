-- vscode-neovim 1.20.1 skips restoring the view when the host's topline is 0.
-- A notebook scrolled back to its first line can therefore leave Flash using
-- an older Neovim viewport that excludes text still visible in VS Code.
local internal = require("vscode.internal")
local scroll_viewport = internal.scroll_viewport

internal.scroll_viewport = function(topline, endline)
  scroll_viewport(topline, endline)

  if topline == 0 and vim.api.nvim_buf_get_name(0):match("^vscode%-notebook%-cell:") then
    -- Host ranges are zero-based; winrestview expects a one-based topline.
    vim.fn.winrestview({ topline = 1 })
  end
end
