return {
  {
    "mfussenegger/nvim-dap",
    config = function(_, _)
      local map = vim.keymap.set
      map("n", "<leader>db", "<cmd> DapToggleBreakpoint <CR>", { desc = "Add breakpoint at line" })
      map("n", "<leader>dr", "<cmd> DapContinue <CR>", { desc = "Start or continue the debugger" })

      local dap = require "dap"

      dap.adapters["pwa-node"] = {
        type = "server",
        host = "127.0.0.1",
        port = 8123,
        executable = {
          command = "js-debug-adapter",
        },
      }
      dap.adapters.coreclr = {
        type = "executable",
        command = vim.fn.exepath "netcoredbg",
        args = { "--interpreter=vscode" },
      }
      dap.adapters.codelldb = {
        type = "executable",
        command = "codelldb",
      }
      for _, language in ipairs { "typescript", "javascript" } do
        dap.configurations[language] = {
          {
            type = "pwa-node",
            request = "launch",
            name = "Launch file",
            program = "${file}",
            cwd = "${workspaceFolder}",
            runtimeExecutable = "node",
          },
        }
      end

      dap.configurations.cpp = {
        {
          name = "Launch file",
          type = "codelldb",
          request = "launch",
          program = function()
            return vim.fn.input("Path to executable: ", vim.fn.getcwd() .. "/", "file")
          end,
          cwd = "${workspaceFolder}",
          stopOnEntry = false,
        },
      }
      dap.configurations.c = dap.configurations.cpp

      dap.configurations.cs = {
        {
          type = "coreclr",
          name = "Launch project",
          request = "launch",
          -- Builds the *.csproj in cwd and returns bin/Debug/<tfm>/<csproj name>.dll
          program = function()
            local csproj = vim.fn.glob(vim.fn.getcwd() .. "/*.csproj", false, true)[1]
            if not csproj then
              return vim.fn.input("Path to dll: ", vim.fn.getcwd() .. "/bin/Debug/", "file")
            end
            local result = vim.system({ "dotnet", "build", csproj, "-c", "Debug" }, { text = true }):wait()
            if result.code ~= 0 then
              vim.notify(result.stdout, vim.log.levels.ERROR, { title = "dotnet build" })
              return require("dap").ABORT
            end
            local name = vim.fn.fnamemodify(csproj, ":t:r")
            return vim.fn.glob(vim.fn.getcwd() .. "/bin/Debug/*/" .. name .. ".dll", false, true)[1]
          end,
          cwd = "${workspaceFolder}", -- same as dotnet run, so relative paths like Context/Orderbestand.txt resolve
        },
      }
    end,
  },
}
