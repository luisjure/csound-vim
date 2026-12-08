" this file is part of csound-vim
" https://github.com/luisjure/csound-vim
" Language:	csound
" Maintainer:	luis jure <luisjure@internet.com.uy>
" License:	MIT
"
" Look up the Csound manual (https://github.com/csound/manual):
" open the Markdown source of a page in a Vim window when a local checkout
" is available (g:csound_manual), otherwise the web page in a browser.

let s:save_cpo = &cpo
set cpo&vim

let s:root = expand('<sfile>:p:h:h:h')
let s:default_url = 'https://csound.com/manual/'

function! s:error(msg) abort
  echohl ErrorMsg | echomsg 'csound-vim: ' . a:msg | echohl None
endfunction

" docs/ directory of the local manual checkout, or '' if none
let s:warned = {}
function! s:docs_dir() abort
  if empty(get(g:, 'csound_manual', ''))
    return ''
  endif
  let dir = substitute(fnamemodify(expand(g:csound_manual), ':p'), '[/\\]\+$', '', '')
  for candidate in [dir . '/docs', dir]
    if isdirectory(candidate . '/opcodes')
      return candidate
    endif
  endfor
  if !has_key(s:warned, dir)
    let s:warned[dir] = 1
    call s:error('g:csound_manual (' . dir . ') is not a checkout of '
          \ . 'https://github.com/csound/manual, using the web manual')
  endif
  return ''
endfunction

function! s:aliases() abort
  if !exists('s:alias_dict')
    let s:alias_dict = csound#aliases#get()
  endif
  return s:alias_dict
endfunction

" lowercase name -> page, for the pages of a local checkout
let s:index = {}
function! s:local_index(docs) abort
  if !has_key(s:index, a:docs)
    let index = {}
    for section in ['opcodes', 'scoregens']
      for file in glob(a:docs . '/' . section . '/*.md', 1, 1)
        let index[tolower(fnamemodify(file, ':t:r'))] = section . '/' . fnamemodify(file, ':t:r')
      endfor
    endfor
    let s:index[a:docs] = index
  endif
  return s:index[a:docs]
endfunction

" Manual page for {name}, as a path relative to docs/ without extension
" ('opcodes/oscili'). With a local checkout, '' when there is no such page.
function! csound#manual#page(name) abort
  let name = a:name
  let gen = matchlist(name, '\c^gen0*\(\d\+\)$')
  if has_key(s:aliases(), name)
    let page = 'opcodes/' . s:aliases()[name]
  elseif !empty(gen)
    let page = printf('scoregens/gen%02d', str2nr(gen[1]))
  elseif name =~? '^gen\a\+$'
    let page = 'scoregens/' . tolower(name)
  else
    let page = 'opcodes/' . name
  endif
  let docs = s:docs_dir()
  if empty(docs) || filereadable(docs . '/' . page . '.md')
    return page
  endif
  return get(s:local_index(docs), tolower(name), '')
endfunction

" The name under the cursor: an identifier, a directive (#define) or an
" operator (==, +=, &&)
function! csound#manual#cword() abort
  let line = getline('.')
  let col = col('.') - 1
  let ops = '[-+*/%^<>=!&|~#$]'
  if line[col] =~# '#' && line[col + 1 :] =~# '^\a'
    return '#' . matchstr(line, '^\a\+', col + 1)
  endif
  if line[col] !~# ops
    return expand('<cword>')
  endif
  let start = col
  while start > 0 && line[start - 1] =~# ops
    let start -= 1
  endwhile
  let end = col
  while line[end + 1] =~# ops
    let end += 1
  endwhile
  return line[start : end]
endfunction

function! csound#manual#open_url(url) abort
  let browser = get(g:, 'csound_browser', '')
  if !empty(browser)
    let cmd = (type(browser) == v:t_list ? browser : [browser]) + [a:url]
  elseif has('nvim-0.10')
    call v:lua.vim.ui.open(a:url)
    return
  elseif exists(':URLOpen') == 2
    execute 'URLOpen' a:url
    return
  elseif has('win32')
    let cmd = ['cmd', '/c', 'start', '', a:url]
  elseif has('mac') || has('macunix')
    let cmd = ['open', a:url]
  else
    let cmd = ['xdg-open', a:url]
  endif
  if has('nvim')
    call jobstart(cmd, {'detach': 1})
  else
    call job_start(cmd, {'stoponexit': ''})
  endif
