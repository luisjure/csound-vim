# csound-vim

## Csound tools for Vim

**`csound-vim`** is a plugin that turns the powerful text editor [Vim](https://www.vim.org/) into a simple but productive
Csound development environment.

It provides several functionalities for editing Csound files (`.orc`, `.sco`, `.csd`, `.udo`), like syntax recognition and
highlighting, folding, autocompletion, quick access to the Csound manual and templates, as well as commands for compiling Csound files and listening to the results, without leaving the editor.

**`csound-vim`** can be combined with Steven Yi's [csound-repl](https://github.com/kunstmusik/csound-repl) for live coding.


## Installation

`csound-vim` requires Vim 9.1 or later, or Neovim 0.10 or later.

`csound-vim` follows the standard Vim plugin structure, and can be installed like any other plugin.

### where to install it

`csound-vim` should be installed in your usual plugin directory.

When using **Vim's native package management** (added in Vim 8), the path of Vim's local plugin directory is of the form:

    $HOME/.vim/pack/foo/start/

where `foo` is you whatever arbitrary name you chose. 

If you are using a **plugin manager** like [pathogen](https://github.com/tpope/vim-pathogen), your plugins should be located under:
 
    $HOME/.vim/bundle/

This should also work with other compatible plugin managers, like [Vundle](https://github.com/VundleVim/Vundle.vim), [NeoBundle](https://github.com/Shougo/neobundle.vim), or [vim-plug](https://github.com/junegunn/vim-plug).

### how to install it

In your Vim plugin directory you can either download and unpack the latest [release](https://github.com/luisjure/csound-vim/releases), or clone the `git` repository:

    git clone git://github.com/luisjure/csound-vim/

In this case, you can update the plugin simply running `git pull` in the `csound-vim` plugin directory.

### system-wide installation

Although it is generally recommended to install Vim plugins locally under users' homes, the plugin can also be installed system-wide following the methods described above, substituting `$HOME/.vim/` with `$VIM/vimfiles/`.

### Installation with a package manager

`vim-csound` has been packaged for some Linux distributions, and can be installed using the respective package managers:

- [Arch Linux](https://archlinux.org/packages/community/any/vim-csound/): `pacman -S vim-csound`
- [Gentoo](https://packages.gentoo.org/packages/app-vim/csound-syntax): `emerge app-vim/csound-syntax`


## Features

### syntax highlighting

The plugin provides highlighting of all (or most) Csound syntactic elements. 

The list of opcodes for highlighting is loaded from an external file. By default, the file **`syntax/csound_opcodes`** will be used, containing a list of `opcodes` updated to Csound 6.14.

#### user-defined `opcodes` list

If the file **`syntax/mycsound_opcodes`** exists, it will be loaded instead of the default file.

It is recommended to generate this local file from the output of `csound -z`, to match the installed version of Csound. Two scripts are provided (Python and bash) that, in case they work, will do this automatically. They have had very limited testing and only on Linux, so try them at your own risk.

Running any of these two scripts, should generate the file `mycsound_opcodes` under `syntax/`:

    bash opcodelistfromcsound-z.sh

    python opcodelistfromcsound-z.py
   

### folding

The [folding](http://vimdoc.sourceforge.net/htmldoc/usr_28.html) function in Vim is used to fold orchestra and score sections, instruments and user defined opcodes, multi-line comments, etc.

By default, the folding method is set to `syntax` by the plugin. It has been reported that, on some systems, folding might impact the performance negatively for large files with many folds. If that is the case, syntax folding can be disabled by including this line in `.vimrc`:

    let g:csound_fold = 0

To keep syntax folding, but having the folds open by default when creating or opening a file, this line should be included instead:

    autocmd FileType csound normal zR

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
See [`:he ins-completion`](http://vimdoc.sourceforge.net/htmldoc/insert.html#ins-completion) for more details.

### Csound manual

In normal mode, **`K`** opens the [Csound manual](https://github.com/csound/manual) page for the opcode, operator or directive under the cursor; **`F1`** always opens it in the web browser.

If the global variable `g:csound_manual` points to a local checkout of the manual, the Markdown source of the page is shown in a read-only window inside Vim (works offline, `q` closes it, `gf` follows links). Otherwise, the page of the [web manual](https://csound.com/manual/) is opened in the default browser.

    git clone https://github.com/csound/manual ~/src/csound-manual

and in `.vimrc`:

    let g:csound_manual = "~/src/csound-manual"

**`:CsoundManual name`** looks up any name, with tab completion.

### example `csd`

With a local copy of the manual, the **`F2`** key opens in a new tab an example `csd` for the opcode under the cursor, as included in its manual page. The "modern" version of the examples is preferred; set `g:csound_example_style` to `"classic"` to change that.

### documentation

See **`:help csound-vim`** for all options, commands and mappings. Run `:helptags ALL` after installing the plugin, unless your plugin manager does it for you.

## Contributing

You can contribute to the development of this plugin by reporting bugs or missing elements, and by suggesting improvements and new functionalities. 
Patches or at least ideas of how to implement the changes are most welcome.

### Acknowledgements

People who contributed with ideas, suggestions, patches, or simply encouragement include: Nicola Bernardini, Brett Cornwall, Jay Chernik, Pete Goodeve, Dave Phillips, and Steven Yi.

## License

Copyright © 2001-2020 Luis Jure, The MIT License.

See the [`LICENSE`](./LICENSE) file for more details.
