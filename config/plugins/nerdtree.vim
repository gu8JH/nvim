
" UI
let NERDTreeMinimalUI = 1 " 最小化显示，不显示?
let NERDChristmasTree = 1
let g:NERDTreeDirArrowExpandable='▷'
let g:NERDTreeDirArrowCollapsible='▼'

if g:HasPlug('nerdtree-git-plugin')
    let g:NERDTreeGitStatusIndicatorMapCustom = {
        \ "Modified"  : "✹",
        \ "Staged"    : "✚",
        \ "Untracked" : "✭",
        \ "Renamed"   : "➜",
        \ "Unmerged"  : "═",
        \ "Deleted"   : "✖",
        \ "Dirty"     : "✗",
        \ "Clean"     : "✔︎",
        \ 'Ignored'   : '☒',
        \ "Unknown"   : "?"
        \ }
endif

" 打开就显示nerdtree
" autocmd StdinReadPre * let s:std_in=1

" 避免在nerdtree窗口中打开普通文件
augroup NERDTreeSafeGuard
    autocmd!
    autocmd BufEnter * if winnr('$') == 1 && exists('b:NERDTree') && b:NERDTree.isTabTree() | quit | endif
    autocmd BufEnter * if bufname('#') =~# '^NERD_tree_\d\+' && bufname('%') !~# '^NERD_tree_\d\+' && winnr('$') > 1 | let s:buf = bufnr() | buffer# | execute "normal! \<C-w>w" | execute 'buffer' . s:buf | endif
augroup END
" 如果使用vim-plug的话，这一句也要加上
let g:plug_window = 'noautocmd vertical topleft new'

" 在nerdtree中删除文件之后，自动删除vim中相应的buffer
let NERDTreeAutoDeleteBuffer = 1

" 进入目录自动将workspace更改为此目录
" let g:NERDTreeChDirMode = 2

nnoremap <silent> <leader>e :NERDTreeToggle<CR>
