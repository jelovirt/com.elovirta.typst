// Functions for templates, and the default settings.
//
// A template imports this file and calls configure with the settings that it changes. It can
// also use the other functions here, for example in the content of a header.

// The color of a note, for the line next to it and for its label.
#let note-color(type, color) = (
  "note-" + type: (block: (stroke: (left: 2pt + color))),
  "note-" + type + "-label": (text: (fill: color)),
)

// Settings, with their default values.
#let default-settings = (
  // Page size, as a paper name or as width and height, for example
  // (width: 210mm, height: 280mm).
  page-size: (paper: "a4"),
  page-landscape: false,

  // Page margins. If mirror-margins is true, the inside margin is on the
  // left of right-hand pages and on the right of left-hand pages. Otherwise, inside
  // is left and outside is right on all pages.
  page-margin: (top: 2.5cm, bottom: 2.5cm, inside: 2.5cm, outside: 2.5cm),
  mirror-margins: false,

  // Distance of the header and the footer from the text.
  header-distance: 30%,
  footer-distance: 30%,

  // Distance of the text from the headings, which stay at the margin. This has
  // no effect if the page has columns, or if mirrored inside and outside margins differ.
  body-indent: 0pt,

  // Number of columns, and the space between them.
  page-columns: 1,
  index-columns: 2,
  column-gap: 4%,

  // Page on which a chapter starts: "odd", "even", or none for the next page.
  chapter-start: none,

  // Page header and footer. Each has these keys:
  //
  // - content (function): Gets a dictionary of fields, and returns the content.
  // - align, text, par, block: Same as in styles.
  //
  // The fields are title, chapter, chapter-title, chapter-number, the same three for part and
  // appendix, chapter-or-part-or-appendix, folio, page-count, folio-with-total, and year. A field
  // that has no value on the page is none. The value of even is used on pages with
  // an even number, and auto is the same as odd.
  header: (
    odd: (content: fields => fields.title, align: end, text: (size: 9pt, fill: luma(90))),
    even: auto,
  ),
  footer: (
    odd: (content: fields => fields.folio, align: center),
    even: auto,
  ),

  // Styles of elements. A style has these optional keys:
  //
  // - text, par, block, pad (dictionary): Arguments of the Typst functions.
  // - align (alignment): Alignment of the content.
  // - underline, strike, overline (bool): Lines on the text.
  // - upper (bool): Whether the text is in uppercase.
  // - highlight (color): Background of text in a line.
  // - content (function): Gets the content, and returns what to show instead.
  //
  // For the titles h1 to h6, chapter, part, and appendix, and for the entries toc-1 to toc-6, toc-chapter,
  // toc-part, and toc-appendix, content gets a dictionary of fields: title, number, such as "1.2.3", and
  // label, such as "Chapter 1". A field that has no value is none.
  //
  // A size in em is relative to the text around the element. For headings, it is
  // relative to the default size of the heading.
  styles: (
    body: (text: (font: "Libertinus Serif", size: 11pt), par: (justify: true)),
    // Cover page. The cover can also have the key page, with arguments of the page function, such as fill.
    cover: (:),
    cover-title: (text: (size: 26pt)),
    cover-titlealt: (text: (size: 16pt)),
    cover-author: (text: (size: 13pt)),
    // Headings. The styles of chapter, part, and appendix add to the style of the level.
    h1: (:),
    h2: (:),
    h3: (:),
    h4: (:),
    h5: (:),
    h6: (:),
    chapter: (:),
    part: (:),
    appendix: (:),
    chapter-label: (text: (size: 0.8em, fill: luma(90))),
    section-title: (:),
    index: (:),
    // Title of the table of contents, and its entries. The styles of chapter, part, and appendix add to the style of the level.
    toc: (:),
    toc-1: (:),
    toc-2: (:),
    toc-3: (:),
    toc-4: (:),
    toc-5: (:),
    toc-6: (:),
    toc-chapter: (:),
    toc-part: (:),
    toc-appendix: (:),
    // Blocks
    shortdesc: (:),
    lq: (:),
    ul: (:),
    ol: (:),
    dl: (:),
    dt: (text: (weight: "bold")),
    dd: (pad: (left: 1.5em)),
    fig: (:),
    fig-caption: (:),
    table: (:),
    table-caption: (:),
    table-header: (text: (weight: "bold")),
    codeblock: (block: (fill: luma(245), inset: 8pt, radius: 2pt)),
    // Notes. The style of a type, such as note-warning, adds to the style of note.
    note: (block: (width: 100%, inset: (left: 10pt, y: 6pt))),
    note-label: (text: (weight: "bold")),
    ..for type in ("danger", "warning") { note-color(type, rgb("#b3261e")) },
    ..for type in ("caution", "attention", "important", "restriction", "notice") { note-color(type, rgb("#a15c00")) },
    ..for type in ("note", "tip", "fastpath", "remember", "trouble", "other", "draft-comment") {
      note-color(type, rgb("#0b4f8a"))
    },
    // Text. An element that is not here, such as codeph, has no style of its own.
    link: (text: (fill: rgb("#0b4f8a"))),
    link-external: (:),
    b: (:),
    i: (:),
    u: (underline: true),
    line-through: (strike: true),
    overline: (overline: true),
    sub: (:),
    sup: (:),
    uicontrol: (text: (weight: "bold", hyphenate: false)),
    wintitle: (text: (weight: "bold", hyphenate: false)),
    shortcut: (underline: true),
    term: (text: (style: "italic")),
    cite: (text: (style: "italic")),
    varname: (text: (style: "italic")),
    var: (text: (style: "italic")),
  ),

  // Position of captions: top or bottom.
  figure-caption-position: bottom,
  table-caption-position: top,

  // Bullets by list level, and number formats by list level.
  list-markers: ([•], [‣], [–]),
  enum-formats: ("1.", "a.", "i."),

  // Layout of definition lists: "inline" for the term and the definition on the same
  // line, "stacked" for the definition below the term, or "table".
  definition-list-layout: "inline",

  // Text between the items of a menu cascade.
  menu-separator-content: [ > ],

  // Number of heading levels that have numbers, such as 1.2. Use 0 for no numbers.
  // In a bookmap, topics have the number of the chapter, and other content has no numbers.
  title-numbering-depth: 0,

  // Whether the address of an external link is after the link text.
  link-urls: false,

  // Whether all code blocks have line numbers.
  code-line-numbers: false,

  // Number of heading levels in the table of contents. The default is
  // high enough to show all levels in most documents.
  contents-depth: 12,

  // Number of heading levels in a brief table of contents that comes
  // before the full one, for example 1 or 2. Use none for no brief contents.
  brief-contents-depth: none,

  // Title of the brief table of contents. Typst doesn't translate it.
  brief-contents-title: [Contents at a glance],

  // Whether chapters, appendices, and parts of a bookmap have labels such
  // as "Chapter 1", in headings and in the table of contents.
  chapter-labels: true,

  // Whether a chapter starts with a list of the topics in it, the number of
  // levels in the list, and its title. Typst doesn't translate the title.
  chapter-contents: false,
  chapter-contents-depth: 1,
  chapter-contents-title: [Topics:],

  // Whether cross-references that have generated text have page numbers.
  page-references: true,

  // Lines between table cells.
  table-stroke: 0.5pt + luma(150),

  // Maximum height of icons in text. The unit em is the text size.
  icon-height: 1em,

  // Space before and after icons in text, in addition to spaces in the source.
  icon-padding: 0.15em,

  // Font for code.
  code-font: "DejaVu Sans Mono",

  // Whether to break long lines of code, with an arrow at each break. The
  // breaks are soft hyphens, which readers can get when they copy the code. Code
  // that fits on the line has none.
  code-line-breaks: true,

  // Distance of change bars from the left edge of the page.
  change-bar-position: 1.8cm,
)

