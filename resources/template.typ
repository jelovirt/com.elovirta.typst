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

// Setting. Whether chapters, appendices, and parts of a bookmap have labels such
// as "Chapter 1", in headings and in the table of contents.
#let chapter-labels = true

// Setting. Whether a chapter starts with a list of the topics in it, and the
// title of the list. Typst doesn't translate it.
#let chapter-contents = false
#let chapter-contents-title = [Topics:]

// Setting. Whether cross-references that have generated text have page numbers.
#let page-references = true

// Setting. Lines between table cells.
#let table-stroke = 0.5pt + luma(150)

// Setting. Maximum height of icons in text. The unit em is the text size.
#let icon-height = 1em

// Setting. Space before and after icons in text, in addition to spaces in the source.
#let icon-padding = 0.15em

// Setting. Font for code.
#let code-font = "DejaVu Sans Mono"

// Setting. Whether to break long lines of code, with an arrow at each break. The
// breaks are soft hyphens, which readers can get when they copy the code. Code
// that fits on the line has none.
#let code-line-breaks = true

// Inline code that has at most this many characters moves to the next line as a whole.
#let unbroken-code-length = 20

// Typst always shows a hyphen at a soft hyphen, from the font of the text around
// it. The Line Break Arrow font draws the hyphen as an arrow, so hyphens that
// are a part of the code must use the code font.
#let break-code(body) = {
  if not code-line-breaks {
    show raw: set text(font: code-font)
    return body
  }
  show raw: set text(font: ((name: "Line Break Arrow", covers: regex("-")), code-font), hyphenate: true)
  show raw: it => {
    show "-": set text(font: code-font)
    if it.block or it.text.clusters().len() <= unbroken-code-length {
      it
    } else {
      // Break after punctuation inside the code, and before an uppercase letter in a word
      show regex("[\\pL\\pN][^\\pL\\pN\\s]+[\\pL\\pN]|\\p{Ll}\\p{Lu}"): it => {
        let characters = it.text.clusters()
        characters.slice(0, -1).join() + "\u{ad}" + characters.last()
      }
      it
    }
  }
  body
}

// Break the lines of a code block that are too long, at any character.
#let break-code-lines(body) = if code-line-breaks {
  layout(size => {
    show raw.line: line => {
      if measure(line.body).width <= size.width {
        return line
      }
      // The word joiner prevents a break without an arrow after a space
      show regex("\\S+ *"): it => {
        let code = it.text.trim(" ", at: end)
        let spaces = it.text.slice(code.len())
        code.clusters().join("\u{ad}")
        if spaces != "" {
          spaces + "\u{2060}\u{ad}"
        }
      }
      line
    }
    body
  })
} else {
  body
}

#let show-line-numbers = state("dita-line-numbers", false)

// Required. Code block with line numbers.
#let numbered-code(code, ..args) = {
  show-line-numbers.update(true)
  {
    show raw.line: it => {
      box(width: 0pt, place(right + bottom, dx: -8pt, text(fill: luma(110), str(it.number))))
      it
    }
    raw(code, block: true, ..args)
  }
  show-line-numbers.update(false)
}

// Whether a heading has a label, such as "Chapter 1".
#let has-chapter-label(it) = chapter-labels and it.supplement not in (none, auto, [])

// Links to the topics directly inside the current topic.
#let topics-in-chapter(level) = {
  let next = query(selector(heading.where(outlined: true)).after(here(), inclusive: false))
    .filter(it => it.level <= level)
    .at(0, default: none)
  let topics = selector(heading.where(level: level + 1, outlined: true)).after(here())
  if next != none {
    topics = topics.before(next.location(), inclusive: false)
  }
  if query(topics).len() > 0 {
    block(sticky: true, strong(chapter-contents-title))
    outline(title: none, target: topics)
  }
}

