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

" 'errorformat' for the messages of the Csound parser, also used by
" compiler/csound.vim
function! csound#run#errorformat() abort
  return join([
        \ '%Eerror: syntax error\, %m',
        \ '%Eerror:%\s%\+%m',
        \ '%ECannot open %m',
        \ '%CLine:\ %l',
        \ '%CLine\ %l',
        \ '%Z\ from\ file\ %f\ (%*\d)\,\ line\ %l:',
        \ '%Z\ from\ file\ %f\ (%*\d)%.%#',
        \ '%-C%.%#',
        \ '%-G%.%#',
        \ ], ',')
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
  if has('nvim')
    call jobstop(s:job)
    call jobwait([s:job], 2000)
  else
    call job_stop(s:job)
    let tries = 0
    while job_status(s:job) ==# 'run' && tries < 200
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
    call bufload(nr)
    call setbufvar(nr, '&buftype', 'nofile')
    call setbufvar(nr, '&bufhidden', 'hide')
    call setbufvar(nr, '&swapfile', 0)
    call setbufvar(nr, '&buflisted', 0)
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
  if s:state.quickfix
    let win = win_getid()
    call setqflist([], ' ', {'title': s:state.title,
          \ 'lines': getbufline(s:state.buf, 1, '$'),
          \ 'efm': csound#run#errorformat()})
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

" start {cmd} in directory {cwd}; {quickfix}: parse its errors at the end
function! s:start(cmd, cwd, title, quickfix) abort
  call csound#run#stop()
  let s:id += 1
  let s:state = {'buf': s:output_buffer(), 'title': a:title, 'quickfix': a:quickfix,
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
  call s:start(cmd, fnamemodify(file, ':h'), 'csound ' . expand('%:t'), 1)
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
  call s:start(player + [file], fnamemodify(file, ':h'), 'play ' . fnamemodify(file, ':t'), 0)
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
