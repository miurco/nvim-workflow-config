# jar — the source behind a dependency

`gd` on a class from a dependency lands in a buffer named `jar:///path/to/lib-sources.jar!/pkg/Thing.java`: the LSP names the file inside the sources jar, and Neovim cannot read that name. This module reads it, so the jump shows the source with its documentation.

| What | How |
|------|-----|
| the text | `unzip -p <jar> <entry>`, into a buffer that is read only and never written |
| the filetype | from the entry's name, so highlighting works |
| the LSP | the clients of the buffer the jump started in are attached, so the server keeps answering inside the dependency |

Nothing to press: it is a `BufReadCmd` on `jar://*`.

What the server answers inside a jar is the server's business. With `kotlin-lsp` 271.2085.0: hover works in Kotlin and Java sources, `gd` goes on from Kotlin sources and returns nothing from Java sources.

Its drive lives in `spec/drives/` and runs with the diff suite: `lua/diff/spec/run.sh`. The server in the drive is a stand-in that answers a definition with a path inside a jar built on the spot.
