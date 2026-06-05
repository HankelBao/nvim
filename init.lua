-- ============================================================================
--  Neovim 0.12 — minimal config for a coding/review environment
--  Native package manager (vim.pack) + native LSP + native completion.
--  Rebuilt 2026-06-01. Previous config backed up at ~/.config/nvim-backup-20260601
-- ============================================================================

-- Leader must be set before plugins load.
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- ---------------------------------------------------------------------------
-- Options (carried over from the old config + small-screen niceties)
-- ---------------------------------------------------------------------------
local o = vim.o
o.termguicolors = true -- true color (required by themes)
o.number = true
o.relativenumber = false
o.signcolumn = "yes:2"
o.wrap = false
o.tabstop = 4
o.shiftwidth = 4
o.expandtab = true
o.smartindent = true
o.swapfile = false
o.ignorecase = true
o.smartcase = true -- case-sensitive when query has uppercase
o.cursorline = true
o.winborder = "rounded"
o.laststatus = 3 -- single global statusline
o.cmdheight = 0
o.scrolloff = 4  -- keep context around cursor on small screens
o.splitright = true
o.splitbelow = true
-- Native completion behaviour (0.12): fuzzy matching + resolve popup + no auto-select
o.completeopt = "menuone,noselect,popup,fuzzy"

-- ---------------------------------------------------------------------------
-- Plugins via vim.pack (native, Neovim 0.12). Installs to
-- stdpath('data')/site/pack/core/opt and loads synchronously.
-- ---------------------------------------------------------------------------

-- Build hook MUST be registered before the add() that installs the plugin.
vim.api.nvim_create_autocmd("PackChanged", {
    desc = "Run TSUpdate when nvim-treesitter is installed/updated",
    callback = function(ev)
        if ev.data.spec and ev.data.spec.name == "nvim-treesitter" and ev.data.kind ~= "delete" then
            if not ev.data.active then pcall(vim.cmd.packadd, "nvim-treesitter") end
            pcall(vim.cmd, "TSUpdate")
        end
    end,
})

