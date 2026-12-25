lua << EOF
local ok, marks = pcall(require, 'marks')
if not ok then
  return
end
marks.setup({
  default_mappings = true,
  cyclic = true,
  force_write_shada = false,
  refresh_interval = 250,
  sign_priority = { lower = 10, upper = 15, builtin = 8, bookmark = 20 },
  excluded_filetypes = { 'nerdtree', 'startify', 'vista', 'qf', 'help', 'leaderf' },
})
EOF
