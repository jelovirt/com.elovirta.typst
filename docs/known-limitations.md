# Known limitations

## Content that is not supported

| Content | Result | Warning in the log |
|---|---|---|
| `foreign` and `unknown` content except SVG and MathML | Left out | Yes |
| Embedded SVG in a publication of a single topic, without a map | Left out | Yes |
| `object`, such as video | Description, with a link if the object is on the web. A local object without a description is left out. | If it is left out |
| `longdescref` | Left out | No |
| Image maps | Image with a numbered list of the links, without clickable areas | No |
| Syntax diagrams | Text with brackets for optional syntax and braces for choices, not a railroad diagram | No |

## Equations

- Content MathML is converted to presentation MathML, unless the equation has a presentation version in `semantics`. The notation can't be configured.
- Some operators in strict content MathML are written as functions, such as "remainder (a, b)" instead of "a mod b". Sums and products over a function have a lambda expression.
- For unknown elements, the output has their text, or their name if they are empty, with a warning in the log.
- DITA-OT embeds the file that a `mathmlref` refers to, and the root element of the file must be `math`. For a fragment in `href`, DITA-OT needs an `xml:id`, or an `id` that is declared in a DTD. Otherwise it embeds the whole file.
- These have no effect: colors and sizes, `linethickness` other than zero, `scriptlevel`, row and column lines and spans in tables, and alignment of single cells. Columns are aligned only if all have the same alignment.
- Elementary math (`mstack` and `mlongdiv`) is written on one line, with a warning in the log.
- A character image (`mglyph`) is replaced with its alternative text.
- A right-to-left direction (`dir="rtl"`) has no effect.
- A table whose `columnalign` starts with `right left` or `right center left` is written as aligned lines, if it is the whole equation. Other tables are matrices.
- A table can continue on the next page only if it is the whole equation and has aligned lines or more than 30 rows. With more than 30 rows, its columns are aligned to the left. If the equation has a number, each page shows it.
- An equation that is wider than the page breaks after operators. If that isn't enough, such as for a wide table, the equation is smaller.
- `linebreak="newline"` has an effect only in the main row of an equation, or for `mspace`, in a table cell. The lines of an equation are centered.
- The `menclose` notations `circle` and `roundedbox` are drawn as a box with rounded corners. Notations such as `phasorangle` are left out. A `verticalstrike` can be longer than the height of the content.
- Arrows stretch only to the width of a label over or under them, or as accents. They don't stretch to the width of a table column or to the height of the content next to them.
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

## Tables and code

- A table that has none of `frame`, `colsep`, and `rowsep` has the borders of the template. If a table has only some of them, the default for the others is a visible border.
- `pgwide` and `expanse` have no effect, because tables and figures always use the width of the text.
- A table with `orient="land"` inside other content, such as a list item, does not continue on the next page. Other landscape tables are on their own pages.
- Alignment on a character (`char` and `charoff`) is not supported.
- Long inline code breaks only after punctuation and before uppercase letters. A longer word can run into the margin.
- Code that is copied from the PDF can contain invisible soft hyphens, if the code line is too long for the page or the inline code has more than 20 characters. To prevent this, set the `code-line-breaks` parameter of `document-template` to `false`.
- A code block in a figure does not continue on the next page, which can leave a gap at the end of a page.

## Layout and language

- By default, headings have no section numbers. Only chapters, parts, and appendices of a bookmap have numbers, such as "Chapter 1". To add section numbers, see [Number titles, figures, and pages](layout.md#number-titles-figures-and-pages).
- A cross-reference has a page number only if DITA-OT generated its text. All related links have page numbers.
- The titles of the parts of a troubleshooting topic, such as "Cause", are in English in all languages. To add a language, see [Translate or change generated text](development.md#translate-or-change-generated-text).
- The title page shows only the title, subtitle, and authors. Other book metadata, such as the publisher, is left out.
- Customizations of the `org.dita.pdf2` plug-in have no effect. Use a [Typst template](layout.md) or a PDF theme file instead. Themes require version 0.9 or later of the `com.elovirta.pdf` plug-in, and some theme keys have no Typst equivalent. See [Mapping from PDF theme files](theme-mapping.md).
- The title of the brief table of contents, "Contents at a glance", is in English in all languages. To add a language, see [Translate or change generated text](development.md#translate-or-change-generated-text).
- The list of topics in a chapter has no title in Finnish, Romanian, Russian, and Swedish, because DITA-OT has no translation for it. To add a title, see [Translate or change generated text](development.md#translate-or-change-generated-text).
- In Spanish, the title of the table of contents is "Contents", because DITA-OT has no translation for it.
- The default fonts don't include all writing systems. For others, such as Arabic or Japanese, Typst uses the fonts on the computer, so the result can vary. To choose the fonts, change the template.

## Tested versions

Only DITA-OT 4.5 and Typst 0.15.1 have been tested. In earlier versions of DITA-OT, MathML in separate files (`mathmlref`) is left out of the PDF.
