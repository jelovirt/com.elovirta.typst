# Change the layout

The layout is a Typst template. You change it with ordinary Typst `set` and `show` rules.

1. Copy `resources/template.typ`.
2. Add rules to the `theme` function in the copy.
3. Set `typst.template` to the absolute path of the copy.

```typst
// Import the default look and functions of the plug-in
#import "base.typ": *

// Define the rules that change the default look
#let theme(body) = {
  // Use the US Letter page size, with a wider margin on the binding side
  set page(paper: "us-letter", margin: (inside: 3cm, outside: 2cm, y: 2.5cm))
  // Set the font and size of body text
  set text(font: "New Computer Modern", size: 10pt)
  // Number the titles of topics, such as 1.2.3
  set heading(numbering: topic-number)
  // Make top-level titles larger and navy blue
  show heading.where(level: 1): set text(size: 22pt, fill: navy)
  // Add a light gray background to blocks of code
  show raw.where(block: true): set block(fill: luma(240))
  // Make the names of user interface controls navy blue
  show <dita:uicontrol>: set text(fill: navy)
  // Insert the content of the document
  body
}

// Use the rules in the document, and start chapters on odd pages
#let document-template = document-template.with(theme: theme, chapter-start: "odd")
```

The default look and all functions are in `resources/base.typ`. The plug-in copies it next to the template. Rules in `theme` have precedence over the defaults.

If the template uses its own images or other files, put them in a directory and set `typst.template.resources.dir` to it. Paths in the template are relative to that directory: for `/book/resources/logo.svg`, set the parameter to `/book/resources` and write `image("logo.svg")`.

For complete templates, see [Example templates](examples/README.md). If you have a theme file for the `com.elovirta.pdf` plug-in, set the `theme` parameter to it, or see [Mapping from PDF theme files](theme-mapping.md).

To try out changes quickly, set `typst.keep.source` to `yes` and run `typst watch --font-path fonts document.typ` in the `typst` directory.

The plug-in copies only the template and `base.typ`, so the template cannot import other local files.

## Style DITA elements

Most elements are ordinary Typst elements, such as `heading`, `list`, `enum`, `terms`, `table`, `figure`, `raw`, `strong`, and `link`. Others have a label, which is `dita:` and the element name:

| Label | Element |
|---|---|
| `<dita:uicontrol>`, `<dita:codeph>`, `<dita:term>`, … | Text of the element with the same name, in the DITA programming, software, UI, XML mention, and markup domains, and `term`, `cite`, `u`, `line-through`, `overline`, and `tt` |
| `<dita:shortdesc>` | Short description |
| `<dita:codeblock>`, `<dita:pre>`, `<dita:screen>`, `<dita:msgblock>` | Blocks of code. For all of them, use `raw.where(block: true)`. |
| `<dita:section-title>`, `<dita:example-title>` | Titles of sections, including the parts of a task, and of examples |
| `<dita:dl>`, `<dita:parml>` | Definition lists and parameter lists |
| `<dita:note>`, `<dita:note-label>` | Notes and hazard statements, and their labels |
| `<dita:typeofhazard>`, `<dita:consequence>`, `<dita:howtoavoid>` | Parts of a hazard statement that have only one paragraph |
| `<dita:table-header>` | Content of table header cells |
| `<dita:line-number>` | Line numbers in blocks of code |
| `<dita:index-title>`, `<dita:index-group>` | Title of the index, and the letters in it |

Section titles are headings that are not in the table of contents: `heading.where(outlined: false)`. To style the title of the table of contents separately, add the rule inside a rule for `outline`:

```typst
show outline: it => {
  show heading: set text(fill: red)
  it
}
```

Entries in the table of contents and titles of topics can have a different look in chapters, appendices, and parts. The function `topic-fields` returns the `kind` of a heading, and its `depth` in the chapter:

```typst
show outline.entry: it => {
  let fields = topic-fields(it.element)
  set text(weight: "bold") if fields.kind == "chapter"
  set block(above: 1em) if fields.depth == 0
  it
}
```

## Parameters of the document template

