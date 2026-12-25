
" 显式检查不在 g:coc_global_extensions 中的已装扩展（不再启动自动静默卸载）
function! s:list_unused_coc_extensions() abort
  let l:pkg = expand(g:coc_data_home . '/extensions/package.json')
  if !filereadable(l:pkg)
    echo 'No coc extensions package.json found.'
    return
  endif
  let l:data = json_decode(join(readfile(l:pkg), "\n"))
  let l:unused = filter(keys(get(l:data, 'dependencies', {})), 'index(g:coc_global_extensions, v:val) < 0')
  if empty(l:unused)
    echo 'All installed coc extensions are listed in g:coc_global_extensions.'
  else
    echo 'Unused coc extensions (run :CocUninstall <name> to remove): ' . join(l:unused, ', ')
  endif
endfunction
command! -nargs=0 CocPrune call s:list_unused_coc_extensions()

" Use tab for trigger completion with characters ahead and navigate
" NOTE: There's always complete item selected by default, you may want to enable
" no select by `"suggest.noselect": true` in your configuration file
" NOTE: Use command ':verbose imap <tab>' to make sure tab is not mapped by
" other plugin before putting this into your config
inoremap <silent><expr> <TAB>
      \ coc#pum#visible() ? coc#pum#next(1) :
      \ CheckBackspace() ? "\<Tab>" :
      \ coc#refresh()
inoremap <expr><S-TAB> coc#pum#visible() ? coc#pum#prev(1) : "\<C-h>"

" Make <CR> to accept selected completion item or notify coc.nvim to format
" <C-g>u breaks current undo, please make your own choice
inoremap <silent><expr> <CR> coc#pum#visible() ? coc#pum#confirm()
                              \: "\<C-g>u\<CR>\<c-r>=coc#on_enter()\<CR>"

function! CheckBackspace() abort
  let col = col('.') - 1
  return !col || getline('.')[col - 1]  =~# '\s'
endfunction

" Use <c-space> to trigger completion
" inoremap <silent><expr> <c-,> coc#refresh()

" diagnostic 跳转
" Use `[g` and `]g` to navigate diagnostics
" Use `:CocDiagnostics` to get all diagnostics of current buffer in location list
nmap <silent> [g <Plug>(coc-diagnostic-prev)
nmap <silent> ]g <Plug>(coc-diagnostic-next)

" 跳转到定义
nmap <silent> gd <plug>(coc-definition)
" 跳转到类型定义（看 auto / 模板底层类型）
nmap <silent> gy <plug>(coc-type-definition)
" 跳转到实现
nmap <silent> gi <plug>(coc-implementation)
" 跳转到引用
nmap <silent> gr <plug>(coc-references)

" 调用链与类继承体系（读大型 C++ 代码核心导航）
nnoremap <silent> <leader>ci :call CocActionAsync('showIncomingCalls')<CR>
nnoremap <silent> <leader>co :call CocActionAsync('showOutgoingCalls')<CR>
nnoremap <silent> <leader>cp :call CocActionAsync('showSuperTypes')<CR>
nnoremap <silent> <leader>cs :call CocActionAsync('showSubTypes')<CR>

" 全仓 LSP 符号搜索
nnoremap <silent> <leader>o :<C-u>CocList -I symbols<CR>

" 按需开关 Inlay Hints（Neovim 0.9.4 行尾显示）与诊断红线
nnoremap <silent> <leader>ih :CocCommand document.toggleInlayHint<CR>
nnoremap <silent> <leader>td :call CocActionAsync('diagnosticToggle')<CR>

" 自动按 Git 仓库隔离管理轻量编译数据库（写入 ~/.config/clangd/config.yaml 的 If.PathMatch，
" 不修改全局 clangd.compilationDatabasePath，避免跨仓库串库且零污染仓库 git status）
let s:auto_ccdb_state = {}
let s:auto_ccdb_seq = 0
let s:auto_ccdb_latest_seq = {}

