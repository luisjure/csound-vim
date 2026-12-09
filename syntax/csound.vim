" this file is part of csound-vim
" https://github.com/luisjure/csound-vim
" Language:	csound
" Maintainer:	luis jure <luisjure@internet.com.uy>
" License:	MIT
"
" Csound 7 orchestras (.orc, .udo), scores (.sco) and CSD files (.csd).
" The score syntax is in syntax/csound_score.vim.

if exists('b:current_syntax')
  finish
endif

let s:save_cpo = &cpo
set cpo&vim

" a score file: only the score syntax
if expand('%:e') ==? 'sco'
  runtime! syntax/csound_score.vim
  let b:current_syntax = 'csound'
  let &cpo = s:save_cpo
  unlet s:save_cpo
  finish
endif

" csound is case sensitive
syntax case match

" spell check only comments
syntax spell notoplevel

" instruments and CSD sections are long regions
syntax sync fromstart

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" the list of all opcodes: the one made by opcodelistfromcsound-z.py or .sh,
" anywhere in 'runtimepath', if any. Opcodes such as "if" are defined again
" below in their own groups: the last definition of a keyword wins. But a
" keyword also hides a region that starts with it: instr, endin, opcode and
" endop are left out, the instrument and opcode blocks highlight them.
let s:file = get(globpath(&runtimepath, 'syntax/mycsound_opcodes', 0, 1), 0,
      \ get(globpath(&runtimepath, 'syntax/csound_opcodes', 0, 1), 0, ''))
for s:line in empty(s:file) ? [] : readfile(s:file)
  if s:line =~# '^\s*syn\%[tax]\s\+keyword\s'
    let s:line = substitute(s:line,
          \ '\s\zs\%(instr\|endin\|opcode\|endop\)\ze\%(\s\|$\)', '', 'g')
    " not if no keyword is left
    if s:line =~# '^\s*\S\+\s\+\S\+\s\+\S\+\s\+\S'
      execute s:line
    endif
  endif
endfor
unlet! s:file s:line

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" header
syn keyword	csHeader	sr kr ksmps nchnls nchnls_i 0dbfs A4

" program flow control
syn keyword	csConditional	if then ithen kthen elseif else endif fi
syn keyword	csConditional	switch case default endsw
syn keyword	csLoop	while until do od enduntil break continue
" for var[, index] in array do ... od: "in" is also an opcode
syn keyword	csLoop	for nextgroup=csForVars skipwhite
syn match	csForVars	"[^;]\{-}\ze\<in\>" contained contains=csVariable,csType nextgroup=csForIn
syn keyword	csForIn	in contained

" goto and friends, followed by a label
syn keyword	csConditional	goto igoto kgoto rigoto tigoto nextgroup=csLabelRef skipwhite
syn keyword	csOpcode	reinit nextgroup=csLabelRef skipwhite
" cggoto condition, label
syn keyword	csConditional	cggoto cigoto cingoto ckgoto cngoto cnkgoto nextgroup=csGotoArgs skipwhite
" the label is the last argument
syn keyword	csConditional	timout nextgroup=csGotoArgs skipwhite
syn keyword	csLoop	loop_ge loop_gt loop_le loop_lt nextgroup=csGotoArgs skipwhite
syn match	csGotoArgs	"[^;]*,\s*\ze\h\w*\s*\%($\|;\|//\)" contained contains=csVariable,csNumber,csOperator,csOpcode nextgroup=csLabelRef
syn match	csLabelRef	"\h\w*" contained

" constants
syn keyword	csBoolean	true false
syn keyword	csConstant	this_instr

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" variables: implicit types by the first letter, global with g, p-fields
syn match	csVariable	"\<g\=[akiSfw]\w\+\>"
syn match	csVariable	"\<p\d\+\>"

" operators (# is also xor, ~ bitwise not), parentheses
syn match	csOperator	"[-+*/%^=<>!&|#~?:¬()]"
syn match	csOperator	"\.\.\."

syn match	csNumber	"\%(\<\d\+\%(\.\d*\)\=\|\.\d\+\)\%([eE][-+]\=\d\+\)\="
syn match	csNumber	"\<0[xX]\x\+\>"

" explicit types: name:type, name@global:type, opcode:type(...), with
" arrays (name:k[]); a declared name is a variable
syn match	csType	"\%(\w\|]\)\@1<=:\h\w*\%(\[\]\)*"
syn match	csVariable	"\<\h\w*\ze\%(@global\)\=:\h"
syn match	csStorageClass	"@global\>"

" labels: "name:" alone at the start of a line, or followed by a statement
syn match	csLabel	"^\s*\zs\h\w*:\ze\%(\s\|$\)"

" strings, with escapes and printf formats; multi-line {{ }} can be nested
syn region	csString	start=+"+ skip=+\\\\\|\\"+ end=+"+ oneline contains=csEscape,csFormat
syn match	csEscape	"\\\%(\o\{1,3}\|.\)" contained
syn match	csFormat	"%[-+ #0]*\%(\d\+\|\*\)\=\%(\.\%(\d\+\|\*\)\)\=[diouxXeEfFgGcs%]" contained
syn region	csStringML	start="{{" end="}}" contains=csStringML fold
" a string not closed on its line
syn match	csStringError	+"\%([^"\\]\|\\.\)*$+

" line continuation: a backslash at the end of the line
syn match	csContinuation	"\\\ze\s*\%(;.*\|//.*\)\=$"

" comments
syn match	csComment	";.*$" contains=@Spell,csTodo
syn match	csComment	"//.*$" contains=@Spell,csTodo
syn region	csComment	start="/\*" end="\*/" fold contains=@Spell,csTodo
syn keyword	csTodo	TODO FIXME XXX NOTE contained

