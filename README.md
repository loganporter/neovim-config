# Neovim Setup

## Prerequisites

Install the latest version of Neovim

```bash
brew install neovim
```

and install ripgrep

```bash
brew install ripgrep
```

and lazygit

```bash
brew install lazygit
```

and lazydocker, opened in a float by `<leader>lc` (optional -- everything else works without it)

```bash
brew install lazydocker
```

and resterm, the terminal API client driven by `<leader>rr` (optional -- everything else works without it)

```bash
brew install resterm
```

and tree-sitter (the `tree-sitter` library is used by Neovim itself; the `tree-sitter-cli` is required by nvim-treesitter `main` to compile parsers locally — parsers are no longer bundled with the plugin)

```bash
brew install tree-sitter tree-sitter-cli
```

Then create the config directory

```bash
mkdir ~/.config/nvim
```

and then clone the git config

```bash
git clone <https://the.repo.....>
```

finally, open Neovim with the following command

```bash
nvim
```

## Optional Configuration

This configuration includes an example file for local settings that will not be tracked by git. You can use this to override default settings on a specific machine.

Copy the example file:

```bash
cp lua/config/example_local.lua lua/config/local.lua
```

Then, edit `lua/config/local.lua` to enable or disable features.

### Disable lazy.nvim auto-update

To disable the automatic update checker for `lazy.nvim`, open `lua/config/local.lua` and uncomment the `disable_lazy_update_checker` line:

```lua
return {
  -- To disable lazy.nvim's auto update checker, uncomment the following line
  disable_lazy_update_checker = true,
}
```

### LSP servers

LSP servers are defined in `lua/plugins/lsp.lua`. Each server lists the executables it needs (e.g. `node`/`npm` for `ts_ls`, `python3` for `ruff`, `cargo` for `rust_analyzer`); if any are missing on the current machine the server is neither installed by Mason nor enabled. Run `:LspDeps` to see which servers were enabled or skipped and why.

To add, override, or disable servers on one machine, add an `lsp` table to `lua/config/local.lua`:

```lua
return {
  lsp = {
    servers = {
      gopls = { requires = { "go" } },                   -- add a server (installed via Mason)
      clangd = { mason = false, requires = { "clangd" } }, -- use a server already on $PATH
    },
    disable = { "eslint" },                              -- turn off a default server
  },
}
```
