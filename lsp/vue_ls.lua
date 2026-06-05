-- Vue Language Server v3 (hybrid is the only mode). It handles template/style/SFC
-- only and forwards TS requests to vtsls. In native LSP (no nvim-lspconfig) we MUST
-- supply the `tsserver/request` handler ourselves — without it, Vue's TypeScript
-- features silently fail to work. This is the canonical forwarding handler.

return {
  cmd = { "vue-language-server", "--stdio" },
  filetypes = { "vue" },
  root_markers = { "package.json", ".git" },
  on_init = function(client)
    client.handlers["tsserver/request"] = function(_, result, context)
      local clients = vim.lsp.get_clients({ bufnr = context.bufnr, name = "vtsls" })
      if #clients == 0 then
        vim.notify(
          "Could not find `vtsls` client; `vue_ls` TS features will not work without it.",
          vim.log.levels.ERROR
        )
        return
      end
      local ts_client = clients[1]
      local param = unpack(result)
      local id, command, payload = unpack(param)
      ts_client:exec_cmd({
        title = "vue_ls_tsserver_request",
        command = "typescript.tsserverRequest",
        arguments = { command, payload },
      }, { bufnr = context.bufnr }, function(_, r)
        local response_data = { { id, r and r.body } }
        client:notify("tsserver/response", response_data)
      end)
    end
  end,
}
