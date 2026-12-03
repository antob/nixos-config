-- Minimal config. Keys and options follow the workstation config (~/Projects/nvim-config).
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

local o = vim.opt
o.autowrite = true
o.breakindent = true
o.clipboard = "unnamedplus"
o.confirm = true
o.cursorline = true
o.expandtab = true
o.fillchars = { eob = " " }
o.grepprg = "rg --vimgrep"
o.grepformat = "%f:%l:%c:%m"
o.ignorecase = true
o.laststatus = 3
o.linebreak = true
o.list = true
o.mouse = "a"
o.number = true
o.relativenumber = true
o.scrolloff = 4
o.shiftround = true
o.shiftwidth = 2
o.shortmess:append("sI")
o.showmode = false
o.sidescrolloff = 8
o.signcolumn = "yes"
o.smartcase = true
o.smartindent = true
o.splitbelow = true
o.splitright = true
o.tabstop = 2
o.timeoutlen = 300
o.undofile = true
o.undolevels = 10000
o.updatetime = 200
o.wildoptions:append("fuzzy")
o.winborder = "rounded"
o.wrap = false

local function map(mode, lhs, rhs, desc)
  vim.keymap.set(mode, lhs, rhs, { desc = desc, silent = true })
end

-- movement
vim.keymap.set({ "n", "x" }, "j", "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })
vim.keymap.set({ "n", "x" }, "k", "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
map("n", "<C-d>", "<C-d>zz")
map("n", "<C-u>", "<C-u>zz")
map("n", "n", "nzzzv", "Next match")
map("n", "N", "Nzzzv", "Prev match")

-- windows, buffers, tabs
map("n", "<C-h>", "<C-w>h", "Window left")
map("n", "<C-j>", "<C-w>j", "Window down")
map("n", "<C-k>", "<C-w>k", "Window up")
map("n", "<C-l>", "<C-w>l", "Window right")
map("n", "<S-h>", "<CMD>bprevious<CR>", "Prev buffer")
map("n", "<S-l>", "<CMD>bnext<CR>", "Next buffer")
map("n", "<leader>bd", "<CMD>bdelete<CR>", "Delete buffer")
map("n", "<leader>-", "<CMD>split<CR>", "Split below")
map("n", "<leader>|", "<CMD>vsplit<CR>", "Split right")
map("n", "<leader>\\", "<CMD>vsplit<CR>", "Split right")
map("n", "<leader><tab><tab>", "<CMD>tabnew<CR>", "New tab")
map("n", "<leader><tab>c", "<CMD>tabclose<CR>", "Close tab")
map("n", "<leader><tab>]", "<CMD>tabnext<CR>", "Next tab")
map("n", "<leader><tab>[", "<CMD>tabprevious<CR>", "Previous tab")

-- editing
map("n", "<A-j>", "<CMD>m .+1<CR>==", "Move line down")
map("n", "<A-k>", "<CMD>m .-2<CR>==", "Move line up")
map("x", "<A-j>", ":m '>+1<CR>gv=gv", "Move selection down")
map("x", "<A-k>", ":m '<-2<CR>gv=gv", "Move selection up")
map("x", "<", "<gv", "Indent left")
map("x", ">", ">gv", "Indent right")
map("n", "U", "<C-r>", "Redo")
map({ "i", "n" }, "<Esc>", "<CMD>noh<CR><Esc>", "Clear highlights")
map("n", "<leader>cd", vim.diagnostic.open_float, "Line diagnostics")

-- find and grep (native, no picker plugin)
vim.keymap.set("n", "<leader><space>", ":find ", { desc = "Find file" })
vim.keymap.set("n", "<leader>/", ":silent grep ", { desc = "Grep" })
map("n", "<leader>,", "<CMD>ls<CR>:b<Space>", "Buffers")

-- autocmds
local aug = vim.api.nvim_create_augroup("minimal", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", {
  group = aug,
  callback = function()
    vim.hl.on_yank()
  end,
})
vim.api.nvim_create_autocmd("VimResized", {
  group = aug,
  command = "tabdo wincmd =",
})
vim.api.nvim_create_autocmd("BufReadPost", {
  group = aug,
  callback = function(ev)
    local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
    if vim.bo[ev.buf].filetype ~= "gitcommit" and mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})
vim.api.nvim_create_autocmd("BufWritePre", {
  group = aug,
  callback = function(ev)
    if not ev.match:match("^%w%w+:[\\/][\\/]") then
      vim.fn.mkdir(vim.fn.fnamemodify(vim.uv.fs_realpath(ev.match) or ev.match, ":p:h"), "p")
    end
  end,
})
vim.api.nvim_create_autocmd("FileType", {
  group = aug,
  pattern = { "help", "man", "qf", "checkhealth" },
  callback = function(ev)
    vim.bo[ev.buf].buflisted = false
    vim.keymap.set("n", "q", "<CMD>close<CR>", { buffer = ev.buf, silent = true })
  end,
})
vim.api.nvim_create_autocmd("FileType", {
  group = aug,
  callback = function(ev)
    if pcall(vim.treesitter.start, ev.buf) then
      vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
      vim.wo[0][0].foldmethod = "expr"
    end
  end,
})
vim.o.foldlevel = 99

vim.filetype.add({
  extension = { env = "dotenv" },
  filename = { [".env"] = "dotenv" },
  pattern = { ["%.env%.[%w_.-]+"] = "dotenv" },
})

-- plugins
require("catppuccin").setup({
  flavour = "mocha",
  transparent_background = true,
  integrations = { gitsigns = true, mini = { enabled = true } },
})
vim.cmd.colorscheme("catppuccin-mocha")

require("mini.icons").setup()
require("mini.pairs").setup()
require("mini.statusline").setup()

require("oil").setup({
  default_file_explorer = true,
  columns = { "permissions", "icon" },
  float = { max_width = 0.7, max_height = 0.6, border = "rounded" },
  keymaps = {
    ["q"] = { "actions.close", mode = "n" },
    ["<leader>o"] = { "actions.close", mode = "n" },
  },
})
map("n", "<leader>o", "<CMD>Oil<CR>", "File browser (Oil)")

require("quicker").setup()
map("n", "<leader>xq", function()
  require("quicker").toggle()
end, "Quickfix list")
map("n", "<leader>xl", function()
  require("quicker").toggle({ loclist = true })
end, "Location list")

require("gitsigns").setup({
  signcolumn = true,
  on_attach = function(buf)
    local gs = require("gitsigns")
    local function bmap(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc, silent = true })
    end
    bmap("n", "]h", function()
      if vim.wo.diff then
        vim.cmd.normal({ "]c", bang = true })
      else
        gs.nav_hunk("next")
      end
    end, "Next hunk")
    bmap("n", "[h", function()
      if vim.wo.diff then
        vim.cmd.normal({ "[c", bang = true })
      else
        gs.nav_hunk("prev")
      end
    end, "Prev hunk")
    bmap({ "n", "x" }, "<leader>ghs", ":Gitsigns stage_hunk<CR>", "Stage hunk")
    bmap({ "n", "x" }, "<leader>ghr", ":Gitsigns reset_hunk<CR>", "Reset hunk")
    bmap("n", "<leader>ghp", gs.preview_hunk_inline, "Preview hunk")
    bmap("n", "<leader>ghb", function()
      gs.blame_line({ full = true })
    end, "Blame line")
    bmap("n", "<leader>ghd", gs.diffthis, "Diff this")
    bmap({ "o", "x" }, "ih", ":<C-u>Gitsigns select_hunk<CR>", "Select hunk")
  end,
})
