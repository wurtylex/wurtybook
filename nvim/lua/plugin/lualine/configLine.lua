local function overleaf_active()
  return vim.bo.buftype == 'acwrite' and (vim.b.overleaf_root ~= nil or vim.api.nvim_buf_get_name(0):match '^overleaf://live/' ~= nil)
end

local function overleaf_status()
  local state = vim.b.overleaf_file_status
  if state then
    if vim.bo.modified and state ~= 'paused' and state ~= 'saving' then
      state = 'queued'
    end
    return 'Overleaf · ' .. state
  end
  local names = vim.b.overleaf_collaborators or {}
  if #names == 0 then
    return 'Overleaf'
  end
  local shown = {}
  local width = vim.api.nvim_win_get_width(0)
  for i = 1, math.min(#names, width >= 95 and 2 or 1) do
    local short = names[i]:match '^%S+' or names[i]
    local limit = width >= 80 and 12 or 6
    if vim.fn.strchars(short) > limit then
      short = vim.fn.strcharpart(short, 0, limit - 1) .. '…'
    end
    -- Names are plain text, never statusline format directives.
    shown[i] = short:gsub('%%', '%%%%')
  end
  local more = #names > #shown and (' +' .. (#names - #shown)) or ''
  return 'Overleaf · ' .. table.concat(shown, ', ') .. more
end

-- Overleaf marks the live buffer after entering its tab. Wait for that
-- setup to finish and ignore temporary buffers used by other plugins.
local previous_tabline, pending
local function overleaf_tree()
  if vim.bo.filetype == 'neo-tree' then
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.b[vim.api.nvim_win_get_buf(win)].overleaf_root then
        return true
      end
    end
  end
end

local function update_tabline()
  if pending then
    return
  end
  pending = true
  vim.schedule(function()
    pending = false
    if overleaf_active() or vim.b.overleaf_preview or overleaf_tree() then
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

vim.api.nvim_create_autocmd('User', {
  group = vim.api.nvim_create_augroup('OverleafStatusline', { clear = true }),
  pattern = { 'OverleafPresence', 'OverleafAgentChanged' },
  callback = function()
    require('lualine').refresh { place = { 'statusline' } }
  end,
})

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
        overleaf_status,
        cond = overleaf_active,
        icon = { '●', color = 'DiagnosticOk' },
        color = function()
          if vim.b.overleaf_file_status == 'paused' then
            return 'DiagnosticWarn'
          end
        end,
      },
      {
        function()
          return vim.b.overleaf_agent or ''
        end,
        cond = overleaf_active,
        color = function()
          if (vim.b.overleaf_agent or ''):match 'auto$' then
            return 'DiagnosticWarn'
          end
        end,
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
