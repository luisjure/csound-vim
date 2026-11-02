" this file is part of csound-vim
" https://github.com/luisjure/csound-vim
" Language:	csound
" Maintainer:	luis jure <luisjure@internet.com.uy>
" License:	MIT
"
" :make checks the syntax of the current file, errors go to the quickfix list

if exists('current_compiler')
  finish
endif
let current_compiler = 'csound'

let s:save_cpo = &cpo
set cpo&vim

" the files to check: an .orc or .udo alone, a .sco with its .orc
let s:files = {'orc': '--orc %:S', 'udo': '--orc %:S', 'sco': '%:r:S.orc %:S'}
let s:prg = 'csound -+msg_color=0 --syntax-check-only $* '
      \ . get(s:files, tolower(expand('%:e')), '%:S')

execute 'CompilerSet makeprg=' . escape(s:prg, ' \|"')
execute 'CompilerSet errorformat=' . escape(csound#run#errorformat(), ' \|"')

let &cpo = s:save_cpo
unlet s:save_cpo
