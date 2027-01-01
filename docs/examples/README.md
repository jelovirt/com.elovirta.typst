# Example templates

To use an example, set `typst.template` to its absolute path:

```shell
dita --input=guide.ditamap --format=typst --typst.template="$PWD/docs/examples/outdented-headings.typ"
```

| Template | Layout |
|---|---|
| [`outdented-headings.typ`](outdented-headings.typ) | Headings are numbered, such as "1.2.3 Title", and start at the page margin. Body text and section titles are indented. |
| [`hanging-numbers.typ`](hanging-numbers.typ) | Same, but only the numbers are at the page margin. The titles are aligned with the body text. |

For all options, see [Change the layout](../layout.md). The tests compile all templates in this directory.
