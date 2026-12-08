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

" running Csound, see :help csound-run
command! -nargs=* -complete=file CsoundRun      call csound#run#run(<q-args>)
command!                         CsoundRealtime call csound#run#realtime()
command! -nargs=* -complete=file CsoundRender   call csound#run#render(<q-args>)
command! -nargs=? -complete=file CsoundPlay     call csound#run#play(<q-args>)
command!                         CsoundStop     call csound#run#stop()

nnoremap <silent> <Plug>(csound-run)      :<C-U>call csound#run#toggle('CsoundRun')<CR>
nnoremap <silent> <Plug>(csound-realtime) :<C-U>call csound#run#toggle('CsoundRealtime')<CR>
nnoremap <silent> <Plug>(csound-render)   :<C-U>call csound#run#toggle('CsoundRender')<CR>
nnoremap <silent> <Plug>(csound-play)     :<C-U>call csound#run#toggle('CsoundPlay')<CR>
nnoremap <silent> <Plug>(csound-check)    :<C-U>silent update <Bar> make<CR>
nnoremap <silent> <Plug>(csound-stop)     :<C-U>CsoundStop<CR>

" complete the errors of :make with the csound compiler, see
" csound#run#fix_qflist()
augroup csound_vim
  autocmd!
  autocmd QuickFixCmdPost make,lmake call csound#run#fix_qflist(expand('<amatch>'))
augroup END
