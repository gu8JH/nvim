set background=dark
" 让 gruvbox 左侧 SignColumn 与主背景无缝融合
let g:gruvbox_sign_column = 'bg0'

function! s:ApplyThemeOverrides() abort
  hi SignColumn guibg=NONE ctermbg=NONE
  hi CursorLine guibg=#302e2d
  hi CursorLineNr guifg=#fabd2f guibg=#302e2d gui=bold
  " 顶部 treesitter-context 吸顶条：微亮于主背景 + 底部细分隔线
  hi TreesitterContext guibg=#2e2c2b
  hi TreesitterContextLineNumber guifg=#7c6f64 guibg=#2e2c2b
  hi TreesitterContextBottom gui=underline guisp=#504945
  " 行尾 Git Blame 与 Inlay Hint 保持低饱和度不抢正文
  hi CocGitVirtualText guifg=#7c6f64 guibg=NONE gui=italic
  hi CocInlayHint guifg=#7c6f64 guibg=NONE gui=italic
endfunction

augroup ThemeOverrides
  autocmd!
  autocmd ColorScheme * call s:ApplyThemeOverrides()
augroup END

colorscheme gruvbox
let g:airline_theme = "gruvbox"

" 光标
set guicursor=n-v-c-sm:block-Cursor,i-ci-ve:ver25-Cursor,r-cr-o:hor20
