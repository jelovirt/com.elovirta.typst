// Functions for templates.
//
// A template imports everything in this file, and changes what it needs: a theme function with
// set and show rules, and the parameters of the functions. See template.typ.
//
// Functions that are marked as document functions are the ones that generated documents call.

// Elements that a function draws. The look of others comes from the show rules in default-theme.
#let element-functions = (
  "u": underline,
  "shortcut": underline,
  "line-through": strike,
  "overline": overline,
)

// Add the label of a DITA element, such as <dita:note>, to content. The metadata after it keeps
// the label when the generated document adds another label, for a link target.
#let with-element-label(name, content) = [#content#label("dita:" + name)#metadata(none)]

// Document function. Text of a DITA element, such as "uicontrol". To style it, use the label of the element:
//
//   show <dita:uicontrol>: set text(fill: navy)
#let inline-element(name, body) = {
  let draw = element-functions.at(name, default: body => [#body])
  with-element-label(name, draw(body))
}

// Document function. Block of a DITA element, such as "shortdesc", with a label like inline-element.
#let block-element(name, body) = with-element-label(name, block(body))

// The translated texts of the document, from document-template
#let generated-texts = state("dita-generated-texts", (:))

// Get a translated text, or none if it has no translation. This requires context.
#let generated-text(name) = generated-texts.get().at(name, default: none)

// Document function. Separator in a menu cascade.
#let menu-separator() = context generated-text("menu-separator")

// Remove the look of a block that a show rule sets, so that it does not also apply to blocks inside it.
#let plain-blocks(body) = {
  set block(width: auto, height: auto, fill: none, stroke: none, radius: 0pt, inset: 0pt, outset: 0pt)
  set block(above: auto, below: auto, breakable: true, sticky: false)
  body
}

// Inline code that has at most this many characters moves to the next line as a whole.
#let unbroken-code-length = 20

// Give links the color of the text around them, such as in the table of contents.
#let plain-links(body) = context {
  let color = text.fill
  show link: set text(fill: color)
  body
}

// Fonts for code, with the arrow that marks a line break. The argument is a font or an array of fonts.
#let code-fonts(font) = ((name: "Line Break Arrow", covers: regex("-")), ..if type(font) == array { font } else { (font,) })

// Typst always shows a hyphen at a soft hyphen, from the font of the text around
// it. The Line Break Arrow font draws the hyphen as an arrow, so hyphens that
// are a part of the code must use the code font.
#let break-code(font, block-font, body) = {
  show raw: set text(font: code-fonts(font), hyphenate: true)
  show raw.where(block: true): set text(font: code-fonts(block-font))
  show raw: it => {
    show "-": set text(font: if it.block { block-font } else { font })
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
#let break-code-lines(font, lines) = layout(size => {
  show "-": set text(font: font)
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
  lines
})

#let numbered-line(it) = {
  box(width: 0pt, place(right + bottom, dx: -8pt, inline-element("line-number", str(it.number))))
  it
}

// Document function. Block of code with the label of the DITA element, which is "codeblock", "pre", "screen", or "msgblock".
#let code-block(name, code, line-numbers: false, ..args) = {
  let content = with-element-label(name, raw(code, block: true, ..args))
  if line-numbers {
    show raw.where(block: true): set block(inset: (left: 3.2em))
    show raw.line: numbered-line
    content
  } else {
    content
  }
}

// Document function. Title of a section or an example, with the label <dita:section-title> or <dita:example-title>.
// The title is not in the table of contents.
#let section-title(name, level: 2, body) = with-element-label(
  name + "-title",
  heading(level: level, outlined: false, body),
)

// Document function. Label of a chapter, an appendix, or a part, such as "Chapter 1", for the supplement of its heading.
//
// - kind (str): "chapter", "appendix", or "part".
// - number (str): Number of the chapter, such as "1" or "A".
//
// - prefix (none, str): Text before the title in the table of contents, such as "Chapter 1: ".
#let chapter-label(kind, number, label, prefix: none) = metadata((kind: kind, number: number, prefix: prefix)) + label

// Get the kind and number of a heading, or none if it is not a chapter, an appendix, or a part.
#let chapter-of(it) = if type(it.supplement) == content and it.supplement.has("children") {
  let data = it.supplement.children.at(0, default: none)
  if data != none and data.func() == metadata { data.value }
}

