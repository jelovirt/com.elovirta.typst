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

The most common parameters are:

| Parameter | Description |
|---|---|
| `typst.template` | Typst template file that sets the layout and styles. |
| `theme` | PDF theme file that sets the layout and styles. Requires the `com.elovirta.pdf` plug-in. |
| `typst.keep.source` | Set to `yes` to keep the Typst source. |

For all parameters, see [Parameters](docs/parameters.md).

## Change the layout

The layout is a Typst template with ordinary `set` and `show` rules. Save this as `template.typ`:

```typst
// Import the default look and functions of the plug-in
#import "base.typ": *

// Define the rules that change the default look
#let theme(body) = {
  // Use the US Letter page size
  set page(paper: "us-letter")
  // Make top-level titles navy blue
  show heading.where(level: 1): set text(fill: navy)
  // Insert the content of the document
  body
}

// Use the rules in the document
#let document-template = document-template.with(theme: theme)
```

Then use it:

```shell
dita --input=book.ditamap --format=typst --typst.template="$PWD/template.typ"
```

The path of the template must be absolute.

For styles of DITA elements, numbering, headers and footers, and template functions, see [Change the layout](docs/layout.md).

## Documentation

- [Parameters](docs/parameters.md)
- [Run with Docker](docs/docker.md)
- [Change the layout](docs/layout.md)
- [Example templates](docs/examples/README.md)
- [Mapping from PDF theme files](docs/theme-mapping.md)
- [Known limitations](docs/known-limitations.md)
- [Development](docs/development.md): build, test, and release the plug-in
