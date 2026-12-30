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
| `typst.keep.source` | Copy the Typst source, template, and images to the `typst` directory in the output directory. | `no` |
| `args.draft` | Include `draft-comment` and `required-cleanup`. | `no` |
| `args.gen.task.lbl` | Generate titles for the sections of a task, such as "Before you begin": `YES` or `NO`. | `NO` |
| `org.dita.index.skip` | Leave out the index. | `no` |
| `args.output.base` | Name of the PDF file, without the extension. | Name of the input file |

## Change the layout

Two files control the layout:

- `resources/template.typ` is the template. It has the settings that differ from the defaults.
- `resources/base.typ` has the default settings and the functions that apply them. The plug-in copies it next to the template, so any template can import it.

Copy `resources/template.typ`, add settings to the call of `configure` in the copy, and set `typst.template` to it:

```typst
#let (
  // … names of functions
) = configure((
  page-size: (paper: "us-letter"),
  styles: (
    h1: (text: (size: 22pt, fill: navy), block: (below: 12pt)),
    cmdname: (text: (weight: "bold")),
  ),
))
```

For all settings, see `default-settings` in `base.typ`. A style has the arguments of Typst functions, grouped by function, and adds to the default style.

For complete templates, see [Example templates](docs/examples/README.md).

If you have a theme file for the `com.elovirta.pdf` plug-in, see [Mapping from PDF theme files](docs/theme-mapping.md).

To limit the table of contents, set `contents-depth` to the number of heading levels to show. The default is `12`.

To add a brief table of contents before the full one, set `brief-contents-depth` to the number of heading levels to show, such as `1` or `2`. To change or translate its title, set `brief-contents-title`.

Other settings:

| Setting | Description | Default |
|---|---|---|
| `page-size`, `page-landscape`, `page-margin`, `mirror-margins` | Page size, orientation, and margins | A4, `false`, `2.5cm`, `false` |
| `page-columns`, `index-columns`, `column-gap` | Columns | `1`, `2`, `4%` |
| `header`, `footer` | Content and style of the header and the footer, also separately for odd and even pages | Title, page number |
| `body-indent` | Distance of the text from the headings | `0pt` |
| `chapter-start` | Page on which a chapter starts: `"odd"`, `"even"`, or `none` for the next page | `none` |
| `title-numbering-depth` | Number of heading levels that have numbers | `0` |
| `figure-caption-position`, `table-caption-position` | Position of captions | `bottom`, `top` |
| `list-markers`, `enum-formats` | Bullets and number formats by list level | `•`, `‣`, `–`, and `1.`, `a.`, `i.` |
| `definition-list-layout` | `"inline"`, `"stacked"`, or `"table"` | `"inline"` |
| `link-urls` | Addresses after the text of external links | `false` |
| `code-line-numbers` | Line numbers in all code blocks | `false` |
| `chapter-labels` | Labels such as "Chapter 1" for chapters, appendices, and parts of a bookmap | `true` |
| `chapter-contents`, `chapter-contents-depth`, `chapter-contents-title` | List of topics at the start of a chapter, its number of levels, and its title | `false`, `1`, `[Topics:]` |
| `page-references` | Page numbers in cross-references that have generated text, and in related links | `true` |
| `table-stroke` | Lines between table cells | `0.5pt + luma(150)` |

Long lines of code break with an arrow at the end of the line. To turn this off, set `code-line-breaks` to `false`. The arrow comes from the font in `resources/fonts`. To compile the kept source yourself, use `typst compile --font-path fonts document.typ`.

The plug-in copies only the template and `base.typ`, so the template cannot import other local files.

To try out changes quickly, set `typst.keep.source` to `yes` and run `typst watch document.typ` in the `typst` directory.

### Number titles

To number topics, set `title-numbering-depth`. Chapters then keep labels such as "Chapter 1". To change the format of titles, set `content` in their styles. It is a function that gets the fields `title`, `number`, and `label`:

```typst
#let numbered = (content: it => if it.number == none { it.title } else [#it.number #it.title])

// … in the call of configure
styles: (
  h1: numbered, h2: numbered, h3: numbered,
  toc-1: numbered, toc-2: numbered, toc-3: numbered,
  part: (content: it => [#it.label: #it.title]),
)
```

For example, the title of a chapter is then "1 Install" instead of "Chapter 1" and "Install" on separate lines, and its topics are "1.1 Windows" and "1.2 Linux". The styles `chapter`, `part`, and `appendix` replace `content` of the heading level. The styles `toc-chapter`, `toc-part`, and `toc-appendix` do the same in the table of contents.

### Add Typst rules

If there is no setting for a change, wrap `document-template` at the end of the template:

```typst
#let base-document-template = document-template
#let document-template(..args, body) = base-document-template(..args, {
  set table(fill: (_, y) => if y == 0 { luma(230) })
  body
})
```

### Functions of a template

Generated documents call these functions, so a template must define all of them. `configure` returns the default versions. To replace one, define it again after the call.

| Function | Used for |
|---|---|
| `document-template(title, subtitle, authors, lang, region, toc, body)` | Whole document, in a show rule |
| `table-of-contents()`, `list-of-figures(title)`, `list-of-tables(title)` | Table of contents, and lists in a bookmap |
| `index-list(title, see, see-also, groups)` | Index. The comments in `base.typ` describe `groups`. |
| `chapter-label(kind, number, label)` | Labels of chapters, appendices, and parts, such as "Chapter 1" |
| `inline-element(name, body)`, `block-element(name, body)` | Text and paragraphs of a DITA element that can have a style, such as `uicontrol` or `shortdesc` |
| `menu-separator()` | Text between the items of a `menucascade` |
| `note(type, label, body)` | Notes |
| `flag(color, background, style, bar, block, body)` | Content with DITAVAL flags. `document-template` draws the change bars. |
| `display(scale, frame, landscape, body)` | Content with display attributes, such as `scale` |
| `numbered-code(code, lang)` | Code blocks with line numbers |
| `page-reference(target, before, after)` | Page numbers in cross-references |
| `table-rules(..sides)` | Borders of table cells, if the table sets its borders |
| `header-cell(body)` | Content of table header cells |
| `dita-image(path, ..args)` | Images. The arguments are the same as for the Typst function `image`. |
| `inline-image(sized: false, body)` | Images in a line of text, such as icons. By default, icons are not higher than the text, unless the source sets the size. To change this, set `icon-height` and `icon-padding`. |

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
3. To let the template style the element, set `role` on the model element to the element name, and if it needs a default style, add the name to `styles` in `resources/base.typ`.
4. Add the element to a topic in `test/dita/elements`, publish `elements.ditamap`, and check the PDF. To compare, publish it with `--format=pdf`.

See the [Typst reference](https://typst.app/docs/reference/) for the markup.
