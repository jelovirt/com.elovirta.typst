# com.elovirta.typst

DITA-OT plug-in that converts DITA to PDF with [Typst](https://typst.app/).

## Requirements

- DITA-OT 4.4. Other versions have not been tested.
- Typst 0.15.1. Other versions have not been tested. See [Typst installation](https://github.com/typst/typst#installation).

## Install

Copy or link this directory to the `plugins` directory of DITA-OT, and run:

```shell
dita install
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
| `args.output.base` | Name of the PDF file, without the extension. | Name of the input file |

## Change the layout

Copy `resources/template.typ`, edit the copy, and set `typst.template` to it. A template must define these functions:

| Function | Used for |
|---|---|
| `document-template(title, subtitle, authors, lang, region, toc, body)` | Whole document, in a show rule |
| `table-of-contents()`, `list-of-figures(title)`, `list-of-tables(title)` | Lists in a bookmap |
| `note(type, label, body)` | Notes |
| `header-cell(body)` | Content of table header cells |

The plug-in copies only the template file, so the template cannot import other local files.

To try out changes quickly, set `typst.keep.source` to `yes` and run `typst watch document.typ` in the `typst` directory.

## Limits

- Indexes, glossary lists, DITAVAL flagging, MathML, and embedded SVG are not supported.
- Images must be local PNG, JPEG, GIF, SVG, WebP, or PDF files. For other images, the output has the alternative text.
- A missing image file stops the build.
- Lists of figures and tables use the titles "Figure" and "Table" in the document language.

## Develop

Development requires Java 17. With [SDKMAN!](https://sdkman.io/), run `sdk env` to use the version in `.sdkmanrc`.

Run the tests with `./gradlew test`. Tests that compile the output are skipped if `typst` is not on the `PATH`.

The conversion has these steps:

1. `topicmerge.xsl` merges the map and topics.
2. `utils.xsl` (mode `flatten`) moves blocks out of paragraphs.
3. `topic2model.xsl` converts DITA to a model that is close to Typst elements.
4. `model2typ.xsl` writes the model as Typst markup.