// Combine two styles. The second one has precedence.
#let merge-styles(base, extension) = {
  let result = base
  for (key, value) in extension {
    let previous = result.at(key, default: none)
    result.insert(key, if type(previous) == dictionary and type(value) == dictionary { previous + value } else { value })
  }
  result
}

// Apply the parts of a style that are for text.
#let with-text-style(style, body) = {
  set text(..style.at("text", default: (:)))
  set par(..style.at("par", default: (:)))
  set align(style.align) if "align" in style
  let content = body
  if "content" in style { content = (style.content)(content) }
  if style.at("upper", default: false) { content = upper(content) }
  if style.at("underline", default: false) { content = std.underline(content) }
  if style.at("strike", default: false) { content = std.strike(content) }
  if style.at("overline", default: false) { content = std.overline(content) }
  if "highlight" in style { content = std.highlight(fill: style.highlight, content) }
  content
}

// Apply a style to a block. Content without a style doesn't change.
#let with-block-style(style, body) = {
  if style == (:) {
    return body
  }
  let arguments = style.at("block", default: (:))
  if "align" in style {
    arguments = (width: 100%) + arguments
  }
  let content = with-text-style(style, body)
  if "pad" in style {
    // The space around the block must be outside the indentation
    let outside = ("above", "below", "spacing", "sticky").filter(key => key in arguments)
    let outer = outside.map(key => (key, arguments.at(key))).to-dict()
    for key in outside { let _ = arguments.remove(key) }
    block(..outer, pad(..style.pad, block(..arguments, content)))
  } else {
    block(..arguments, content)
  }
}

