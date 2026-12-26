-- kaDEX Neovim Autocmds (Contrast fixes + Markdown/Text soft wrap)

-- 1. Retrobox contrast fixes via ColorScheme autocmd (never clobbers nvim-treesitter)
local contrast_group = vim.api.nvim_create_augroup("KaDEXContrast", { clear = true })

local function apply_contrast()
  vim.api.nvim_set_hl(0, "FloatBorder", { fg = "#a89984" })
  vim.api.nvim_set_hl(0, "NormalFloat", { link = "Normal" })
  vim.api.nvim_set_hl(0, "Comment", { fg = "#a89984", italic = true })
  vim.api.nvim_set_hl(0, "NonText", { fg = "#665c54" })
  vim.api.nvim_set_hl(0, "LazyComment", { link = "Comment" })

  -- Brighten dim Snacks explorer/picker highlight chains
  local snacks_fixes = {
    SnacksPickerPathHidden = { link = "Normal" },
    SnacksPickerPathIgnored = { fg = "#928374" },
    SnacksPickerDimmed = { fg = "#928374" },
    SnacksExplorerFileBufUnloaded = { link = "Normal" },
    SnacksExplorerFileIgnored = { fg = "#928374" },
    SnacksPickerGitStatusUntracked = { fg = "#a89984" },
    SnacksPickerGitStatusIgnored = { fg = "#7c6f64" },
  }
  for group, opts in pairs(snacks_fixes) do
    vim.api.nvim_set_hl(0, group, opts)
  end
end

vim.api.nvim_create_autocmd("ColorScheme", {
  group = contrast_group,
  pattern = "retrobox",
  callback = apply_contrast,
})

vim.api.nvim_create_autocmd("VimEnter", {
  group = contrast_group,
  callback = function()
    if vim.g.colors_name == "retrobox" then
      apply_contrast()
    end
  end,
})

-- 2. Soft line wrap on Markdown & plain text files only
vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("KaDEXWrapText", { clear = true }),
  pattern = { "markdown", "text", "gitcommit" },
  callback = function()
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
  end,
})