// The chapter, appendix, or part at a position, with its heading level. The value is
// auto in a map that has no chapters, and none for other content of a bookmap.
#let current-chapter = state("dita-chapter", auto)

// Get the kind and the depth of a heading, for a show rule of headings or of entries in the table of contents:
//
//   show outline.entry: it => {
//     set text(weight: "bold") if topic-fields(it.element).kind == "chapter"
//     it
//   }
//
// The kind is "chapter", "appendix", "part", or "topic". The depth is 0 for a chapter, an appendix, or a part, 1 for
// its topics, and so on, also if the chapter is in a part. For topics outside of chapters, it is the heading level.
// For entries in lists of figures and tables, the kind is "figure" and the depth is 1.
#let topic-fields(it) = {
  if it.func() == figure {
    return (kind: "figure", depth: 1)
  }
  let chapter = chapter-of(it)
  if chapter != none {
    return (kind: chapter.kind, depth: 0)
  }
  let current = current-chapter.at(it.location())
  let start = if type(current) == dictionary and it.level > current.level { current.level } else { 0 }
  (kind: "topic", depth: it.level - start)
}

// Numbering of topics, such as 1.2.3, for the numbering of headings:
//
//   set heading(numbering: topic-number)
//
// In a bookmap, the number starts with the number of the chapter, and the result is none for a topic that is not
// in a chapter. The number of the chapter itself is an argument of chapter-title.
#let topic-number(..numbers) = {
  let numbers = numbers.pos()
  let chapter = current-chapter.get()
  if chapter == auto {
    numbers.map(str).join(".")
  } else if chapter != none and numbers.len() > chapter.level {
    (chapter.number, ..numbers.slice(chapter.level).map(str)).join(".")
  }
}

// Get the number of a chapter or a topic for a show rule of headings, or none if it has no number.
#let heading-number(it) = {
  let chapter = chapter-of(it)
  if chapter != none { chapter.number } else if it.numbering != none { counter(heading).display(it.numbering) }
}

// Numbering of figures and tables by chapter, such as 2-1:
//
//   set figure(numbering: chapter-figure-number)
//
// Also set the parameter restart-figures of document-template.
#let chapter-figure-number(number) = {
  let chapter = current-chapter.get()
  if type(chapter) == dictionary [#chapter.number\-#number] else [#number]
}

// Get the arguments of chapter-title and chapter-prefix.
#let chapter-fields(it) = (..chapter-of(it), label: it.supplement, title: it.body)

// Title of a chapter, an appendix, or a part. The default has the label on a separate line.
//
// - it (dictionary): title, number, such as "1", label, such as "Chapter 1", and kind.
#let chapter-title(it) = {
  text(size: 0.8em, fill: luma(90), it.label)
  linebreak()
  it.title
}

// Text before the title of a chapter in the table of contents. The argument is the same as for chapter-title.
#let chapter-prefix(it) = it.prefix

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

// Get the fields for a header or a footer, as a dictionary. This requires context:
//
//   set page(header: context running-fields().chapter)
//
// The fields are title, chapter, chapter-title, chapter-number, the same three for part and
// appendix, chapter-or-part-or-appendix, folio, page-count, folio-with-total, and year. A field
// that has no value on the page is none.
#let running-fields() = {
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
  let folio = counter(page).display()
  let page-count = numbering("1", ..counter(page).final())
  let result = (
    title: document.title,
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

// Document function. Content of a chapter, an appendix, or a part before its first topic. It can be empty. To add
// a list of the topics after or before the content, use topics-in-chapter in the template:
//
//   #let chapter-introduction(kind: "chapter", body) = body + topics-in-chapter(depth: 2)
//
// - kind (str): "chapter", "appendix", or "part".
#let chapter-introduction(kind: "chapter", body) = body

// List of the topics in the current chapter.
//
// - title (auto, none, content): Title of the list. With auto, it is a translated text from DITA-OT.
// - depth (int): Number of heading levels.
#let topics-in-chapter(title: auto, depth: 1) = context {
  let title = if title == auto { generated-text("chapter-topics") } else { title }
  let headings = heading.where(outlined: true)
  let level = query(selector(headings).before(here())).last().level
  let next = query(selector(headings).after(here())).find(it => it.level <= level)
  let levels = range(level + 1, level + 1 + depth)
  let topics = selector.or(..levels.map(level => heading.where(level: level, outlined: true))).after(here())
  if next != none {
    topics = topics.before(next.location(), inclusive: false)
  }
  if query(topics).len() > 0 {
    if title != none { block(sticky: true, strong(title)) }
    outline(title: none, target: topics)
  }
}