// Inline code that has at most this many characters moves to the next line as a whole.
#let unbroken-code-length = 20

#let show-line-numbers = state("dita-line-numbers", false)

#let numbered-line(it) = {
  box(width: 0pt, place(right + bottom, dx: -8pt, text(fill: luma(110), str(it.number))))
  it
}

// Document function. Code block with line numbers.
#let numbered-code(code, ..args) = {
  show-line-numbers.update(true)
  {
    show raw.line: numbered-line
    raw(code, block: true, ..args)
  }
  show-line-numbers.update(false)
}

// Document function. Label of a chapter, an appendix, or a part, such as "Chapter 1", for the supplement of its heading.
//
// - kind (str): "chapter", "appendix", or "part".
// - number (str): Number of the chapter, such as "1" or "A".
#let chapter-label(kind, number, label) = metadata((kind: kind, number: number)) + label

// Get the kind and number of a heading, or none if it is not a chapter, an appendix, or a part.
#let chapter-of(it) = if type(it.supplement) == content and it.supplement.has("children") {
  let data = it.supplement.children.at(0, default: none)
  if data != none and data.func() == metadata { data.value }
}

// The chapter, appendix, or part at a position, with its heading level. The value is
// auto in a map that has no chapters, and none for other content of a bookmap.
#let current-chapter = state("dita-chapter", auto)

// Whether content is in a table of contents.
#let in-outline = state("dita-outline", false)

// Names of the styles for titles and entries of the table of contents, in which content gets fields.
#let title-style-names = regex("^(h[1-6]|chapter|part|appendix|toc-.+)$")

// Get the full number of a heading, such as 1.2.3, or none if it has no number. This requires context.
#let title-number(it) = {
  let chapter = chapter-of(it)
  if chapter != none {
    return chapter.number
  }
  if it.numbering == none {
    return none
  }
  let numbers = counter(heading).at(it.location())
  let current = current-chapter.at(it.location())
  if current == auto {
    numbers.map(str).join(".")
  } else if current != none and it.level > current.level {
    (current.number, ..numbers.slice(current.level).map(str)).join(".")
  }
}

// Get the fields for the title of a heading. This requires context.
#let title-fields(it) = (
  title: it.body,
  number: title-number(it),
  label: if chapter-of(it) != none { it.supplement },
)

