local function is_uv_script(bufnr)
  for _, line in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, 20, false)) do
    if line:match("^# /// script") then
      return true
    end
  end
  return false
end

local function resolve_uv_python_path(fname)
  -- safe: only resolves/installs deps, never executes the script
  vim.system({ "uv", "sync", "--script", fname }, { text = true }):wait()
  local find = vim.system({ "uv", "python", "find", "--script", fname }, { text = true }):wait()
  if find.code == 0 then
    return vim.trim(find.stdout)
  end
  return nil
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        pyright = {
          root_dir = function(bufnr, on_dir)
            local fname = vim.api.nvim_buf_get_name(bufnr)
            if is_uv_script(bufnr) then
              on_dir(vim.fs.dirname(fname)) -- isolate each standalone script
              return
            end
            on_dir(vim.fs.root(bufnr, {
              "pyproject.toml", "setup.py", "setup.cfg",
              "requirements.txt", "Pipfile", "pyrightconfig.json", ".git",
            }))
          end,
          before_init = function(_, config)
            local fname = vim.api.nvim_buf_get_name(0)
            if fname ~= "" and is_uv_script(0) then
              local python_path = resolve_uv_python_path(fname)
              if python_path then
                config.settings.python.pythonPath = python_path
              end
            end
          end,
        },
      },
    },
  },
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        python = { "ruff_fix", "ruff_format" },
      },
    },
  },
  {
    "mfussenegger/nvim-lint",
    opts = {
      linters_by_ft = {
        python = { "ruff" },
      },
    },
  },
}
