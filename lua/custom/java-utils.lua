-- Java utilities for Spring Boot development
-- Custom commands for creating Java files (class, interface, enum, record, package)

local M = {}

-- Get the base source path (src/main/java or src/test/java)
local function get_source_root()
  local current_file = vim.fn.expand '%:p'
  local src_main = current_file:match '(.*/src/main/java/)'
  local src_test = current_file:match '(.*/src/test/java/)'
  if src_main or src_test then
    return src_main or src_test
  end
  -- Fallback: find from project root
  local project_root = vim.fn.findfile('pom.xml', '.;')
  if project_root == '' then
    project_root = vim.fn.findfile('build.gradle', '.;')
  end
  if project_root ~= '' then
    return vim.fn.fnamemodify(project_root, ':h') .. '/src/main/java/'
  end
  return nil
end

-- Get current package from file path
local function get_current_package()
  local current_file = vim.fn.expand '%:p:h'
  local src_root = get_source_root()
  if src_root then
    local package_path = current_file:gsub(src_root, ''):gsub('/', '.')
    -- Remove leading dot if present
    package_path = package_path:gsub('^%.', '')
    return package_path
  end
  return ''
end

-- Get base package (e.g., com.example.app from com.example.app.entity)
local function get_base_package()
  local current_package = get_current_package()
  -- Try to find base by looking for common suffixes
  local base = current_package:match '(.+)%.[^.]+$' or current_package
  -- Go up one more level if we're in a sub-package
  if base:match '%.(entity|dto|service|controller|repository|config|model)$' then
    base = base:match '(.+)%.[^.]+$' or base
  end
  return base
end

-- Convert package name to directory path
local function package_to_path(package_name, base_path)
  local path = package_name:gsub('%.', '/')
  return base_path .. path
end