// Get the headings for the chapter fields of headers and footers. In a map that has no
// chapters, these are the topics at the first level. Typst calls this only once.
#let chapter-headings() = {
  let is-bookmap = current-chapter.final() != auto
  query(heading.where(outlined: true))
    .filter(it => it.level == 1 or chapter-of(it) != none)
    .map(it => {
      let chapter = chapter-of(it)
      (
        kind: if chapter != none { chapter.kind } else if not is-bookmap { "chapter" },
        number: if chapter != none { chapter.number },
        label: if chapter != none { it.supplement },
        title: it.body,
        page: it.location().page(),
      )
    })
}

// Get the fields for a header or a footer. This requires context.
#let running-fields(title) = {
  let page-number = here().page()
  let headings = chapter-headings().filter(it => it.page <= page-number)
  // The first one that starts on the page, or else the one that continues from the previous page. Another
  // heading ends the chapter, but a chapter does not end the part that it is in.
  let current(kind) = {
    let on-page = headings.find(it => it.page == page-number and it.kind == kind)
    if on-page != none {
      return on-page
    }
    let last = headings.filter(it => kind != "part" or it.kind != "chapter").at(-1, default: none)
    if last != none and last.kind == kind { last }
  }
  let fields(kind) = {
    let entry = current(kind)
    (
      (kind): if entry != none { if entry.label == none { entry.title } else [#entry.label #entry.title] },
      (kind + "-title"): if entry != none { entry.title },
      (kind + "-number"): if entry != none { entry.number },
    )
  }
  let folio = counter(page).display("1")
  let page-count = numbering("1", ..counter(page).final())
  let result = (
    title: title,
    ..fields("chapter"),
    ..fields("appendix"),
    ..fields("part"),
    folio: folio,
    page-number: folio,
    page-count: page-count,
    folio-with-total: folio + " / " + page-count,
    year: str(datetime.today().year()),
  )
  result + (chapter-or-part-or-appendix: (result.chapter, result.appendix, result.part).find(it => it != none))
}

// Draw a header or a footer.
#let running-content(settings, title) = context {
  let is-even = calc.even(counter(page).get().first())
  let style = if is-even and settings.even != auto { settings.even } else { settings.odd }
  let content = style.remove("content")(running-fields(title))
  if "block" in style {
    style.block = (width: 100%) + style.block
    with-block-style(style, content)
  } else {
    with-text-style(style, content)
  }
}

// Document function. Content with display attributes.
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

// Document function. Lists of figures and tables in a bookmap.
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

// Document function. An image.
//
// Typst uses the file extension to select the format of a file, but detects the
// format of data. Reading the data allows files that have a wrong extension.
#let dita-image(path, ..args) = image(read(path, encoding: none), ..args)

// Document function. Content with a DITAVAL flag.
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

// Combine the settings of a template with the default settings. A style adds to the default style
// with the same name.
#let merge-settings(settings) = {
  for name in settings.keys() {
    assert(name in default-settings, message: "unknown setting: " + name)
  }
  let result = default-settings + settings
  for name in ("page-margin", "header", "footer") {
    result.insert(name, default-settings.at(name) + result.at(name))
  }
  result.styles = default-settings.styles
  for (name, style) in settings.at("styles", default: (:)) {
    result.styles.insert(name, merge-styles(result.styles.at(name, default: (:)), style))
  }
  result
}

