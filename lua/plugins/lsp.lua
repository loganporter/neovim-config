-- Adapted from a combo of
-- https://lsp-zero.netlify.app/v3.x/blog/theprimeagens-config-from-2022.html
-- https://github.com/ThePrimeagen/init.lua/blob/master/lua/theprimeagen/lazy/lsp.lua
-- LSP servers to set up. Each entry may have:
--   requires = { ... }  executables that must be on $PATH for the server to be
--                       installed/enabled (e.g. the toolchain Mason needs to
--                       install it, or the language itself). Missing any of
--                       them skips the server silently; run :LspDeps to see why.
--   mason = false       don't ask Mason to install it (it's provided some other
--                       way, e.g. by your system package manager).
--   config = { ... }    overrides passed to vim.lsp.config(name, config).
--
-- Extend or override this per machine via `lsp` in lua/config/local.lua (see
-- lua/config/example_local.lua).
local SERVERS = {
  ts_ls = { requires = { "node", "npm" } },
  eslint = { requires = { "node", "npm" } },
  biome = { requires = { "node", "npm" } },
  graphql = {
    requires = { "node", "npm" },
    config = {
      filetypes = { "graphql", "gql", "javascript", "javascriptreact", "typescript", "typescriptreact" },
    },
  },
  ruff = { requires = { "python3" } },
  rust_analyzer = { requires = { "cargo" } },
  lua_ls = {
    config = {
      settings = {
        Lua = {
          runtime = {
            version = "LuaJIT",
          },
          diagnostics = {
            globals = { "vim", "love" },
          },
          workspace = {
            library = {
              vim.env.VIMRUNTIME,
            },
          },
        },
      },
    },
  },
}

--- Merge SERVERS with the local overrides and split them into what to install
--- with Mason, what to enable, and what was skipped (and why).
local function resolve_servers()
  local ok, local_conf = pcall(require, "config.local")
  local local_lsp = (ok and type(local_conf) == "table" and local_conf.lsp) or {}

  local all = vim.deepcopy(SERVERS)
  for name, spec in pairs(local_lsp.servers or {}) do
    if spec == false then
      all[name] = nil
    else
      all[name] = vim.tbl_deep_extend("force", all[name] or {}, spec)
    end
  end
  for _, name in ipairs(local_lsp.disable or {}) do
    all[name] = nil
  end

  local result = { mason = {}, enabled = {}, skipped = {}, configs = {} }
  local names = vim.tbl_keys(all)
  table.sort(names)
  for _, name in ipairs(names) do
    local spec = all[name]
    local missing = vim.tbl_filter(function(exe)
      return vim.fn.executable(exe) == 0
    end, spec.requires or {})

    if #missing > 0 then
      table.insert(result.skipped, { name = name, reason = "missing " .. table.concat(missing, ", ") })
    else
      table.insert(result.enabled, name)
      if spec.mason ~= false then
        table.insert(result.mason, name)
      end
      if spec.config then
        result.configs[name] = spec.config
      end
    end
  end
  return result
end

return {
  "neovim/nvim-lspconfig",
  dependencies = {
    "williamboman/mason.nvim",
    "williamboman/mason-lspconfig.nvim",
    "saghen/blink.cmp",
    "j-hui/fidget.nvim",
  },
  config = function()
    -- blink.cmp advertises the extra completion capabilities to each server
    -- (merged on top of Neovim's defaults).
    local capabilities = require("blink.cmp").get_lsp_capabilities()

    local servers = resolve_servers()

    require("fidget").setup({})
    require("mason").setup()
    require("mason-lspconfig").setup({
      ensure_installed = servers.mason,
      -- We enable servers ourselves below via vim.lsp.enable.
      automatic_enable = false,
    })

    -- Configure diagnostics
    vim.diagnostic.config({
      virtual_text = true,
      signs = {
        text = {
          [vim.diagnostic.severity.ERROR] = " ",
          [vim.diagnostic.severity.WARN] = " ",
          [vim.diagnostic.severity.HINT] = " ",
          [vim.diagnostic.severity.INFO] = " ",
        },
      },
      underline = true,
      update_in_insert = false,
      severity_sort = true,
      float = {
        focusable = true,
        style = "minimal",
        border = "rounded",
      }
    })

    vim.keymap.set('n', 'K', function()
      vim.lsp.buf.hover({
        border = {
          { " ", "NormalFloat" },
          { " ", "NormalFloat" },
          { " ", "NormalFloat" },
          { " ", "NormalFloat" },
          { " ", "NormalFloat" },
          { " ", "NormalFloat" },
          { " ", "NormalFloat" },
          { " ", "NormalFloat" },
        },
      })
    end, { desc = 'Hover' })


    -- Native LSP config (nvim 0.11+). nvim-lspconfig ships the base server
    -- definitions (cmd/root markers/filetypes) under its `lsp/` runtime dir;
    -- vim.lsp.config() layers our overrides on top and vim.lsp.enable() starts them.

    -- Defaults applied to every server.
    vim.lsp.config("*", {
      capabilities = capabilities,
    })

    -- Per-server overrides (from the SERVERS table and lua/config/local.lua).
    for name, config in pairs(servers.configs) do
      vim.lsp.config(name, config)
    end

    -- Biome fix-all on save is handled by conform.nvim (biome-check), so we
    -- don't wire up an LSP autocmd for it here.

    -- ESLint provides a buffer-local LspEslintFixAll command via its base
    -- on_attach; run it on save without overriding that on_attach. This only
    -- fires in buffers ESLint actually attached to, which (see below) means
    -- buffers in a real ESLint project.
    vim.api.nvim_create_autocmd("LspAttach", {
      callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        if client and client.name == "eslint" then
          vim.api.nvim_create_autocmd("BufWritePre", {
            buffer = args.buf,
            command = "LspEslintFixAll",
          })
        end
      end,
    })

    -- Biome and ESLint are both enabled (when node/npm exist): lspconfig's base
    -- definitions set `workspace_required = true` and a `root_dir` that
    -- searches upward from *the buffer's own file* for that tool's config,
    -- declining to attach when there isn't one. So each server attaches only
    -- in the projects that actually use it, and a Biome package and an ESLint
    -- package can be open in the same session.
    --
    -- (Previously this picked one of the two once at startup based on the cwd,
    -- which meant launching nvim from a monorepo root or from ~ locked the
    -- whole session to the wrong server.)
    vim.lsp.enable(servers.enabled)

    vim.api.nvim_create_user_command("LspDeps", function()
      local lines = { "Enabled: " .. table.concat(servers.enabled, ", ") }
      for _, skip in ipairs(servers.skipped) do
        table.insert(lines, ("Skipped %s (%s)"):format(skip.name, skip.reason))
      end
      vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "LSP servers" })
    end, { desc = "Show which LSP servers were enabled or skipped for missing dependencies" })
  end
}
