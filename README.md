# osert community filters

Pandoc Lua filters for [osert.rb](https://github.com/noraj/OSCP-Exam-Report-Template-Markdown), the Offensive Security Exam Report Template in Markdown.

## Include Markdown files

`include-markdown.lua` replaces standalone links to local Markdown files with their contents. It supports nested includes, relative resources, namespaced element IDs, internal anchor links, and circular-include detection.

Use a standalone link for files ending in `.md`:

```markdown
[Introduction](chapters/introduction.md)
[Target 1](chapters/target-1.md)
```

Use `{.include}` to include a file without a `.md` extension:

```markdown
[Appendix](chapters/appendix.txt){.include}
```

Run it through `osert.rb` with:

```bash
ruby osert.rb generate --lua-filter path/to/include-markdown.lua
```

## Include source files

`include-code.lua` replaces a fenced code block containing an `include` attribute with the contents of that file. The code-block class selects the syntax-highlighting language.

~~~markdown
```{.python include="exploits/assignment-x.py"}
```
~~~

The included path is resolved relative to the Markdown report first, then relative to the directory where `osert.rb` is run. Report generation fails if the file cannot be read.

```bash
ruby osert.rb generate --lua-filter path/to/include-code.lua
```

## Use both filters

Pass `include-markdown.lua` before `include-code.lua` so source-code includes inside included Markdown chapters are processed:

```bash
ruby osert.rb generate \
  --lua-filter path/to/include-markdown.lua \
  --lua-filter path/to/include-code.lua
```
