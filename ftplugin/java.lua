-- Java-specific configuration using nvim-jdtls
local jdtls = require 'jdtls'

-- Determine paths
local home = os.getenv 'HOME'
local mason_path = home .. '/.local/share/nvim/mason'
local jdtls_path = mason_path .. '/packages/jdtls'
local lombok_path = mason_path .. '/share/jdtls/lombok.jar'

-- Find project root
local root_markers = { 'pom.xml', 'build.gradle', 'gradlew', 'mvnw', '.git' }
local root_dir = require('jdtls.setup').find_root(root_markers)

if not root_dir then
  root_dir = vim.fn.getcwd()
end

-- Workspace directory (unique per project)
local project_name = vim.fn.fnamemodify(root_dir, ':p:h:t')
local workspace_dir = home .. '/.cache/jdtls-workspace/' .. project_name

-- Determine OS config
local os_config = 'linux'
if vim.fn.has 'mac' == 1 then
  os_config = 'mac'
elseif vim.fn.has 'win32' == 1 then
  os_config = 'win'
end

-- Find Java executable (prefer Java 17+)
local java_cmd = 'java'
local java_home = os.getenv 'JAVA_HOME'
if java_home then
  java_cmd = java_home .. '/bin/java'
end

-- Extended capabilities for nvim-cmp
local extendedClientCapabilities = jdtls.extendedClientCapabilities
extendedClientCapabilities.resolveAdditionalTextEditsSupport = true

-- Collect bundles for jdtls extensions
local bundles = {}

-- Add Spring Boot extensions if available
local spring_boot_ok, spring_boot = pcall(require, 'spring_boot')
if spring_boot_ok then
  vim.list_extend(bundles, spring_boot.java_extensions())
end

-- Main configuration
local config = {
  cmd = {
    java_cmd,
    '-Declipse.application=org.eclipse.jdt.ls.core.id1',
    '-Dosgi.bundles.defaultStartLevel=4',
    '-Declipse.product=org.eclipse.jdt.ls.core.product',
    '-Dlog.protocol=true',
    '-Dlog.level=ALL',
    '-Xmx1g',
    '--add-modules=ALL-SYSTEM',
    '--add-opens', 'java.base/java.util=ALL-UNNAMED',
    '--add-opens', 'java.base/java.lang=ALL-UNNAMED',

    -- Lombok support
    '-javaagent:' .. lombok_path,

    '-jar', vim.fn.glob(jdtls_path .. '/plugins/org.eclipse.equinox.launcher_*.jar'),
    '-configuration', jdtls_path .. '/config_' .. os_config,
    '-data', workspace_dir,
  },

  root_dir = root_dir,

  -- Add bundles for extensions (Spring Boot, etc.)
  init_options = {
    bundles = bundles,
    extendedClientCapabilities = extendedClientCapabilities,
  },

  settings = {
    java = {
      signatureHelp = { enabled = true },
      contentProvider = { preferred = 'fernflower' },
      completion = {
        favoriteStaticMembers = {
          'org.junit.Assert.*',
          'org.junit.jupiter.api.Assertions.*',
          'org.mockito.Mockito.*',
          'org.hamcrest.MatcherAssert.assertThat',
          'org.hamcrest.Matchers.*',
          'java.util.Objects.requireNonNull',
          'java.util.Objects.requireNonNullElse',
        },
        filteredTypes = {
          'com.sun.*',
          'io.micrometer.shaded.*',
          'java.awt.*',
          'jdk.*',
          'sun.*',
        },
        importOrder = {
          'java',
          'jakarta',
          'javax',
          'org',
          'com',
          '',
        },
      },
      sources = {
        organizeImports = {
          starThreshold = 9999,
          staticStarThreshold = 9999,
        },
      },
      codeGeneration = {
        toString = {
          template = '${object.className}{${member.name()}=${member.value}, ${otherMembers}}',
        },
        hashCodeEquals = {
          useJava7Objects = true,
        },
        useBlocks = true,
      },
      configuration = {
        updateBuildConfiguration = 'interactive',
        -- Add your JDK runtimes here if needed
        -- runtimes = {
        --   { name = 'JavaSE-17', path = '/path/to/jdk-17' },
        --   { name = 'JavaSE-21', path = '/path/to/jdk-21' },
        -- },
      },
      maven = {
        downloadSources = true,
      },
      implementationsCodeLens = {
        enabled = true,
      },
      referencesCodeLens = {
        enabled = true,
      },
      references = {
        includeDecompiledSources = true,
      },
      format = {
        enabled = true,
      },
    },
  },

  -- Keymaps specific to Java files
  on_attach = function(client, bufnr)
    -- jdtls-specific keymaps
    local opts = { buffer = bufnr, silent = true }

    vim.keymap.set('n', '<leader>jo', jdtls.organize_imports, vim.tbl_extend('force', opts, { desc = '[J]ava [O]rganize Imports' }))
    vim.keymap.set('n', '<leader>jv', jdtls.extract_variable, vim.tbl_extend('force', opts, { desc = '[J]ava Extract [V]ariable' }))
    vim.keymap.set('v', '<leader>jv', function() jdtls.extract_variable(true) end, vim.tbl_extend('force', opts, { desc = '[J]ava Extract [V]ariable' }))
    vim.keymap.set('n', '<leader>jC', jdtls.extract_constant, vim.tbl_extend('force', opts, { desc = '[J]ava Extract [C]onstant' }))
    vim.keymap.set('v', '<leader>jC', function() jdtls.extract_constant(true) end, vim.tbl_extend('force', opts, { desc = '[J]ava Extract [C]onstant' }))
    vim.keymap.set('v', '<leader>jm', function() jdtls.extract_method(true) end, vim.tbl_extend('force', opts, { desc = '[J]ava Extract [M]ethod' }))

    -- Test keymaps
    vim.keymap.set('n', '<leader>jt', jdtls.test_nearest_method, vim.tbl_extend('force', opts, { desc = '[J]ava [T]est Method' }))
    vim.keymap.set('n', '<leader>jT', jdtls.test_class, vim.tbl_extend('force', opts, { desc = '[J]ava [T]est Class' }))

    -- Update project config
    vim.keymap.set('n', '<leader>ju', '<cmd>JdtUpdateConfig<CR>', vim.tbl_extend('force', opts, { desc = '[J]ava [U]pdate Config' }))
  end,
}

-- Add capabilities if cmp_nvim_lsp is available
local ok, cmp_nvim_lsp = pcall(require, 'cmp_nvim_lsp')
if ok then
  config.capabilities = cmp_nvim_lsp.default_capabilities()
else
  config.capabilities = vim.lsp.protocol.make_client_capabilities()
end

-- Start jdtls
jdtls.start_or_attach(config)
