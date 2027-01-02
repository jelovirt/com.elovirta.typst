# Change the layout

The plug-in has a default layout. To change it, write a *template*: a text file that lists only your changes. Everything that you don't change keeps its default look.

You write the changes in the Typst language. You don't need to know programming to change fonts, colors, and sizes. Copy an example from this page and change the values.

## Make your first change

1. Save this example as `template.typ`:

   ```typst
   // Start from the default layout
   #import "base.typ": *

   // Add your changes between the braces { }
   #let theme(body) = {
     // Use the US Letter paper size
     set page(paper: "us-letter")
     // Keep this line last. It adds the content of your document.
     body
   }
   ```

2. Publish your document, and set the `typst.template` parameter to the template:

   ```shell
   dita --input=book.ditamap --format=typst --typst.template=template.typ
   ```

   If the template is not in the current directory, include its path, such as `templates/template.typ`.

You don't need to copy or edit `base.typ`. It has the default layout, and the plug-in adds it when you publish.

## Add more changes

A template has two kinds of changes, which are called *rules*:

- A `set` rule changes a setting, such as the paper size, for the whole document.
- A `show` rule changes only one kind of content, such as titles or code.

If one of your rules changes the same thing as the default layout, your rule is used.

This template has examples of common changes. Delete the lines that you don't need.

```typst
// Start from the default layout
#import "base.typ": *

// Add your changes between the braces { }
#let theme(body) = {
  // Use US Letter paper, with a wider margin on the binding side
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
  // Keep this line last. It adds the content of your document.
  body
}

// Start chapters on odd pages
#let document-template = document-template.with(chapter-start: "odd")
```

The last line is a *document setting*, not a rule, so it's outside the braces. See [Document settings](#document-settings).

