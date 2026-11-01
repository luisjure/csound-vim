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

" completion from the dictionary of opcodes (CTRL-N, CTRL-P)
execute 'setlocal dictionary+=' . escape(fnameescape(s:root . '/words/csound.txt'), ',')
setlocal complete+=k

" K looks up the manual
setlocal keywordprg=:CsoundManual

if get(g:, 'csound_fold', 1)
  setlocal foldmethod=syntax
endif

let b:undo_ftplugin = 'setlocal commentstring< comments< dictionary< complete<'
      \ . ' keywordprg< foldmethod<'

if !get(g:, 'csound_no_mappings', 0)
  nmap <buffer> K    <Plug>(csound-manual)
  nmap <buffer> <F1> <Plug>(csound-manual-browser)
  nmap <buffer> <F2> <Plug>(csound-example)
  " no space before '|': it would become part of the {lhs}
  let b:undo_ftplugin .= ' | silent! nunmap <buffer> K|'
        \ . ' silent! nunmap <buffer> <F1>|'
        \ . ' silent! nunmap <buffer> <F2>'
endif

let &cpo = s:save_cpo
unlet s:save_cpo
