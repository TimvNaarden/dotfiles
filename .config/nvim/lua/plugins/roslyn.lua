-- Roslyn is the one language server on the native vim.lsp client, everything else goes through coc
local function on_attach(client, bufnr)
  local function map(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
  end

  -- Same keys as coc.lua, these buffer maps shadow its global <Plug>(coc-*) ones
  map("n", "gd", vim.lsp.buf.definition, "Go to definition")
  map("n", "gy", vim.lsp.buf.type_definition, "Go to type definition")
  map("n", "gi", vim.lsp.buf.implementation, "Go to implementation")
  map("n", "gr", vim.lsp.buf.references, "References")
  map("n", "K", vim.lsp.buf.hover, "Hover")
  map("n", "<leader>cr", vim.lsp.buf.rename, "Rename symbol")
  map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, "Code action")
  map("n", "<leader>cf", vim.lsp.buf.format, "Format buffer")
  map("n", "[g", function() vim.diagnostic.jump { count = -1, float = true } end, "Previous diagnostic")
  map("n", "]g", function() vim.diagnostic.jump { count = 1, float = true } end, "Next diagnostic")

  vim.lsp.completion.enable(true, client.id, bufnr, { autotrigger = true })
  vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
  vim.bo[bufnr].completeopt = "menuone,noselect,popup" -- noselect like suggest.noselect in coc-settings.json

  local function pum()
    return vim.fn.pumvisible() == 1
  end
  local function back_space()
    local col = vim.fn.col "." - 1
    return col == 0 or vim.fn.getline("."):sub(col, col):match "%s" ~= nil
  end

  -- coc.lua's <TAB>/<S-TAB>/<CR> drive coc's own popup, which is not open in this buffer
  vim.keymap.set("i", "<TAB>", function()
    if pum() then
      return "<C-n>"
    elseif back_space() then
      return "<TAB>"
    end
    vim.lsp.completion.get()
    return ""
  end, { buffer = bufnr, expr = true, silent = true })
  vim.keymap.set("i", "<S-TAB>", function()
    return pum() and "<C-p>" or "<C-h>"
  end, { buffer = bufnr, expr = true, silent = true })
  vim.keymap.set("i", "<CR>", function()
    if pum() and vim.fn.complete_info({ "selected" }).selected ~= -1 then
      return "<C-y>"
    end
    return pum() and "<C-e><CR>" or "<CR>"
  end, { buffer = bufnr, expr = true, silent = true })
end

return {
  {
    "seblyng/roslyn.nvim",
    ft = "cs",
    init = function()
      -- coc still attaches its word sources to cs buffers and pops a second menu over Roslyn's
      vim.api.nvim_create_autocmd("FileType", {
        pattern = "cs",
        callback = function()
          vim.b.coc_enabled = 0
        end,
      })

      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(args)
          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if client and client.name == "roslyn" then
            on_attach(client, args.buf)
          end
        end,
      })
    end,
    config = function()
      vim.diagnostic.config { virtual_text = true } -- off by default since nvim 0.11, coc-settings.json has it on

      require("roslyn").setup {
        config = {
          settings = {
            ["csharp|completion"] = {
              dotnet_show_completion_items_from_unimported_namespaces = true,
            },
            ["csharp|inlay_hints"] = {
              csharp_enable_inlay_hints_for_implicit_variable_types = true,
            },
          },
        },
      }
    end,
  },
}
