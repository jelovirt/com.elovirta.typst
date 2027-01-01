# Example templates

To use an example, download the file, and set the `typst.template` parameter to its full path:

```shell
dita --input=guide.ditamap --format=typst --typst.template="$PWD/outdented-headings.typ"
```

| Template | Layout |
|---|---|
| [`outdented-headings.typ`](outdented-headings.typ) | Headings are numbered, such as "1.2.3 Title", and start at the page margin. Body text and section titles are indented. |
| [`hanging-numbers.typ`](hanging-numbers.typ) | Same, but only the numbers are at the page margin. The titles are aligned with the body text. |

For all options, see [Change the layout](../layout.md).
