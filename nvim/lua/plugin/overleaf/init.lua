local checkout = vim.fn.expand '~/Projects/overleaf-live.nvim'

return {
  dir = checkout,
  enabled = vim.fn.isdirectory(checkout) == 1,
  cmd = { 'Overleaf', 'OverleafStatus', 'OverleafDisconnect', 'OverleafCodex', 'OverleafClaude', 'OverleafAgent', 'OverleafDiff', 'OverleafApply' },
}