-- Create Java file with template (silent mode for bulk creation)
local function create_java_file(file_type, name, package_name, extra_content, silent)
  local src_root = get_source_root()
  if not src_root then
    vim.notify('Could not find Java source root. Make sure you are in a Maven/Gradle project.', vim.log.levels.ERROR)
    return false
  end

  local dir_path = package_to_path(package_name, src_root)
  local file_path = dir_path .. '/' .. name .. '.java'

  -- Create directory if it doesn't exist
  vim.fn.mkdir(dir_path, 'p')

  -- Check if file already exists
  if vim.fn.filereadable(file_path) == 1 then
    vim.notify('File already exists: ' .. file_path, vim.log.levels.WARN)
    vim.cmd('edit ' .. file_path)
    return
  end

  -- Generate content based on file type
  local content = 'package ' .. package_name .. ';\n\n'

  if file_type == 'class' then
    content = content .. 'public class ' .. name .. ' {\n\n}\n'
  elseif file_type == 'interface' then
    content = content .. 'public interface ' .. name .. ' {\n\n}\n'
  elseif file_type == 'enum' then
    content = content .. 'public enum ' .. name .. ' {\n\n}\n'
  elseif file_type == 'record' then
    content = content .. 'public record ' .. name .. '() {\n\n}\n'
  elseif file_type == 'annotation' then
    content = content
      .. 'import java.lang.annotation.ElementType;\n'
      .. 'import java.lang.annotation.Retention;\n'
      .. 'import java.lang.annotation.RetentionPolicy;\n'
      .. 'import java.lang.annotation.Target;\n\n'
      .. '@Retention(RetentionPolicy.RUNTIME)\n'
      .. '@Target(ElementType.TYPE)\n'
      .. 'public @interface '
      .. name
      .. ' {\n\n}\n'
  -- Spring Boot specific templates
  elseif file_type == 'controller' then
    content = content
      .. 'import lombok.RequiredArgsConstructor;\n'
      .. 'import org.springframework.web.bind.annotation.RestController;\n'
      .. 'import org.springframework.web.bind.annotation.RequestMapping;\n\n'
      .. '@RestController\n'
      .. '@RequestMapping("/api")\n'
      .. '@RequiredArgsConstructor\n'
      .. 'public class '
      .. name
      .. ' {\n\n}\n'
  elseif file_type == 'service' then
    content = content
      .. 'import lombok.RequiredArgsConstructor;\n'
      .. 'import org.springframework.stereotype.Service;\n\n'
      .. '@Service\n'
      .. '@RequiredArgsConstructor\n'
      .. 'public class '
      .. name
      .. ' {\n\n}\n'
  elseif file_type == 'service_interface' then
    content = content
      .. 'public interface '
      .. name
      .. ' {\n\n}\n'
  elseif file_type == 'service_impl' then
    -- extra_content can be a table: { interface_name = "UserService", interface_package = "com.example.service" }
    local interface_name = name:gsub('Impl$', '') -- fallback: extract from impl name
    local interface_import = ''
    
    if type(extra_content) == 'table' then
      interface_name = extra_content.interface_name or interface_name
      if extra_content.interface_package then
        interface_import = 'import ' .. extra_content.interface_package .. '.' .. interface_name .. ';\n'
      end
    elseif type(extra_content) == 'string' then
      interface_name = extra_content
    end
    
    content = content
      .. interface_import
      .. 'import lombok.RequiredArgsConstructor;\n'
      .. 'import org.springframework.stereotype.Service;\n\n'
      .. '@Service\n'
      .. '@RequiredArgsConstructor\n'
      .. 'public class '
      .. name
      .. ' implements '
      .. interface_name
      .. ' {\n\n}\n'
  elseif file_type == 'repository' then
    -- extra_content can be a table: { entity_name = "User", entity_package = "com.example.entity" }
    local entity_name = name:gsub('Repository$', '') -- fallback: extract from repo name
    local entity_import = ''
    
    if type(extra_content) == 'table' then
      entity_name = extra_content.entity_name or entity_name
      if extra_content.entity_package then
        entity_import = 'import ' .. extra_content.entity_package .. '.' .. entity_name .. ';\n'
      end
    elseif type(extra_content) == 'string' then
      entity_name = extra_content
    end
    
    content = content
      .. entity_import
      .. 'import org.springframework.data.jpa.repository.JpaRepository;\n'
      .. 'import org.springframework.stereotype.Repository;\n\n'
      .. '@Repository\n'
      .. 'public interface '
      .. name
      .. ' extends JpaRepository<'
      .. entity_name
      .. ', Long> {\n\n}\n'
  elseif file_type == 'entity' then
    -- Check if BaseEntity exists in the same package
    local base_entity_path = dir_path .. '/BaseEntity.java'
    local has_base_entity = vim.fn.filereadable(base_entity_path) == 1

    if has_base_entity then
      -- Extend BaseEntity - no need for @Id
      content = content
        .. 'import jakarta.persistence.Entity;\n'
        .. 'import jakarta.persistence.Table;\n'
        .. 'import lombok.AllArgsConstructor;\n'
        .. 'import lombok.Builder;\n'
        .. 'import lombok.Getter;\n'
        .. 'import lombok.NoArgsConstructor;\n'
        .. 'import lombok.Setter;\n\n'
        .. '@Entity\n'
        .. '@Getter\n'
        .. '@Setter\n'
        .. '@Builder\n'
        .. '@NoArgsConstructor\n'
        .. '@AllArgsConstructor\n'
        .. '@Table(name = "'
        .. name:lower()
        .. '")\n'
        .. 'public class '
        .. name
        .. ' extends BaseEntity {\n\n}\n'
    else
      -- No BaseEntity - include @Id
      content = content
        .. 'import jakarta.persistence.Entity;\n'
        .. 'import jakarta.persistence.Table;\n'
        .. 'import jakarta.persistence.Id;\n'
        .. 'import jakarta.persistence.GeneratedValue;\n'
        .. 'import jakarta.persistence.GenerationType;\n'
        .. 'import lombok.AllArgsConstructor;\n'
        .. 'import lombok.Builder;\n'
        .. 'import lombok.Getter;\n'
        .. 'import lombok.NoArgsConstructor;\n'
        .. 'import lombok.Setter;\n\n'
        .. '@Entity\n'
        .. '@Getter\n'
        .. '@Setter\n'
        .. '@Builder\n'
        .. '@NoArgsConstructor\n'
        .. '@AllArgsConstructor\n'
        .. '@Table(name = "'
        .. name:lower()
        .. '")\n'
        .. 'public class '
        .. name
        .. ' {\n\n'
        .. '    @Id\n'
        .. '    @GeneratedValue(strategy = GenerationType.IDENTITY)\n'
        .. '    private Long id;\n\n'
        .. '}\n'
    end
  elseif file_type == 'dto' then
    content = content
      .. 'import lombok.Data;\n\n'
      .. '@Data\n'
      .. 'public class '
      .. name
      .. ' {\n\n}\n'
  elseif file_type == 'dto_request' then
    content = content
      .. 'import lombok.Data;\n\n'
      .. '@Data\n'
      .. 'public class '
      .. name
      .. 'Request {\n\n}\n'
  elseif file_type == 'dto_response' then
    content = content
      .. 'import lombok.Data;\n\n'
      .. '@Data\n'
      .. 'public class '
      .. name
      .. 'Response {\n\n}\n'
  elseif file_type == 'config' then
    content = content
      .. 'import org.springframework.context.annotation.Configuration;\n\n'
      .. '@Configuration\n'
      .. 'public class '
      .. name
      .. ' {\n\n}\n'
  elseif file_type == 'component' then
    content = content
      .. 'import lombok.RequiredArgsConstructor;\n'
      .. 'import org.springframework.stereotype.Component;\n\n'
      .. '@Component\n'
      .. '@RequiredArgsConstructor\n'
      .. 'public class '
      .. name
      .. ' {\n\n}\n'
  elseif file_type == 'exception' then
    -- Runtime exception (unchecked)
    content = content
      .. 'public class '
      .. name
      .. ' extends RuntimeException {\n\n'
      .. '    public '
      .. name
      .. '() {\n'
      .. '        super();\n'
      .. '    }\n\n'
      .. '    public '
      .. name
      .. '(String message) {\n'
      .. '        super(message);\n'
      .. '    }\n\n'
      .. '    public '
      .. name
      .. '(String message, Throwable cause) {\n'
      .. '        super(message, cause);\n'
      .. '    }\n\n'
      .. '    public '
      .. name
      .. '(Throwable cause) {\n'
      .. '        super(cause);\n'
      .. '    }\n'
      .. '}\n'
  elseif file_type == 'checked_exception' then
    -- Checked exception
    content = content
      .. 'public class '
      .. name
      .. ' extends Exception {\n\n'
      .. '    public '
      .. name
      .. '() {\n'
      .. '        super();\n'
      .. '    }\n\n'
      .. '    public '
      .. name
      .. '(String message) {\n'
      .. '        super(message);\n'
      .. '    }\n\n'
      .. '    public '
      .. name
      .. '(String message, Throwable cause) {\n'
      .. '        super(message, cause);\n'
      .. '    }\n\n'
      .. '    public '
      .. name
      .. '(Throwable cause) {\n'
      .. '        super(cause);\n'
      .. '    }\n'
      .. '}\n'
  end

  -- Only apply extra_content if it's a string (not used for repository which uses table)
  if extra_content and type(extra_content) == 'string' then
    content = content:gsub('\n}\n$', '\n' .. extra_content .. '\n}\n')
  end

  -- Write file
  local file = io.open(file_path, 'w')
  if file then
    file:write(content)
    file:close()
    if not silent then
      vim.notify('Created: ' .. file_path, vim.log.levels.INFO)
      vim.cmd('edit ' .. file_path)
      -- Position cursor inside the class/interface
      vim.cmd 'normal! G'
      vim.cmd 'normal! k'
    end
    return true
  else
    vim.notify('Failed to create file: ' .. file_path, vim.log.levels.ERROR)
    return false
  end
