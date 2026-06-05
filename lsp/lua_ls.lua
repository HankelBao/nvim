-- Auto-discovered by Neovim from runtimepath `lsp/`. Enabled in init.lua via vim.lsp.enable().
local cache = vim.fn.stdpath("cache") .. "/lua-language-server"
return {
  -- Default log/meta path is the (root-owned) install dir; redirect to a writable cache.
  cmd = { "lua-language-server", "--logpath=" .. cache .. "/log", "--metapath=" .. cache .. "/meta" },
  filetypes = { "lua" },
  root_markers = { ".luarc.json", ".luarc.jsonc", ".stylua.toml", "stylua.toml", ".git" },
  settings = {
    Lua = {
      runtime = { version = "LuaJIT" },
      workspace = {
        checkThirdParty = false,
        library = { vim.env.VIMRUNTIME }, -- so editing this config gets vim.* completion
      },
      diagnostics = { globals = { "vim" } },
      telemetry = { enable = false },
    },
  },
}
