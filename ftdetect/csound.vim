" this file is part of csound-vim
" https://github.com/luisjure/csound-vim
" Language:	csound	
" Maintainer:	luis jure <luisjure@internet.com.uy>
" License:	MIT
" Last Change:	2020-02-14

au BufNewFile,BufRead *.orc,*.sco,*.csd,*.udo   setfiletype csound
au BufNewFile		*.csd	0r <sfile>:p:h:h/templates/template.csd

