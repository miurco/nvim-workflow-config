# jar — the source behind a dependency

`gd` on a class from a dependency lands in a buffer named `jar:///path/to/lib-sources.jar!/pkg/Thing.java`: the LSP names the file inside the sources jar, and Neovim cannot read that name. This module reads it, so the jump shows the source with its documentation. A dependency published without a sources jar leads to a `.class` entry instead (`…/lib.jar!/pkg/Thing.class`); the module then shows what the server decompiles.

| What | How |
|------|-----|
| the text of a source | `unzip -p <jar> <entry>`, into a buffer that is read only and never written |
| the text of a class | the server of the buffer the jump started in is asked for it: `workspace/executeCommand` with `decompile` and the address, when the server offers that command |
| the filetype | from the entry's name, or the language the decompiler names, so highlighting works |
| the LSP | the clients of the buffer the jump started in are attached, so the server keeps answering inside the dependency |

Nothing to press: it is a `BufReadCmd` on `jar://*!/*`. An entry with no text to show says `no source for <entry>`.

What the server answers inside a jar is the server's business. With `kotlin-lsp` 271.2085.0: hover works in Kotlin and Java sources, `gd` goes on from Kotlin sources and returns nothing from Java sources. With 271.3588.0: a class is decompiled to its declarations, without the bodies, and hover works inside it.

Its drive lives in `spec/drives/` and runs with the diff suite: `lua/diff/spec/run.sh`. The server in the drive is a stand-in that answers a definition with a path inside a jar built on the spot, and decompiles on request.
