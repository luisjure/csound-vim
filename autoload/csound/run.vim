" this file is part of csound-vim
" https://github.com/luisjure/csound-vim
" Language:	csound
" Maintainer:	luis jure <luisjure@internet.com.uy>
" License:	MIT
"
" Run Csound on the current file as a background job: the output goes to a
" window at the bottom, and when it ends the errors go to the quickfix list.

let s:save_cpo = &cpo
set cpo&vim

let s:bufname = 'csound://output'
let s:job = v:null      " the running job (Vim: job, Neovim: id)
let s:id = 0            " number of the current run, to ignore stale callbacks
let s:state = {}

function! s:error(msg) abort
  echohl ErrorMsg | echomsg 'csound-vim: ' . a:msg | echohl None
endfunction

" 'errorformat' for the error messages of Csound 7, also used by
" compiler/csound.vim. An error is followed by the file it is in, and the
" files that include that one: the first "from file" line ends the error.
" Some errors come without a file, see csound#run#fix_qflist().
function! csound#run#errorformat() abort
  return join([
        \ '%Esyntax error\, %m\,%\s%#line %l\, columns %c%.%#',
        \ '%Esyntax error\, %m\, line %l',
        \ '%Esyntax error\, %m',
        \ '%E%\%%(INIT%\|PERF%\) ERROR in instr %.%# line %l: %m',
        \ '%+ECannot open %.%#',
        \ '%Wwarning: %m\, line %l\, columns %c%.%#',
        \ '%Wwarning: %m\, line %l',
        \ '%Eerror:%\s%\+%m',
        \ '%C  %m\, line %l columns %c%.%#',
        \ '%CLine:%\s%#%l%.%#',
        \ '%Zfrom file %f (%*\d)',
        \ '%-C%.%#',
        \ '%-G%.%#',
        \ ], ',')
endfunction

" the file whose errors come without a file name: the orchestra
function! s:main_file(file) abort
  let file = fnamemodify(a:file, ':p')
  return fnamemodify(file, ':e') ==? 'sco' ? fnamemodify(file, ':r') . '.orc' : file
endfunction

" complete the quickfix items of a check or run of {file}: an error without
" a file is in {file} (the orchestra for a score), and an included file
" that does not exist relative to the current directory is relative to the
" directory of {file}. Csound repeats some warnings: keep only the first.
function! s:fix_items(items, file) abort
  let main = s:main_file(a:file)
  let dir = fnamemodify(main, ':h')
  let cwd = fnamemodify(getcwd(), ':p')   " ends with a separator
  let seen = {}
  let items = []
  for item in a:items
    call add(items, item)
    if !item.valid
      continue
    elseif item.bufnr == 0
      let item.bufnr = bufadd(main)
    else
      let name = fnamemodify(bufname(item.bufnr), ':p')
      if filereadable(name) || stridx(name, cwd) != 0
        continue
      endif
      let other = fnamemodify(dir, ':p') . name[len(cwd) :]
      if filereadable(other)
        let item.bufnr = bufadd(other)
      endif
    endif
    let key = join([item.type, item.bufnr, item.lnum, item.col, item.text], "\n")
    if has_key(seen, key)
      call remove(items, -1)
    endif
    let seen[key] = 1
  endfor
  return items
endfunction

" :make and :lmake of a csound buffer with the csound compiler call this
function! csound#run#fix_qflist(cmd) abort
  if &filetype !=# 'csound' || get(b:, 'current_compiler', '') !=# 'csound'
        \ || empty(expand('%'))
    return
  endif
  let loc = a:cmd ==# 'lmake'
  let items = s:fix_items(loc ? getloclist(0) : getqflist(), expand('%:p'))
  if loc
    call setloclist(0, items, 'r')
  else
    call setqflist(items, 'r')
  endif
endfunction

" a string or list option as a list of arguments
function! s:arglist(value) abort
  return type(a:value) == v:t_list ? copy(a:value) : split(a:value)
endfunction

function! s:csound() abort
  return s:arglist(get(g:, 'csound_command', 'csound')) + ['-+msg_color=0']
endfunction

