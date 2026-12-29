# Known limitations

## Content that is not supported

| Content | Result | Warning in the log |
|---|---|---|
| `foreign` and `unknown` content except SVG and MathML | Left out | Yes |
| Embedded SVG in a publication of a single topic, without a map | Left out | Yes |
| `object`, such as video | Left out, including its description | No |
| `longdescref` and `longquoteref` | Left out | No |
| Image maps | Image with a numbered list of the links, without clickable areas | No |
| Syntax diagrams | Text with brackets for optional syntax and braces for choices, not a railroad diagram | No |

## Equations

- The plug-in supports presentation MathML. For content MathML and unknown elements, the output has their text, with a warning in the log.
- A `mathmlref` must refer to a file with the `format` `mathml` or `mml`. The fragment in `href`, if any, is the `id` of a MathML element. If the plug-in cannot read the MathML, it leaves out the equation, with a warning in the log.
- These have no effect: colors and sizes, `linethickness` other than zero, `scriptlevel`, row and column lines and spans in tables, and alignment of single cells. Columns are aligned only if all have the same alignment.
- A table whose `columnalign` starts with `right left` or `right center left` is written as aligned lines, if it is the whole equation. Other tables are matrices.
- The `menclose` notations `circle` and `roundedbox` are drawn as a box with rounded corners. Notations such as `phasorangle` are left out.
- Arrows over or under other content don't stretch to the width of the content, except as accents.
- Only one `equation-number` for each equation is used.
- In the title of the document, such as in the page header, an equation is plain text.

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

- A table that has none of `frame`, `colsep`, and `rowsep` has the borders of the template. If a table has only some of them, the default for the others is a visible border.
- `pgwide` and `expanse` have no effect, because tables and figures always use the width of the text.
- A table with `orient="land"` inside other content, such as a list item, does not continue on the next page. Other landscape tables are on their own pages.
- Alignment on a character (`char` and `charoff`) is not supported.
- Long inline code breaks only after punctuation and before uppercase letters. A longer word can run into the margin.
- Code that is copied from the PDF can contain invisible soft hyphens, if the code line is too long for the page or the inline code has more than 20 characters. To prevent this, set `code-line-breaks` to `false` in the template.
- A code block in a figure does not continue on the next page, which can leave a gap at the end of a page.

## Layout and language

- Headings have no section numbers. Only chapters, parts, and appendices of a bookmap have numbers, such as "Chapter 1".
- A cross-reference has a page number only if DITA-OT generated its text. All related links have page numbers.
- The title page shows only the title, subtitle, and authors. Other book metadata, such as the publisher, is left out.
- PDF themes and customizations for the `pdf` transformation type have no effect. Use a [Typst template](../README.md#change-the-layout) instead.
- Lists of figures and tables have the titles "Figure" and "Table" in the document language.
- The titles of the brief table of contents and of the topic list of a chapter are not translated. Set `brief-contents-title` and `chapter-contents-title` in the template.
- The default fonts don't include all writing systems. For others, such as Arabic or Japanese, Typst uses the fonts on the computer, so the result can vary. To choose the fonts, change the template.

## Tested versions

Only DITA-OT 4.4 and Typst 0.15.1 have been tested.
