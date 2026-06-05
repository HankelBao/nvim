-- vtsls handles ALL TypeScript/JavaScript, including the TS inside .vue files
-- (via the @vue/typescript-plugin global plugin). Tuned for fluent TS:
-- big memory ceiling, no node_modules auto-import crawling, no inlay hints.

local vue_plugin = {
  name = "@vue/typescript-plugin",
  -- Must point at the @vue/language-server PACKAGE dir (plugin resolved relative to it).
  location = "/usr/lib/node_modules/@vue/language-server",
  languages = { "vue" },
  configNamespace = "typescript",
}

return {
  cmd = { "vtsls", "--stdio" },
  filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact", "vue" },
  root_markers = { "tsconfig.json", "jsconfig.json", "package.json", ".git" },
  settings = {
    vtsls = {
      tsserver = {
        globalPlugins = { vue_plugin },
        -- Single biggest fluency win: default 3072MB is too low for app + node_modules.
        maxTsServerMemory = 8192,
      },
      experimental = {
        completion = {
          enableServerSideFuzzyMatch = true, -- filter completions server-side
          entriesLimit = 50,                 -- don't ship thousands of items per keystroke
        },
        maxInlayHintLength = 30,
      },
    },
    typescript = {
      preferences = {
        includePackageJsonAutoImports = "off", -- stop crawling every dep for auto-imports
      },
      workspaceSymbols = { excludeLibrarySymbols = true },
      -- Inlay hints force extra type resolution on every render — off for speed.
      inlayHints = {
        parameterNames = { enabled = "none" },
        parameterTypes = { enabled = false },
        variableTypes = { enabled = false },
        propertyDeclarationTypes = { enabled = false },
        functionLikeReturnTypes = { enabled = false },
        enumMemberValues = { enabled = false },
      },
    },
    -- Mirror the same JS knobs.
    javascript = {
      preferences = { includePackageJsonAutoImports = "off" },
      inlayHints = {
        parameterNames = { enabled = "none" },
        parameterTypes = { enabled = false },
        variableTypes = { enabled = false },
        propertyDeclarationTypes = { enabled = false },
        functionLikeReturnTypes = { enabled = false },
        enumMemberValues = { enabled = false },
      },
    },
  },
}
