return {
  {
    'mfussenegger/nvim-dap',
    dependencies = {
      'rcarriga/nvim-dap-ui',
      'theHamsta/nvim-dap-virtual-text',
    },
    config = function()
      require('dapui').setup()
      require('nvim-dap-virtual-text').setup()

      local dap, dapui = require 'dap', require 'dapui'

      dap.listeners.after.event_initialized['dapui_config'] = function()
        dapui.open()
      end
      dap.listeners.before.event_terminated['dapui_config'] = function()
        dapui.close()
      end
      dap.listeners.before.event_exited['dapui_config'] = function()
        dapui.close()
      end

      vim.keymap.set('n', '<leader>dt', function()
        dap.toggle_breakpoint()
      end, { desc = 'Toggle [D]ebugger Breakpoin[t]' })
      vim.keymap.set('n', '<leader>dc', function()
        dap.continue()
      end, { desc = '[D]ebugger [C]ontinue' })
    end,
  },
  {
    'mfussenegger/nvim-jdtls',
  },
}