| Parameter | Description | Default |
|---|---|---|
| `theme` | Function that has the `set` and `show` rules | No rules |
| `title-page` | Function that draws the title page | `title-page` |
| `chapter-title`, `chapter-prefix` | Functions for the title of a chapter, appendix, or part, and for the text before it in the table of contents | "Chapter 1" above the title, "Chapter 1: " |
| `chapter-start` | Page on which chapters start: `"odd"`, `"even"`, or `none` for the next page. Pages that this adds are blank. | `none` |
| `separate-pages` | Whether the chapters in a part, the table of contents, and the lists of figures and tables also start on a new page | `false` |
| `restart-figures` | Whether the numbers of figures and tables start from 1 in each chapter | `false` |
| `code-font` | Font for code, or an array of a font and its replacements. Don't set the font with a rule for `raw`, because the arrows at line breaks need a font of their own. | `"DejaVu Sans Mono"` |
| `code-block-font` | Font for blocks of code, if it is not the same | `code-font` |
| `code-line-breaks` | Whether long lines of code break, with an arrow at the end of the line | `true` |
| `change-bar-position` | Distance of change bars from the left edge of the page | `1.8cm` |

## Number titles, figures, and pages

```typst
#let theme(body) = {
  // Topics: 1.2.3
  set heading(numbering: topic-number)
  // Figures and tables: 2-1
  set figure(numbering: chapter-figure-number)
  // Front matter: i, ii, iii
  set page(numbering: "i")
  body
}

#let document-template = document-template.with(
  theme: theme,
  restart-figures: true,
  // "1. Install" instead of "Chapter 1" and "Install" on separate lines
  chapter-title: it => [#it.number. #it.title],
  chapter-prefix: it => [#it.number. ],
)
// Page 1 is the first page of the first chapter or part
#let main-matter = main-matter.with(numbering: "1")
```

The argument of `chapter-title` and `chapter-prefix` has the fields `title`, `number`, `label`, such as "Chapter 1", and `kind`, which is `"chapter"`, `"appendix"`, or `"part"`.

## Headers and footers

Set `header` and `footer` of `page`. The function `running-fields` returns the titles and numbers for the current page. The comments in `base.typ` list all fields.

```typst
set page(header: context {
  let fields = running-fields()
  if calc.odd(here().page()) { align(end, fields.chapter) } else { fields.title }
})
```

## Functions of a template

Generated documents call these functions. All of them are in `base.typ`, so a template that imports it needs to define only those that it changes. To change a parameter, use `with`, for example `#let index-list = index-list.with(columns: 3)`. To replace a function, define it.

| Function | Used for | Parameters for templates |
|---|---|---|
| `document-template` | Whole document, in a show rule | See above |
| `main-matter` | Content from the first chapter or part of a bookmap, in a show rule | `numbering` |
| `table-of-contents` | Table of contents | `brief-depth`, `brief-title` for a brief table of contents before the full one |
| `list-of-figures`, `list-of-tables` | Lists in a bookmap | |
| `chapter-introduction` | Content of a chapter, an appendix, or a part before its first topic. To add a list of the topics after it, use `#let chapter-introduction(kind: "chapter", body) = body + topics-in-chapter()`. | `topics-in-chapter` has `title`, `depth` |
| `chapter-label` | Label of a chapter, an appendix, or a part | |
| `index-list` | Index | `columns` |
| `inline-element`, `block-element` | DITA elements that have a label | |
| `menu-separator` | Text between the items of a `menucascade` | |
| `note` | Notes | `color`, `fill`, and `stroke`, functions that get the type. `label-separator`, for a label on the same line as the text, for example `[: ]`. |
| `hazard-statement` | Hazard statements, with the symbol next to the text | `note`, the function that draws the note. If the template changes `note`, add `#let hazard-statement = hazard-statement.with(note: note)` after it. |
| `flag` | Content with DITAVAL flags. `document-template` draws the change bars. | |
| `display` | Content with display attributes, such as `scale` | |
| `code-block` | Blocks of code, also with line numbers | |
| `section-title` | Titles of sections and examples | |
| `page-reference` | Page numbers in cross-references. To remove them, use `#let page-reference(..args) = none`. | |
| `dita-table` | Tables | `header-fill`, `border`, `full-width` |
| `table-rules` | Borders of table cells, if the table sets its borders | `stroke` |
| `header-cell` | Content of table header cells | |
| `dita-image` | Images | |
| `inline-image` | Images in a line of text, such as icons. Icons are not higher than the text, unless the source sets the size. | `max-height`, `padding` |
