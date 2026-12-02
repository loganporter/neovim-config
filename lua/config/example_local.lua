-- This is an example local configuration file.
-- To use it, copy it to 'lua/config/local.lua' and uncomment the settings you want to change.
-- 'lua/config/local.lua' is ignored by git.

return {
  -- To disable lazy.nvim's auto update checker, uncomment the following line
  -- disable_lazy_update_checker = true,

  -- LSP servers for this machine, merged into the defaults in lua/plugins/lsp.lua.
  -- A server whose `requires` executables aren't on $PATH is skipped
  -- automatically; run :LspDeps to see what was enabled/skipped and why.
  -- lsp = {
  --   servers = {
  --     -- Add a server (any name from nvim-lspconfig's lsp/ directory).
  --     gopls = { requires = { "go" } },
  --     pyright = { requires = { "node", "npm" }, config = { settings = { python = { analysis = { typeCheckingMode = "basic" } } } } },
  --     -- Use a server already on $PATH instead of installing it with Mason.
  --     clangd = { mason = false, requires = { "clangd" } },
  --     -- Override part of a default server.
  --     rust_analyzer = { config = { settings = { ["rust-analyzer"] = { check = { command = "clippy" } } } } },
  --   },
  --   -- Turn off default servers on this machine.
  --   disable = { "eslint" },
  -- },
}
