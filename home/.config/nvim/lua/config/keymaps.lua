local opts = { noremap = true, silent = true }

-- Basic keymaps
vim.keymap.set('i', 'jk', '<Esc>', opts)
vim.keymap.set('t', 'jk', '<Esc>', opts)
vim.keymap.set({'n', 'v'}, '<Space>', '<Nop>', { silent = true })
vim.keymap.set('n', '<C-s>', '<cmd>update<CR>', opts)

-- Disable arrows and mouse clicks
vim.keymap.set({'n', 'i'}, '<Up>', '<Nop>', opts)
vim.keymap.set({'n', 'i'}, '<Down>', '<Nop>', opts)
vim.keymap.set({'n', 'i'}, '<Left>', '<Nop>', opts)
vim.keymap.set({'n', 'i'}, '<Right>', '<Nop>', opts)
vim.keymap.set("n", "<LeftMouse>", "<Nop>")
vim.keymap.set("n", "<2-LeftMouse>", "<Nop>")
vim.keymap.set("i", "<LeftMouse>", "<Nop>")
vim.keymap.set("n", "<RightMouse>", "<Nop>")

-- Workspace navigation
vim.keymap.set("n", "<A-l>", "<cmd>tabnext<cr>", { desc = "Next Workspace" })
vim.keymap.set("n", "<A-h>", "<cmd>tabprevious<cr>", { desc = "Previous Workspace" })
vim.keymap.set("n", "<A-t>", "<cmd>tabnew<cr>", { desc = "New Workspace" })
vim.keymap.set("n", "<A-w>", "<cmd>tabclose<cr>", { desc = "Close Workspace" })
vim.keymap.set("n", "<A-1>", "1gt", { desc = "Switch to Workspace 1" })
vim.keymap.set("n", "<A-2>", "2gt", { desc = "Switch to Workspace 2" })
vim.keymap.set("n", "<A-3>", "3gt", { desc = "Switch to Workspace 3" })
vim.keymap.set("n", "<A-4>", "4gt", { desc = "Switch to Workspace 4" })
vim.keymap.set("n", "<A-5>", "5gt", { desc = "Switch to Workspace 5" })
vim.keymap.set("n", "<A-6>", "6gt", { desc = "Switch to Workspace 6" })

-- Pane navigation / management
vim.keymap.set("n", "H", "<C-w>h", { desc = "Go to Left Pane" })
vim.keymap.set("n", "J", "<C-w>j", { desc = "Go to Lower Pane" })
vim.keymap.set("n", "K", "<C-w>k", { desc = "Go to Upper Pane" })
vim.keymap.set("n", "L", "<C-w>l", { desc = "Go to Right Pane" })
vim.keymap.set("n", "<A-x>", "<C-w>q", { desc = "Close Pane" })

vim.keymap.set("n", "V", "<cmd>vsplit<cr>", { desc = "Split Vertically, creating new pane to the right" })
vim.keymap.set("n", "B", "<cmd>split<cr>", { desc = "Split Below, creating new pane below" })

vim.keymap.set("n", "<A-=>", "<C-w>=", { desc = "Equalise Panes" })

-- Buffer navigation
vim.keymap.set("n", "<C-h>", "<cmd>bprevious<cr>", { desc = "Prev Buffer" })
vim.keymap.set("n", "<C-l>", "<cmd>bnext<cr>", { desc = "Next Buffer" })
vim.keymap.set("n", "<C-q>", "<cmd>bdelete<cr>", { desc = "Close Buffer" })

-- page navigation
vim.keymap.set("n", "<A-j>", "10j", { desc = "Jump 10 lines down" })
vim.keymap.set("n", "<A-k>", "10k", { desc = "Jump 10 lines up" })

-- Terminal
vim.keymap.set("n", "<leader>th", "<cmd>new | terminal zsh<CR>")
vim.keymap.set("n", "<leader>tv", "<cmd>vnew | terminal zsh<CR>")
vim.keymap.set("t", "<Esc>", "<C-\\><C-n>")