// Document function. Content from the first chapter or part of a bookmap. The default continues
// the page numbers of the front matter. For roman numbers in the front matter:
//
//   set page(numbering: "i")                               // in the theme
//   #let main-matter = main-matter.with(numbering: "1")    // in the template
//
// - numbering (none, str): Page numbering that starts at 1 here.
#let main-matter(numbering: none, body) = {
  set page(numbering: numbering) if numbering != none
  if numbering != none {
    counter(page).update(1)
  }
  body
}

// Get the text of a page number at a location.
#let page-number-at(location) = numbering(
  if location.page-numbering() == none { "1" } else { location.page-numbering() },
  ..counter(page).at(location),
)

// Document function. Page number after a cross-reference. The generated document sets the
// localized text before and after the number.
#let page-reference(target, before: " ", after: "") = context {
  let location = locate(target)
  before + link(location, page-number-at(location)) + after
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

// Document function. Lines on the given sides of a table cell.
#let table-rules(stroke: 0.5pt + luma(150), ..sides) = sides.pos().map(side => (side, stroke)).to-dict()

// Document function. Table of contents.
//
// - brief-depth (none, int): Number of heading levels in a brief table of contents before the full one.
// - brief-title (auto, none, content): Title of the brief table of contents. With auto, it is a translated text
//   from DITA-OT.
#let table-of-contents(brief-depth: none, brief-title: auto) = {
  if brief-depth != none {
    context {
      let title = if brief-title == auto { generated-text("brief-contents") } else { brief-title }
      outline(title: title, depth: brief-depth)
    }
    pagebreak(weak: true)
  }
  outline()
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

// Get the top and bottom margins of the page. This requires context.
#let vertical-margins() = {
  let margin = page.margin
  let resolve(..sides) = {
    let value = if type(margin) == dictionary {
      sides.pos().map(side => margin.at(side, default: none)).find(value => value != none)
    } else {
      margin
    }
    if value in (auto, none) {
      value = 2.5 / 21 * calc.min(page.width, page.height)
    }
    if type(value) == ratio {
      value * page.height
    } else if type(value) == relative {
      value.ratio * page.height + value.length
    } else {
      value
    }
  }
  (top: resolve("top", "y", "rest"), bottom: resolve("bottom", "y", "rest"))
}

// Draw the change bars of a page. Bars continue on the next page if the content does.
//
// - position (length): Distance from the left edge of the page.
#let change-bars(position) = {
  let bars = change-bars-by-page(query(<dita-change-bar>)).at(str(here().page()), default: ())
  let margins = vertical-margins()
  for bar in bars {
    let start = if bar.start == none { margins.top } else { bar.start }
    let end = if bar.end == none { page.height - margins.bottom } else { bar.end + 0.3em }
    let stroke = 2pt + rgb(bar.color)
    place(top + left, dx: position, dy: start, line(angle: 90deg, length: end - start, stroke: stroke))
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

// Title page.
//
// - title (content), subtitle (none, content), authors (array): Same as for document-template.
#let title-page(title: [], subtitle: none, authors: ()) = page(header: none, footer: none, numbering: none, {
  v(30%)
  align(center, {
    std.title(title)
    if subtitle != none {
      text(size: 16pt, subtitle)
    }
    if authors.len() > 0 {
      v(2em)
      text(size: 13pt, authors.join(", "))
    }
  })
})

