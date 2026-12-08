#!/usr/bin/env python3
"""
Generate autoload/csound/aliases.vim from a checkout of the Csound manual
(https://github.com/csound/manual).

Every opcode page lives in docs/opcodes/<page>.md, and the published URL is
<base>/opcodes/<page>/.  Most opcodes are documented in a page with the same
name, so they need no entry.  This script records the exceptions:

  - operators and directives (==, +=, #define, ...)
  - names whose page differs only in case (MixerSend -> mixersend)
  - pages documenting several opcodes (harmon3 -> harmon234)

usage: python3 tools/gen_manual_aliases.py /path/to/manual [outfile]

this file is part of csound-vim
https://github.com/luisjure/csound-vim
"""

import html
import re
import subprocess
import sys
from pathlib import Path

HEADING = re.compile(r"^# (.+?)\s*$", re.M)
CALL = re.compile(r"\b([A-Za-z_]\w*)\s*\(")  # name( ... ) in modern syntax
FENCE = re.compile(r"```[^\n]*\n(.*?)```", re.S)


def syntax_section(text):
    """Return the text of the '## Syntax' section, or ''."""
    m = re.search(r"^## Syntax\s*$(.*?)(?=^## )", text, re.S | re.M)
    return m.group(1) if m else ""


def classic_names(block):
    """Opcode names in classic syntax lines: '[outs] name args'."""
    names = set()
    for line in block.splitlines():
        words = line.replace(",", " ").split()
        # outputs are followed by the opcode name; take every word that
        # could be an opcode name, filtering happens against the page name
        names.update(w for w in words if re.fullmatch(r"[A-Za-z_]\w*", w))
    return names


def sibling(name, stem):
    """True for harmon3 on page harmon234: same base, digit listed in stem."""
    m = re.fullmatch(r"(\D+)(\d{2,})", stem)
    n = re.fullmatch(r"(\D+)(\d)", name)
    return bool(m and n and m.group(1) == n.group(1) and n.group(2) in m.group(2))


def read_manual(manual):
    """Read the opcode pages of the manual checkout {manual}.

    Return (headings, aliases): the heading of every page by page name, and
    the names whose page has another name, with that page.
    """
    opdir = manual / "docs" / "opcodes"
    if not opdir.is_dir():
        sys.exit(f"{opdir} not found: is {manual} a checkout of csound/manual?")

    pages = {p.stem: p for p in sorted(opdir.glob("*.md"))}
    lower = {}
    for stem in pages:
        lower.setdefault(stem.lower(), stem)

    aliases = {}
    headings = {}

    def add(name, page):
        if name and name not in pages and name not in aliases:
            aliases[name] = page

    for stem, path in pages.items():
        text = path.read_text(encoding="utf-8")
        m = HEADING.search(text)
        heading = html.unescape(m.group(1)).replace("\\", "").strip() if m else ""
        heading = heading.replace("ˆ", "^")  # &circ; is not a caret
        headings[stem] = heading
        # the heading is the opcode name, except that the conversion to
        # Markdown lowercased some and dropped underscores of others
        squashed = stem.lower().replace("_", "")
        if heading and heading.lower() != stem.lower() and heading != squashed:
            add(heading, stem)

        for block in FENCE.findall(syntax_section(text)):
            for name in set(CALL.findall(block)) | classic_names(block):
                # only names that are clearly about this page: same name in
                # another case (MixerSend), or a numbered/suffixed sibling
                # of a page covering several opcodes (harmon2/3/4)
                if name == stem:
                    continue
                if name.lower() == stem.lower():
                    # an all-lowercase spelling of ATSadd is a typo in the
                    # manual, not the opcode name
                    if not (name.islower() and not stem.islower()):
                        add(name, stem)
                elif sibling(name, stem):
                    add(name, stem)
        # #define and friends: also accept the bare word under the cursor
        if heading.startswith("#") and heading[1:].isalpha():
            add(heading[1:], stem)
        if heading.startswith("$"):  # $NAME: macro expansion
            add("$", stem)
    return headings, aliases


def manual_rev(manual):
    """The short commit id of the manual checkout, or ''."""
    try:
        return subprocess.run(["git", "-C", str(manual), "rev-parse", "--short",
                               "HEAD"], capture_output=True, text=True).stdout.strip()
    except OSError:
        return ""


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    manual = Path(sys.argv[1]).expanduser()
    out = Path(sys.argv[2]) if len(sys.argv) > 2 else (
        Path(__file__).resolve().parent.parent / "autoload/csound/aliases.vim")
    aliases = read_manual(manual)[1]
    rev = manual_rev(manual)

    def vimstr(s):
        return "'" + s.replace("'", "''") + "'"

    lines = [
        "\" this file is part of csound-vim",
        "\" https://github.com/luisjure/csound-vim",
        "\" GENERATED by tools/gen_manual_aliases.py, do not edit",
        f"\" from csound/manual {rev}".rstrip(),
        "\" names whose manual page is not docs/opcodes/<name>.md",
        "",
        "function! csound#aliases#get() abort",
        "  return {",
    ]
    lines += [f"        \\ {vimstr(k)}: {vimstr(v)}," for k, v in sorted(aliases.items())]
    lines += ["        \\ }", "endfunction", ""]
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text("\n".join(lines), encoding="utf-8")
    print(f"{len(aliases)} aliases written to {out}")


if __name__ == "__main__":
    main()