" the files to give to Csound for {file}: a .csd alone, an .orc with the
" .sco of the same name, if it exists
function! s:sources(file) abort
  let ext = tolower(fnamemodify(a:file, ':e'))
  let base = fnamemodify(a:file, ':r')
  if ext ==# 'orc'
    return filereadable(base . '.sco') ? [a:file, base . '.sco'] : ['--orc', a:file]
  elseif ext ==# 'sco'
    if !filereadable(base . '.orc')
      throw 'no orchestra ' . fnamemodify(base . '.orc', ':t') . ' for this score'
    endif
    return [base . '.orc', a:file]
  elseif ext ==# 'udo'
    throw 'a .udo file cannot be run, check it with :make'
  endif
  return [a:file]
endfunction

function! csound#run#running() abort
  if s:job is v:null
    return 0
  endif
  return has('nvim') ? jobwait([s:job], 0)[0] == -1 : job_status(s:job) ==# 'run'
endfunction

function! csound#run#stop() abort
  if !csound#run#running()
    return
  endif
  " the exit callback may reset s:job while we wait
  let job = s:job
  if has('nvim')
    call jobstop(job)
    call jobwait([job], 2000)
  else
    call job_stop(job)
    let tries = 0
    while job_status(job) ==# 'run' && tries < 200
      sleep 10m
      let tries += 1
    endwhile
  endif
endfunction

" the output buffer, shown in a window at the bottom, emptied
function! s:output_buffer() abort
  let nr = bufnr(s:bufname)
  if nr < 0
    let nr = bufadd(s:bufname)
    " set the options before loading: with buftype=nofile, bufload() does not
    " try to read 'csound://output' as a file, and autocommands that run on
    " load (e.g. BufWinEnter in Neovim) see a scratch buffer, not a file
    call setbufvar(nr, '&buftype', 'nofile')
    call setbufvar(nr, '&bufhidden', 'hide')
    call setbufvar(nr, '&swapfile', 0)
    call setbufvar(nr, '&buflisted', 0)
    call bufload(nr)
  endif
  call deletebufline(nr, 1, '$')
  if empty(win_findbuf(nr))
    let win = win_getid()
    execute 'botright' get(g:, 'csound_output_height', 10) . 'split'
    execute 'buffer' nr
    setlocal winfixheight nonumber norelativenumber nospell
    call win_gotoid(win)
  endif
  return nr
endfunction

function! s:append(id, lines) abort
  if a:id != s:id
    return
  endif
  let nr = s:state.buf
  let lines = map(copy(a:lines), 'substitute(v:val, "[\r\n]", "", "g")')
  if s:state.empty
    call setbufline(nr, 1, lines)
    let s:state.empty = 0
  else
    call appendbufline(nr, '$', lines)
  endif
  for win in win_findbuf(nr)
    call win_execute(win, 'normal! G')
  endfor
endfunction

