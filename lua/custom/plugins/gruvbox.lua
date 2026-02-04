return {
  {
    'ellisonleao/gruvbox.nvim',
    priority = 1000, -- Make sure to load this before all the other start plugins.
    config = function()
      require('gruvbox').setup {
        contrast = 'hard', -- can be "hard", "soft" or empty string
        palette_overrides = {},
        overrides = {},
        dim_inactive = false,
        transparent_mode = false,
      }

      -- Set the background to light
      vim.o.background = 'dark'

      -- Load the colorscheme
      vim.cmd.colorscheme 'gruvbox'
    end,
  },
}
