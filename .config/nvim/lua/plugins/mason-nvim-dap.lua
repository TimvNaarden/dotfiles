return {
  {
    "jay-babu/mason-nvim-dap.nvim",
    event = "VeryLazy",
    dependencies = {
      "williamboman/mason.nvim",
      "mfussenegger/nvim-dap",
    },
    opts = {
      handlers = {
        coreclr = function() end, -- nvim-dap.lua owns coreclr, the default adds a second "NetCoreDbg: Launch" entry
      },
    },
  },
}
