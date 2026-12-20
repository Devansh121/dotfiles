-- GitHub PR review inside Neovim. Uses the `gh` CLI's login, so no extra token.
-- Docs: https://github.com/pwntester/octo.nvim   (`:h octo`, or press <CR> in any octo buffer)
--
-- Local leader is "\" (remap.lua leaves it unset), so octo's "<localleader>ca" means "\ca".
--
--   <leader>or   PRs waiting for my review (every repo)
--   <leader>op   open PRs in this repo; <CR> opens the PR (description, checks, threads)
--   <leader>ov   start or resume a review of the PR (from a PR buffer, or on the PR's branch)
--   <leader>oo   every Octo command in a picker
--
-- In the review tab (left = base, right = PR head):
--   ]q / [q      next / previous file          \e  focus file list   \b  hide it
--   \ca          comment on the line, or on the visual selection
--   \sa          suggest a change ("suggestion" block the author can apply)
--   ]c / [c      next / previous comment thread  \<space>  toggle "viewed"
--   \vs          submit: <C-a> approve, <C-m> comment, <C-r> request changes
--   <C-c>        close the review tab (pending comments stay as a draft on GitHub)
--
-- In a PR buffer: \po checks the PR out into ../<repo>-pr-<n> (see pr_worktree below).

-- octo's "checkout PR" runs `gh pr checkout`, which switches the current checkout to the
-- PR branch. office-code main checkouts must stay on their base branch, so this puts the PR
-- in a sibling worktree instead, the same layout the PR review skill uses:
--   git fetch origin +pull/<n>/head:pr-<n>  &&  git worktree add ../<repo>-pr-<n> pr-<n>
-- and opens it in a new tab with :tcd there, so LSP, Telescope and gf see the PR's code.
-- If the worktree already exists it is fast-forwarded to the PR's latest head.
local function pr_worktree(number)
  number = tonumber(number)
  local function notify(msg, level)
    vim.notify("octo: " .. msg, level or vim.log.levels.INFO)
  end

  -- The main checkout, even when nvim is already inside one of its worktrees.
  local common = vim.fn.systemlist({ "git", "rev-parse", "--path-format=absolute", "--git-common-dir" })[1]
  if vim.v.shell_error ~= 0 or not common or vim.fs.basename(common) ~= ".git" then
    notify("not inside a normal git checkout, can't place a worktree", vim.log.levels.ERROR)
    return
  end
  local main = vim.fs.dirname(common)
  local path = ("%s/%s-pr-%d"):format(vim.fs.dirname(main), vim.fs.basename(main), number)
  local branch = "pr-" .. number

  local function open()
    vim.cmd.tabnew()
    vim.cmd.tcd(vim.fn.fnameescape(path))
    vim.cmd.edit(".")
    notify(("PR #%d is in %s (this tab only)"):format(number, path))
  end
  -- Runs a git command off the main loop; on_ok/on_fail get called back on the main loop.
  local function git(args, on_ok, on_fail)
    vim.system(vim.list_extend({ "git" }, args), { text = true }, vim.schedule_wrap(function(r)
      if r.code == 0 then
        on_ok()
      elseif on_fail then
        on_fail(r.stderr)
      else
        notify(("git %s failed:\n%s"):format(table.concat(args, " "), r.stderr), vim.log.levels.ERROR)
      end
    end))
  end

  if vim.uv.fs_stat(path) then
    local stale = function(err)
      notify(("%s not updated to the PR's latest head, opening as is:\n%s"):format(path, err), vim.log.levels.WARN)
      open()
    end
    git({ "-C", path, "fetch", "origin", ("pull/%d/head"):format(number) }, function()
      git({ "-C", path, "merge", "--ff-only", "FETCH_HEAD" }, open, stale)
    end, stale)
    return
  end

  notify(("fetching PR #%d into %s ..."):format(number, path))
  git({ "-C", main, "fetch", "origin", ("+pull/%d/head:%s"):format(number, branch) }, function()
    git({ "-C", main, "worktree", "add", path, branch }, open)
  end)
end

-- A key that can't be typed: how to switch off an octo picker key (blank lhs isn't allowed there).
local off = "<Plug>(octo-key-disabled)"

return {
  "pwntester/octo.nvim",
  cmd = "Octo",
  dependencies = {
    "nvim-lua/plenary.nvim",
    "nvim-telescope/telescope.nvim",
    "nvim-tree/nvim-web-devicons", -- file-panel icons (Hack Nerd Font has the glyphs)
  },
  keys = {
    { "<leader>or", "<cmd>Octo search is:pr is:open review-requested:@me<cr>", desc = "Octo: PRs awaiting my review" },
    { "<leader>op", "<cmd>Octo pr list<cr>", desc = "Octo: open PRs in this repo" },
    { "<leader>ov", "<cmd>Octo review<cr>", desc = "Octo: start/resume review" },
    { "<leader>oo", "<cmd>Octo<cr>", desc = "Octo: all commands" },
  },
  opts = {
    picker = "telescope",
    enable_builtin = true, -- bare :Octo opens a picker of every command
    picker_config = {
      mappings = {
        -- <C-r> in the PR list merged the selected PR at once, no confirmation, and <C-r> is
        -- easy to hit in a Telescope prompt. Merge with :Octo pr merge when you mean it.
        merge_pr = { lhs = off, desc = "disabled" },
      },
    },
    mappings = {
      pull_request = {
        -- One-key merges from the PR buffer are off for the same reason. :Octo pr merge
        -- [squash|rebase] and the <CR> menu still merge.
        merge_pr = { lhs = "" },
        squash_and_merge_pr = { lhs = "" },
        rebase_and_merge_pr = { lhs = "" },
        merge_pr_stack = { lhs = "" },
        merge_pr_queue = { lhs = "" },
        squash_and_merge_queue = { lhs = "" },
        rebase_and_merge_queue = { lhs = "" },
        -- Stack checkout still switches the current checkout (not routed through pr_worktree).
        checkout_stack = { lhs = "" },
      },
    },
  },
  config = function(_, opts)
    require("octo").setup(opts)
    -- Every octo checkout path (picker <C-o>, \po, :Octo pr checkout) calls this one function.
    require("octo.utils").checkout_pr = pr_worktree
  end,
}