// Required. Page number after a cross-reference. The generated document sets the
// localized text before and after the number.
#let page-reference(target, before: " on page ", after: "") = if page-references {
  context {
    let location = locate(target)
    let number = numbering(if location.page-numbering() == none { "1" } else { location.page-numbering() }, ..counter(page).at(location))
    before + link(location, number) + after
  }
}

// Required. Content with display attributes.
//
// - scale (ratio): Size of the text.
// - frame (str): Lines around the content: all, sides, top, bottom, or topbot.
// - landscape (str): "page" for content on separate landscape pages, or "rotate"
//   for content that is inside other content, which can't have its own page.
#let display(scale: 100%, frame: none, landscape: none, body) = {
  let content = body
  if scale != 100% {
    content = {
      set text(size: scale / 100% * 1em)
      content
    }
  }
  if frame != none {
    let sides = (all: ("left", "right", "top", "bottom"), sides: ("left", "right"), topbot: ("top", "bottom"))
      .at(frame, default: (frame,))
    content = block(width: 100%, inset: 6pt, stroke: sides.map(side => (side, 0.75pt)).to-dict(), content)
  }
  if landscape == "page" {
    page(flipped: true, content)
  } else if landscape == "rotate" {
    layout(size => rotate(-90deg, reflow: true, block(width: calc.min(size.height, 20cm), content)))
  } else {
    content
  }
}

// Required. Lines on the given sides of a table cell.
#let table-rules(..sides) = sides.pos().map(side => (side, table-stroke)).to-dict()

// Required. Table of contents, for both maps and bookmaps.
#let table-of-contents() = {
  if brief-contents-depth != none {
    outline(title: brief-contents-title, depth: brief-contents-depth)
    pagebreak(weak: true)
  }
  outline(depth: contents-depth)
}

// Setting. Distance of change bars from the left edge of the page.
#let change-bar-position = 1.8cm

// Get the change bars on each page, as a dictionary from the page number to an
// array. Typst calls this only once, because the arguments are always the same.
#let change-bars-by-page(markers) = {
  let pages = (:)
  let open = ()
  for marker in markers {
    let (page, y) = marker.location().position()
    if marker.value != none {
      open.push((color: marker.value.color, page: page, y: if marker.value.block { y } else { y - 0.8em }))
    } else if open.len() > 0 {
      let start = open.pop()
      for number in range(start.page, page + 1) {
        let key = str(number)
        if key not in pages {
          pages.insert(key, ())
        }
        pages.at(key).push((
          color: start.color,
          start: if number == start.page { start.y } else { none },
          end: if number == page { y } else { none },
        ))
      }
    }
  }
  pages
}

// Draw the change bars of a page. Bars continue on the next page if the content does.
#let change-bars() = {
  let margin = 2.5cm
  let bars = change-bars-by-page(query(<dita-change-bar>)).at(str(here().page()), default: ())
  for bar in bars {
    let start = if bar.start == none { margin } else { bar.start }
    let end = if bar.end == none { page.height - margin } else { bar.end + 0.3em }
    place(top + left, dx: change-bar-position, dy: start, line(angle: 90deg, length: end - start, stroke: 2pt + rgb(bar.color)))
  }
}