function! s:DetectRepoKey(dir) abort
  " 逐级向上寻找最近的 .git（目录或文件，同时正确处理普通主仓、worktree 和 submodule）
  let l:cur = resolve(fnamemodify(a:dir, ':p:s?/\+$??'))
  while !empty(l:cur)
    let l:git_entry = l:cur . '/.git'
    if isdirectory(l:git_entry) || filereadable(l:git_entry)
      return l:cur
    endif
    let l:parent = fnamemodify(l:cur, ':h')
    if l:parent ==# l:cur
      break
    endif
    let l:cur = l:parent
  endwhile
  return ''
endfunction

function! s:OnAutoCCDBExit(repo_key, seq, force, code, lines) abort
  if get(s:auto_ccdb_latest_seq, a:repo_key, 0) != a:seq
    return
  endif
  if a:code != 0
    call remove(s:auto_ccdb_state, a:repo_key)
    echohl WarningMsg | echom '[clangd] gen-ccdb 执行失败 (exit=' . a:code . ')' | echohl None
    return
  endif
  let l:raw = ''
  for l:item in a:lines
    if !empty(trim(l:item))
      let l:raw = trim(l:item)
    endif
  endfor
  if empty(l:raw)
    call remove(s:auto_ccdb_state, a:repo_key)
    return
  endif
  try
    let l:res = json_decode(l:raw)
  catch
    call remove(s:auto_ccdb_state, a:repo_key)
    echohl WarningMsg | echom '[clangd] gen-ccdb 输出解析失败' | echohl None
    return
  endtry

  let l:status = get(l:res, 'status', '')
  if l:status ==# 'skip'
    let s:auto_ccdb_state[a:repo_key] = 'skip'
    return
  endif
  if l:status ==# 'stale'
    let s:auto_ccdb_state[a:repo_key] = 'stale'
    echohl WarningMsg
    echom printf('[clangd] 检测到已有 compile_commands.json 已失效 (%s)，可执行 :GenCompileCommands! 生成轻量缓存', get(l:res, 'reason', 'stale'))
    echohl None
    return
  endif
  if l:status ==# 'existing' || l:status ==# 'cached' || l:status ==# 'generated'
    let s:auto_ccdb_state[a:repo_key] = l:status
    let l:updated = get(l:res, 'config_updated', v:false)
    if (l:updated || a:force) && coc#rpc#ready()
      silent! call coc#rpc#restart()
    endif
    if l:status ==# 'generated'
      echohl Comment
      echom printf('[clangd] 已生成轻量编译库 (%s files, %s includes) -> %s', get(l:res, 'files', 0), get(l:res, 'includes', 0), get(l:res, 'dir', ''))
      echohl None
    endif
  else
    call remove(s:auto_ccdb_state, a:repo_key)
  endif
endfunction

function! s:EnsureAutoCCDB(force) abort
  if g:IsLargeFile(bufnr())
    return
  endif
  let l:file = expand('%:p')
  if empty(l:file) || !filereadable(l:file)
    return
  endif
  let l:dir = fnamemodify(l:file, ':h')
  let l:repo_key = s:DetectRepoKey(l:dir)
  if empty(l:repo_key)
    return
  endif
  if !a:force && has_key(s:auto_ccdb_state, l:repo_key)
    return
  endif
  let s:auto_ccdb_seq += 1
  let l:seq = s:auto_ccdb_seq
  let s:auto_ccdb_latest_seq[l:repo_key] = l:seq
  let s:auto_ccdb_state[l:repo_key] = 'pending'
  let l:cmd = [expand('~/.local/bin/gen-ccdb'), '--cache']
  if a:force
    call add(l:cmd, '--force')
    call add(l:cmd, '--allow-stale-fallback')
  endif
  call add(l:cmd, l:repo_key)
  let l:out = []
  let l:jid = jobstart(l:cmd, {
        \ 'stdout_buffered': v:true,
        \ 'on_stdout': {_, data, __ -> extend(l:out, data)},
        \ 'on_exit': {_, code, __ -> s:OnAutoCCDBExit(l:repo_key, l:seq, a:force, code, l:out)},
        \ })
  if l:jid <= 0
    call remove(s:auto_ccdb_state, l:repo_key)
    echohl WarningMsg | echom '[clangd] 启动 gen-ccdb 失败' | echohl None
  endif
