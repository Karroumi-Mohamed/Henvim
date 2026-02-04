-- Spring Boot development support for Neovim
-- Includes: file templates, Spring Boot tools, JPA/Query support
-- NOTE: Run :MasonInstall vscode-spring-boot-tools to install Spring Boot LS

return {
  -- Spring Boot Tools
  {
    'JavaHello/spring-boot.nvim',
    ft = { 'java', 'yaml', 'jproperties' },
    dependencies = {
      'mfussenegger/nvim-jdtls',
    },
    -- Use opts = {} to let the plugin auto-configure everything
    opts = {},
  },

  -- Custom Java utilities for file creation (no extra dependencies needed)
  {
    dir = vim.fn.stdpath 'config' .. '/lua/custom',
    name = 'java-utils',
    ft = 'java',
    config = function()
      require('custom.java-utils').setup()

      -- Register which-key groups for better discoverability
      local ok, wk = pcall(require, 'which-key')
      if ok then
        wk.add {
          { '<leader>j', group = '[J]ava' },
          { '<leader>sb', group = '[S]pring [B]oot', mode = 'n' },
        }
      end
    end,
  },
}
