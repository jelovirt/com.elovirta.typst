# Parameters

Set parameters on the `dita` command line, for example `--typst.keep.source=yes`, or in a project file.

| Parameter | Description | Default |
|---|---|---|
| `typst.exec` | Typst compiler, as a name on the `PATH` or as an absolute path. | `typst` |
| `typst.template` | Typst template file that sets the layout and styles, as an absolute path. | `resources/template.typ` |
| `typst.template.resources.dir` | Directory of files that the template uses, such as images, as an absolute path. The plug-in copies the content of the directory next to the template. | None |
| `theme` | [PDF theme file](https://github.com/jelovirt/pdf-generator/wiki) that sets the layout and styles, instead of `typst.template`. Requires the `com.elovirta.pdf` plug-in. | None |
| `typst.keep.source` | Copy the Typst source, template, and images to the `typst` directory in the output directory. | `no` |
| `args.draft` | Include `draft-comment` and `required-cleanup`. | `no` |
| `args.gen.task.lbl` | Generate titles for the sections of a task, such as "Before you begin": `YES` or `NO`. | `NO` |
| `org.dita.index.skip` | Leave out the index. | `no` |
| `args.output.base` | Name of the PDF file, without the extension. | Name of the input file |