// Default look of the document. The rules of the template's theme come after these, so they have precedence.
#let default-theme(body) = {
  set page(
    paper: "a4",
    margin: 2.5cm,
    numbering: "1",
    header: context align(end, text(size: 9pt, fill: luma(90), document.title)),
    footer: context align(center, counter(page).display()),
  )
  set text(font: "Libertinus Serif", size: 11pt)
  set par(justify: true)
  show title: set text(size: 26pt)
  show link: set text(fill: rgb("#0b4f8a"))
  show ref: set text(fill: rgb("#0b4f8a"))

  show heading: set block(above: 1.6em, below: 0.9em)

  show raw.where(block: true): set block(fill: luma(245), inset: 8pt, radius: 2pt)
  show figure.where(kind: table): set figure.caption(position: top)
  show figure.where(kind: table): set block(breakable: true)
  show figure.where(kind: table): it => {
    show figure.caption: set block(sticky: true)
    it
  }
  show math.equation.where(block: true): set block(breakable: true)
  set list(marker: ([•], [‣], [–]))
  set enum(numbering: "1.a.i.1.a.i.")
  set table(stroke: 0.5pt + luma(150), align: start)
  show table: set par(justify: false)

  show <dita:uicontrol>: set text(weight: "bold", hyphenate: false)
  show <dita:wintitle>: set text(weight: "bold", hyphenate: false)
  show <dita:term>: set text(style: "italic")
  show <dita:cite>: set text(style: "italic")
  show <dita:varname>: set text(style: "italic")
  show <dita:var>: set text(style: "italic")
  show <dita:table-header>: set text(weight: "bold")
  show <dita:note>: set block(width: 100%, inset: (left: 10pt, y: 6pt))
  show <dita:note-label>: set text(weight: "bold")
  show <dita:line-number>: set text(fill: luma(110))
  show <dita:index-group>: set text(size: 11pt, weight: "bold")

  body
}

// Set and show rules of the template. They come after the default look, so they have precedence. A template replaces
// this function to change the look.
#let theme(body) = body

