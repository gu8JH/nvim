lua << EOF
local ok, configs = pcall(require, 'nvim-treesitter.configs')
if not ok then
  return
end
configs.setup({
  ensure_installed = { 'c', 'cpp', 'proto', 'python', 'go', 'bash', 'lua', 'json', 'yaml', 'cmake' },
  sync_install = false,
  auto_install = false,
  highlight = {
    enable = true,
    -- 大文件统一降级，避免大文件阅读卡顿
    disable = function(_, buf)
      return vim.fn['g:IsLargeFile'](buf) == 1
    end,
    additional_vim_regex_highlighting = false,
  },
})
EOF
