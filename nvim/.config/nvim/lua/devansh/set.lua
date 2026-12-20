-- Editor options (the "sets" from the transcript)

vim.opt.guicursor = ""            -- fat block cursor in every mode

vim.opt.nu = true                 -- line numbers
vim.opt.relativenumber = true     -- relative numbers (jump with 9k / 5j etc.)

-- 4-space indentation
vim.opt.tabstop = 4
vim.opt.softtabstop = 4
vim.opt.shiftwidth = 4
vim.opt.expandtab = true

vim.opt.smartindent = true

vim.opt.wrap = false              -- no line wrapping

-- No swap/backup files; use a persistent undo history instead (see undotree)
vim.opt.swapfile = false
vim.opt.backup = false
vim.opt.undodir = os.getenv("HOME") .. "/.vim/undodir"
vim.opt.undofile = true

vim.opt.hlsearch = false          -- don't keep matches highlighted
vim.opt.incsearch = true          -- but do highlight incrementally while typing

vim.opt.termguicolors = true      -- 24-bit color

vim.opt.scrolloff = 8             -- keep 8 lines visible above/below cursor
vim.opt.signcolumn = "yes"        -- always show the sign column (avoids text shifting)
vim.opt.isfname:append("@-@")

vim.opt.updatetime = 50           -- faster response for diagnostics/CursorHold

vim.opt.colorcolumn = "80"        -- ruler at column 80

-- Give leader chords more time before keys fall back to their plain meaning
vim.opt.timeoutlen = 2000

-- Re-even split windows whenever the terminal resizes (e.g. zooming a Terminator pane),
-- in every tab, like <C-w>= by hand. Nvim keeps the old sizes otherwise, so an octo review
-- opened in a half-width pane stays lopsided after zooming. Windows marked winfixheight /
-- winfixwidth (octo's file list) keep their size; floats aren't touched.
-- nvim_win_call visits each tab without switching to it, so no TabEnter/BufEnter fires.
vim.api.nvim_create_autocmd("VimResized", {
  group = vim.api.nvim_create_augroup("devansh_rebalance", { clear = true }),
  callback = function()
    for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
      vim.api.nvim_win_call(vim.api.nvim_tabpage_get_win(tab), function()
        vim.cmd("wincmd =")
      end)
    end
  end,
})