For all settings that Typst has, see the [Typst reference](https://typst.app/docs/reference/). For complete templates, see [Example templates](examples/README.md).

## Use a PDF theme file

If you already have a theme file for the `com.elovirta.pdf` plug-in, you don't need a template. Install version 0.9 or later of that plug-in, and set the `theme` parameter to the theme file. To convert a theme file to a template by hand, see [Mapping from PDF theme files](theme-mapping.md).

## Add a logo or other files

1. Put the files that the template uses in one directory, for example `resources/logo.svg`.
2. In the template, write the path from that directory: `image("logo.svg")`.
3. When you publish, set the `typst.template.resources.dir` parameter to the directory:

   ```shell
   dita --input=book.ditamap --format=typst --typst.template=template.typ --typst.template.resources.dir=resources
   ```

Without this parameter, the template can't use other files.

## See your changes faster

You can see changes to a template without publishing the DITA files again each time:

1. Publish once with `--typst.keep.source=yes`. The output directory then has a `typst` directory with a copy of your template.
2. In the `typst` directory, run this command:

   ```shell
   typst watch --font-path fonts document.typ
   ```

3. Edit `template.typ` in the `typst` directory. Each time that you save the file, Typst updates `document.pdf`.
4. When you're done, copy `template.typ` back to your own directory. The next time you publish, the plug-in replaces the copy.

## Style DITA elements

To change the look of one DITA element, write a `show` rule for it. The name to use depends on the element.

Common content has a Typst name:

| Typst name | Content |
|---|---|
| `heading` | Titles of topics, chapters, and sections |
| `list`, `enum` | Bulleted lists, numbered lists and steps |
| `terms` | Definition lists |
| `table`, `figure` | Tables, and figures and tables that have a title |
| `raw` | Code |
| `strong` | Bold text |
| `link` | Links |

Other DITA elements have a name that starts with `dita:`, in angle brackets. For example, this rule makes the text of `uicontrol` elements navy blue:

```typst
show <dita:uicontrol>: set text(fill: navy)
```

| Name | DITA content |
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

For the titles of sections, you can also use `heading.where(outlined: false)`, which means headings that are not in the table of contents.

To change only the title of the table of contents, put the rule inside a rule for `outline`, which is the Typst name of the table of contents:

```typst
show outline: it => {
  show heading: set text(fill: red)
  it
}
```

Chapters, appendices, and parts can look different from topics. This example makes chapters bold in the table of contents, and adds space above chapters, appendices, and parts. `kind` is the type of the title, such as `"chapter"`, and `depth` is its level in the chapter, where `0` is the chapter itself:

```typst
show outline.entry: it => {
  let fields = topic-fields(it.element)
  set text(weight: "bold") if fields.kind == "chapter"
  set block(above: 1em) if fields.depth == 0
  it
}
```

## Document settings

These settings are for the whole document. Write them outside the `theme` braces, separated by commas:

```typst
#let document-template = document-template.with(
  // Start chapters on odd pages
  chapter-start: "odd",
  // Start the numbers of figures and tables from 1 in each chapter
  restart-figures: true,
)
```

| Setting | Description | Default |
|---|---|---|
| `title-page` | Content and layout of the title page. For an example, see `title-page` in `base.typ`. | Title, alternative title, and authors |
| `chapter-title`, `chapter-prefix` | Title of a chapter, appendix, or part, and the text before it in the table of contents. See [Number titles, figures, and pages](#number-titles-figures-and-pages). | "Chapter 1" above the title, "Chapter 1: " |
| `chapter-start` | Page on which chapters start: `"odd"`, `"even"`, or `none` for the next page. Pages that this adds are blank. | `none` |
| `separate-pages` | Set to `true` to also start the chapters in a part, the table of contents, and the lists of figures and tables on a new page | `false` |
| `restart-figures` | Set to `true` to start the numbers of figures and tables from 1 in each chapter | `false` |
| `code-font` | Font for code. To add a replacement font, use `("First font", "Second font")`. Don't set the font with a `show` rule for `raw`, because then the arrows at line breaks can be wrong. | `"DejaVu Sans Mono"` |
| `code-block-font` | Font for blocks of code, if it is not the same | `code-font` |
| `code-line-breaks` | Set to `false` to not break long lines of code. By default, they break, with an arrow at the end of the line. | `true` |
| `change-bar-position` | Distance of change bars from the left edge of the page | `1.8cm` |

## Number titles, figures, and pages

This example numbers topics, figures, and tables, and uses roman page numbers before the first chapter:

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
  restart-figures: true,
  // "1. Install" instead of "Chapter 1" and "Install" on separate lines
  chapter-title: it => [#it.number. #it.title],
  chapter-prefix: it => [#it.number. ],
)
// Page 1 is the first page of the first chapter or part
#let main-matter = main-matter.with(numbering: "1")
```

In `chapter-title` and `chapter-prefix`, you can use these values:

| Value | Content |
|---|---|
| `it.title` | Title, such as "Install" |
| `it.number` | Number, such as "1" |
| `it.label` | Label and number, such as "Chapter 1" |
| `it.prefix` | Text before the title in the table of contents in the language of the document, such as "Chapter 1: " |
| `it.kind` | `"chapter"`, `"appendix"`, or `"part"` |

## Headers and footers

Set the `header` and `footer` of the page. In them, `running-fields()` gives you the titles and numbers for the current page. This example shows the chapter title on odd pages and the document title on even pages:

```typst
set page(header: context {
  let fields = running-fields()
  if calc.odd(here().page()) { align(end, fields.chapter) } else { fields.title }
})
```

You can use these values:

| Value | Content |
|---|---|
| `fields.title` | Title of the document |
| `fields.chapter` | Number and title of the current chapter |
| `fields.chapter-title` | Only the title of the chapter |
| `fields.chapter-number` | Only the number of the chapter |
| `fields.folio` | Page number |
| `fields.page-count` | Number of pages |

For parts and appendices, write `part` or `appendix` instead of `chapter`.

## Change other parts

Each part of the document, such as notes, tables, and the index, has a *function* in `base.typ` that controls it. Many functions have settings that you can change. Write the change outside the `theme` braces. For example, this line sets the index in three columns:

```typst
#let index-list = index-list.with(columns: 3)
```

If you know Typst well, you can also replace a function with your own. The comments in [`base.typ`](../resources/base.typ) describe each function and its settings.

| Function | Part of the document | Settings |
|---|---|---|
| `theme` | Your `set` and `show` rules | |
| `document-template` | Whole document | See [Document settings](#document-settings) |
| `main-matter` | Content from the first chapter or part of a bookmap | `numbering` |
| `table-of-contents` | Table of contents | `brief-depth`, `brief-title` for a brief table of contents before the full one. The titles are [translated](development.md#translate-or-change-generated-text). |
| `list-of-figures`, `list-of-tables` | Lists in a bookmap | |
| `chapter-introduction` | Content of a chapter, an appendix, or a part before its first topic. To add a list of the topics after it, use `#let chapter-introduction(kind: "chapter", body) = body + topics-in-chapter()`. | `topics-in-chapter` has `title`, `depth`. The title is [translated](development.md#translate-or-change-generated-text). |
| `chapter-label` | Label of a chapter, an appendix, or a part | |
| `index-list` | Index | `columns` |
| `inline-element`, `block-element` | DITA elements that have a label | |
| `menu-separator` | Text between the items of a `menucascade` | |
| `note` | Notes | `label-separator`, for a label on the same line as the text: `auto` for the colon in the language of the document, or your own, for example `[ – ]`. `color`, `fill`, and `stroke`, as functions that get the type of the note. |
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