endfunction

" show {file} read-only in the manual window, opening one if needed
function! s:show(file, mods) abort
  let reuse = 0
  for winnr in range(1, winnr('$'))
    if getbufvar(winbufnr(winnr), 'csound_manual', 0)
      execute winnr . 'wincmd w'
      let reuse = 1
      break
    endif
  endfor
  if reuse
    execute 'edit' fnameescape(a:file)
  else
    if empty(a:mods)
      let layout = get(g:, 'csound_manual_window', 'split')
      let mods = get({'vsplit': 'vertical', 'tab': 'tab'}, layout, '')
    else
      let mods = a:mods
    endif
    execute mods 'split' fnameescape(a:file)
  endif
  let b:csound_manual = 1
  if &filetype !=# 'markdown'
    setlocal filetype=markdown
  endif
  setlocal readonly nomodifiable nobuflisted bufhidden=wipe nospell
  setlocal keywordprg=:CsoundManual
  nnoremap <buffer> <silent> K :<C-U>CsoundManual<CR>
  nnoremap <buffer> <silent> q :<C-U>close<CR>
endfunction

" :CsoundManual[!] [name]
function! csound#manual#open(browser, mods, name) abort
  let name = empty(a:name) ? csound#manual#cword() : a:name
  if empty(name)
    return s:error('no name under the cursor')
  endif
  let page = csound#manual#page(name)
  if empty(page)
    return s:error('no manual page for "' . name . '"')
  endif
  let docs = s:docs_dir()
  if a:browser || empty(docs)
    let base = get(g:, 'csound_manual_url', s:default_url)
    let base .= base =~# '/$' ? '' : '/'
    call csound#manual#open_url(base . page . '/')
  else
    call s:show(docs . '/' . page . '.md', a:mods)
  endif
endfunction

" :CsoundExample [name]
function! csound#manual#example(mods, name) abort
  let docs = s:docs_dir()
  if empty(docs)
    return s:error('examples need a local copy of the manual, see :help g:csound_manual')
  endif
  let name = empty(a:name) ? csound#manual#cword() : a:name
  let page = csound#manual#page(name)
  if empty(page)
    return s:error('no manual page for "' . name . '"')
  endif
  " the examples the page itself includes, in order
  let files = []
  for line in readfile(docs . '/' . page . '.md')
    let file = matchstr(line, '--8<--\s*"\zsexamples/[^"]\+\.csd\ze"')
    if !empty(file) && index(files, file) < 0 && filereadable(docs . '/' . file)
      call add(files, file)
    endif
  endfor
  if empty(files)
    return s:error('no example for "' . name . '"')
  endif
  let modern = filter(copy(files), 'v:val =~# ''-modern\.csd$''')
  let classic = filter(copy(files), 'v:val !~# ''-modern\.csd$''')
  let preferred = get(g:, 'csound_example_style', 'modern') ==# 'classic' ? classic : modern
  let files = empty(preferred) ? files : preferred
  let choice = 0
  if len(files) > 1
    let menu = ['Example for ' . name . ':']
    for i in range(len(files))
      call add(menu, (i + 1) . '. ' . fnamemodify(files[i], ':t'))
    endfor
    let choice = inputlist(menu) - 1
    if choice < 0 || choice >= len(files)
      return
    endif
  endif
  execute (empty(a:mods) ? 'tab' : a:mods) 'split' fnameescape(docs . '/' . files[choice])
  setlocal readonly
endfunction

" completion for the commands: opcode names
function! csound#manual#complete(lead, cmdline, pos) abort
  if !exists('s:names')
    let s:names = readfile(s:root . '/words/csound.txt') + keys(s:aliases())
    let docs = s:docs_dir()
    if !empty(docs)
      let s:names += map(glob(docs . '/opcodes/*.md', 1, 1), 'fnamemodify(v:val, ":t:r")')
    endif
    let s:names = uniq(sort(s:names))
  endif
  return filter(copy(s:names), 'stridx(v:val, a:lead) == 0')
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