end

-- Interactive function to create Java file
local function create_java_interactive(file_type)
  local current_package = get_current_package()

  vim.ui.input({ prompt = 'Package name: ', default = current_package }, function(package_name)
    if not package_name or package_name == '' then
      vim.notify('Package name is required', vim.log.levels.WARN)
      return
    end

    vim.ui.input({ prompt = file_type:gsub('^%l', string.upper) .. ' name: ' }, function(name)
      if not name or name == '' then
        vim.notify('Name is required', vim.log.levels.WARN)
        return
      end
      create_java_file(file_type, name, package_name)
    end)
  end)
end

-- Interactive function specifically for Repository (asks for entity info)
local function create_repository_interactive()
  local current_package = get_current_package()
  local base_package = get_base_package()

  vim.ui.input({ prompt = 'Repository package: ', default = current_package }, function(package_name)
    if not package_name or package_name == '' then
      vim.notify('Package name is required', vim.log.levels.WARN)
      return
    end

    vim.ui.input({ prompt = 'Entity name (e.g., User, Product): ' }, function(entity_name)
      if not entity_name or entity_name == '' then
        vim.notify('Entity name is required', vim.log.levels.WARN)
        return
      end
      
      -- Capitalize entity name
      entity_name = entity_name:sub(1, 1):upper() .. entity_name:sub(2)
      local repo_name = entity_name .. 'Repository'
      
      -- Ask for entity package
      local default_entity_pkg = base_package .. '.entity'
      vim.ui.input({ prompt = 'Entity package: ', default = default_entity_pkg }, function(entity_package)
        if not entity_package or entity_package == '' then
          entity_package = nil -- No import if empty
        end
        
        create_java_file('repository', repo_name, package_name, {
          entity_name = entity_name,
          entity_package = entity_package,
        })
      end)
    end)
  end)
end

-- Check if current file is a JPA Entity
local function is_entity_file()
  local bufnr = vim.api.nvim_get_current_buf()
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, 50, false) -- Check first 50 lines
  
  local has_entity_annotation = false
  local class_name = nil
  local package_name = nil
  
  for _, line in ipairs(lines) do
    -- Check for package
    local pkg = line:match '^package%s+([%w%.]+)%s*;'
    if pkg then
      package_name = pkg
    end
    
    -- Check for @Entity annotation (works with or without BaseEntity pattern)
    if line:match '@Entity' then
      has_entity_annotation = true
    end
    
    -- Extract class name
    local cls = line:match 'public%s+class%s+(%w+)'
    if cls then
      class_name = cls
    end
  end
  
  return has_entity_annotation, class_name, package_name
end

