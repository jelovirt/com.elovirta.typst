// Default template for DITA output.
//
// To change the layout, copy this file, edit it, and set the typst.template
// parameter to the copy. The generated document calls every function in this
// file that is marked as required, so a custom template must define them.

// Setting. Number of heading levels in the table of contents. The default is
// high enough to show all levels in most documents.
#let contents-depth = 12

// Setting. Number of heading levels in a brief table of contents that comes
// before the full one, for example 1 or 2. Use none for no brief contents.
#let brief-contents-depth = none

// Setting. Title of the brief table of contents. Typst doesn't translate it.
#let brief-contents-title = [Contents at a glance]

// Required. Table of contents, for both maps and bookmaps.
#let table-of-contents() = {
  if brief-contents-depth != none {
    outline(title: brief-contents-title, depth: brief-contents-depth)
    pagebreak(weak: true)
  }
  outline(depth: contents-depth)
}

// Required. Applies the document layout.
//
// - title (content): Title of the map, or of the first topic.
// - subtitle (none, content): Alternative title of a bookmap.
// - authors (array): Author names as strings.
// - lang (str), region (none, str): Document language, for example "en" and "US".
// - toc (bool): Whether to add a table of contents. This is false for a bookmap,
//   which sets the position of the table of contents itself.
#let document-template(
  title: [],
  subtitle: none,
  authors: (),
  lang: "en",
  region: none,
  toc: true,
  body,
) = {
  set document(title: title, author: authors)
  set text(font: "Libertinus Serif", size: 11pt, lang: lang, region: region)
  // Keep quotation marks as they are in the source.
  set smartquote(enabled: false)
  set page(paper: "a4", numbering: none)
  set par(justify: true)

  show link: set text(fill: rgb("#0b4f8a"))
  show ref: set text(fill: rgb("#0b4f8a"))
  show heading: set block(above: 1.6em, below: 0.9em)
  show heading.where(level: 1, outlined: true): it => {
    pagebreak(weak: true)
    it
  }
  // Figures center their content, so align code to the start of the block.
  show raw.where(block: true): it => block(
    width: 100%,
    fill: luma(245),
    inset: 8pt,
    radius: 2pt,
    align(start, it),
  )
  show figure.where(kind: table): set figure.caption(position: top)
  show figure.where(kind: table): set block(breakable: true)
  set table(stroke: 0.5pt + luma(150), align: start)
  show table: set par(justify: false)
  // Keep bullets and numbers next to the text in a cell that isn't aligned to the start.
  show table.cell: it => {
    show list: set align(start)
    show enum: set align(start)
    it
  }

  // Title page
  page({
    v(30%)
    align(center, {
      std.title(text(size: 26pt, title))
      if subtitle != none {
        text(size: 16pt, subtitle)
      }
      if authors.len() > 0 {
        v(2em)
        text(size: 13pt, authors.join(", "))
      }
    })
  })

  set page(
    numbering: "1",
    header: align(end, text(size: 9pt, fill: luma(90), title)),
  )
  counter(page).update(1)

  if toc {
    table-of-contents()
  }
  body
}

// Required. Lists of figures and tables in a bookmap.
//
// - title (content): Localized label of a figure or a table.
#let list-of-figures(title: auto) = outline(title: title, target: figure.where(kind: image))
#let list-of-tables(title: auto) = outline(title: title, target: figure.where(kind: table))

// Required. Content of a cell in a table header.
#let header-cell(body) = strong(body)

// Required. An image.
//
// Typst uses the file extension to select the format of a file, but detects the
// format of data. Reading the data allows files that have a wrong extension.
#let dita-image(path, ..args) = image(read(path, encoding: none), ..args)

// Required. A note, such as a tip or a warning.
//
// - type (str): Value of the type attribute, for example "note" or "warning".
// - label (content): Localized label.
#let note(type: "note", label: [Note], body) = {
  let color = if type in ("danger", "warning") {
    rgb("#b3261e")
  } else if type in ("caution", "attention", "important", "restriction", "notice") {
    rgb("#a15c00")
  } else {
    rgb("#0b4f8a")
  }
  block(
    width: 100%,
    inset: (left: 10pt, y: 6pt),
    stroke: (left: 2pt + color),
    {
      block(sticky: true, strong(text(fill: color, label)))
      body
    },
  )
}