" macros, includes and defines
syn match	csMacro	"^\s*#\s*define\>" nextgroup=csMacroName skipwhite
syn match	csMacroName	"\h\w*\%(([^)]*)\)\=" contained nextgroup=csDefine skipwhite
syn region	csDefine	matchgroup=csMacro start="#" skip="\\#" end="#" contained fold transparent contains=TOP
syn match	csMacro	"^\s*#\s*\%(undef\|ifdef\|ifndef\)\>" nextgroup=csMacroName skipwhite
syn match	csMacro	"^\s*#\s*include\%(str\)\=\>"
syn match	csMacro	"^\s*#\s*\%(else\|end\%(if\)\=\)\>"
syn match	csMacroUse	"\$\h\w*\.\="

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" instruments: instr 1, 2, name, +name (with folding)
syn match	csInstrument	"\<instr\>" nextgroup=csInstrNames skipwhite
syn region	csInstrBlock	start="^\s*\zsinstr\>"rs=s matchgroup=csInstrument end="^\s*\zsendin\>" fold transparent
syn match	csInstrNames	"[^;]\{-}\ze\s*\%(;\|//\|/\*\|$\)" contained contains=csInstrName
syn match	csInstrName	"+\=\<\%(\d\+\|\h\w*\)\>" contained

" user-defined opcodes (with folding), classic and Csound 7 syntax:
"   opcode name, outtypes, intypes
"   opcode name(arg:type, ...):(type, ...)
syn match	csInstrument	"\<opcode\>" nextgroup=csOpcodeName skipwhite
syn region	csOpcodeBlock	start="^\s*\zsopcode\>"rs=s matchgroup=csInstrument end="^\s*\zsendop\>" fold transparent
syn match	csOpcodeName	"\h\w*" contained nextgroup=csOpcodeTypes,csOpcodeArgs skipwhite
syn match	csOpcodeTypes	",[^;]*" contained contains=csOpcodeType,csComment
syn match	csOpcodeType	"\w\+" contained
syn match	csOpcodeArgs	"(.\{-})\%(\s*:\s*\%((.\{-})\|\h\w*\%(\[\]\)*\)\)\=" contained contains=csType,csVariable,csOpcodeOut
syn match	csOpcodeOut	")\@1<=\s*:\s*\%((.\{-})\|\h\w*\%(\[\]\)*\)" contained

" user-defined types: struct Name member:type, ...
syn keyword	csStructure	struct nextgroup=csStructName skipwhite
syn match	csStructName	"\h\w*" contained

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" CSD sections (with folding)
syn match	csdTags	"^\s*</\=CsoundSynthesizer>"
syn region	csOptions	matchgroup=csdTags start="<CsOptions>" end="</CsOptions>" fold contains=csComment,csOption
syn match	csOption	"\%(^\|\s\)\zs-\S\+" contained
syn region	csVersion	matchgroup=csdTags start="<CsVersion>" end="</CsVersion>" fold
syn region	csLicense	matchgroup=csdTags start="<Cs\%(Short\)\=License>" end="</Cs\%(Short\)\=License>" fold contains=@Spell
" embedded files: text, or binary in base64, which is not code
syn region	csFile	matchgroup=csdTags start="<CsFile\>[^>]*>" end="</CsFile>" fold
syn region	csFile	matchgroup=csdTags start="<Cs\%(FileB\|MidifileB\|SampleB\)\>[^>]*>" end="</Cs\%(FileB\|MidifileB\|SampleB\)>" fold
" sections for front ends
syn region	csFile	matchgroup=csdTags start="<\z(Cabbage\|CsHtml5\|html\|HTML\|bsbPanel\|bsbPresets\|MacOptions\|MacGUI\)\>[^>]*>" end="</\z1>" fold
syn region	csInstruments	matchgroup=csdTags start="<CsInstruments>" end="</CsInstruments>" fold transparent contains=TOP
" the score, with the syntax of syntax/csound_score.vim
unlet! b:current_syntax
syn include	@csScore	syntax/csound_score.vim
unlet! b:current_syntax
syn region	csScore	matchgroup=csdTags start="<CsScore\>[^>]*>" end="</CsScore>" fold contains=@csScore

"""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""""
" colours: csound groups are linked to the default highlighting groups,
" see :help group-name. To change one, link it to another group or give it
" colours in your vimrc, after "syntax on", e.g.:
"	hi link csOpcode Function
"	hi csInstrument ctermfg=blue guifg=blue gui=bold
hi def link csOpcode	Label
hi def link csOperator	Type
hi def link csHeader	Statement
hi def link csInstrument	Special
hi def link csInstrName	Type
hi def link csOpcodeName	Label
hi def link csOpcodeType	csType
hi def link csOpcodeOut	csType
hi def link csStructure	Structure
hi def link csStructName	csType
hi def link csType	Type
hi def link csStorageClass	StorageClass
hi def link csVariable	String
hi def link csNumber	Number
hi def link csBoolean	Boolean
hi def link csConstant	Constant
hi def link csConditional	Conditional
hi def link csLoop	Repeat
hi def link csForIn	Repeat
hi def link csLabel	Define
hi def link csLabelRef	csLabel
hi def link csString	String
hi def link csStringML	String
hi def link csEscape	SpecialChar
hi def link csStringError	Error
hi def link csContinuation	SpecialChar
hi def link csFormat	SpecialChar
hi def link csComment	Comment
hi def link csTodo	Todo
hi def link csMacro	Define
hi def link csMacroName	Label
hi def link csMacroUse	csMacroName
hi def link csdTags	Define
hi def link csOption	Special

let b:current_syntax = 'csound'

let &cpo = s:save_cpo
unlet s:save_cpo