-- Create repository for the current entity file
local function create_repo_for_current_entity()
  -- Check if current file is a Java file
  local filetype = vim.bo.filetype
  if filetype ~= 'java' then
    vim.notify('Not a Java file', vim.log.levels.WARN)
    return
  end
  
  -- Check if it's an entity
  local is_entity, entity_name, entity_package = is_entity_file()
  
  if not is_entity then
    vim.notify('Current file is not a JPA Entity (missing @Entity or @Id annotation)', vim.log.levels.WARN)
    return
  end
  
  if not entity_name then
    vim.notify('Could not detect class name', vim.log.levels.ERROR)
    return
  end
  
  if not entity_package then
    vim.notify('Could not detect package name', vim.log.levels.ERROR)
    return
  end
  
  local src_root = get_source_root()
  if not src_root then
    vim.notify('Could not find Java source root', vim.log.levels.ERROR)
    return
  end
  
  -- Smart detection: find existing repository package pattern in project
  local function find_repo_package_pattern()
    local base_pkg = entity_package:match '(.+)%.[^.]+$' or entity_package
    local base_path = package_to_path(base_pkg, src_root)
    
    -- Check common patterns: repository, repositories, repo, Repository, Repo
    local patterns = { 'repository', 'repositories', 'repo', 'Repository', 'Repositories', 'Repo' }
    for _, pattern in ipairs(patterns) do
      local check_path = base_path .. '/' .. pattern
      if vim.fn.isdirectory(check_path) == 1 then
        return base_pkg .. '.' .. pattern
      end
    end
    
    -- Default to .repository if none found
    return base_pkg .. '.repository'
  end
  
  local repo_name = entity_name .. 'Repository'
  local default_repo_package = find_repo_package_pattern()
  
  -- Quick input with smart default - user can edit or just press Enter
  vim.ui.input({ 
    prompt = 'Repository: ' .. repo_name .. ' → Package: ', 
    default = default_repo_package 
  }, function(repo_package)
    if not repo_package or repo_package == '' then
      return -- User cancelled
    end
    
    -- Check if repository already exists - just skip and open it
    local repo_path = package_to_path(repo_package, src_root) .. '/' .. repo_name .. '.java'
    if vim.fn.filereadable(repo_path) == 1 then
      vim.notify('Already exists, opening: ' .. repo_name, vim.log.levels.INFO)
      vim.cmd('edit ' .. repo_path)
      return
    end
    
    -- Create the repository
    create_java_file('repository', repo_name, repo_package, {
      entity_name = entity_name,
      entity_package = entity_package,
    })
  end)
end

-- Create a new package (just creates the directory)
local function create_package()
  local current_package = get_current_package()
  vim.ui.input({ prompt = 'New package name: ', default = current_package .. '.' }, function(package_name)
    if not package_name or package_name == '' then
      return
    end

    local src_root = get_source_root()
    if not src_root then
      local project_root = vim.fn.findfile('pom.xml', '.;')
      if project_root == '' then
        project_root = vim.fn.findfile('build.gradle', '.;')
      end
      if project_root ~= '' then
        src_root = vim.fn.fnamemodify(project_root, ':h') .. '/src/main/java/'
      else
        vim.notify('Could not find Java source root.', vim.log.levels.ERROR)
        return
      end
    end

    local dir_path = package_to_path(package_name, src_root)
    vim.fn.mkdir(dir_path, 'p')
    vim.notify('Created package: ' .. package_name, vim.log.levels.INFO)
  end)
end

-- ============================================================================
-- BULK SCAFFOLDING - Create full CRUD structure for an entity
-- ============================================================================

-- Create all components for an entity (Entity, Repository, Service, Controller, DTOs)
local function scaffold_entity()
  local base_package = get_base_package()
  
  vim.ui.input({ prompt = 'Base package: ', default = base_package }, function(pkg)
    if not pkg or pkg == '' then return end
    
    vim.ui.input({ prompt = 'Entity name (e.g., User, Product): ' }, function(entity_name)
      if not entity_name or entity_name == '' then return end
      
      -- Capitalize first letter
      entity_name = entity_name:sub(1, 1):upper() .. entity_name:sub(2)
      local entity_lower = entity_name:lower()
      
      local created = {}
      local failed = {}
      
      -- Create packages and files
      local entity_pkg = pkg .. '.entity'
      local components = {
        { type = 'entity', name = entity_name, pkg = entity_pkg, extra = nil },
        { type = 'repository', name = entity_name .. 'Repository', pkg = pkg .. '.repository', extra = { entity_name = entity_name, entity_package = entity_pkg } },
        { type = 'service', name = entity_name .. 'Service', pkg = pkg .. '.service', extra = nil },
        { type = 'controller', name = entity_name .. 'Controller', pkg = pkg .. '.controller', extra = nil },
        { type = 'dto_request', name = entity_name, pkg = pkg .. '.dto.request', extra = nil },
        { type = 'dto_response', name = entity_name, pkg = pkg .. '.dto.response', extra = nil },
      }
      
      for _, comp in ipairs(components) do
        local ok = create_java_file(comp.type, comp.name, comp.pkg, comp.extra, true)
        if ok then
          table.insert(created, comp.name)
        else
          table.insert(failed, comp.name)
        end
      end
      
      -- Report results
      if #created > 0 then
        vim.notify('✓ Created: ' .. table.concat(created, ', '), vim.log.levels.INFO)
      end
      if #failed > 0 then
        vim.notify('✗ Failed: ' .. table.concat(failed, ', '), vim.log.levels.ERROR)
      end
      
      -- Open the entity file
      local src_root = get_source_root()
      if src_root then
        local entity_path = package_to_path(pkg .. '.entity', src_root) .. '/' .. entity_name .. '.java'
        vim.cmd('edit ' .. entity_path)
      end
    end)
  end)
