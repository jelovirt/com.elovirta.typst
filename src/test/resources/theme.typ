// Template that changes nearly everything that a template can change.
#import "base.typ": *

#let theme(body) = {
  set page(
    width: 17cm,
    height: 24cm,
    margin: (top: 3cm, bottom: 2.5cm, inside: 3cm, outside: 2cm),
    numbering: "i",
    header-ascent: 8mm,
    header: context {
      let fields = running-fields()
      set text(font: "New Computer Modern", size: 9pt)
      block(width: 100%, stroke: (bottom: 1pt), inset: (bottom: 6pt), if calc.odd(here().page()) {
        align(end, fields.chapter-or-part-or-appendix)
      } else {
        fields.title
      })
    },
    footer: context {
      set align(if calc.odd(here().page()) { end } else { start })
      [#running-fields().folio-with-total #sym.copyright #running-fields().year]
    },
  )
  set text(size: 10pt)
  set par(justify: false, leading: 0.8em)
  set heading(numbering: topic-number)
  set outline(depth: 3)
  set figure(numbering: chapter-figure-number)
  set list(marker: ([–], [\*]))
  set enum(numbering: "1)")

  show title: set text(size: 30pt, fill: navy)
  show heading: set text(font: "New Computer Modern")
  show heading.where(level: 1): set text(size: 22pt, fill: navy)
  show heading.where(level: 1): set block(below: 1.5em, stroke: (bottom: 1pt + navy), inset: (bottom: 4pt))
  show heading.where(level: 2): it => upper(it)
  show heading.where(level: 2): set text(size: 15pt)
  show heading.where(outlined: false): set text(size: 11pt, fill: teal)
  show heading.where(outlined: false): set align(center)
  show outline: it => {
    show heading: set text(size: 16pt, fill: red)
    it
  }
  show outline.entry.where(level: 1): set text(weight: "bold")
  show outline.entry.where(level: 1): set block(above: 1em)
  show outline.entry: it => {
    let fields = topic-fields(it.element)
    set text(fill: navy) if fields.kind == "chapter"
    pad(left: fields.depth * 1em, it)
  }
  show <dita:line-number>: set text(fill: red)
  show <dita:index-title>: set text(fill: red)
  show <dita:index-group>: set text(fill: red)

  show link: set text(fill: blue)
  show link: it => if type(it.dest) == str { text(fill: green, it) + footnote(raw(it.dest)) } else { underline(it) }
  show strong: set text(fill: maroon)
  show emph: set text(fill: eastern)
  show quote.where(block: true): set block(fill: luma(240), inset: 8pt)
  show figure.where(kind: image): it => block(stroke: 0.5pt, inset: 6pt, width: 100%, it)
  show figure.where(kind: image): set figure.caption(position: top)
  show figure.caption: set text(size: 9pt, style: "italic")
  show raw.where(block: true): set block(fill: rgb("#fffbe6"), stroke: 0.5pt, inset: 6pt)
  show raw.where(block: true): set text(fill: navy)
  show terms: it => for item in it.children {
    block(sticky: true, strong(item.term))
    block(pad(left: 1.5em, item.description))
  }

  show <dita:shortdesc>: set text(size: 12pt, style: "italic")
  show <dita:shortdesc>: set block(below: 2em)
  show <dita:uicontrol>: set text(weight: "regular", fill: orange)
  show <dita:term>: it => upper(it)
  show <dita:codeph>: it => highlight(fill: luma(235), it)
  show <dita:table-header>: set text(fill: maroon)
  show <dita:section-title>: set text(style: "italic")
  show <dita:example-title>: it => underline(it)
  show <dita:codeblock>: set block(fill: aqua)
  show <dita:screen>: set text(fill: white)
  show <dita:pre>: it => block(stroke: 1pt, it)
  show <dita:dl>: it => {
    show terms: it => table(columns: 2, ..it.children.map(item => (strong(item.term), item.description)).flatten())
    it
  }
  show <dita:parml>: set block(inset: (left: 1em))
  show <dita:typeofhazard>: set text(weight: "bold")
  show <dita:note>: set block(fill: luma(248), inset: 8pt)
  show <dita:note-label>: set text(style: "italic")

  body
}

#let title-page(title: [], subtitle: none, authors: ()) = {
  set page(header: none, footer: none, fill: rgb("#f4f8ff"))
  std.title(title)
  emph(subtitle)
  parbreak()
  authors.join(", ")
}

#let document-template = document-template.with(
  theme: theme,
  title-page: title-page,
  chapter-title: it => [#it.number. #it.title],
  chapter-prefix: it => [#it.number. ],
  chapter-start: "odd",
  separate-pages: true,
  restart-figures: true,
  code-font: ("Libertinus Mono", "DejaVu Sans Mono"),
  code-block-font: "DejaVu Sans Mono",
)
#let main-matter = main-matter.with(numbering: "1")
#let table-of-contents = table-of-contents.with(brief-depth: 1)
#let chapter-introduction(kind: "chapter", body) = {
  body
  topics-in-chapter(title: [In this #kind:], depth: 2)
}
#let index-list = index-list.with(columns: 3)
#let inline-image = inline-image.with(max-height: 0.8em, padding: 0pt)
#let note = note.with(
  color: type => if type == "warning" { red } else { navy },
  fill: type => if type == "tip" { aqua },
  stroke: type => 1pt + gray,
  label-separator: [: ],
)
#let dita-table = dita-table.with(header-fill: luma(230), border: 1pt, full-width: true)
#let hazard-statement = hazard-statement.with(note: note)
#let menu-separator() = [ → ]
