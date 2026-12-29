# Known limitations

## Content that is not supported

| Content | Result | Warning in the log |
|---|---|---|
| MathML, and other `foreign` or `unknown` content except SVG | Left out | Yes |
| Embedded SVG in a publication of a single topic, without a map | Left out | Yes |
| `object`, such as video | Left out, including its description | No |
| `longdescref` and `longquoteref` | Left out | No |
| Image maps | Image with a numbered list of the links, without clickable areas | No |
| Syntax diagrams | Text with brackets for optional syntax and braces for choices, not a railroad diagram | No |

## Glossary and flags

- A generated glossary list shows only terms and definitions, in the order of the map. Glossary entries elsewhere in the map show all their content.
- Flags inside code, such as on a phrase in a code block, have no effect. Flags on the whole code block work.
- Flag colors must be hexadecimal, or one of the 18 basic color names such as `red`. Other colors are ignored, with a warning in the log.
- All change bars have the same style. The value of `changebar` has no effect, and the color comes from `color`.

## Index

- A bookmap has an index only if it contains `indexlist`. A map has an index at the end, if it has index terms. A single topic has no index.
- A page range (`start` and `end`) that has no end shows only the first page.
- If several terms use the same `start` value, they all get the same page numbers.
- The `noindex` value of `otherprops` has no effect.

## Links

- A link to content that is not in the output becomes plain text, with a warning in the log. A related link without text is left out.
- A link to an element inside a title, such as a `ph` with an ID, becomes plain text. A link to the topic or section works.

## Images

- Images must be local PNG, JPEG, GIF, SVG, WebP, or PDF files. For other images, the output has the alternative text.
- A missing or damaged image file stops the build.
- DITA-OT 4.4.2 stops the build if embedded SVG has an `xlink:href` attribute, such as in a `use` element. This happens before the plug-in runs. References such as `url(#id)` work.

## Tables and code

- `frame`, `colsep`, `rowsep`, `orient`, and `rotate` in tables have no effect. The template sets the borders.
- Line numbers in code blocks (`show-line-numbers`) are not supported.
- Long inline code breaks only after punctuation and before uppercase letters. A longer word can run into the margin.
- Code that is copied from the PDF can contain invisible soft hyphens, if the code line is too long for the page or the inline code has more than 20 characters. To prevent this, set `code-line-breaks` to `false` in the template.
- A code block in a figure does not continue on the next page, which can leave a gap at the end of a page.

## Layout and language

- Headings have no numbers, and chapters, parts, and appendices have no labels.
- PDF themes and customizations for the `pdf` transformation type have no effect. Use a [Typst template](../README.md#change-the-layout) instead.
- Lists of figures and tables have the titles "Figure" and "Table" in the document language.
- The title of the brief table of contents is not translated. Set `brief-contents-title` in the template.
- The default fonts don't include all writing systems. For others, such as Arabic or Japanese, Typst uses the fonts on the computer, so the result can vary. To choose the fonts, change the template.

## Tested versions

Only DITA-OT 4.4 and Typst 0.15.1 have been tested.