function! s:finish(id, status) abort
  if a:id != s:id
    return
  endif
  call s:append(a:id, ['', '[csound-vim: exit status ' . a:status . ']'])
  let s:job = v:null
  if !empty(s:state.file)
    let win = win_getid()
    let items = getqflist({'lines': getbufline(s:state.buf, 1, '$'),
          \ 'efm': csound#run#errorformat()}).items
    call setqflist([], ' ', {'title': s:state.title,
          \ 'items': s:fix_items(items, s:state.file)})
    botright cwindow
    call win_gotoid(win)
  endif
  if a:status != 0
    call s:error(s:state.title . ' failed, exit status ' . a:status)
  endif
endfunction

" Vim callbacks: the exit status may arrive before the last output
function! s:vim_out(id, channel, msg) abort
  call s:append(a:id, [a:msg])
endfunction
function! s:vim_exit(id, job, status) abort
  if a:id != s:id | return | endif
  let s:state.status = a:status
  if s:state.closed | call s:finish(a:id, a:status) | endif
endfunction
function! s:vim_close(id, channel) abort
  if a:id != s:id | return | endif
  let s:state.closed = 1
  if has_key(s:state, 'status') | call s:finish(a:id, s:state.status) | endif
endfunction

" Neovim callbacks: lines come in chunks, the last item is a partial line
function! s:nvim_out(id, job, data, event) abort
  if a:id != s:id | return | endif
  let data = copy(a:data)
  let data[0] = s:state.partial[a:event] . data[0]
  let s:state.partial[a:event] = remove(data, -1)
  if !empty(data)
    call s:append(a:id, data)
  endif
endfunction
function! s:nvim_exit(id, job, status, event) abort
  if a:id != s:id | return | endif
  let rest = filter(values(s:state.partial), '!empty(v:val)')
  if !empty(rest)
    call s:append(a:id, rest)
  endif
  call s:finish(a:id, a:status)
endfunction

" start {cmd} in directory {cwd}; if {file} is not empty, the errors of
" this run of it go to the quickfix list at the end
function! s:start(cmd, cwd, title, file) abort
  call csound#run#stop()
  let s:id += 1
  let s:state = {'buf': s:output_buffer(), 'title': a:title, 'file': a:file,
        \ 'empty': 1, 'closed': 0, 'partial': {'stdout': '', 'stderr': ''}}
  call s:append(s:id, ['$ ' . join(a:cmd), ''])
  if has('nvim')
    let s:job = jobstart(a:cmd, {'cwd': a:cwd,
          \ 'on_stdout': function('s:nvim_out', [s:id]),
          \ 'on_stderr': function('s:nvim_out', [s:id]),
          \ 'on_exit': function('s:nvim_exit', [s:id])})
    if s:job <= 0
      let s:job = v:null
      return s:error('cannot run ' . a:cmd[0])
    endif
  else
    let s:job = job_start(a:cmd, {'cwd': a:cwd, 'in_io': 'null',
          \ 'out_mode': 'nl', 'err_mode': 'nl',
          \ 'out_cb': function('s:vim_out', [s:id]),
          \ 'err_cb': function('s:vim_out', [s:id]),
          \ 'exit_cb': function('s:vim_exit', [s:id]),
          \ 'close_cb': function('s:vim_close', [s:id])})
    if job_status(s:job) ==# 'fail'
      let s:job = v:null
      return s:error('cannot run ' . a:cmd[0])
    endif
  endif
endfunction

" :CsoundRun [args]: save the file and run Csound on it
function! csound#run#run(args) abort
  if empty(expand('%'))
    return s:error('the buffer has no file name')
  endif
  silent update
  let file = expand('%:p')
  try
    let sources = s:sources(file)
  catch
    return s:error(v:exception)
  endtry
  let cmd = s:csound() + s:arglist(a:args) + sources
  call s:start(cmd, fnamemodify(file, ':h'), 'csound ' . expand('%:t'), file)
endfunction

" the file written by :CsoundRender
function! s:rendered() abort
  return expand('%:p:r') . '.wav'
endfunction

function! csound#run#realtime() abort
  call csound#run#run(s:arglist(get(g:, 'csound_realtime_flags', ['-d', '-odac'])))
endfunction

function! csound#run#render(args) abort
  call csound#run#run(s:arglist(get(g:, 'csound_render_flags', ['-d', '-W']))
        \ + s:arglist(a:args) + ['-o', s:rendered()])
endfunction

function! s:player() abort
  if exists('g:csound_player')
    return s:arglist(g:csound_player)
  elseif has('mac')
    return ['afplay']
  endif
  for player in ['pw-play', 'paplay', 'aplay', 'play']
    if executable(player)
      return [player]
    endif
  endfor
  return []
endfunction

" :CsoundPlay [file]: play the file written by :CsoundRender
function! csound#run#play(file) abort
  let file = empty(a:file) ? s:rendered() : fnamemodify(expand(a:file), ':p')
  if !filereadable(file)
    return s:error(fnamemodify(file, ':~:.') . ' does not exist')
  endif
  let player = s:player()
  if empty(player) && has('win32')
    return csound#manual#open_url(file)
  elseif empty(player)
    return s:error('no audio player found, see :help g:csound_player')
  endif
  call s:start(player + [file], fnamemodify(file, ':h'), 'play ' . fnamemodify(file, ':t'), '')
endfunction

" for the mappings: stop Csound if it is running, otherwise execute {cmd}
function! csound#run#toggle(cmd) abort
  if csound#run#running()
    call csound#run#stop()
    echo 'csound-vim: stopped'
  else
    execute a:cmd
  endif
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