// Get the functions that generated documents call, as a dictionary from the name to the function.
//
// - settings (dictionary): Settings that differ from default-settings.
#let configure(settings) = {
  let (
    page-size,
    page-landscape,
    page-margin,
    mirror-margins,
    header-distance,
    footer-distance,
    body-indent,
    page-columns,
    index-columns,
    column-gap,
    chapter-start,
    header,
    footer,
    styles,
    figure-caption-position,
    table-caption-position,
    list-markers,
    enum-formats,
    definition-list-layout,
    menu-separator-content,
    title-numbering-depth,
    link-urls,
    code-line-numbers,
    contents-depth,
    brief-contents-depth,
    brief-contents-title,
    chapter-labels,
    chapter-contents,
    chapter-contents-depth,
    chapter-contents-title,
    page-references,
    table-stroke,
    icon-height,
    icon-padding,
    code-font,
    code-line-breaks,
    change-bar-position,
  ) = merge-settings(settings)

  let style-of(..names) = names.pos().fold((:), (style, name) => merge-styles(style, styles.at(name, default: (:))))

  // Get a show rule that applies a style.
  let text-styler(name) = it => if style-of(name) == (:) { it } else { with-text-style(style-of(name), it) }
  let block-styler(name) = it => with-block-style(style-of(name), it)

  // Fonts for code, with the arrow that marks a line break.
  let code-fonts(font) = if code-line-breaks {
    ((name: "Line Break Arrow", covers: regex("-")), font)
  } else {
    font
  }

  // Document function. Text of an element, such as "uicontrol". The name is a key of styles.
  let inline-element(name, body) = {
    let style = style-of(name)
    if style == (:) {
      return body
    }
    show raw: set text(font: code-fonts(style.text.font)) if "font" in style.at("text", default: (:))
    with-text-style(style, body)
  }

  // Document function. Block of an element, such as "shortdesc". The name is a key of styles.
  let block-element(name, body) = with-block-style(style-of(name), body)

  // Document function. Separator in a menu cascade.
  let menu-separator() = menu-separator-content

  // Typst always shows a hyphen at a soft hyphen, from the font of the text around
  // it. The Line Break Arrow font draws the hyphen as an arrow, so hyphens that
  // are a part of the code must use the code font.
  let break-code(body) = {
    if not code-line-breaks {
      show raw: set text(font: code-font)
      return body
    }
    show raw: set text(font: code-fonts(code-font), hyphenate: true)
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
  let break-code-lines(body) = if code-line-breaks {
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

  // Whether a heading has a label, such as "Chapter 1".
  let has-chapter-label(it) = chapter-labels and chapter-of(it) != none

  // Whether headings need a counter, for the numbers in titles.
  let needs-numbers = (
    title-numbering-depth > 0
      or styles.pairs().any(((name, style)) => "content" in style and name.match(title-style-names) != none)
  )

  // Get the number of a heading if the settings add numbers to topics, or none. This requires context.
  let heading-number(it) = if it.level <= title-numbering-depth and chapter-of(it) == none { title-number(it) }

  let is-indented = (
    body-indent != 0pt
      and page-columns == 1
      and (not mirror-margins or page-margin.inside == page-margin.outside)
  )

  // Get the margin argument for the page function.
  let page-margins() = {
    let (top, bottom, inside, outside) = page-margin
    if is-indented or not mirror-margins {
      (top: top, bottom: bottom, left: inside + if is-indented { body-indent } else { 0pt }, right: outside)
    } else {
      page-margin
    }
  }

  // Draw a heading. Typst sets the text size and the space around it.
  let styled-heading(style, body) = {
    if is-indented {
      style.pad = (left: -body-indent) + style.at("pad", default: (:))
    }
    style.block = (sticky: true) + style.at("block", default: (:))
    with-block-style(style, body)
  }

  // Links to the topics inside the current topic.
  let topics-in-chapter(level) = {
    let next = query(selector(heading.where(outlined: true)).after(here(), inclusive: false))
      .filter(it => it.level <= level)
      .at(0, default: none)
    let levels = range(level + 1, level + 1 + chapter-contents-depth)
    let topics = selector.or(..levels.map(level => heading.where(level: level, outlined: true))).after(here())
    if next != none {
      topics = topics.before(next.location(), inclusive: false)
    }
    if query(topics).len() > 0 {
      block(sticky: true, strong(chapter-contents-title))
      outline(title: none, target: topics)
    }
  }

  // Document function. Page number after a cross-reference. The generated document sets the
  // localized text before and after the number.
  let page-reference(target, before: " on page ", after: "") = if page-references {
    context {
      let location = locate(target)
      let number = numbering(if location.page-numbering() == none { "1" } else { location.page-numbering() }, ..counter(page).at(location))
      before + link(location, number) + after
    }
  }

  // Document function. Lines on the given sides of a table cell.
  let table-rules(..sides) = sides.pos().map(side => (side, table-stroke)).to-dict()

  // Document function. Table of contents, for both maps and bookmaps.
  let table-of-contents() = {
    if brief-contents-depth != none {
      outline(title: brief-contents-title, depth: brief-contents-depth)
      pagebreak(weak: true)
    }
    outline(depth: contents-depth)
  }

  // Draw the change bars of a page. Bars continue on the next page if the content does.
  let change-bars() = {
    let bars = change-bars-by-page(query(<dita-change-bar>)).at(str(here().page()), default: ())
    for bar in bars {
      let start = if bar.start == none { page-margin.top } else { bar.start }
      let end = if bar.end == none { page.height - page-margin.bottom } else { bar.end + 0.3em }
      place(top + left, dx: change-bar-position, dy: start, line(angle: 90deg, length: end - start, stroke: 2pt + rgb(bar.color)))
    }
  }

  let styled-link(it) = {
    let is-external = type(it.dest) == str
    let style = style-of("link", ..if is-external { ("link-external",) })
    // The show rule for links already sets these
    if not is-external or style-of("link-external") == (:) {
      let _ = style.remove("text", default: none)
    }
    let link = if style == (:) {
      it
    } else {
      context if in-outline.get() { it } else { with-text-style(style, it) }
    }
    link
    if link-urls and is-external and it.body.at("text", default: none) != it.dest [ (#it.dest)]
  }

  // Definition list in the layout of the setting.
  let definition-list(it) = {
    let content = if definition-list-layout == "inline" {
      it
    } else if definition-list-layout == "stacked" {
      for item in it.children {
        block(sticky: true, with-text-style(style-of("dt"), item.term))
        with-block-style(style-of("dd"), item.description)
      }
    } else {
      grid(
        columns: (auto, 1fr),
        column-gutter: 1em,
        row-gutter: 0.8em,
        ..it.children.map(item => (with-text-style(style-of("dt"), item.term), item.description)).flatten(),
      )
    }
    with-block-style(style-of("dl"), content)
  }

  // Document function. Applies the document layout.
  //
  // - title (content): Title of the map, or of the first topic.
  // - subtitle (none, content): Alternative title of a bookmap.
  // - authors (array): Author names as strings.
  // - lang (str), region (none, str): Document language, for example "en" and "US".
  // - toc (bool): Whether to add a table of contents. This is false for a bookmap,
  //   which sets the position of the table of contents itself.
  let document-template(
    title: [],
    subtitle: none,
    authors: (),
    lang: "en",
    region: none,
    toc: true,
    body,
  ) = {
    set document(title: title, author: authors)
    set text(..style-of("body").at("text", default: (:)), lang: lang, region: region)
    // Keep quotation marks as they are in the source.
    set smartquote(enabled: false)
    set page(..page-size, flipped: page-landscape, margin: page-margins(), numbering: none)
    set page(background: context change-bars())
    set par(..style-of("body").at("par", default: (:)))

    show link: set text(..style-of("link").at("text", default: (:)))
    show ref: set text(..style-of("link").at("text", default: (:)))
    show link: styled-link
    show outline: it => in-outline.update(true) + it + in-outline.update(false)
    show heading: set block(above: 1.6em, below: 0.9em)
    // The supplement is the label of a chapter, an appendix, or a part
    set heading(supplement: none)
    // The counter of headings needs a numbering, but the show rule writes the numbers
    set heading(numbering: "1.1") if needs-numbers
    show heading.where(outlined: false): set heading(numbering: none)
    show heading.where(outlined: false): it => {
      let title-style = style-of("section-title")
      let contents-style = style-of("toc")
      if is-indented or title-style != (:) or contents-style != (:) {
        context styled-heading(if in-outline.get() { contents-style } else { title-style }, it.body)
      } else {
        it
      }
    }
    show heading.where(outlined: true): it => {
      if it.level == 1 {
        pagebreak(weak: true, to: chapter-start)
      }
      let chapter = chapter-of(it)
      if chapter != none {
        current-chapter.update((..chapter, level: it.level))
      } else {
        current-chapter.update(previous => {
          if type(previous) == dictionary and it.level <= previous.level { none } else { previous }
        })
      }
      let style = style-of("h" + str(it.level), ..if chapter != none { (chapter.kind,) })
      if "content" in style {
        let content = style.remove("content")
        context styled-heading(style, content(title-fields(it)))
      } else if has-chapter-label(it) {
        styled-heading(style, with-text-style(style-of("chapter-label"), it.supplement) + linebreak() + it.body)
      } else if it.numbering != none {
        context {
          let number = heading-number(it)
          styled-heading(style, if number == none { it.body } else { number + h(0.6em) + it.body })
        }
      } else if is-indented or style != (:) {
        styled-heading(style, it.body)
      } else {
        it
      }
      if chapter-contents and chapter != none {
        set text(size: 11pt, fill: black, weight: "regular", ..style-of("body").at("text", default: (:)))
        context topics-in-chapter(it.level)
      }
    }
    show outline.entry: it => {
      if it.element.func() != heading {
        return it
      }
      let chapter = chapter-of(it.element)
      let style = style-of("toc-" + str(it.level), ..if chapter != none { ("toc-" + chapter.kind,) })
      let number = heading-number(it.element)
      let entry = if "content" in style {
        let content = style.remove("content")
        let line = content(title-fields(it.element)) + [ ] + box(width: 1fr, it.fill) + [ ] + it.page()
        link(it.element.location(), it.indented(none, with-text-style(style, line)))
      } else if has-chapter-label(it.element) {
        let title = with-text-style(style, [#it.element.supplement: #it.inner()])
        link(it.element.location(), text(fill: black, it.indented(none, title)))
      } else if needs-numbers or style != (:) {
        let prefix = if number != none { with-text-style(style, number) }
        link(it.element.location(), it.indented(prefix, with-text-style(style, it.inner())))
      } else {
        return it
      }
      let rest = style
      for key in style.keys().filter(key => key not in ("block", "pad")) { let _ = rest.remove(key) }
      with-block-style(rest, entry)
    }
    show: break-code
    // Figures center their content, so align code to the start of the block.
    show raw.where(block: true): it => context block(
      width: 100%,
      ..{
        let arguments = style-of("codeblock").at("block", default: (:))
        if code-line-numbers or show-line-numbers.get() {
          let inset = arguments.at("inset", default: 0pt)
          arguments.inset = (if type(inset) == dictionary { inset } else { (rest: inset) }) + (left: 3.2em)
        }
        arguments
      },
      align(start, with-text-style(style-of("codeblock"), {
        show raw.line: it => if code-line-numbers and not show-line-numbers.get() { numbered-line(it) } else { it }
        break-code-lines(it)
      })),
    )
    show math.equation.where(block: true): set block(breakable: true)
    show math.equation.where(block: true): fit-equation
    show figure.where(kind: image): set figure.caption(position: figure-caption-position)
    show figure.where(kind: table): set figure.caption(position: table-caption-position)
    show figure.where(kind: image): block-styler("fig")
    show figure.caption.where(kind: image): block-styler("fig-caption")
    show figure.caption.where(kind: table): block-styler("table-caption")
    show figure.where(kind: table): set block(breakable: true)
    set list(marker: list-markers)
    set enum(full: true, numbering: (..numbers) => {
      let level = numbers.pos().len()
      numbering(enum-formats.at(calc.rem(level - 1, enum-formats.len())), numbers.pos().last())
    })
    show list: block-styler("ul")
    show enum: block-styler("ol")
    show terms: definition-list
    show quote.where(block: true): block-styler("lq")
    show strong: text-styler("b")
    show emph: text-styler("i")
    show sub: text-styler("sub")
    show super: text-styler("sup")
    set table(stroke: table-stroke, align: start)
    show table: set par(justify: false)
    show table: block-styler("table")
    // Keep bullets and numbers next to the text in a cell that isn't aligned to the start.
    show table.cell: it => {
      show list: set align(start)
      show enum: set align(start)
      it
    }

    // Title page
    let cover = style-of("cover")
    let cover-page = cover.remove("page", default: (:))
    page(..cover-page, with-block-style(cover, {
      v(30%)
      align(center, {
        std.title(with-text-style(style-of("cover-title"), title))
        if subtitle != none {
          with-text-style(style-of("cover-titlealt"), subtitle)
        }
        if authors.len() > 0 {
          v(2em)
          with-text-style(style-of("cover-author"), authors.join(", "))
        }
      })
    }))
    // The first page of the content is a right-hand page
    if mirror-margins or chapter-start != none {
      pagebreak(weak: true, to: "odd")
    }

    set page(
      numbering: "1",
      columns: page-columns,
      header-ascent: header-distance,
      footer-descent: footer-distance,
      header: running-content(header, title),
      footer: running-content(footer, title),
    )
    set columns(gutter: column-gap)
    if not toc {
      current-chapter.update(none)
    }
    counter(page).update(1)

    if toc {
      table-of-contents()
    }
    body
  }

  // Document function. Index.
  //
  // - title (content): Localized title.
  // - see (str), see-also (str): Localized text before references.
  // - groups (array): Dictionaries with label (content) and entries. An entry has
  //   body (content) and keys of markers in the text, and can have id (str), see
  //   and see-also references, and entries. A reference has body and id, which is
  //   none if the term is not in the index.
  let index-list(title: [Index], see: ", see ", see-also: "see also ", groups) = {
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

    heading(level: 1, with-text-style(style-of("index"), title))
    set par(justify: false)
    set text(size: 9pt)
    context {
      let locations = index-pages()
      columns(if page-columns > 1 { 1 } else { index-columns }, for group in groups {
        let entries = group.entries.map(entry => show-entry(entry, 0, locations)).join()
        if entries != none {
          block(above: 1.4em, below: 0.7em, sticky: true, strong(text(size: 11pt, group.label)))
          entries
        }
      })
    }
  }

  // Document function. Content of a cell in a table header. For the background, use a set rule for table in the template.
  let header-cell(body) = with-text-style(style-of("table-header"), body)

  // Document function. An image in a line of text.
  //
  // An icon is centered on the capital letters, and is not higher than icon-height. An image that is higher than 2.5
  // times the text size is not an icon, and is placed on the baseline.
  //
  // - sized (bool): Whether the source sets the size of the image, which is then not changed.
  let inline-image(sized: false, body) = context {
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

  // Document function. A note, such as a tip or a warning.
  //
  // - type (str): Value of the type attribute, for example "note" or "warning".
  // - label (content): Localized label.
  let note(type: "note", label: [Note], body) = with-block-style(style-of("note", "note-" + type), {
    block(sticky: true, with-text-style(style-of("note-label", "note-" + type + "-label"), label))
    body
  })

  (
    inline-element: inline-element,
    block-element: block-element,
    menu-separator: menu-separator,
    numbered-code: numbered-code,
    chapter-label: chapter-label,
    page-reference: page-reference,
    display: display,
    table-rules: table-rules,
    table-of-contents: table-of-contents,
    document-template: document-template,
    list-of-figures: list-of-figures,
    list-of-tables: list-of-tables,
    index-list: index-list,
    header-cell: header-cell,
    dita-image: dita-image,
    inline-image: inline-image,
    flag: flag,
    note: note,
  )
}
