-- kaDEX Full Spec Plugin Prunes & Mason Tooling
return {
  -- Drop persistence.nvim & markdown-preview.nvim (keep render-markdown.nvim only)
  { "folke/persistence.nvim", enabled = false },
  { "iamcco/markdown-preview.nvim", enabled = false },

  -- Exact 13 confirmed Mason LSPs, linters, and formatters
  {
    "mason-org/mason.nvim",
    opts = {
      ensure_installed = {
        -- Shell, Fish & Lua
        "lua-language-server",
        "stylua",
        "bash-language-server",
        "shellcheck",
        "shfmt",
        "fish-lsp",
        -- Markdown
        "marksman",
        "markdownlint-cli2",
        -- Docker, YAML & CI
        "yaml-language-server",
        "dockerfile-language-server",
        "docker-compose-language-service",
        "hadolint",
        "actionlint",
      },
    },
  },
}
