-- Bootstrap lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
    local lazyrepo = "https://github.com/folke/lazy.nvim.git"
    local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
    if vim.v.shell_error ~= 0 then
        vim.api.nvim_echo({
            { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
            { out,                            "WarningMsg" },
            { "\nPress any key to exit..." },
        }, true, {})
        vim.fn.getchar()
        os.exit(1)
    end
end
vim.opt.rtp:prepend(lazypath)

-- Global Settings
vim.o.number = true
vim.o.relativenumber = true
vim.o.wrap = false
vim.o.tabstop = 4
vim.o.shiftwidth = 4
vim.o.swapfile = false
vim.o.winborder = "rounded"
vim.g.mapleader = " "
vim.opt.cursorline = true
vim.o.ignorecase = true
vim.o.smartindent = true
vim.o.expandtab = true
vim.o.laststatus = 3
vim.o.cmdheight = 0

vim.keymap.set('n', '<leader>fs', ':write<CR>')
vim.keymap.set('n', '<leader>q', ':wall<CR> :qall<CR>')
vim.keymap.set('n', '<leader>ff', ':lua vim.lsp.buf.format()<CR>')
vim.keymap.set('t', '<ESC>', '<C-\\><C-n>')


require("lazy").setup({
    -- Basics
    { "nvim-lua/plenary.nvim" },

    -- Themes
    { "f-person/auto-dark-mode.nvim",       opts = {} },
    { "Mofiqul/vscode.nvim",                config = function() vim.cmd("colorscheme vscode") end },
    { "projekt0n/github-nvim-theme" },
    { "savq/melange-nvim" },
    { 'Verf/deepwhite.nvim' },
    { "polirritmico/monokai-nightasty.nvim" },

    -- Files & Sessions
    {
        'stevearc/oil.nvim',
        dependencies = { { "echasnovski/mini.icons", opts = {} } },
        config = function()
            -- Declare a global function to retrieve the current directory
            function _G.get_oil_winbar()
                local bufnr = vim.api.nvim_win_get_buf(vim.g.statusline_winid)
                local dir = require("oil").get_current_dir(bufnr)
                if dir then
                    return vim.fn.fnamemodify(dir, ":~")
                else
                    -- If there is no current directory (e.g. over ssh), just show the buffer name
                    return vim.api.nvim_buf_get_name(0)
                end
            end

            require("oil").setup({
                win_options = {
                    winbar = "%!v:lua.get_oil_winbar()",
                },
            })
        end,
        keys = {
            { "-", ":Oil<CR>" },
        },
    },
    {
        "nvim-telescope/telescope.nvim",
        tag = "0.1.8",
        config = function()
            local actions = require("telescope.actions")
            require("telescope").setup({
                defaults = {
                    mappings = {
                        i = {
                            ["<esc>"] = actions.close,
                        }
                    }
                }
            })
            local builtin = require('telescope.builtin')
            local themes = require('telescope.themes')
            local ivy = themes.get_ivy()
            local dropdown = themes.get_dropdown()
            local cursor = themes.get_cursor({
                layout_config = { width = 0.5, height = 0.5 },
            })

            vim.keymap.set('n', '<leader><space>', builtin.find_files)
            vim.keymap.set('n', '<leader>s', builtin.live_grep)
            vim.keymap.set('n', 'gd', builtin.lsp_definitions)
            vim.keymap.set('n', '<leader><tab>', function() builtin.oldfiles(ivy) end)
            vim.keymap.set('n', '/', builtin.current_buffer_fuzzy_find)
        end
    },
    {
        "echasnovski/mini.sessions",
        opts = {
            autoread = true,
            directory = vim.fn.expand("~/.local/share/nvim/sessions"),
        }
    },
    {
        'akinsho/toggleterm.nvim',
        version = "*",
        config = function()
            require("toggleterm").setup({
                size = 20,
                open_mapping = [[<c-\>]],
                direction = 'horizontal',
                close_on_exit = true,
                shell = vim.o.shell,
                float_opts = {
                    border = 'curved',
                    winblend = 3,
                    highlights = {
                        border = "Normal",
                        background = "Normal",
                    },
                },
            })
        end
    },

    -- Editing
    { "petertriho/nvim-scrollbar",                  opts = {} },
    { "echasnovski/mini.bracketed",                 opts = {} },
    { "lukas-reineke/indent-blankline.nvim",        main = "ibl", opts = {} },
    { "windwp/nvim-ts-autotag",                     opts = {} },
    { "vidocqh/auto-indent.nvim",                   opts = {} },
    { "echasnovski/mini.pairs",                     opts = {} },
    { "JoosepAlviste/nvim-ts-context-commentstring" },
    {
        "numToStr/Comment.nvim",
        opts = {
            toggler = { line = '<leader>/' },
            opleader = { line = '<leader>/' },
            mappings = { basic = true },
        }
    },

    -- LSP & IDE Features
    {
        "nvim-treesitter/nvim-treesitter",
        build = ':TSUpdate',
        branch = 'master',
        config = function()
            require('nvim-treesitter.configs').setup {
                ensure_installed = { "lua", "typescript", "vue", "html", "css", "bash" },
                highlight = {
                    enable = true,
                    disable = {},
                    additional_vim_regex_highlighting = false,
                },
                indent = { enable = true, disable = {} },
            }
        end,
    },
    {
        "neovim/nvim-lspconfig",
        opts = {},
        dependencies = {
            { "mason-org/mason.nvim", opts = {} },
            'saghen/blink.cmp'
        },
        config = function()
            local vue_language_server_path = vim.fn.expand '$MASON/packages' ..
                '/vue-language-server' .. '/node_modules/@vue/language-server'
            local vue_plugin = {
                name = '@vue/typescript-plugin',
                location = vue_language_server_path,
                languages = { 'vue' },
                configNamespace = 'typescript',
                enableForWorkspaceTypeScriptVersions = true,
            }
            vim.lsp.config('vtsls', {
                settings = {
                    typescript = {
                        tsserver = {
                            maxTsServerMemory = 4096,
                        }
                    },
                    vtsls = {
                        autoUseWorkspaceTsdk = true,
                        tsserver = {
                            globalPlugins = {
                                vue_plugin,
                            },
                        }
                    }
                },
                filetypes = { 'typescript', 'javascript', 'javascriptreact', 'typescriptreact', 'vue' },
                timeout = 10000,
            })
            local capabilities = require('blink.cmp').get_lsp_capabilities()
            vim.lsp.enable({ "vue_ls", "vtsls", "lua_ls" }, { capabilities = capabilities })
        end
    },
    { "rachartier/tiny-inline-diagnostic.nvim", opts = {} },
    {
        "aznhe21/actions-preview.nvim",
        dependencies = { "nvim-telescope/telescope.nvim" },
        opts = {
            backend = { "telescope" },
            telescope = require("telescope.themes").get_cursor({
                layout_config = { width = 0.5, height = 0.5 },
                sorting_strategy = "ascending",
                prompt_prefix = "Actions: ",
            }),
        },
        keys = {
            { "<leader>a", function() require("actions-preview").code_actions() end }
        }
    },
    {
        "smjonas/inc-rename.nvim",
        opts = {},
        keys = {
            { "<leader>r", ":IncRename " }
        }
    },
    {
        "zbirenbaum/copilot.lua",
        cmd = "Copilot",
        event = "InsertEnter",
        opts = {
            suggestion = { enabled = false },
            panel = { enabled = false }
        }
    },
    {
        "coder/claudecode.nvim",
        dependencies = { "folke/snacks.nvim" },
        config = true,
    },
    {
        'saghen/blink.cmp',
        dependencies = {
            'rafamadriz/friendly-snippets',
            "fang2hou/blink-copilot",
        },
        version = '1.*',
        opts = {
            keymap = {
                preset = 'none',
                ['<Tab>'] = { 'select_next', 'snippet_forward', 'fallback' },
                ['<S-Tab>'] = { 'select_prev', 'snippet_forward', 'fallback' },
                ['<CR>'] = { 'accept', 'fallback' }
            },
            appearance = { nerd_font_variant = 'mono' },
            completion = {
                keyword = { range = 'full' },
                documentation = { auto_show = true, auto_show_delay_ms = 500 },
                list = { selection = { preselect = false, auto_insert = true } },
            },
            signature = { enabled = true },
            sources = {
                default = { 'lsp', 'path', 'copilot' },
                providers = {
                    lsp = { timeout_ms = 10000 },
                    copilot = {
                        name = "copilot",
                        module = "blink-copilot",
                        score_offset = 100,
                        async = true,
                    },
                }
            },
            fuzzy = { implementation = "rust" }
        },
    },
    {
        "sschleemilch/slimline.nvim",
        opts = {
            style = "fg",
            spaces = {
                components = '',
                left = '',
                right = ''
            }
        }
    }
}, {
    checker = { enabled = false },
    install = { missing = true, colorscheme = { "quiet" } }
})
