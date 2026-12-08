" this file is part of csound-vim
" https://github.com/luisjure/csound-vim
" Language:	csound
" Maintainer:	luis jure <luisjure@internet.com.uy>
" License:	MIT

if exists('b:did_ftplugin')
  finish
endif
let b:did_ftplugin = 1

let s:save_cpo = &cpo
set cpo&vim

let s:root = expand('<sfile>:p:h:h')

setlocal commentstring=;\ %s
setlocal comments=s1:/*,mb:*,ex:*/,://,:;

" completion from the dictionary of opcodes (CTRL-N, CTRL-P): the one made
" by opcodelistfromcsound-z.py or .sh, anywhere in 'runtimepath', if any
let s:words = get(globpath(&runtimepath, 'words/mycsound.txt', 0, 1), 0,
      \ s:root . '/words/csound.txt')
execute 'setlocal dictionary+=' . escape(fnameescape(s:words), ',')
unlet s:words
setlocal complete+=k

" K looks up the manual
setlocal keywordprg=:CsoundManual

if get(g:, 'csound_fold', 1)
  setlocal foldmethod=syntax
endif

" :make checks the syntax
if !exists('b:current_compiler')
  compiler csound
endif

let b:undo_ftplugin = 'setlocal commentstring< comments< dictionary< complete<'
      \ . ' keywordprg< foldmethod< makeprg< errorformat<'
      \ . ' | unlet! b:current_compiler'

" user-defined macros: macros/mycsound_macros anywhere in 'runtimepath',
" e.g. ~/.vim/macros/mycsound_macros, replaces the function-key mappings
let s:macros = globpath(&runtimepath, 'macros/mycsound_macros', 0, 1)

if !get(g:, 'csound_no_mappings', 0)
  let s:maps = {'K': 'manual'}
  " g:csound_enable_manual_keys = 0 (from version 0.8) turns off F1 and F2
  if get(g:, 'csound_enable_manual_keys', 1)
    call extend(s:maps, {'<F1>': 'manual-browser', '<F2>': 'example'})
  endif
  if empty(s:macros)
    call extend(s:maps, {'<F8>': 'run', '<F9>': 'realtime', '<F10>': 'render',
          \ '<F11>': 'check', '<F12>': 'play'})
  endif
  let s:undo = []
  for [s:lhs, s:name] in items(s:maps)
    execute 'nmap <buffer>' s:lhs '<Plug>(csound-' . s:name . ')'
    " no space before '|': it would become part of the {lhs}
    call add(s:undo, 'silent! nunmap <buffer> ' . s:lhs)
  endfor
  let b:undo_ftplugin .= ' | ' . join(s:undo, '| ')
  unlet s:maps s:lhs s:name s:undo
endif

if !empty(s:macros)
  execute 'source' fnameescape(s:macros[0])
endif
unlet s:macros

let &cpo = s:save_cpo
unlet s:save_cpo
