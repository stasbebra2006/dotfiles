-- Share VS Code's textobject vocabulary with the native editor.
return {
  "nvim-mini/mini.ai",
  commit = "4511b3481707c1d021485475d34f2ed2a50bf47b",
  lazy = false,
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
    "nvim-treesitter/nvim-treesitter-textobjects",
  },
  config = function()
    local ai = require("mini.ai")
    ai.setup({
      n_lines = 500,
      custom_textobjects = {
        f = ai.gen_spec.treesitter({ a = "@function.outer", i = "@function.inner" }),
        u = ai.gen_spec.function_call(),
        U = ai.gen_spec.function_call({ name_pattern = "[%w_]" }),
        e = {
          {
            "%f[%u]%u[%l%d]+%f[^%l%d]",
            "%u%l[%l%d]*%f[^%l%d]",
            "%f[%S][%l%d]+%f[^%l%d]",
            "%f[%P][%l%d]+%f[^%l%d]",
            "^[%l%d]+%f[^%l%d]",
            "%f[%u]%u[%u%d]*%f[^%w]",
            function(s, init)
              local a, b = s:find("%f[%u]%u[%u%d]*%u%l", init)
              if a then
                return a, b - 2
              end
            end,
          },
          "^().*()$",
        },
        ["="] = ai.gen_spec.treesitter({ a = "@assignment.outer", i = "@assignment.inner" }),
      },
    })
  end,
}
