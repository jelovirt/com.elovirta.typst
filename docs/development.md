# Development

## Build

Building requires Java 17. With [SDKMAN!](https://sdkman.io/), run `sdk env` to use the Java and Gradle versions in `.sdkmanrc`.

```shell
./gradlew dist
```

The ZIP file is written to `build/distributions`. The version number comes from `build.gradle`, and the task writes it to `plugin.xml` in the ZIP file.

To publish a release, push a tag that is the same as the version in `build.gradle`, such as `0.1.0`. The `dist.yml` workflow builds the ZIP file and uploads it to the GitHub release of the tag. If the release doesn't exist, the workflow creates and publishes it.

## Set up

Link the working directory to DITA-OT, so that you don't have to install the plug-in after each change:

```shell
ln -s "$PWD" <dita-ot>/plugins/com.elovirta.typst
<dita-ot>/bin/dita install
```

Changes to `xsl`, `resources`, and `build.xml` take effect the next time you run `dita`. After you change `plugin.xml`, run `dita install` again.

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

## Add support for an element

1. Add a scenario to `test/topic2model.xspec`, and a template to `xsl/topic2model.xsl` that converts the DITA element to a model element.
2. If the model element is new, add a scenario to `test/model2typ.xspec`, and a template to `xsl/model2typ.xsl` that writes the Typst markup. Add new block elements to the `typ:is-block` function.
3. To let templates style the element, set `role` on the model element to the element name. The Typst markup then has the label `<dita:name>`. If the element needs a default look, add a rule to `default-theme` in `resources/base.typ`.
4. Add the element to a topic in `test/dita/elements`, publish `elements.ditamap`, and check the PDF. To compare, publish it with `--format=pdf`.

See the [Typst reference](https://typst.app/docs/reference/) for the markup.
