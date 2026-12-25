lua << EOF
local ok, ctx = pcall(require, 'treesitter-context')
if not ok then
  return
end
ctx.setup({
  enable = true,
  max_lines = 4,
  min_window_height = 20,
  line_numbers = true,
  multiline_threshold = 1,
  trim_scope = 'outer',
  mode = 'cursor',
  on_attach = function(bufnr)
    if vim.fn['g:IsLargeFile'](bufnr) == 1 then
      return false
    end
    return true
  end,
})
-- 使用 <leader>[ 跳到外层作用域头，保留原生 [c / ]c 用于 diff 导航
vim.keymap.set('n', '<leader>[', function()
  ctx.go_to_context(vim.v.count1)
end, { silent = true, desc = 'Jump to enclosing scope header' })
EOF
nnoremap <silent> <leader>tc :TSContextToggle<CR>