end

-- Create just DTOs (Request + Response) for an entity
local function scaffold_dto()
  local base_package = get_base_package()
  
  vim.ui.input({ prompt = 'Base package: ', default = base_package }, function(pkg)
    if not pkg or pkg == '' then return end
    
    vim.ui.input({ prompt = 'DTO name (e.g., User, CreateUser, UpdateUser): ' }, function(dto_name)
      if not dto_name or dto_name == '' then return end
      
      dto_name = dto_name:sub(1, 1):upper() .. dto_name:sub(2)
      
      local created = {}
      
      -- Create Request and Response DTOs
      if create_java_file('dto_request', dto_name, pkg .. '.dto.request', nil, true) then
        table.insert(created, dto_name .. 'Request')
      end
      if create_java_file('dto_response', dto_name, pkg .. '.dto.response', nil, true) then
        table.insert(created, dto_name .. 'Response')
      end
      
      vim.notify('✓ Created: ' .. table.concat(created, ', '), vim.log.levels.INFO)
      
      -- Open the request DTO
      local src_root = get_source_root()
      if src_root then
        local dto_path = package_to_path(pkg .. '.dto.request', src_root) .. '/' .. dto_name .. 'Request.java'
        vim.cmd('edit ' .. dto_path)
      end
    end)
  end)
end

