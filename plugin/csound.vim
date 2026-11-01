" this file is part of csound-vim
" https://github.com/luisjure/csound-vim
" Language:	csound
" Maintainer:	luis jure <luisjure@internet.com.uy>
" License:	MIT

if exists('g:loaded_csound')
  finish
endif
let g:loaded_csound = 1

" manual lookup, see :help csound-manual
command! -bang -nargs=? -complete=customlist,csound#manual#complete
      \ CsoundManual call csound#manual#open(<bang>0, <q-mods>, <q-args>)
command! -nargs=? -complete=customlist,csound#manual#complete
      \ CsoundExample call csound#manual#example(<q-mods>, <q-args>)

nnoremap <silent> <Plug>(csound-manual)         :<C-U>CsoundManual<CR>
nnoremap <silent> <Plug>(csound-manual-browser) :<C-U>CsoundManual!<CR>
nnoremap <silent> <Plug>(csound-example)        :<C-U>CsoundExample<CR>