endfunction

augroup AutoClangdCCDB
  autocmd!
  autocmd FileType c,cpp,objc,objcpp call s:EnsureAutoCCDB(v:false)
augroup END

" 手动触发/强制刷新轻量编译数据库（加 ! 强制重扫并允许覆盖失效库）
command! -bang -nargs=0 GenCompileCommands call s:EnsureAutoCCDB(<bang>0)

" 在源/头文件之间切换
nmap <silent> <leader>s :CocCommand clangd.switchSourceHeader<cr>

" 使用K悬浮显示定义
function! s:show_documentation()
  if (index(['vim','help'], &filetype) >= 0)
    execute 'h '.expand('<cword>')
  else
    call CocAction('doHover')
  endif
endfunction
" 函数文档
nnoremap <silent> K :call <SID>show_documentation()<CR>
" 函数参数的文档
nnoremap <silent> <space>k :call CocActionAsync('showSignatureHelp')<CR>

"""""""""""""""""""""""
" coc-plug config
"""""""""""""""""""""""
" if g:HasPlug('coc-fzf')
"   " nnoremap <silent> <space>A  :<C-u>CocFzfList diagnostics<CR>
"   " nnoremap <silent> <space>a  :<C-u>CocFzfList diagnostics --current-buf<CR>
"   nnoremap <silent> <space>c  :<C-u>CocFzfList commands<CR>
"   nnoremap <silent> <space>e  :<C-u>CocFzfList extensions<CR>
"   nnoremap <silent> <space>l  :<C-u>CocFzfList<CR>
"   " nnoremap <silent> <space>l  :<C-u>CocFzfList location<CR>
"   nnoremap <silent> <space>o  :<C-u>CocFzfList outline<CR>
"   nnoremap <silent> <space>O  :<C-u>CocFzfList symbols<CR>
"   nnoremap <silent> <space>s  :<C-u>CocFzfList services<CR>
"   nnoremap <silent> <space>p  :<C-u>CocFzfListResume<CR>
"
"   if g:HasCocPlug('coc-yank')
"     nnoremap <silent> <space>y  :<C-u>CocFzfList yank<CR>
"   endif
" else
"   " Show all diagnostics
"   if g:HasPlug('fzf-preview.vim')
"     nnoremap <silent> <space>a  :<C-u>CocCommand fzf-preview.CocCurrentDiagnostics<cr>
"     nnoremap <silent> <space>A  :<C-u>CocCommand fzf-preview.CocDiagnostics<cr>
"   else
"     nnoremap <silent> <space>a  :<C-u>CocList --normal diagnostics<cr>
"   endif
"   " Manage extensions
"   " nnoremap <silent> <space>e  :<C-u>CocList extensions<cr>
"   nnoremap <silent> <space>o  :<C-u>CocList --auto-preview outline<cr>
"   nnoremap <silent> <space>O  :<C-u>CocList --auto-preview --interactive symbols<cr>
"   " Show commands
"   nnoremap <silent> <space>c  :<C-u>CocList commands<cr>
"   " Resume latest coc list
"   nnoremap <silent> <space>p  :<C-u>CocListResume<CR>
"   " nnoremap <silent> <space>s  :<C-u>CocList services<CR>
"   " show coclist 早晚要放进去的
"   nnoremap <silent> <space>l  :<C-u>CocList<CR>
" endif

" 重构refactor,需要lsp支持
" nmap <space>rf <Plug>(coc-refactor)
" 修复代码
nmap <localleader>f <Plug>(coc-fix-current)
" 变量重命名
nmap <localleader>r <Plug>(coc-rename)

if g:HasCocPlug('coc-highlight') || g:HasCocPlug('coc-clangd')
  " 高亮当前光标下的所有单词/符号引用
  augroup CocSymbolHighlight
    autocmd!
    autocmd CursorHold * silent call CocActionAsync('highlight')
  augroup END
endif

