# com.elovirta.typst

DITA-OT plug-in that converts DITA to PDF with [Typst](https://typst.app/).

## Requirements

- DITA-OT 4.5. Until it is released, use the [`develop` branch](https://github.com/dita-ot/dita-ot/tree/develop). Earlier versions lack required fixes, such as for embedded SVG that has `xlink:href` attributes. The plug-in uses the `org.dita.index` and `org.dita.pdf2` plug-ins, which DITA-OT includes.
- Typst 0.15.1. Other versions have not been tested. See [Typst installation](https://github.com/typst/typst#installation).

## Install

[Build the plug-in](#build), and install the ZIP file:

```shell
dita install build/distributions/com.elovirta.typst-0.1.0.zip
```

## Usage

```shell
dita --input=book.ditamap --format=typst
```

### Parameters

| Parameter | Description | Default |
|---|---|---|
| `typst.exec` | Typst compiler, as a name on the `PATH` or as an absolute path. | `typst` |
| `typst.template` | Typst template file that sets the layout and styles. | `resources/template.typ` |
| `typst.template.resources.dir` | Directory of files that the template uses, such as images, as an absolute path. The plug-in copies the content of the directory next to the template. | None |
| `theme` | [PDF theme file](https://github.com/jelovirt/pdf-generator/wiki) that sets the layout and styles, instead of `typst.template`. Requires the `com.elovirta.pdf` plug-in. | None |
| `typst.keep.source` | Copy the Typst source, template, and images to the `typst` directory in the output directory. | `no` |
| `args.draft` | Include `draft-comment` and `required-cleanup`. | `no` |
| `args.gen.task.lbl` | Generate titles for the sections of a task, such as "Before you begin": `YES` or `NO`. | `NO` |
| `org.dita.index.skip` | Leave out the index. | `no` |
| `args.output.base` | Name of the PDF file, without the extension. | Name of the input file |

## Change the layout

The layout is a Typst template. You change it with ordinary Typst `set` and `show` rules.

1. Copy `resources/template.typ`.
2. Add rules to the `theme` function in the copy.
3. Set `typst.template` to the copy.

```typst
#import "base.typ": *

#let theme(body) = {
  set page(paper: "us-letter", margin: (inside: 3cm, outside: 2cm, y: 2.5cm))
  set text(font: "New Computer Modern", size: 10pt)
  set heading(numbering: topic-number)
  show heading.where(level: 1): set text(size: 22pt, fill: navy)
  show raw.where(block: true): set block(fill: luma(240))
  show <dita:uicontrol>: set text(fill: navy)
  body
}

#let document-template = document-template.with(theme: theme, chapter-start: "odd")
```

The default look and all functions are in `resources/base.typ`. The plug-in copies it next to the template. Rules in `theme` have precedence over the defaults.

If the template uses its own images or other files, put them in a directory and set `typst.template.resources.dir` to it. Paths in the template are relative to that directory: for `/book/resources/logo.svg`, set the parameter to `/book/resources` and write `image("logo.svg")`.

For complete templates, see [Example templates](docs/examples/README.md). If you have a theme file for the `com.elovirta.pdf` plug-in, set the `theme` parameter to it, or see [Mapping from PDF theme files](docs/theme-mapping.md).

To try out changes quickly, set `typst.keep.source` to `yes` and run `typst watch --font-path fonts document.typ` in the `typst` directory.

The plug-in copies only the template and `base.typ`, so the template cannot import other local files.

### Style DITA elements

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

### Parameters of the document template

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

### Number titles, figures, and pages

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

### Headers and footers

Set `header` and `footer` of `page`. The function `running-fields` returns the titles and numbers for the current page. The comments in `base.typ` list all fields.

```typst
set page(header: context {
  let fields = running-fields()
  if calc.odd(here().page()) { align(end, fields.chapter) } else { fields.title }
})
```

### Functions of a template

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

## Limitations

See [Known limitations](docs/known-limitations.md).

## Build

Building requires Java 17. With [SDKMAN!](https://sdkman.io/), run `sdk env` to use the Java and Gradle versions in `.sdkmanrc`.

```shell
./gradlew dist
```

The ZIP file is written to `build/distributions`. The version number comes from `build.gradle`, and the task writes it to `plugin.xml` in the ZIP file.

To publish a release, push a tag that is the same as the version in `build.gradle`, such as `0.1.0`. The `dist.yml` workflow builds the ZIP file and uploads it to the GitHub release of the tag. If the release doesn't exist, the workflow creates and publishes it.

## Develop

### Set up

Link the working directory to DITA-OT, so that you don't have to install the plug-in after each change:

```shell
ln -s "$PWD" <dita-ot>/plugins/com.elovirta.typst
<dita-ot>/bin/dita install
```

Changes to `xsl`, `resources`, and `build.xml` take effect the next time you run `dita`. After you change `plugin.xml`, run `dita install` again.

The `install` command warns that the version `${version}` doesn't follow syntax rules. You can ignore this, because only the `dist` task sets the version.

### Test

```shell
./gradlew test
```

| Tests | Purpose |
|---|---|
| `test/**/*.xspec` | XSpec tests for the stylesheets |
| `test/fixtures/*.xml` | Merged DITA files that are converted and compiled with Typst. Skipped if `typst` is not on the `PATH`. |
| `test/fixtures/merge/svg.xml` | Input of `xsl/topicmerge.xsl`, to test the files that it writes for embedded SVG |

The tests don't need DITA-OT. `test/stub` replaces the DITA-OT stylesheets that the plug-in imports.

To test the whole process, publish the source files in `test/dita`:

```shell
<dita-ot>/bin/dita --input=test/dita/book.ditamap --format=typst --output=out --typst.keep.source=yes
```

`test/dita/sampler/sampler.ditamap` is a book that uses every element of DITA 1.3 that is visible in the output, except learning and training content. To see the draft comments and flags too:

```shell
<dita-ot>/bin/dita --input=test/dita/sampler/sampler.ditamap --filter=test/dita/sampler/sampler.ditaval --format=typst --output=out --args.draft=yes
```

### How the conversion works

| Step | File | Result |
|---|---|---|
| 1 | `xsl/topicmerge.xsl` | Map and topics merged to one file, and embedded SVG saved as image files |
| 2 | `org.dita.index` plug-in | Index terms processed, and a sorted index added |
| 3 | `xsl/flagging.xsl`, mode `flags`, and `xsl/utils.xsl`, mode `flatten` | DITAVAL flags as attributes, and blocks moved out of paragraphs |
| 4 | `xsl/topic2model.xsl`, `xsl/domains.xsl`, `xsl/mathml-domain.xsl` (with the stylesheets in `xsl/mathml` for MathML), `xsl/flagging.xsl`, `xsl/display.xsl`, `xsl/table.xsl`, `xsl/index.xsl` | Model with elements that are close to Typst elements |
| 5 | `xsl/utils.xsl`, mode `whitespace` | Model with normalized whitespace |
| 6 | `xsl/model2typ.xsl` | Typst markup |
| 7 | `typst compile` | PDF |

Elements of the model are in the `com.elovirta.typst` namespace, with the prefix `typ`, such as `typ:strong`. DITA elements have no namespace. `xsl/model2typ.xsl` reads only the model, so its paths have no prefix (`xpath-default-namespace`). Other stylesheets read both, so they use the prefix.

MathML support has three parts:

- `xsl/mathml/content2presentation.xsl` converts content MathML to presentation MathML. It imports `xsl/mathml/ctop/ctop.xsl`, an unmodified copy of a third-party file (see `NOTICE`). Don't edit the copy.
- `xsl/mathml/mathml2typ.xsl` converts a presentation MathML element to Typst math. It has no dependencies on DITA or DITA-OT, so you can use it in other stylesheets.
- `xsl/mathml-domain.xsl` handles the DITA equation and MathML domains, and calls the converters.

The Typst markup has an invisible marker for each index term. The template function `index-list` looks up the page of each marker.

`xsl/topic2typ.xsl` runs steps 3–6, and `build.xml` runs the whole process.

### Add support for an element

1. Add a scenario to `test/topic2model.xspec`, and a template to `xsl/topic2model.xsl` that converts the DITA element to a model element.
2. If the model element is new, add a scenario to `test/model2typ.xspec`, and a template to `xsl/model2typ.xsl` that writes the Typst markup. Add new block elements to the `typ:is-block` function.
3. To let templates style the element, set `role` on the model element to the element name. The Typst markup then has the label `<dita:name>`. If the element needs a default look, add a rule to `default-theme` in `resources/base.typ`.
4. Add the element to a topic in `test/dita/elements`, publish `elements.ditamap`, and check the PDF. To compare, publish it with `--format=pdf`.

See the [Typst reference](https://typst.app/docs/reference/) for the markup.
