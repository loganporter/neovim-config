local M = {}

-- Yank the branch of nvim's working directory (not the current buffer's file).
-- Written to "+ so it reaches the system clipboard; with clipboard=unnamedplus
-- that's also what a plain `p` pastes.
function M.copy_branch()
  local result = vim.system({ "git", "branch", "--show-current" }, { cwd = vim.fn.getcwd(), text = true }):wait()
  if result.code ~= 0 then
    vim.notify("Not a git repository", vim.log.levels.WARN)
    return
  end
  local branch = vim.trim(result.stdout)
  -- --show-current prints nothing on a detached HEAD
  if branch == "" then
    vim.notify("Detached HEAD, no branch to copy", vim.log.levels.WARN)
    return
  end
  vim.fn.setreg("+", branch)
  vim.notify("Copied branch: " .. branch)
end

-- Open GitGraph as a regular listed buffer. It comes up unlisted and flagged
-- modified, which hides it from the buffer line and trips the "unsaved changes"
-- prompt on quit.
function M.open_gitgraph(args)
  require("gitgraph").draw({}, args)
  local buf = vim.api.nvim_get_current_buf()
  vim.bo[buf].buflisted = true
  vim.bo[buf].modified = false
end

local function git(args)
  local r = vim.system(vim.list_extend({ "git" }, args), { cwd = vim.fn.getcwd(), text = true }):wait()
  return r.code == 0 and vim.trim(r.stdout) or nil
end

-- Resolve the repo's main branch: origin/HEAD's target, else main, else master.
-- Prefers the local branch, falling back to the remote-tracking ref.
local function main_ref()
  local candidates = {}
  local origin_head = git({ "symbolic-ref", "--short", "refs/remotes/origin/HEAD" })
  if origin_head then
    table.insert(candidates, (origin_head:gsub("^origin/", "")))
  end
  vim.list_extend(candidates, { "main", "master" })
  for _, name in ipairs(candidates) do
    for _, ref in ipairs({ name, "origin/" .. name }) do
      if git({ "rev-parse", "--verify", "--quiet", ref .. "^{commit}" }) then
        return ref
      end
    end
  end
end

-- GitGraph of just HEAD and the main branch. git log draws both histories, so
-- the fork point shows up wherever the branch left main, old or recent.
function M.open_gitgraph_vs_main(max_count)
  if not git({ "rev-parse", "--git-dir" }) then
    vim.notify("Not a git repository", vim.log.levels.WARN)
    return
  end
  local main = main_ref()
  if not main then
    vim.notify("Could not find a main/master branch", vim.log.levels.WARN)
    return
  end
  M.open_gitgraph({
    all = false,
    revision_range = "HEAD " .. vim.fn.shellescape(main),
    max_count = max_count,
  })
end

return M
