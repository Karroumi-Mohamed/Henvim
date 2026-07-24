return {
  'github/copilot.vim',
  init = function()
    -- FIX FREEZE: copilot.vim 1.59 defaults to launching its language server
    -- via `npx @github/copilot-language-server`, which downloads the package
    -- from the network at startup and hangs on npx's hidden install prompt —
    -- freezing every :Copilot command. Setting this to false disables npx and
    -- uses the language server bundled with the plugin. Must run before load.
    vim.g.copilot_npx_command = false
  end,
  config = function()
    -- Disable default <Tab> keybind for copilot
    vim.g.copilot_no_tab_map = true

    -- Map Shift+Tab (<S-Tab>) to accept copilot suggestion
    vim.keymap.set('i', '<S-Tab>', 'copilot#Accept("\\<CR>")', {
      expr = true,
      replace_keycodes = false,
      silent = true,
    })
  end,
}
