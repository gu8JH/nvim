" 窗口相关快捷键
noremap <c-h> <C-w>h
" noremap <c-j> <C-w>j
" noremap <c-k> <C-w>k
noremap <c-l> <C-w>l
tnoremap <c-h> <c-\><c-n><c-w>h
tnoremap <c-j> <c-\><c-n><c-w>j
tnoremap <c-k> <c-\><c-n><c-w>k
tnoremap <c-l> <c-\><c-n><c-w>l
" 更改窗口垂直大小
" nnoremap <M--> :resize +3<CR>
" nnoremap <M-_> :resize -3<CR>
" 更改窗口水平大小
" nnoremap <M-(> :vertical resize -3<CR>
" nnoremap <M-)> :vertical resize +3<CR>
" 分割窗口（保留原生 <C-w>h/j/k/l 用于四方向切窗口）
nnoremap <leader>wk :abo split<cr>
nnoremap <leader>wh :abo vsplit<cr>
nnoremap <leader>wj :rightbelow split<cr>
nnoremap <leader>wl :rightbelow vsplit<cr>
" 关闭窗口（最后一个窗口时优雅退出，避免 E444）
nnoremap <silent> q :if winnr('$') > 1 <Bar> close <Bar> else <Bar> quit <Bar> endif<cr>
" 记录
nnoremap Q q
" 关闭搜索颜色
nnoremap <BackSpace> :nohl<cr>

" 关闭f1帮助
nnoremap <F1> <Nop>

" jk表示esc
inoremap jk <esc>

" 使用esc退出终端
" if has('nvim')
    " au TermOpen term://* tnoremap <buffer> <Esc> <c-\><c-n> | startinsert
    " au BufEnter term://* startinsert
" else
    " au TerminalOpen term://* tnoremap <buffer> <Esc> <C-\><C-n> | startinsert
    " " au BufEnter term://* startinsert
" endif

" 新建终端
" nnoremap <leader>tt :terminal<cr>

" 插入模式下的一些快捷键
" inoremap <C-o> <esc>o
" inoremap <C-O> <esc>O
" inoremap <C-h> <esc>I inoremap <M-l> <esc>A

" 两个连续的space保存所有需要保存的文件
" function! s:Wall() abort
    " " 记录当前的tab以及window
    " let tab = tabpagenr()
    " let win = winnr()
    " let seen = {}
    " " 保存当前的buffer
    " if !&readonly && expand("%") !=# ''
        " let seen[bufnr('')] = 1
        " write
    " endif
    " " 在每个标签页每个窗口执行
    " tabdo windo if !&readonly && &buftype =~# '^\%(acwrite\)\=$' && expand('%') !=# '' && !has_key(seen, bufnr('')) | silent write | let seen[bufnr('')] = 1 | endif
    " " 返回之前的tab和window
    " execute 'tabnext '.tab
    " execute win.'wincmd w'
" endfunction
" noremap <silent> <space><space> <esc>:call <SID>Wall()<cr>
"
nnoremap j gj
nnoremap k gk
vnoremap j gj
vnoremap k gk

nnoremap <C-j> 10gj
nnoremap <C-k> 10gk
vnoremap <C-j> 10gj
vnoremap <C-k> 10gk

" 搜索与翻页后自动居中并展开折叠
nnoremap n nzzzv
nnoremap N Nzzzv
nnoremap <C-d> <C-d>zz
nnoremap <C-u> <C-u>zz
"
" nnoremap <D-h> 5h
" nnoremap <D-h> 5h
" vnoremap <D-l> 5l
" vnoremap <D-l> 5l

" 复制到末尾
nnoremap Y y$

" tab相关
" if !g:HasPlug('vim-airline')
"     nnoremap  <M-l> :tabnext<cr>
"     nnoremap  <M-h> :tabprevious<CR>
"     tnoremap  <M-l> <c-\><c-n>:tabnext<cr>
"     tnoremap  <M-h> <c-\><c-n>:tabprevious<CR>
" endif
" nnoremap <silent> <leader>tn :tabnew<cr>
" nnoremap <silent> <leader>tc :tabclose<cr>

nnoremap <silent> <localleader>q :suspend<cr>

" 查找选中文本
xnoremap * :<C-u>call <SID>VSetSearch('/')<CR>/<C-R>=@/<CR><CR>
xnoremap # :<C-u>call <SID>VSetSearch('?')<CR>?<C-R>=@/<CR><CR>
function! s:VSetSearch(cmdtype) abort
  let l:temp = @s
  norm! gv"sy
  let @/ = '\V' . substitute(escape(@s, a:cmdtype . '\'), '\n', '\\n', 'g')
  let @s = l:temp
endfunction

nnoremap <Right> :tabnext <cr>
nnoremap <Left> :tabprevious <cr>

" 一键复制当前文件 相对/绝对路径:行号（支持 OSC52 穿透 SSH/tmux 到本地剪贴板）
function! s:CopyWithOSC52(text) abort
  let @" = a:text
  silent! let @+ = a:text
  if has('nvim')
    let l:b64 = luaeval('vim.base64 and vim.base64.encode(_A) or nil', a:text)
    if empty(l:b64)
      let l:b64 = substitute(system('base64 | tr -d "\n"', a:text), '\s\+$', '', '')
    endif
    let l:seq = "\x1b]52;c;" . l:b64 . "\x07"
    if !empty($TMUX)
      let l:seq = "\x1bPtmux;" . substitute(l:seq, "\x1b", "\x1b\x1b", 'g') . "\x1b\\"
    endif
    call chansend(v:stderr, l:seq)
  endif
  echo 'Copied: ' . a:text
endfunction
nnoremap <silent> <leader>yp :call <SID>CopyWithOSC52(expand('%:.') . ':' . line('.'))<CR>
nnoremap <silent> <leader>yP :call <SID>CopyWithOSC52(expand('%:p') . ':' . line('.'))<CR>