vim.pack.add({
    -- Colorscheme (load eagerly so it's ready before first redraw)
    { src = "https://github.com/wtfox/jellybeans.nvim" },

    -- Treesitter: highlights + parser installation (main branch is the only
    -- maintained one and requires Neovim 0.12).
    { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
    { src = "https://github.com/windwp/nvim-ts-autotag" }, -- auto close/rename HTML/Vue tags

    -- Pickers, file explorer, terminal, indent guides (one big toolkit; we only
    -- enable the bits we use). Drives file-jumping + whole-project structure view.
    { src = "https://github.com/folke/snacks.nvim" },

    -- Buffer-as-filesystem editor for quick per-directory edits.
    { src = "https://github.com/stevearc/oil.nvim" },

    -- In-buffer label jumping.
    { src = "https://github.com/folke/flash.nvim" },

    -- Tiny support modules (nvim-mini org).
    { src = "https://github.com/nvim-mini/mini.icons" },
    { src = "https://github.com/nvim-mini/mini.statusline" },
    { src = "https://github.com/nvim-mini/mini.pairs" },
    { src = "https://github.com/nvim-mini/mini.files" }, -- miller-column explorer; each column is an editable buffer
    { src = "https://github.com/nvim-mini/mini.pick" },  -- fuzzy picker engine (used for the file picker)
}, { confirm = false })

-- ---------------------------------------------------------------------------
-- Colorscheme
-- ---------------------------------------------------------------------------
require("jellybeans").setup({})
vim.cmd.colorscheme("jellybeans")

-- Make the snacks pickers and the mini.files explorer use the normal editor
-- background instead of the floating-window background. Snacks picker windows
-- (list/input/preview/box) all inherit from `SnacksPicker`, and mini.files
-- floats inherit from `MiniFilesNormal`; both default to `NormalFloat`, so we
-- relink them to `Normal`. Done in a ColorScheme autocmd so it re-applies
-- whenever the theme is (re)loaded.
local function explorer_match_normal_bg()
    for _, group in ipairs({
        "SnacksPicker", "SnacksPickerList", "SnacksPickerInput",
        "SnacksPickerPreview", "SnacksPickerBox", -- snacks pickers (files/grep/etc.)
        "MiniFilesNormal",                        -- mini.files explorer
        "MiniPickNormal",                         -- mini.pick fuzzy picker
    }) do
        vim.api.nvim_set_hl(0, group, { link = "Normal" })
    end
end
vim.api.nvim_create_autocmd("ColorScheme", { callback = explorer_match_normal_bg })
explorer_match_normal_bg()

-- ---------------------------------------------------------------------------
-- Icons / statusline / autopairs
-- ---------------------------------------------------------------------------
-- No Nerd Font in this environment: use ascii/text fallbacks everywhere.
require("mini.icons").setup({ style = "ascii" })
require("mini.statusline").setup({ use_icons = false }) -- shows Git/Diag/LSP as text
require("mini.pairs").setup({})

-- ---------------------------------------------------------------------------
-- Treesitter (main branch): install parsers, then enable highlighting
-- ---------------------------------------------------------------------------
local ts_parsers = {
    "lua", "vim", "vimdoc", "query", "bash",
    "typescript", "tsx", "javascript", "vue", "css", "scss", "html",
    "json", "yaml", "toml", "markdown", "markdown_inline",
}
do
    local ok, ts = pcall(require, "nvim-treesitter")
    if ok then
        local have = require("nvim-treesitter.config").get_installed()
        local todo = vim.tbl_filter(function(p) return not vim.tbl_contains(have, p) end, ts_parsers)
        if #todo > 0 then ts.install(todo) end
    end
end

vim.api.nvim_create_autocmd("FileType", {
    desc = "Enable treesitter highlighting + indentation",
    callback = function()
        if pcall(vim.treesitter.start) then
            vim.bo.indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
    end,
})

require("nvim-ts-autotag").setup({})

-- ---------------------------------------------------------------------------
-- snacks.nvim: picker (file-jumping), explorer (whole-project tree),
-- terminal, indent guides
-- ---------------------------------------------------------------------------
require("snacks").setup({
    bigfile = { enabled = true },   -- disable heavy features on huge files
    quickfile = { enabled = true }, -- render the file before plugins load
    indent = { enabled = true },    -- subtle indent guides
    terminal = { enabled = true },
    picker = {
        enabled = true,
        -- Plain-font icon set (no Nerd Font glyphs). Tree box-drawing chars are
        -- standard Unicode and render in normal mono fonts, so they're kept.
        icons = {
            files = { dir = "> ", dir_open = "v ", file = "  " },
            ui = { live = "* ", selected = "+ ", unselected = "  " },
            git = {
                commit = "@ ",
                staged = "S",
                added = "+",
                deleted = "-",
                modified = "~",
                renamed = "R",
                unmerged = "U",
                untracked = "?",
                ignored = "!",
            },
            diagnostics = { Error = "E ", Warn = "W ", Hint = "H ", Info = "I " },
            lsp = { unavailable = "", enabled = "* ", disabled = "  ", attached = "@ " },
            kinds = {
                Array = "[] ",
                Boolean = "bool ",
                Class = "class ",
                Color = "color ",
                Constant = "const ",
                Constructor = "new ",
                Enum = "enum ",
                EnumMember = "enum ",
                Event = "event ",
                Field = "field ",
                File = "file ",
                Folder = "dir ",
                Function = "fn ",
                Interface = "iface ",
                Key = "key ",
                Keyword = "kw ",
                Method = "fn ",
                Module = "mod ",
                Namespace = "ns ",
                Null = "null ",
                Number = "num ",
                Object = "obj ",
                Operator = "op ",
                Package = "pkg ",
                Property = "prop ",
                Reference = "ref ",
                Snippet = "snip ",
                String = "str ",
                Struct = "struct ",
                Text = "text ",
                TypeParameter = "type ",
                Unit = "unit ",
                Value = "val ",
                Variable = "var ",
            },
        },
    },
})

-- ---------------------------------------------------------------------------
-- oil.nvim (quick per-directory edits, opens with "-")
-- ---------------------------------------------------------------------------
function _G.get_oil_winbar()
    local bufnr = vim.api.nvim_win_get_buf(vim.g.statusline_winid)
    local dir = require("oil").get_current_dir(bufnr)
    return dir and vim.fn.fnamemodify(dir, ":~") or vim.api.nvim_buf_get_name(0)
end

require("oil").setup({
    win_options = { winbar = "%!v:lua.get_oil_winbar()" },
})

-- ---------------------------------------------------------------------------
-- mini.files (primary file explorer, opens with <leader>e)
-- Miller-column browser where every column is a normal, editable buffer:
--   l / <CR>  go into dir or open file        h   go to parent column
--   edit a line to rename, dd to delete, yank/paste to copy/move a path
--   =         apply (synchronize) all pending edits to disk
--   q         close       g?  in-explorer help
-- Not registered as the default explorer, so oil keeps owning `-` and `nvim <dir>`.
-- ---------------------------------------------------------------------------
require("mini.files").setup({
    windows = {
        preview = true, -- live preview of the focused file/dir in the next column
        width_focus = 30,
        width_nofocus = 22,
        width_preview = 60,
    },
    options = {
        use_as_default_explorer = false,
    },
})

-- ---------------------------------------------------------------------------
-- mini.pick (fuzzy picker engine). Powers the file picker on <leader><space>
-- and <leader>f. Shells out to rg/fd/git like snacks does, so file finding is
-- effectively instant; this just keeps the file picker in the mini family.
-- ---------------------------------------------------------------------------
require("mini.pick").setup({})

-- `/` is remapped globally to the snacks "search lines" picker (see keymaps),
-- which would tear down the explorer. Each mini.files column is a real buffer,
-- so restore native `/` `?` search there with a buffer-local override.
vim.api.nvim_create_autocmd("User", {
    pattern = "MiniFilesBufferCreate",
    desc = "Restore native search inside mini.files columns",
    callback = function(args)
        local buf = args.data.buf_id
        vim.keymap.set("n", "/", "/", { buffer = buf, desc = "Search column" })
        vim.keymap.set("n", "?", "?", { buffer = buf, desc = "Search column back" })
        -- mini.files leaves <CR> unmapped (only `l`/`L` open). Map Enter to the
        -- familiar "open file & close explorer / descend into dir" behaviour.
        vim.keymap.set("n", "<CR>", function()
            MiniFiles.go_in({ close_on_file = true })
        end, { buffer = buf, desc = "Open (close on file)" })
    end,
})

-- ---------------------------------------------------------------------------
-- flash.nvim (in-buffer jumping)
-- ---------------------------------------------------------------------------
require("flash").setup({})

-- ---------------------------------------------------------------------------
-- Diagnostics (native)
-- ---------------------------------------------------------------------------
vim.diagnostic.config({
    severity_sort = true,
    underline = { severity = vim.diagnostic.severity.ERROR },
    virtual_lines = { current_line = true }, -- full diagnostic on the cursor line only
    float = { border = "rounded", source = "if_many" },
    signs = {
        text = {
            [vim.diagnostic.severity.ERROR] = "E",
            [vim.diagnostic.severity.WARN]  = "W",
            [vim.diagnostic.severity.INFO]  = "I",
            [vim.diagnostic.severity.HINT]  = "H",
        },
    },
})

-- ---------------------------------------------------------------------------
-- LSP (native: vim.lsp.config in lsp/*.lua, enabled here)
-- ---------------------------------------------------------------------------
-- Snippet capability so servers may return snippet completions.
vim.lsp.config("*", {
    root_markers = { ".git" },
    capabilities = {
        textDocument = { completion = { completionItem = { snippetSupport = true } } },
    },
})

vim.lsp.enable({ "lua_ls", "vtsls", "vue_ls" })

vim.api.nvim_create_autocmd("LspAttach", {
    desc = "Native completion + LSP keymaps",
    callback = function(args)
        local client = vim.lsp.get_client_by_id(args.data.client_id)
        local buf = args.buf
        if client and client:supports_method("textDocument/completion") then
            vim.lsp.completion.enable(true, client.id, buf, { autotrigger = true })
        end
        -- Format on save if the server can format.
        if client and client:supports_method("textDocument/formatting") then
            vim.api.nvim_create_autocmd("BufWritePre", {
                buffer = buf,
                callback = function() pcall(vim.lsp.buf.format, { async = false, timeout_ms = 3000 }) end,
            })
        end
        local map = function(m, lhs, rhs, desc)
            vim.keymap.set(m, lhs, rhs, { buffer = buf, desc = desc })
        end
        -- Definition/refs/symbols go through snacks pickers for a nicer UX.
        map("n", "gd", function() Snacks.picker.lsp_definitions() end, "Goto Definition")
        map("n", "gD", vim.lsp.buf.declaration, "Goto Declaration")
        map("n", "gr", function() Snacks.picker.lsp_references() end, "References")
        map("n", "gI", function() Snacks.picker.lsp_implementations() end, "Implementations")
        map("n", "gy", function() Snacks.picker.lsp_type_definitions() end, "Type Definition")
        map("n", "<leader>o", function() Snacks.picker.lsp_symbols() end, "Document Symbols")
        map("n", "K", vim.lsp.buf.hover, "Hover")
        map("n", "<leader>r", vim.lsp.buf.rename, "Rename")
        map({ "n", "x" }, "<leader>a", vim.lsp.buf.code_action, "Code Action")
    end,
})

-- <CR> confirms completion if the popup is open; <Tab>/<S-Tab> navigate it.
vim.keymap.set("i", "<CR>", function()
    return vim.fn.pumvisible() == 1 and "<C-y>" or "<CR>"
end, { expr = true })
vim.keymap.set("i", "<Tab>", function()
    return vim.fn.pumvisible() == 1 and "<C-n>" or "<Tab>"
end, { expr = true })
vim.keymap.set("i", "<S-Tab>", function()
    return vim.fn.pumvisible() == 1 and "<C-p>" or "<S-Tab>"
end, { expr = true })

-- ---------------------------------------------------------------------------
-- Keymaps (preserving old muscle memory)
-- ---------------------------------------------------------------------------
local k = vim.keymap.set

-- Go to file (mini.pick fuzzy file picker) — primary on <leader><space>, also <leader>f
k("n", "<leader><space>", function() MiniPick.builtin.files() end, { desc = "Find Files" })
k("n", "<leader>f", function() MiniPick.builtin.files() end, { desc = "Find Files" })
-- Everything else stays on the snacks picker
k("n", "<leader>s", function() Snacks.picker.grep() end, { desc = "Search/Grep" })
k("n", "<leader>q", function() Snacks.picker.recent() end, { desc = "Recent Files" })
k("n", "<leader>;", function() Snacks.picker.commands() end, { desc = "Commands" })
k("n", "<leader><tab>", function() Snacks.picker.buffers() end, { desc = "Buffers" })
k("n", "/", function() Snacks.picker.lines() end, { desc = "Search in Buffer" })
k("n", "<leader>d", function() Snacks.picker.diagnostics() end, { desc = "Diagnostics" })

-- File explorer (mini.files): miller columns, each an editable buffer.
-- Toggles; opens focused on the current file when it exists, else at cwd.
k("n", "<leader>e", function()
    local mf = require("mini.files")
    if mf.close() then return end
    local buf = vim.api.nvim_buf_get_name(0)
    mf.open(vim.fn.filereadable(buf) == 1 and buf or nil, true)
end, { desc = "File Explorer" })

-- oil (per-directory edits)
k("n", "-", "<cmd>Oil<cr>", { desc = "Open parent directory" })

-- Save all
k("n", "<leader>w", "<cmd>wall<cr>", { desc = "Save All" })

-- Flash jumping
k({ "n", "x", "o" }, "s", function() require("flash").jump() end, { desc = "Flash Jump" })
k({ "n", "x", "o" }, "S", function() require("flash").treesitter() end, { desc = "Flash Treesitter" })

-- Terminal (snacks); Esc leaves terminal mode
k({ "n", "t" }, "<c-\\>", function() Snacks.terminal.toggle() end, { desc = "Toggle Terminal" })
k("t", "<esc>", "<c-\\><c-n>", { desc = "Exit terminal mode" })