if g:HasCocPlug('coc-git')
  " 导航到修改块
  nmap <leader>gk <Plug>(coc-git-prevchunk)
  nmap <leader>gj <Plug>(coc-git-nextchunk)
  " 显示光标处的修改信息
  nmap <leader>gp <Plug>(coc-git-chunkinfo)
  nnoremap <silent> <leader>gu :CocCommand git.chunkUndo<cr>
endif

"--------------------------------- 自定义命令
" call coc#add_command('call CocAction("pickColor")', 'MundoToggle', '显示撤回列表')

"--------------------------------- 配置json文件

" coc-lists
" if g:HasCocPlug("coc-lists")
"   " session 保存目录
"   call coc#config('session.directory', g:session_dir)
"   if !g:HasPlug('dashboard-nvim')
"     " 退出时自动保存session
"     call coc#config('session.saveOnVimLeave', v:true)
"   endif
"
"   call coc#config('list.maxHeight', 10)
"   call coc#config('list.maxPreviewHeight', 8)
"   call coc#config('list.autoResize', v:false)
"   call coc#config('list.source.grep.command', 'rg')
"   call coc#config('list.source.grep.defaultArgs', [
"         \ '--column',
"         \ '--line-number',
"         \ '--no-heading',
"         \ '--color=always',
"         \ '--smart-case'
"         \ ])
"   call coc#config('list.source.lines.defaultArgs', ['-e'])
"   call coc#config('list.source.words.defaultArgs', ['-e'])
"   call coc#config('list.source.files.command', 'rg')
"   call coc#config('list.source.files.args', ['--files'])
"   call coc#config('list.source.files.excludePatterns', ['.git'])
" endif

" coc-clangd
" if g:HasCocPlug('coc-clangd')
"   " 配合插件vim-lsp-cxx-highlight实现高亮
"   call coc#config('clangd.semanticHighlighting', v:true)
" endif

" coc-git
" if g:HasCocPlug('coc-git')
"   call coc#config('git.addGBlameToBufferVar', v:true)
"   call coc#config('git.addGBlameToVirtualText', v:true)
"   call coc#config('git.virtualTextPrefix', '  ➤  ')
"   call coc#config('git.addedSign.hlGroup', 'GitGutterAdd')
"   call coc#config('git.changedSign.hlGroup', 'GitGutterChange')
"   call coc#config('git.removedSign.hlGroup', 'GitGutterDelete')
"   call coc#config('git.topRemovedSign.hlGroup', 'GitGutterDelete')
"   call coc#config('git.changeRemovedSign.hlGroup', 'GitGutterChangeDelete')
"   call coc#config('git.addedSign.text', '▎')
"   call coc#config('git.changedSign.text', '▎')
"   call coc#config('git.removedSign.text', '▎')
"   call coc#config('git.topRemovedSign.text', '▔')
"   call coc#config('git.changeRemovedSign.text', '▋')
" endif

" coc-snippets
" if g:HasCocPlug('coc-snippets')
"   call coc#config("snippets.ultisnips.enable", v:true)
"   call coc#config("snippets.ultisnips.directories", [
"         \ 'UltiSnips',
"         \ 'gosnippets/UltiSnips'
"         \ ])
"   call coc#config("snippets.extends", {
"         \ 'cpp': ['c'],
"         \ 'typescript': ['javascript']
"         \ })
" endif


" coc-highlight
" if g:HasCocPlug('coc-highlight')
"   call coc#config("highlight.disableLanguages", ["csv"])
" endif

" coc-python
if g:HasCocPlug('coc-python')
  call coc#config("python.jediEnabled", v:true)
  call coc#config("python.linting.enabled", v:true)
  call coc#config("python.linting.pylintEnabled", v:true)
endif

" coc-rainbow-fart
" if g:HasCocPlug('coc-rainbow-fart')
" call coc#config("rainbow-fart.ffplay", "ffplay")
" endif
" coc-translator 已停用（防内部代码外发至外部翻译服务）
" xmap <silent><F3> <Plug>(coc-format-selected)
" nmap <silent><F3> <Plug>(coc-format-selected)