// Document function. Applies the document layout.
//
// The generated document sets these:
//
// - title (content): Title of the map, or of the first topic.
// - subtitle (none, content): Alternative title of a bookmap.
// - authors (array): Author names as strings.
// - lang (str), region (none, str): Document language, for example "en" and "US".
// - bookmap (bool): Whether the document is a bookmap.
// - texts (dictionary): Translated texts:
//   - contents, brief-contents, chapter-topics (content): Titles. A title that has no translation is not in the
//     dictionary.
//   - menu-separator, note-separator (str): Text between the items of a menu, and after the label of a note.
//   - figure, table (dictionary): Parts of captions and references (str): supplement before the number, separator
//     between the number and the title, and suffix after the number in a reference.
// - template-theme (function): The theme function of the template.
//
// A template can set these:
//
// - theme (auto, function): Set and show rules, as a function that gets the document and returns it. With auto, they
//   come from the theme function of the template.
// - title-page, chapter-title, chapter-prefix (function): Replacements for the functions with the same names.
// - chapter-start (none, str): Page on which chapters and other topics at the first level start: "odd",
//   "even", or none for the next page.
// - separate-pages (bool): Whether the chapters in a part, the table of contents, and the lists of figures and tables
//   also start on a new page.
// - restart-figures (bool): Whether the numbers of figures and tables start from 1 in each chapter.
// - code-font (str, array): Font for code, or an array of a font and its replacements.
// - code-block-font (auto, str, array): Font for blocks of code, if it is not the same.
// - code-line-breaks (bool): Whether to break long lines of code, with an arrow at each break. The breaks are
//   soft hyphens, which readers can get when they copy the code. Code that fits on the line has none.
// - change-bar-position (length): Distance of change bars from the left edge of the page.
#let document-template(
  title: [],
  subtitle: none,
  authors: (),
  lang: "en",
  region: none,
  bookmap: false,
  texts: (:),
  template-theme: theme,
  theme: auto,
  title-page: title-page,
  chapter-title: chapter-title,
  chapter-prefix: chapter-prefix,
  chapter-start: none,
  separate-pages: false,
  restart-figures: false,
  code-font: "DejaVu Sans Mono",
  code-block-font: auto,
  code-line-breaks: true,
  change-bar-position: 1.8cm,
  body,
) = {
  let code-block-font = if code-block-font == auto { code-font } else { code-block-font }
  let start-page() = {
    // Pages that are added before the chapter are blank
    set page(header: none, footer: none) if chapter-start != none
    pagebreak(weak: true, to: chapter-start)
  }

  set document(title: title, author: authors)
  set text(lang: lang, region: region)
  // Keep quotation marks as they are in the source.
  set smartquote(enabled: false)
  // The supplement is the label of a chapter, an appendix, or a part
  set heading(supplement: none)
  set outline(title: texts.at("contents", default: auto))
  let caption-texts(kind) = texts.at(kind, default: (supplement: auto, separator: auto, suffix: ""))
  let set-caption(kind, texts) = body => {
    // With none, a caption has no number
    show figure.where(kind: kind): set figure(supplement: if texts.supplement == "" { [] } else { texts.supplement })
    show figure.where(kind: kind): set figure.caption(separator: texts.separator)
    body
  }
  show: set-caption(image, caption-texts("figure"))
  show: set-caption(table, caption-texts("table"))
  let number-suffix(element) = if element == none or element.func() != figure {
    ""
  } else if element.kind == image {
    caption-texts("figure").suffix
  } else if element.kind == table {
    caption-texts("table").suffix
  } else {
    ""
  }
  show ref: it => it + number-suffix(it.element)

  show heading.where(outlined: true): it => {
    if chapter-of(it) != none {
      block(sticky: true, chapter-title(chapter-fields(it)))
    } else if it.numbering != none and heading-number(it) == none {
      block(sticky: true, it.body)
    } else {
      it
    }
  }
  show outline.entry: it => {
    let element = it.element
    if number-suffix(element) != "" {
      plain-links(link(element.location(), it.indented(it.prefix() + number-suffix(element), it.inner())))
    } else if element.func() != heading {
      plain-links(it)
    } else if chapter-of(element) != none {
      let entry = chapter-prefix(chapter-fields(element)) + it.inner()
      plain-links(link(element.location(), it.indented(none, entry)))
    } else if element.numbering != none and it.prefix() in (none, []) {
      plain-links(link(element.location(), it.indented(none, it.inner())))
    } else {
      plain-links(it)
    }
  }
  // Figures center their content, so align code to the start of the block.
  show raw.where(block: true): set block(width: 100%)
  show raw.where(block: true): set align(start)
  show: if code-line-breaks { break-code.with(code-font, code-block-font) } else {
    body => {
      show raw: set text(font: code-font)
      show raw.where(block: true): set text(font: code-block-font)
      body
    }
  }
  show raw.where(block: true): it => block(plain-blocks({
    let lines = it.lines.join(linebreak())
    if code-line-breaks { break-code-lines(code-block-font, lines) } else { lines }
  }))
  show math.equation.where(block: true): fit-equation
  // Keep bullets and numbers next to the text in a cell that isn't aligned to the start.
  show table.cell: it => {
    show list: set align(start)
    show enum: set align(start)
    it
  }

  show: default-theme
  show: if theme == auto { template-theme } else { theme }

  // The show rules below don't change the look. They come last, so that a theme can put headings in other content.
  set page(foreground: context change-bars(change-bar-position))
  show heading.where(outlined: false): set heading(numbering: none)
  show outline: it => {
    if separate-pages and it.title != none { start-page() }
    it
  }
  show heading.where(outlined: true): it => {
    let chapter = chapter-of(it)
    if it.level == 1 or (separate-pages and chapter != none) { start-page() }
    if chapter != none {
      current-chapter.update((..chapter, level: it.level))
      if restart-figures {
        counter(figure.where(kind: image)).update(0)
        counter(figure.where(kind: table)).update(0)
      }
    } else {
      current-chapter.update(previous => {
        if type(previous) == dictionary and it.level <= previous.level { none } else { previous }
      })
    }
    it
  }

  title-page(title: title, subtitle: subtitle, authors: authors)
  // The first page of the content is a right-hand page
  if chapter-start != none {
    page(header: none, footer: none, numbering: none, none)
  }
  if bookmap {
    current-chapter.update(none)
  }
  counter(page).update(1)
  generated-texts.update(texts)
  body
}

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