// Makes a block equation that is wider than the page fit. Typst breaks lines only in inline equations, and only after
// operators. If that isn't enough, such as for a wide table, the equation is smaller.
#let fit-equation(it) = layout(size => {
  let natural-width = measure(it).width
  if natural-width <= size.width {
    return it
  }
  set par(justify: false)
  let number = if it.numbering != none { counter(math.equation).display(it.numbering) }
  let gutter = if number == none { 0pt } else { 1em.to-absolute() }
  let available-width = size.width - measure(number).width - gutter
  let lines = math.equation(block: false, math.display(it.body))
  // The measured width of content that doesn't fit is the available width.
  if measure(lines, width: available-width).width >= available-width - 0.01pt {
    set text(size: 0.98em * (size.width / natural-width))
    it
  } else if number == none {
    block(width: 100%, align(center, lines))
  } else {
    block(width: 100%, grid(
      columns: (1fr, auto),
      column-gutter: gutter,
      align: (center, end + horizon),
      lines,
      number,
    ))
  }
})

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
  set page(background: context change-bars())
  set par(justify: true)

  show link: set text(fill: rgb("#0b4f8a"))
  show ref: set text(fill: rgb("#0b4f8a"))
  show heading: set block(above: 1.6em, below: 0.9em)
  // The supplement is the label of a chapter, an appendix, or a part
  set heading(supplement: none)
  show heading.where(outlined: true): it => {
    if it.level == 1 {
      pagebreak(weak: true)
    }
    if has-chapter-label(it) {
      block(sticky: true, text(size: 0.8em, fill: luma(90), it.supplement) + linebreak() + it.body)
    } else {
      it
    }
    if chapter-contents and it.supplement not in (none, auto, []) {
      set text(size: 11pt, weight: "regular")
      context topics-in-chapter(it.level)
    }
  }
  show outline.entry: it => {
    if it.element.func() == heading and has-chapter-label(it.element) {
      link(it.element.location(), text(fill: black, it.indented(none, [#it.element.supplement: #it.inner()])))
    } else {
      it
    }
  }
  show: break-code
  // Figures center their content, so align code to the start of the block.
  show raw.where(block: true): it => context block(
    width: 100%,
    fill: luma(245),
    inset: if show-line-numbers.get() { (left: 3.2em, rest: 8pt) } else { 8pt },
    radius: 2pt,
    align(start, break-code-lines(it)),
  )
  show math.equation.where(block: true): set block(breakable: true)
  show math.equation.where(block: true): fit-equation
  show figure.where(kind: table): set figure.caption(position: top)
  show figure.where(kind: table): set block(breakable: true)
  set enum(full: true, numbering: (..numbers) => {
    let formats = ("1.", "a.", "i.")
    let level = numbers.pos().len()
    numbering(formats.at(calc.rem(level - 1, formats.len())), numbers.pos().last())
  })
  set table(stroke: table-stroke, align: start)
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

// Page numbers of the terms in the text, as a dictionary from the key of a term
// to links. A range that has no end shows only its first page.
#let index-pages() = {
  let locations = (:)
  let open = (:)
  for marker in query(<dita-index>) {
    let key = marker.value.key
    let range = marker.value.at("range", default: none)
    if range == "end" {
      if key in open {
        locations.at(key).at(open.remove(key)).end = marker.location()
      }
    } else {
      if key not in locations {
        locations.insert(key, ())
      }
      if range == "start" {
        open.insert(key, locations.at(key).len())
      }
      locations.at(key).push((start: marker.location(), end: none))
    }
  }
  locations
}

// Required. Index.
//
// - title (content): Localized title.
// - see (str), see-also (str): Localized text before references.
// - groups (array): Dictionaries with label (content) and entries. An entry has
//   body (content) and keys of markers in the text, and can have id (str), see
//   and see-also references, and entries. A reference has body and id, which is
//   none if the term is not in the index.
#let index-list(title: [Index], see: ", see ", see-also: "see also ", groups) = {
  let page-text(location) = numbering(
    if location.page-numbering() == none { "1" } else { location.page-numbering() },
    ..counter(page).at(location),
  )
  let page-links(entry, locations) = {
    let links = (:)
    for range in entry.keys.map(key => locations.at(key, default: ())).flatten() {
      let label = page-text(range.start)
      if range.end != none and page-text(range.end) != label {
        label += "–" + page-text(range.end)
      }
      if label not in links {
        links.insert(label, link(range.start, label))
      }
    }
    links.values()
  }
  let references(targets) = targets
    .map(target => if target.id == none { target.body } else { link(label("index-" + target.id), target.body) })
    .join("; ")
  let show-entry(entry, level, locations) = {
    let children = entry.at("entries", default: ()).map(child => show-entry(child, level + 1, locations)).join()
    let pages = page-links(entry, locations)
    let see-targets = entry.at("see", default: ())
    let see-also-targets = entry.at("see-also", default: ())
    let line(level, body) = block(inset: (left: level * 1em), above: 0.55em, below: 0.55em, par(hanging-indent: 2em, body))
    if children != none or pages.len() + see-targets.len() + see-also-targets.len() > 0 {
      line(level, {
        if "id" in entry [#metadata(none)#label("index-" + entry.id)]
        entry.body
        if pages.len() > 0 [ #pages.join(", ")]
        if see-targets.len() > 0 {
          emph(see)
          references(see-targets)
        }
      })
      if see-also-targets.len() > 0 {
        line(level + 1, emph(see-also) + references(see-also-targets))
      }
      children
    }
  }

  heading(level: 1, title)
  set par(justify: false)
  set text(size: 9pt)
  context {
    let locations = index-pages()
    columns(2, for group in groups {
      let entries = group.entries.map(entry => show-entry(entry, 0, locations)).join()
      if entries != none {
        block(above: 1.4em, below: 0.7em, sticky: true, strong(text(size: 11pt, group.label)))
        entries
      }
    })
  }
}

// Required. Content of a cell in a table header.
#let header-cell(body) = strong(body)

// Required. An image.
//
// Typst uses the file extension to select the format of a file, but detects the
// format of data. Reading the data allows files that have a wrong extension.
#let dita-image(path, ..args) = image(read(path, encoding: none), ..args)

// Required. Name of a button, menu item, or other user interface control. It is not hyphenated, so that it looks the
// same as in the user interface.
#let ui-control(body) = strong(text(hyphenate: false, body))

// Required. An image in a line of text.
//
// An icon is centered on the capital letters, and is not higher than icon-height. An image that is higher than 2.5
// times the text size is not an icon, and is placed on the baseline.
//
// - sized (bool): Whether the source sets the size of the image, which is then not changed.
#let inline-image(sized: false, body) = context {
  let height = measure(body).height
  let text-size = 1em.to-absolute()
  if height > 2.5 * text-size {
    return box(body)
  }
  let icon = {
    set image(height: icon-height) if not sized and height > icon-height.to-absolute()
    body
  }
  let overhang = (measure(icon).height - measure[H].height) / 2
  // The part of the icon that fits between the lines does not add to the line height.
  let hidden = calc.min(overhang, 0.25 * text-size)
  box(baseline: overhang - hidden, inset: (x: icon-padding, y: -hidden), icon)
}

// Required. Content with a DITAVAL flag.
//
// - color (str), background (str): Colors of the text and the background, such as "#0000ff".
// - style (array): Values of the style attribute: bold, italics, underline,
//   double-underline, or overline.
// - bar (str): Color of the change bar.
// - block (bool): Whether the content is blocks or text.
#let flag(color: none, background: none, style: (), bar: none, block: false, body) = {
  set text(fill: rgb(color)) if color != none
  set text(weight: "bold") if "bold" in style
  set text(style: "italic") if "italics" in style or "italic" in style
  let content = body
  if "underline" in style or "double-underline" in style {
    content = underline(content)
  }
  if "double-underline" in style {
    content = underline(offset: 3.5pt, content)
  }
  if "overline" in style {
    content = overline(content)
  }
  if background != none {
    content = if block {
      std.block(width: 100%, fill: rgb(background), outset: (y: 3pt), content)
    } else {
      highlight(fill: rgb(background), content)
    }
  }
  if bar != none {
    content = [#metadata((color: bar, block: block))<dita-change-bar>#content#metadata(none)<dita-change-bar>]
    if block {
      content = std.block(width: 100%, content)
    }
  }
  content
}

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
