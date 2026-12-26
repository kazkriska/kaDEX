-- Built-in retrobox colorscheme + disable unused bundled theme plugins
return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "retrobox",
    },
  },
  { "folke/tokyonight.nvim", enabled = false },
  { "catppuccin/nvim", enabled = false },
}
