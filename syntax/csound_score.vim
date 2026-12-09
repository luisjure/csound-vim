" this file is part of csound-vim
" https://github.com/luisjure/csound-vim
" Language:	csound score
" Maintainer:	luis jure <luisjure@internet.com.uy>
" License:	MIT
"
" Csound scores: the <CsScore> section of a .csd (syntax/csound.vim includes
" this file) and .sco files.

if exists('b:current_syntax')
  finish
endif

let s:save_cpo = &cpo
set cpo&vim

syntax case match

" statements: a letter at the start of a line, often followed by p1 with
" no space (i1, f1)
syn match	csScoStatement	"^\s*\zs[abBCestvxy]\ze\%(\s\|\d\|$\)"
syn match	csScoStatement	"^\s*\zs}"
" m (mark) and n (repeat a marked section), followed by the name of the mark
syn match	csScoStatement	"^\s*\zs[mn]\ze\%(\s\|$\)" nextgroup=csScoName skipwhite
" r (repeat) and { (loop), followed by a count and the name of a macro
syn match	csScoStatement	"^\s*\zs[r{]\ze\%(\s\|\d\|$\)" nextgroup=csScoCount skipwhite
syn match	csScoCount	"\d\+" contained nextgroup=csScoName skipwhite
syn match	csScoName	"\h\w*" contained
" i (instrument), q (quiet) and d (delete), followed by the instrument:
" a number, possibly negative or fractional, a name, a carried "."
syn match	csScoStatement	"^\s*\zs[iqd]\ze\%(\s\|\d\|[-."$]\)" nextgroup=csScoInstr skipwhite
syn match	csScoInstr	"-\=\d\+\%(\.\d*\)\=\|\"[^"]*\"\|\.\|\$\h\w*\.\=" contained
" f (function table), followed by the table number
syn match	csScoStatement	"^\s*\zsf\ze\%(\s\|\d\|-\|\$\)" nextgroup=csScoTable skipwhite
syn match	csScoTable	"-\=\d\+\|\$\h\w*\.\=" contained

syn match	csScoNumber	"-\=\%(\<\d\+\%(\.\d*\)\=\|\.\d\+\)\%([eE][-+]\=\d\+\)\="

" carry (. + ^+x ^-x !), ramps (< > ( ) ~), next-p and previous-p (np4 pp5)
" and the next power of two (@ @@)
syn match	csScoSpecial	"\%(^\|\s\)\zs[.+<>!~()]\ze\%(\s\|$\)"
syn match	csScoSpecial	"\^[-+]"
syn match	csScoSpecial	"\<[np]p\d\+\>"
syn match	csScoSpecial	"@@\="
" z: the far future, as a duration
syn match	csScoSpecial	"\<z\>"

" expressions in [ ]
syn region	csScoExpr	matchgroup=csScoSpecial start="\[" end="\]" contains=csScoNumber,csScoOperator,csScoMacroUse,csScoExpr
syn match	csScoOperator	"[-+*/%^&|#~()]" contained

syn region	csScoString	start=+"+ end=+"+ oneline

syn match	csScoComment	";.*$" contains=@Spell,csScoTodo
syn match	csScoComment	"//.*$" contains=@Spell,csScoTodo
syn region	csScoComment	start="/\*" end="\*/" fold contains=@Spell,csScoTodo
syn keyword	csScoTodo	TODO FIXME XXX NOTE contained

" macros
syn match	csScoMacro	"^\s*#\s*define\>" nextgroup=csScoMacroDef skipwhite
syn match	csScoMacroDef	"\h\w*\%(([^)]*)\)\=" contained nextgroup=csScoDefine skipwhite
syn region	csScoDefine	matchgroup=csScoMacro start="#" skip="\\#" end="#" contained fold transparent
syn match	csScoMacro	"^\s*#\s*\%(undef\|ifdef\|ifndef\)\>" nextgroup=csScoMacroDef skipwhite
syn match	csScoMacro	"^\s*#\s*include\>"
syn match	csScoMacro	"^\s*#\s*\%(else\|end\%(if\)\=\)\>"
syn match	csScoMacroUse	"\$\h\w*\.\="

hi def link csScoStatement	Label
hi def link csScoInstr	Type
hi def link csScoTable	Type
hi def link csScoCount	csScoNumber
hi def link csScoName	csScoMacroDef
hi def link csScoNumber	Number
hi def link csScoSpecial	Special
hi def link csScoOperator	Operator
hi def link csScoString	String
hi def link csScoComment	Comment
hi def link csScoTodo	Todo
hi def link csScoMacro	Define
hi def link csScoMacroDef	Label
hi def link csScoMacroUse	Label

let b:current_syntax = 'csound_score'

let &cpo = s:save_cpo
unlet s:save_cpo