-- Create multiple entities at once
local function scaffold_multiple()
  local base_package = get_base_package()
  
  vim.ui.input({ prompt = 'Base package: ', default = base_package }, function(pkg)
    if not pkg or pkg == '' then return end
    
    vim.ui.input({ prompt = 'Entity names (comma-separated, e.g., User,Product,Order): ' }, function(names_str)
      if not names_str or names_str == '' then return end
      
      local total_created = 0
      local entities = {}
      
      -- Parse comma-separated names
      for name in names_str:gmatch '([^,]+)' do
        name = name:match '^%s*(.-)%s*$' -- trim whitespace
        if name ~= '' then
          name = name:sub(1, 1):upper() .. name:sub(2)
          table.insert(entities, name)
        end
      end
      
      -- Create all components for each entity
      for _, entity_name in ipairs(entities) do
        local entity_pkg = pkg .. '.entity'
        local components = {
          { type = 'entity', name = entity_name, pkg = entity_pkg, extra = nil },
          { type = 'repository', name = entity_name .. 'Repository', pkg = pkg .. '.repository', extra = { entity_name = entity_name, entity_package = entity_pkg } },
          { type = 'service', name = entity_name .. 'Service', pkg = pkg .. '.service', extra = nil },
          { type = 'controller', name = entity_name .. 'Controller', pkg = pkg .. '.controller', extra = nil },
          { type = 'dto_request', name = entity_name, pkg = pkg .. '.dto.request', extra = nil },
          { type = 'dto_response', name = entity_name, pkg = pkg .. '.dto.response', extra = nil },
        }
        
        for _, comp in ipairs(components) do
          if create_java_file(comp.type, comp.name, comp.pkg, comp.extra, true) then
            total_created = total_created + 1
          end
        end
      end
      
      vim.notify(string.format('✓ Scaffolded %d entities (%d files created)', #entities, total_created), vim.log.levels.INFO)
      
      -- Open first entity
      if #entities > 0 then
        local src_root = get_source_root()
        if src_root then
          local entity_path = package_to_path(pkg .. '.entity', src_root) .. '/' .. entities[1] .. '.java'
          vim.cmd('edit ' .. entity_path)
        end
      end
    end)
  end)
end

-- ============================================================================
-- PACKAGE RENAME - Rename package with full refactoring
-- ============================================================================

-- Get all Java files in a directory recursively
local function get_all_java_files(dir)
  local files = {}
  local handle = vim.loop.fs_scandir(dir)
  if not handle then
    return files
  end

  while true do
    local name, type = vim.loop.fs_scandir_next(handle)
    if not name then
      break
    end

    local full_path = dir .. '/' .. name
    if type == 'directory' then
      -- Recursively get files from subdirectories
      local sub_files = get_all_java_files(full_path)
      for _, f in ipairs(sub_files) do
        table.insert(files, f)
      end
    elseif type == 'file' and name:match '%.java$' then
      table.insert(files, full_path)
    end
  end

  return files
end

-- Update package declaration in a file
local function update_package_declaration(file_path, old_package, new_package)
  local content = ''
  local file = io.open(file_path, 'r')
  if not file then
    return false
  end
  content = file:read '*a'
  file:close()

  local original_content = content
  local old_pattern = old_package:gsub('%.', '%%.')

  -- Match package declaration: package com.example.old;
  content = content:gsub('(package%s+)' .. old_pattern .. '(%s*;)', '%1' .. new_package .. '%2')

  if content ~= original_content then
    file = io.open(file_path, 'w')
    if file then
      file:write(content)
      file:close()
      return true
    end
  end
  return false
end

-- Update import statements in a file
local function update_imports(file_path, old_package, new_package)
  local content = ''
  local file = io.open(file_path, 'r')
  if not file then
    return false
  end
  content = file:read '*a'
  file:close()

  local original_content = content
  local old_pattern = old_package:gsub('%.', '%%.')

  -- Match imports from this package or subpackages:
  -- import com.example.old.ClassName;
  -- import com.example.old.sub.ClassName;
  -- import com.example.old.*;
  -- import static com.example.old.ClassName.method;
  content = content:gsub('(import%s+)' .. old_pattern .. '([%.%w]*;)', '%1' .. new_package .. '%2')
  content = content:gsub('(import%s+static%s+)' .. old_pattern .. '([%.%w]*;)', '%1' .. new_package .. '%2')

  if content ~= original_content then
    file = io.open(file_path, 'w')
    if file then
      file:write(content)
      file:close()
      return true
    end
  end
  return false
end

-- Main package rename function
local function rename_package()
  -- Get the current file's directory to detect package
  local current_file = vim.fn.expand '%:p'
  local current_dir = vim.fn.fnamemodify(current_file, ':h')

  local src_root = get_source_root()
  if not src_root then
    vim.notify('Could not find Java source root (src/main/java or src/test/java)', vim.log.levels.ERROR)
    return
  end

  -- Detect current package from directory
  local current_package = ''
  if current_dir:find(src_root, 1, true) then
    local relative = current_dir:sub(#src_root + 1)
    current_package = relative:gsub('/', '.')
    -- Remove leading/trailing dots
    current_package = current_package:gsub('^%.', ''):gsub('%.$', '')
  end

  vim.ui.input({ prompt = 'Old package name: ', default = current_package }, function(old_package)
    if not old_package or old_package == '' then
      return
    end

    vim.ui.input({ prompt = 'New package name: ', default = old_package }, function(new_package)
      if not new_package or new_package == '' or new_package == old_package then
        return
      end

      -- Convert package names to directory paths
      local old_dir = package_to_path(old_package, src_root)
      local new_dir = package_to_path(new_package, src_root)

      -- Check if old directory exists
      if vim.fn.isdirectory(old_dir) ~= 1 then
        vim.notify('Package directory does not exist: ' .. old_dir, vim.log.levels.ERROR)
        return
      end

      -- Check if new directory already exists
      if vim.fn.isdirectory(new_dir) == 1 then
        vim.notify('Target package already exists: ' .. new_dir, vim.log.levels.ERROR)
        return
      end

      -- Create parent directories for new location
      local new_parent = vim.fn.fnamemodify(new_dir, ':h')
      vim.fn.mkdir(new_parent, 'p')

      -- Rename the directory
      local rename_result = vim.fn.rename(old_dir, new_dir)
      if rename_result ~= 0 then
        vim.notify('Failed to rename directory', vim.log.levels.ERROR)
        return
      end

      -- Update package declarations in moved files
      local moved_files = get_all_java_files(new_dir)
      local package_updates = 0
      for _, file in ipairs(moved_files) do
        if update_package_declaration(file, old_package, new_package) then
          package_updates = package_updates + 1
        end
      end

      -- Update imports across the entire project
      -- Find project root by looking for pom.xml or build.gradle
      local project_root = nil
      local pom = vim.fn.findfile('pom.xml', vim.fn.getcwd() .. ';')
      if pom ~= '' then
        project_root = vim.fn.fnamemodify(pom, ':p:h')
      else
        local gradle = vim.fn.findfile('build.gradle', vim.fn.getcwd() .. ';')
        if gradle ~= '' then
          project_root = vim.fn.fnamemodify(gradle, ':p:h')
        end
      end

      if not project_root then
        -- Fallback: derive from src_root (remove trailing slash first)
        local clean_src = src_root:gsub('/+$', '')
        project_root = vim.fn.fnamemodify(clean_src, ':h:h:h')
      end

      local all_src_roots = {
        project_root .. '/src/main/java',
        project_root .. '/src/test/java',
      }

      local import_updates = 0
      local files_scanned = 0
      for _, root in ipairs(all_src_roots) do
        if vim.fn.isdirectory(root) == 1 then
          local all_files = get_all_java_files(root)
          files_scanned = files_scanned + #all_files
          for _, file in ipairs(all_files) do
            if update_imports(file, old_package, new_package) then
              import_updates = import_updates + 1
            end
          end
        end
      end

      -- Clean up empty parent directories from old location
      local old_parent = vim.fn.fnamemodify(old_dir, ':h')
      while old_parent ~= src_root and vim.fn.isdirectory(old_parent) == 1 do
        local is_empty = #vim.fn.readdir(old_parent) == 0
        if is_empty then
          vim.fn.delete(old_parent, 'd')
          old_parent = vim.fn.fnamemodify(old_parent, ':h')
        else
          break
        end
      end

      -- Notify user
      vim.notify(
        string.format(
          'Renamed package: %s → %s\nScanned %d files, updated %d package declarations, %d imports',
          old_package,
          new_package,
          files_scanned,
          package_updates,
          import_updates
        ),
        vim.log.levels.INFO
      )

      -- Reload current buffer if it was in the renamed package
      local current_buf_file = vim.fn.expand '%:p'
      if current_buf_file:find(old_dir, 1, true) then
        local new_file = current_buf_file:gsub(old_dir, new_dir)
        if vim.fn.filereadable(new_file) == 1 then
          vim.cmd('edit ' .. new_file)
        end
      else
        -- Reload buffer to reflect any import changes
        vim.cmd 'edit'
      end

      -- Refresh LSP
      vim.defer_fn(function()
        -- Try to update jdtls workspace
        local ok = pcall(function()
          require('jdtls').update_project_config()
        end)
        if not ok then
          -- Fallback: restart LSP
          vim.cmd 'LspRestart'
        end
      end, 100)
    end)
  end)
end

-- Setup function
function M.setup()
  -- Create user commands
  vim.api.nvim_create_user_command('JavaNewClass', function()
    create_java_interactive 'class'
  end, { desc = 'Create new Java class' })

  vim.api.nvim_create_user_command('JavaNewInterface', function()
    create_java_interactive 'interface'
  end, { desc = 'Create new Java interface' })

  vim.api.nvim_create_user_command('JavaNewEnum', function()
    create_java_interactive 'enum'
  end, { desc = 'Create new Java enum' })

  vim.api.nvim_create_user_command('JavaNewRecord', function()
    create_java_interactive 'record'
  end, { desc = 'Create new Java record' })

  vim.api.nvim_create_user_command('JavaNewAnnotation', function()
    create_java_interactive 'annotation'
  end, { desc = 'Create new Java annotation' })

  vim.api.nvim_create_user_command('JavaNewException', function()
    create_java_interactive 'exception'
  end, { desc = 'Create new Java RuntimeException' })

  vim.api.nvim_create_user_command('JavaNewCheckedException', function()
    create_java_interactive 'checked_exception'
  end, { desc = 'Create new Java checked Exception' })

  vim.api.nvim_create_user_command('JavaNewPackage', function()
    create_package()
  end, { desc = 'Create new Java package' })

  vim.api.nvim_create_user_command('JavaRenamePackage', function()
    rename_package()
  end, { desc = 'Rename Java package (with full refactoring)' })

  -- Spring Boot specific commands
  vim.api.nvim_create_user_command('SpringNewController', function()
    create_java_interactive 'controller'
  end, { desc = 'Create new Spring Controller' })

  vim.api.nvim_create_user_command('SpringNewService', function()
    create_java_interactive 'service'
  end, { desc = 'Create new Spring Service' })

  vim.api.nvim_create_user_command('SpringNewServiceInterface', function()
    create_java_interactive 'service_interface'
  end, { desc = 'Create new Spring Service Interface' })

  vim.api.nvim_create_user_command('SpringNewServiceImpl', function()
    -- Check if we're in a service interface file to auto-detect
    local bufnr = vim.api.nvim_get_current_buf()
    local lines = vim.api.nvim_buf_get_lines(bufnr, 0, 30, false)
    local interface_name = nil
    local interface_package = nil
    
    for _, line in ipairs(lines) do
      local pkg = line:match '^package%s+([%w%.]+)%s*;'
      if pkg then
        interface_package = pkg
      end
      local iface = line:match 'public%s+interface%s+(%w+)'
      if iface then
        interface_name = iface
        break
      end
    end
    
    if interface_name then
      -- Auto-create impl for current interface
      local impl_name = interface_name .. 'Impl'
      vim.ui.input({ prompt = 'Service Implementation name: ', default = impl_name }, function(name)
        if not name or name == '' then return end
        local current_package = get_current_package()
        vim.ui.input({ prompt = 'Package: ', default = current_package .. '.impl' }, function(pkg)
          if not pkg or pkg == '' then return end
          create_java_file('service_impl', name, pkg, {
            interface_name = interface_name,
            interface_package = interface_package,
          })
        end)
      end)
    else
      -- Manual creation
      vim.ui.input({ prompt = 'Service Interface to implement: ' }, function(iface_name)
        if not iface_name or iface_name == '' then return end
        local impl_name = iface_name .. 'Impl'
        vim.ui.input({ prompt = 'Implementation class name: ', default = impl_name }, function(name)
          if not name or name == '' then return end
          local current_package = get_current_package()
          vim.ui.input({ prompt = 'Package: ', default = current_package }, function(pkg)
            if not pkg or pkg == '' then return end
            create_java_file('service_impl', name, pkg, iface_name)
          end)
        end)
      end)
    end
  end, { desc = 'Create new Spring Service Implementation' })

  vim.api.nvim_create_user_command('SpringNewRepository', function()
    create_repository_interactive()
  end, { desc = 'Create new Spring Repository' })

  vim.api.nvim_create_user_command('SpringRepoForEntity', function()
    create_repo_for_current_entity()
  end, { desc = 'Create Repository for current Entity' })

  vim.api.nvim_create_user_command('SpringNewEntity', function()
    create_java_interactive 'entity'
  end, { desc = 'Create new JPA Entity' })

  vim.api.nvim_create_user_command('SpringNewDTO', function()
    create_java_interactive 'dto'
  end, { desc = 'Create new DTO (Record)' })

  vim.api.nvim_create_user_command('SpringNewConfig', function()
    create_java_interactive 'config'
  end, { desc = 'Create new Spring Configuration' })

  vim.api.nvim_create_user_command('SpringNewComponent', function()
    create_java_interactive 'component'
  end, { desc = 'Create new Spring Component' })

  -- Bulk scaffolding commands
  vim.api.nvim_create_user_command('SpringScaffold', function()
    scaffold_entity()
  end, { desc = 'Scaffold full CRUD for an entity (Entity, Repo, Service, Controller, DTOs)' })

  vim.api.nvim_create_user_command('SpringScaffoldMultiple', function()
    scaffold_multiple()
  end, { desc = 'Scaffold multiple entities at once' })

  vim.api.nvim_create_user_command('SpringNewDTOs', function()
    scaffold_dto()
  end, { desc = 'Create Request and Response DTOs for an entity' })

  -- Keymaps (under <leader>j for Java)
  vim.keymap.set('n', '<leader>jc', ':JavaNewClass<CR>', { desc = 'New Java [C]lass', silent = true })
  vim.keymap.set('n', '<leader>ji', ':JavaNewInterface<CR>', { desc = 'New Java [I]nterface', silent = true })
  vim.keymap.set('n', '<leader>je', ':JavaNewEnum<CR>', { desc = 'New Java [E]num', silent = true })
  vim.keymap.set('n', '<leader>jr', ':JavaNewRecord<CR>', { desc = 'New Java [R]ecord', silent = true })
  vim.keymap.set('n', '<leader>ja', ':JavaNewAnnotation<CR>', { desc = 'New Java [A]nnotation', silent = true })
  vim.keymap.set('n', '<leader>jx', ':JavaNewException<CR>', { desc = 'New Java E[x]ception (Runtime)', silent = true })
  vim.keymap.set('n', '<leader>jX', ':JavaNewCheckedException<CR>', { desc = 'New Java Checked E[X]ception', silent = true })
  vim.keymap.set('n', '<leader>jp', ':JavaNewPackage<CR>', { desc = 'New Java [P]ackage', silent = true })
  vim.keymap.set('n', '<leader>jR', ':JavaRenamePackage<CR>', { desc = '[R]ename Package (refactor)', silent = true })

  -- Spring Boot keymaps (under <leader>sb for Spring Boot)
  vim.keymap.set('n', '<leader>sbc', ':SpringNewController<CR>', { desc = 'New Spring [C]ontroller', silent = true })
  vim.keymap.set('n', '<leader>sbs', ':SpringNewService<CR>', { desc = 'New Spring [S]ervice', silent = true })
  vim.keymap.set('n', '<leader>sbS', ':SpringNewServiceInterface<CR>', { desc = 'New Spring [S]ervice Interface', silent = true })
  vim.keymap.set('n', '<leader>sbi', ':SpringNewServiceImpl<CR>', { desc = 'New Spring Service [I]mpl', silent = true })
  vim.keymap.set('n', '<leader>sbr', ':SpringNewRepository<CR>', { desc = 'New Spring [R]epository', silent = true })
  vim.keymap.set('n', '<leader>sbR', ':SpringRepoForEntity<CR>', { desc = '[R]epository for current Entity', silent = true })
  vim.keymap.set('n', '<leader>sbe', ':SpringNewEntity<CR>', { desc = 'New Spring [E]ntity', silent = true })
  vim.keymap.set('n', '<leader>sbd', ':SpringNewDTO<CR>', { desc = 'New Spring [D]TO', silent = true })
  vim.keymap.set('n', '<leader>sbg', ':SpringNewConfig<CR>', { desc = 'New Spring Confi[g]', silent = true })
  vim.keymap.set('n', '<leader>sbo', ':SpringNewComponent<CR>', { desc = 'New Spring C[o]mponent', silent = true })

  -- Bulk scaffolding keymaps (under <leader>sba for Spring Boot All/Scaffold)
  vim.keymap.set('n', '<leader>sbf', ':SpringScaffold<CR>', { desc = '[F]ull CRUD scaffold (Entity+Repo+Service+Controller+DTOs)', silent = true })
  vim.keymap.set('n', '<leader>sbm', ':SpringScaffoldMultiple<CR>', { desc = 'Scaffold [M]ultiple entities', silent = true })
  vim.keymap.set('n', '<leader>sbD', ':SpringNewDTOs<CR>', { desc = 'New Request+Response [D]TOs', silent = true })
end

return M