// Document function. Index.
//
// - columns (int): Number of columns. Use 1 if the page has columns.
// - title (content): Localized title.
// - see (str), see-also (str): Localized text before references.
// - groups (array): Dictionaries with label (content) and entries. An entry has
//   body (content) and keys of markers in the text, and can have id (str), see
//   and see-also references, and entries. A reference has body and id, which is
//   none if the term is not in the index.
#let index-list(columns: 2, title: [], see: "", see-also: "", groups) = {
  let page-links(entry, locations) = {
    let links = (:)
    for range in entry.keys.map(key => locations.at(key, default: ())).flatten() {
      let label = page-number-at(range.start)
      if range.end != none and page-number-at(range.end) != label {
        label += "–" + page-number-at(range.end)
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

  with-element-label("index-title", heading(level: 1, title))
  set par(justify: false)
  set text(size: 9pt)
  context {
    let locations = index-pages()
    std.columns(columns, for group in groups {
      let entries = group.entries.map(entry => show-entry(entry, 0, locations)).join()
      if entries != none {
        block(above: 1.4em, below: 0.7em, sticky: true, inline-element("index-group", group.label))
        entries
      }
    })
  }
}

// Document function. Content of a cell in a table header.
#let header-cell(body) = inline-element("table-header", body)

// Document function. A table.
//
// - header-fill (none, color): Background of the header rows.
// - border (none, stroke): Lines around the table, unless the source sets the lines.
// - full-width (bool): Whether a table that has no column widths is as wide as the text.
// - header-rows (int): Number of header rows.
// - columns (array): Column widths. Other arguments are the same as for table.
#let dita-table(header-fill: none, border: none, full-width: false, header-rows: 0, columns: (), ..args) = {
  let widths = if full-width and columns.all(width => width == auto) { columns.map(_ => 1fr) } else { columns }
  let fill = if header-fill != none { (fill: (_, y) => if y < header-rows { header-fill }) }
  let content = table(columns: widths, ..fill, ..args)
  if border != none and "stroke" not in args.named() { block(stroke: border, content) } else { content }
}

// Document function. An image.
//
// Typst uses the file extension to select the format of a file, but detects the
// format of data. Reading the data allows files that have a wrong extension.
#let dita-image(path, ..args) = image(read(path, encoding: none), ..args)

// Document function. An image in a line of text.
//
// An icon is centered on the capital letters, and is not higher than max-height. An image that is higher than 2.5
// times the text size is not an icon, and is placed on the baseline.
//
// - max-height (length): Maximum height of an icon. The unit em is the text size.
// - padding (length): Space before and after an icon, in addition to spaces in the source.
// - sized (bool): Whether the source sets the size of the image, which is then not changed.
#let inline-image(max-height: 1em, padding: 0.15em, sized: false, body) = context {
  let height = measure(body).height
  let text-size = 1em.to-absolute()
  if height > 2.5 * text-size {
    return box(body)
  }
  let icon = {
    set image(height: max-height) if not sized and height > max-height.to-absolute()
    body
  }
  let overhang = (measure(icon).height - measure[H].height) / 2
  // The part of the icon that fits between the lines does not add to the line height.
  let hidden = calc.min(overhang, 0.25 * text-size)
  box(baseline: overhang - hidden, inset: (x: padding, y: -hidden), icon)
}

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

// Get the default color of a note type, for the line next to the note and for its label.
#let note-color(type) = if type in ("danger", "warning") {
  rgb("#b3261e")
} else if type in ("caution", "attention", "important", "restriction", "notice") {
  rgb("#a15c00")
} else {
  rgb("#0b4f8a")
}

// Document function. A note, such as a tip or a warning. To style all notes, use <dita:note> and <dita:note-label>.
//
// - color (function): Gets the type, and returns the color.
// - fill (function): Gets the type, and returns the color of the background, or none.
// - stroke (auto, function): Gets the type, and returns the lines around the note.
// - label-separator (none, auto, content): Text between the label and the note, if they are on the same line. With auto,
//   it is a translated text, such as [: ].
// - type (str): Value of the type attribute, for example "note" or "warning".
// - label (content): Localized label.
#let note(
  color: note-color,
  fill: type => none,
  stroke: auto,
  label-separator: none,
  type: "note",
  label: [],
  body,
) = {
  let separator = if label-separator == auto { context generated-text("note-separator") } else { label-separator }
  let title = text(fill: color(type), inline-element("note-label", label + separator))
  let content = plain-blocks(if label-separator == none { block(sticky: true, title) + body } else { title + body })
  let background = fill(type)
  with-element-label("note", block(
    ..if background != none { (fill: background) },
    stroke: if stroke == auto { (left: 2pt + color(type)) } else { stroke(type) },
    content,
  ))
}

// Document function. A hazard statement, which is a note that can have a symbol. The labels of the parts
// are <dita:typeofhazard>, <dita:consequence>, and <dita:howtoavoid>.
//
// - note (function): Function that draws the note.
// - type (str), label (content): Same as for note.
// - symbol (none, content): Images of the symbols.
#let hazard-statement(note: note, type: "caution", label: [], symbol: none, body) = note(
  type: type,
  label: label,
  if symbol == none { body } else {
    set image(height: 3em)
    grid(columns: (auto, 1fr), column-gutter: 1em, symbol, body)
  },
)
