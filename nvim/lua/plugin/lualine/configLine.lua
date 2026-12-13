local function overleaf_active()
  return vim.bo.buftype == 'acwrite' and (vim.b.overleaf_root ~= nil or vim.api.nvim_buf_get_name(0):match '^overleaf://live/' ~= nil)
end

-- Overleaf marks the live buffer after entering its tab. Wait for that
-- setup to finish and ignore temporary buffers used by other plugins.
local previous_tabline, pending
local function update_tabline()
  if pending then
    return
  end
  pending = true
  vim.schedule(function()
    pending = false
    if overleaf_active() then
      previous_tabline = previous_tabline or vim.o.showtabline
      vim.o.showtabline = 0
    elseif previous_tabline then
      vim.o.showtabline = previous_tabline
      previous_tabline = nil
    end
  end)
end

vim.api.nvim_create_autocmd({ 'BufEnter', 'WinEnter', 'TabEnter', 'FileType' }, {
  group = vim.api.nvim_create_augroup('OverleafTabline', { clear = true }),
  callback = update_tabline,
})
update_tabline()

require('lualine').setup {
  options = {
    icons_enabled = true,
    theme = 'auto',
    component_separators = { left = '', right = '' },
    section_separators = { left = '', right = '' },
    disabled_filetypes = {
      statusline = {},
      winbar = {},
    },
    ignore_focus = {},
    always_divide_middle = true,
    always_show_tabline = true,
    globalstatus = false,
    refresh = {
      statusline = 1000,
      tabline = 1000,
      winbar = 1000,
      refresh_time = 16, -- ~60fps
      events = {
        'WinEnter',
        'BufEnter',
        'BufWritePost',
        'SessionLoadPost',
        'FileChangedShellPost',
        'VimResized',
        'Filetype',
        'CursorMoved',
        'CursorMovedI',
        'ModeChanged',
      },
    },
  },
  sections = {
    lualine_a = { 'mode' },
    lualine_b = { 'branch', 'diff', 'diagnostics' },
    lualine_c = {
      'filename',
      {
        function()
          return 'Overleaf'
        end,
        cond = overleaf_active,
        icon = { '●', color = 'DiagnosticOk' },
      },
    },
    lualine_x = { 'encoding', 'fileformat', 'filetype' },
    lualine_y = { 'progress' },
    lualine_z = { 'location' },
  },
  inactive_sections = {
    lualine_a = {},
    lualine_b = {},
    lualine_c = { 'filename' },
    lualine_x = { 'location' },
    lualine_y = {},
    lualine_z = {},
  },
  tabline = {},
  winbar = {},
  inactive_winbar = {},
  extensions = {},
}
