-- Snacks explorer & picker with crisp contrast winhighlight
return {
  {
    "folke/snacks.nvim",
    opts = {
      explorer = { enabled = true },
      picker = { enabled = true },
      styles = {
        picker_list = {
          wo = {
            winhighlight = "Normal:Normal,SnacksPickerDir:Directory,SnacksPickerGitStatusUntracked:Normal,NonText:Comment",
          },
        },
      },
    },
  },
}
