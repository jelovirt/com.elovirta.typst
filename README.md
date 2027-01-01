# com.elovirta.typst

DITA-OT plug-in that converts DITA to PDF with [Typst](https://typst.app/).

## Requirements

- DITA-OT 4.4. Other versions have not been tested.
- Typst 0.15.1. Other versions have not been tested. See [Typst installation](https://github.com/typst/typst#installation).

## Install

```shell
dita install https://github.com/jelovirt/com.elovirta.typst/releases/download/0.1.0/com.elovirta.typst-0.1.0.zip
```

To use a Docker image with DITA-OT, Typst, and the plug-in instead, see [Run with Docker](docs/docker.md).

To build the plug-in from source, see [Development](docs/development.md#build).

## Usage

```shell
dita --input=book.ditamap --format=typst
```

This command creates `book.pdf` in the `out` directory.

To change how the plug-in works, add parameters to the command. The most common ones are:

| Parameter | Description |
|---|---|
| `typst.template` | File with your changes to the layout. See [Change the layout](#change-the-layout). |
| `theme` | PDF theme file with the layout, if you already have one. Requires the `com.elovirta.pdf` plug-in. |
| `typst.keep.source` | Set to `yes` to keep the files that Typst makes the PDF from. |

For all parameters, see [Parameters](docs/parameters.md).

## Change the layout

The plug-in has a default layout, so you need to write only the parts that you want to change. You write the changes in a *template*, which is a text file.

1. Save this example as `template.typ`. The lines that start with `//` are comments that explain the next line.

   ```typst
   // Start from the default layout
   #import "base.typ": *

   // Add your changes between the braces { }
   #let theme(body) = {
     // Use the US Letter paper size
     set page(paper: "us-letter")
     // Make top-level titles navy blue
     show heading.where(level: 1): set text(fill: navy)
     // Keep this line last. It adds the content of your document.
     body
   }
   ```

2. Publish your document with the template:

   ```shell
   dita --input=book.ditamap --format=typst --typst.template=template.typ
   ```

   If the template is not in the current directory, include its path, such as `templates/template.typ`.

The PDF now has US Letter pages and navy blue titles. Everything else looks the same as before.

> [!NOTE]
> If you use version 0.1.0 of the plug-in, you must also do the following:
>
> - Use the full path of the template in the command, such as `/book/template.typ`.
> - Add this line to the end of the template. Without it, your changes have no effect.
>
>   ```typst
>   #let document-template = document-template.with(theme: theme)
>   ```

To change other things, such as fonts, numbers, headers, and footers, see [Change the layout](docs/layout.md).

## Documentation

- [Parameters](docs/parameters.md)
- [Run with Docker](docs/docker.md)
- [Change the layout](docs/layout.md)
- [Example templates](docs/examples/README.md)
- [Mapping from PDF theme files](docs/theme-mapping.md)
- [Known limitations](docs/known-limitations.md)
- [Development](docs/development.md): build, test, and release the plug-in
