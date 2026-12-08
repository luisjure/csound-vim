# csound-vim

## Csound tools for Vim

**`csound-vim`** is a plugin that turns the powerful text editor [Vim](https://www.vim.org/) into a simple but productive
Csound development environment.

It provides several functionalities for editing Csound files (`.orc`, `.sco`, `.csd`, `.udo`), like syntax recognition and highlighting, folding, autocompletion, quick access to the Csound manual and templates, as well as commands for compiling Csound files and listening to the results, without leaving the editor.

**`csound-vim`** can be combined with Steven Yi's [csound-repl](https://github.com/kunstmusik/csound-repl) for live coding.


## Installation

`csound-vim` requires Vim 9.1 or later, or Neovim 0.10 or later.

`csound-vim` follows the standard Vim plugin structure, and can be installed like any other plugin.

### where to install it

`csound-vim` should be installed in your usual plugin directory.

When using **Vim's native package management**, the path of Vim's local plugin directory is of the form:

    $HOME/.vim/pack/foo/start/

where `foo` is whatever arbitrary name you choose. In **Neovim**, the equivalent directory is:

    $HOME/.local/share/nvim/site/pack/foo/start/

The plugin can also be installed with any plugin manager, such as [vim-plug](https://github.com/junegunn/vim-plug).

### how to install it

In your Vim plugin directory you can either download and unpack the latest [release](https://github.com/luisjure/csound-vim/releases), or clone the `git` repository:

    git clone https://github.com/luisjure/csound-vim.git

In this case, you can update the plugin simply running `git pull` in the `csound-vim` plugin directory.

### system-wide installation

Although it is generally recommended to install Vim plugins locally under users' homes, the plugin can also be installed system-wide following the methods described above, substituting `$HOME/.vim/` with `$VIM/vimfiles/`.

### installation with a package manager

`csound-vim` has been packaged for some Linux distributions (as `vim-csound` in Arch Linux, `app-vim/csound-syntax` in Gentoo), and can be installed using the respective package managers:

- [Arch Linux](https://archlinux.org/packages/extra/any/vim-csound/): `pacman -S vim-csound`
- [Gentoo](https://packages.gentoo.org/packages/app-vim/csound-syntax): `emerge app-vim/csound-syntax`


## Features

### syntax highlighting

The plugin provides highlighting of all (or most) Csound syntactic elements, in the classic syntax and in the new syntax of Csound 7: explicit types (`freq:i`, `sig:a[]`, `amp@global:k`), the new user-defined opcodes (`opcode name(arg:i):(a)`), `struct`, `true`/`false`, `for ... in`, `switch`, multi-line strings `{{ }}`. Scores, both `.sco` files and the `<CsScore>` section of a CSD, have their own highlighting. See `:help csound-colors` to change the colours.

The list of opcodes for highlighting (and completion) is loaded from an external file. By default, the file **`syntax/csound_opcodes`** is used, with the opcodes of Csound 7: those documented in the [manual](https://github.com/csound/manual), the usual plugins, and the old names that Csound 7 still accepts (`ATSadd` for `atsadd`, `zdf_1pole` for `zdf1pole`).

#### your own `opcodes` list

To highlight and complete exactly the opcodes of your own Csound, with the plugins you have installed, generate the lists `syntax/mycsound_opcodes` and `words/mycsound.txt` from the output of `csound -z2` with one of the two scripts in the plugin directory (Python, or a POSIX shell script):

    python3 opcodelistfromcsound-z.py
    sh opcodelistfromcsound-z.sh

They write the lists to the plugin directory, or to the directory given as argument, which can be any directory in Vim's `runtimepath`, such as `~/.vim` or `~/.config/nvim`. If the lists exist, they are used instead of the default ones. Run the script again after installing a new Csound or new plugins (`-f` replaces the lists without asking), or delete the two files to go back to the default lists. See `:help csound-opcode-list`.

The default lists are generated from the manual and Csound 7 with `tools/gen_opcode_lists.py`.

### folding

The folding function in Vim (see `:help folding`) is used to fold orchestra and score sections, instruments and user defined opcodes, multi-line comments, etc.

By default, the folding method is set to `syntax` by the plugin. It has been reported that, on some systems, folding might impact the performance negatively for large files with many folds. If that is the case, syntax folding can be disabled by including this line in `.vimrc` (or `init.vim` in Neovim):

    let g:csound_fold = 0

To keep syntax folding, but having the folds open by default when creating or opening a file, this line should be included instead:

    autocmd FileType csound setlocal foldlevel=99

### compiling and playing

Function keys save the file and run Csound on it in the background, so you can keep editing while it runs:

- **`F8`** - run with the options in `<CsOptions>`
- **`F9`** - run in real time (`-d -odac`)
- **`F10`** - render to `<file>.wav` (`-d -W`)
- **`F11`** - check the syntax (`:make`)
- **`F12`** - play the rendered `<file>.wav`

Pressing `F8`, `F9`, `F10` or `F12` again while Csound (or the player) is running stops it.

The output of Csound is shown in a window at the bottom. Errors go to the quickfix list, so `Enter` on an error jumps to its line. An `.orc` file is run together with the `.sco` of the same name.

The flags and the audio player can be changed, see `:help csound-compile`.

#### user-defined macros

User-defined macros can be put in the file **`macros/mycsound_macros`** in your Vim directory (`~/.vim/macros/mycsound_macros`, or `~/.config/nvim/macros/mycsound_macros` in Neovim). If this file exists, it is loaded instead of the default mappings of `F8` to `F12`. Start from `macros/mycsound_macros.example`, e.g.:

    nnoremap <buffer> <F9> :CsoundRun -d -odac -B512 -b128<CR>
    nnoremap <buffer> <F7> :CsoundStop<CR>

A `mycsound_macros` file in the plugin directory, as in older versions, still works.

### template

When creating a new file with the `.csd` extension, the file `templates/template.csd` will be used as a template.

### autocompletion

A dictionary is included with all the valid `opcode` names in the language, to be used with the built-in autocompletion function in Vim.
In insert or replace mode, type a few letters and then press `Ctrl-n` or `Ctrl-p`; a menu will appear with all the possible completions.
See `:help ins-completion` for more details.

### Csound manual

In normal mode, **`K`** opens the [Csound manual](https://github.com/csound/manual) page for the opcode, operator or directive under the cursor; **`F1`** always opens it in the web browser.

If the global variable `g:csound_manual` points to a local checkout of the manual, the Markdown source of the page is shown in a read-only window inside Vim (works offline, `q` closes it, `gf` follows links). Otherwise, the page of the [web manual](https://csound.com/manual/) is opened in the default browser.

    git clone https://github.com/csound/manual ~/src/csound-manual

and in `.vimrc` (or `init.vim` in Neovim):

    let g:csound_manual = "~/src/csound-manual"

**`:CsoundManual name`** looks up any name, with tab completion.

### example `csd`

With a local copy of the manual, the **`F2`** key opens in a new tab an example `csd` for the opcode under the cursor, as included in its manual page. The "modern" version of the examples is preferred; set `g:csound_example_style` to `"classic"` to change that.

To disable the **`F1`** and **`F2`** mappings, keeping `K` and the other function keys:

    let g:csound_enable_manual_keys = 0

### documentation

See **`:help csound-vim`** for all options, commands and mappings. Run `:helptags ALL` after installing the plugin, unless your plugin manager does it for you.

## Contributing

You can contribute to the development of this plugin by reporting bugs or missing elements, and by suggesting improvements and new functionalities. 
Patches or at least ideas of how to implement the changes are most welcome.

### Acknowledgements

People who contributed with ideas, suggestions, patches, or simply encouragement include: Nicola Bernardini, Brett Cornwall, Jay Chernik, Pete Goodeve, Kenneth Flak, Dave Phillips, José Luis Cruz,
and Steven Yi.

The update to Csound 7 was done with the assistance of Claude (Anthropic).

## License

Copyright © 2001-2026 Luis Jure, The MIT License.

See the [`LICENSE`](./LICENSE) file for more details.
