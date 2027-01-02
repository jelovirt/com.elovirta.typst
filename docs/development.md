# Development

## Build

Building requires Java 17. With [SDKMAN!](https://sdkman.io/), run `sdk env` to use the Java and Gradle versions in `.sdkmanrc`.

```shell
./gradlew dist
```

The ZIP file is written to `build/distributions`. The version number comes from `build.gradle`, and the task writes it to `plugin.xml` in the ZIP file.

To publish a release, push a tag that is the same as the version in `build.gradle`, such as `0.2.0`. The `dist.yml` workflow builds the ZIP file and uploads it to the GitHub release of the tag. If the release doesn't exist, the workflow creates and publishes it.

## Set up

Link the working directory to DITA-OT, so that you don't have to install the plug-in after each change:

```shell
ln -s "$PWD" <dita-ot>/plugins/com.elovirta.typst
<dita-ot>/bin/dita install
```

Changes to `xsl`, `resources`, and `build.xml` take effect the next time you run `dita`. After you change `plugin.xml` or `xsl/strings.xml`, run `dita install` again.

The `install` command warns that the version `${version}` doesn't follow syntax rules. You can ignore this, because only the `dist` task sets the version.

## Test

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

## How the conversion works

| Step | File | Result |
|---|---|---|
| 1 | `xsl/topicmerge.xsl` | Map and topics merged to one file, and embedded SVG saved as image files |
| 2 | `org.dita.index` plug-in | Index terms processed, and a sorted index added |
| 3 | `xsl/flagging.xsl`, mode `flags`, and `xsl/utils.xsl`, mode `flatten` | DITAVAL flags as attributes, and blocks moved out of paragraphs |
| 4 | `xsl/topic2ast.xsl`, `xsl/domains.xsl`, `xsl/mathml-domain.xsl` (with the stylesheets in `xsl/mathml` for MathML), `xsl/flagging.xsl`, `xsl/display.xsl`, `xsl/table.xsl`, `xsl/index.xsl` | Syntax tree of Typst |
| 5 | `xsl/utils.xsl`, mode `whitespace` | Syntax tree with normalized whitespace |
| 6 | `xsl/complete.xsl` | Syntax tree with link texts, and without labels and links that have no use or target |
| 7 | `xsl/ast2typ.xsl` | Typst source |
| 8 | `typst compile` | PDF |

`xsl/topic2typ.xsl` runs steps 3–7 and writes the start of the document, such as the call to `document-template`. `build.xml` runs the whole process.

### Syntax tree

The syntax tree is XML that describes Typst code. Only `xsl/ast2typ.xsl` writes Typst syntax, so other stylesheets don't need to escape text or write number signs, commas, or brackets.

The names of elements are the names in the [Typst reference](https://typst.app/docs/reference/), and each kind of element has a namespace:

| Prefix | Elements | Example |
|---|---|---|
| `model`, `text`, `layout`, `visualize`, `introspection`, `math` | Functions in the Typst library with the same name | `model:heading` |
| `tpl` | Functions in `resources/base.typ` and the template | `tpl:note` |
| `code` | Code, such as arguments and variables | `code:argument` |
| `type` | Values | `type:str` |
| `op` | Operators | `op:add` |

The `code:argument` children of a function are its arguments, and other children are its content. For example, this element becomes `#note(type: "tip", label: [Tip])[Save often.]`:

```xml
<tpl:note>
  <code:argument name="type">
    <type:str>tip</type:str>
  </code:argument>
  <code:argument name="label">
    <type:content>Tip</type:content>
  </code:argument>
  <model:par>Save often.</model:par>
</tpl:note>
```

`xsl/ast2typ.xsl` uses the short syntax where it can. For example, `model:strong` becomes `*text*`, or `#strong[text]` in the middle of a word. The comment at the start of `xsl/ast.xsl` describes all elements.

### MathML

MathML support has three parts:

- `xsl/mathml/content2presentation.xsl` converts content MathML to presentation MathML. It imports `xsl/mathml/ctop/ctop.xsl`, an unmodified copy of a third-party file (see `NOTICE`). Don't edit the copy.
- `xsl/mathml/mathml2ast.xsl` converts a presentation MathML element to the syntax tree of Typst math. It has no dependencies on DITA or DITA-OT, so you can use it in other stylesheets, together with `xsl/ast.xsl` and `xsl/ast2typ.xsl`.
- `xsl/mathml-domain.xsl` handles the DITA equation and MathML domains, and calls the converters.

### Index

The Typst source has an invisible marker for each index term. The template function `index-list` looks up the page of each marker.

### Generated text

Generated text, such as "Note" and "Chapter 1", comes from the DITA-OT variables in the `org.dita.base` and `org.dita.pdf2` plug-ins. The files `xsl/strings*.xml` have the variables that those plug-ins don't have, in the same format. In the stylesheets, use the `typ:variable` function to get a text. The template has no texts of its own: `document-template` gets the titles and punctuation that the template needs in the `texts` argument.

## Translate or change generated text

To change a text or add a language, make a small DITA-OT plug-in with your texts. Then you don't need to change this plug-in.

This plug-in has its own texts, such as the titles in a troubleshooting topic, in `xsl/strings-*.xml`. The files and languages are the same as in `org.dita.base`, but without `zh`, because it doesn't tell which Chinese to use. If a language has no translation for a text, the English text is used.

1. In the `plugins` directory of DITA-OT, create a directory, such as `com.example.strings`, with these files:

   `plugin.xml`

   ```xml
   <plugin id="com.example.strings">
     <require plugin="com.elovirta.typst"/>
     <feature extension="dita.xsl.strings" file="strings.xml"/>
   </plugin>
   ```

   `strings.xml`, with a line for each language

   ```xml
   <langlist>
     <lang filename="strings-fi.xml" xml:lang="fi"/>
   </langlist>
   ```

   `strings-fi.xml`, with the texts

   ```xml
   <variables>
     <variable id="troubleshooting_cause">Vian syy</variable>
     <variable id="Mini Toc">Aiheet:</variable>
   </variables>
   ```

2. Run `dita install`.

The texts also change in other output formats that use the same variable. Some of the variables are:

| Variable | Text in English |
|---|---|
| `Table of Contents` | Contents |
| `brief_toc` | Contents at a glance |
| `Mini Toc` | Topics: |
| `List of Figures`, `List of Tables` | List of Figures, List of Tables |
| `Chapter with number` | Chapter 1. Write the number as `<param ref-name="number"/>`. |
| `Table of Contents Chapter` | Chapter 1: (before the title of a chapter in the table of contents) |
| `Figure.title`, `Table.title` | Figure 1: Title, Table 1: Title. Write the title as `<param ref-name="title"/>`. The number must come before the title. |
| `Figure Number`, `Table Number` | Figure 1, Table 1 (in references) |
| `#note-separator` | Colon after the label of a note, if the template uses it |

For the others, see [`strings-en-us.xml`](../xsl/strings-en-us.xml) in this plug-in, and the files for English in `org.dita.base/xsl/common` and `org.dita.pdf2/cfg/common/vars` in DITA-OT.

## Add support for an element

1. Add a scenario to `test/topic2ast.xspec`, and a template to `xsl/topic2ast.xsl` that converts the DITA element to elements of the syntax tree. For a function in the Typst library or in the template, use an element with the name of the function. `xsl/ast2typ.xsl` writes these without changes.
2. If the function is a block, add it to the `ast:is-block` function in `xsl/ast.xsl`. If it has a short syntax in Typst, add a scenario to `test/ast2typ.xspec`, and a template to `xsl/ast2typ.xsl`.
3. To let templates style the element, call the `typ:inline-element` template or the `typ:block-element` function with the element name. The element then has the label `<dita:name>` in Typst. If the element needs a default look, add a rule to `default-theme` in `resources/base.typ`.
4. Add the element to a topic in `test/dita/elements`, publish `elements.ditamap`, and check the PDF. To compare, publish it with `--format=pdf`.

See the [Typst reference](https://typst.app/docs/reference/) for the markup.
