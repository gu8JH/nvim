" 基本配置
syntax on                                                   " vimwiki 和 anyfold需要 pyplot也要
filetype plugin indent on

set fileencodings=ucs-bom,utf-8,gb18030,cp936,latin1        " 编码猜测
set number
" set relativenumber                                        " 设置相对行号
set incsearch                                               " 搜索时即高亮
set hlsearch                                                " 高亮匹配内容
set wrap
set autoindent                                              " 自动换行缩进
set linebreak                                               " 软折行
set noswapfile                                              " 禁止生成swap文件
set hidden                                                  " 终端隐藏后不结束
set ignorecase                                              " 忽略大小写
set smartcase                                               " 包含大写字母时区分大小写
set infercase                                               " Adjust case in insert completion mode
set history=500                                             " 历史命令
set splitbelow                                              " 在下方分割
set expandtab                                               " tab扩展为空格
set tabstop=4
set softtabstop=4
set shiftwidth=4
set smarttab
set shiftround
set scrolloff=6                                             " 保持上下6行上下文
set foldmethod=indent                                       " 按需折叠（zc/zo/zM/zR）
set foldlevelstart=99                                       " 打开文件默认全展开

" 持久化撤销历史
if exists('g:undo_dir')
    if !isdirectory(g:undo_dir)
        call mkdir(g:undo_dir, 'p')
    endif
    let &undodir = g:undo_dir
endif
set undofile

" set list                                                  " 只有set list后面的才会起作用
set listchars=tab:\|\→·,nbsp:⣿,extends:»,precedes:«
set listchars+=eol:¬
set listchars+=trail:·                                      " 尾部空白
set listchars+=space:\                                      " 空白

set pumheight=0                                             " 设置弹出框大小, 0 则有多少显示多少

set nobackup                                                " coc
set nowritebackup                                           " coc
set shortmess+=c                                            " coc
set sessionoptions+=globals                                 " coc
set autoread                                                " 文件在外部被修改过，重新读入
augroup AutoReadExternalChanges
    autocmd!
    autocmd FocusGained,BufEnter * if mode() !~ '\v(c|r.?|!|t)' && getcmdwintype() == '' | silent! checktime | endif
    autocmd CursorHold * if mode() !~ '\v(c|r.?|!|t)' && getcmdwintype() == '' | silent! checktime % | endif
augroup END
" set autowrite                                             " 纯看代码关闭自动写回，防止误修改污染工作区
set confirm                                                 " 显示确认对话框
set noshowmode
set timeout ttimeout
set timeoutlen=400
set ttimeoutlen=10
set updatetime=300                                          " CursorHold 响应与刷新平衡值

set mouse=n                                                 " 允许使用鼠标, normal生效，a则是全模式生效
set cmdheight=1
set conceallevel=0                                          " json文件显示引号
set laststatus=2                                            " 状态栏
set showtabline=1                                           " 仅在多个tab时显示标签栏
set cursorline                                              " 高亮当前行
" set cursorcolumn                                          " 高亮当前列
" set colorcolumn=101                                       " 读代码关闭竖向标尺，画面更通透

if has('termguicolors')
    set termguicolors
endif

if has('nvim') == 0 && has('patch-8.1.2020')
    set cursorlineopt=number cursorline
endif

if has('nvim')
    set signcolumn=yes:2
else
    set scl=yes
endif

" 统一大文件降级（>512KB 或 >15000 行，避免 .pb.h/.pb.cc/大日志卡顿）
let g:large_file_max_bytes = 512 * 1024
let g:large_file_max_lines = 15000

function! g:IsLargeFile(buf) abort
    if getbufvar(a:buf, 'large_file', 0)
        return 1
    endif
    let l:name = bufname(a:buf)
    if !empty(l:name)
        let l:fsize = getfsize(l:name)
        if l:fsize >= g:large_file_max_bytes
            return 1
        endif
    endif
    if bufloaded(a:buf) && nvim_buf_line_count(a:buf) > g:large_file_max_lines
        return 1
    endif
    return 0
endfunction

augroup LargeFileGuard
    autocmd!
    autocmd BufReadPre * if getfsize(expand('<afile>')) >= g:large_file_max_bytes | let b:large_file = 1 | let b:coc_enabled = 0 | else | let b:large_file = 0 | let b:coc_enabled = 1 | endif
    autocmd BufReadPost * if get(b:, 'large_file', 0) || line('$') > g:large_file_max_lines | let b:large_file = 1 | let b:coc_enabled = 0 | setlocal foldmethod=manual nowrap nocursorline | else | let b:large_file = 0 | let b:coc_enabled = 1 | endif
augroup END

" 定位到退出位置并移动到屏幕中央
augroup RestoreCursorPos
    autocmd!
    autocmd BufReadPost * if &filetype !~# 'commit\|rebase' && line("'\"") > 1 && line("'\"") <= line("$") | execute "normal! g'\"zvzz" | endif
augroup END

" 递归查找tag
" set autochdir
" set tags=tags;
"
" autocmd FileType c,cpp setlocal equalprg=clang-format
