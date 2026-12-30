// Settings that differ from the defaults in resources/template.typ. The test adds them after the defaults.
#let page-size = (width: 17cm, height: 24cm)
#let page-margin = (top: 3cm, bottom: 2.5cm, inside: 2cm, outside: 2cm)
#let mirror-margins = true
#let header-distance = 8mm
#let body-indent = 25pt
#let chapter-start = "odd"
#let index-columns = 3
#let header = (
  odd: (
    content: fields => [#fields.title #sym.dash.em #fields.chapter],
    align: end,
    text: (font: "New Computer Modern", size: 9pt),
    block: (stroke: (bottom: 1pt + black), inset: (bottom: 6pt)),
  ),
  even: (content: fields => fields.chapter-or-part-or-appendix, text: (fill: gray), block: (stroke: (bottom: 1pt))),
)
#let footer = (
  odd: (content: fields => fields.folio-with-total, align: end),
  even: (content: fields => [#fields.folio #sym.copyright #fields.year #fields.part-title #fields.appendix-number], align: start),
)
#let styles = styles + (
  body: (text: (size: 10pt), par: (justify: false, leading: 0.8em)),
  cover: (page: (fill: rgb("#f4f8ff"))),
  cover-title: (text: (size: 30pt, fill: navy)),
  cover-titlealt: (text: (style: "italic")),
  h1: (text: (size: 22pt, font: "New Computer Modern", fill: navy), block: (below: 1.5em, stroke: (bottom: 1pt + navy), inset: (bottom: 4pt))),
  h2: (text: (size: 15pt), upper: true),
  h3: (text: (size: 12pt), underline: true),
  chapter: (text: (fill: maroon)),
  part: (align: center),
  appendix: (text: (fill: olive)),
  section-title: (text: (size: 11pt, fill: teal), align: center),
  index: (text: (fill: purple)),
  toc: (text: (fill: red)),
  toc-1: (text: (weight: "bold"), block: (above: 1em)),
  toc-2: (pad: (left: 5pt), text: (fill: gray)),
  toc-chapter: (text: (size: 12pt)),
  toc-part: (upper: true),
  shortdesc: (text: (style: "italic", size: 12pt), block: (below: 2em)),
  lq: (block: (fill: luma(240), inset: 8pt)),
  ul: (pad: (left: 1em)),
  ol: (text: (fill: rgb("#223344"))),
  dl: (block: (stroke: (left: 1pt))),
  fig: (block: (stroke: 0.5pt, inset: 6pt, width: 100%)),
  fig-caption: (text: (size: 9pt, style: "italic")),
  table: (text: (size: 9pt)),
  table-caption: (align: start, text: (weight: "bold")),
  table-header: (text: (fill: maroon, weight: "bold")),
  codeblock: (block: (fill: rgb("#fffbe6"), stroke: 0.5pt, inset: 6pt), text: (fill: navy)),
  note: (block: (width: 100%, fill: luma(248), inset: 8pt)),
  note-label: (content: label => [#label:]),
  note-warning: (block: (stroke: 1pt + red)),
  link: (text: (fill: blue), underline: true),
  link-external: (text: (fill: green)),
  b: (text: (fill: maroon)),
  i: (text: (fill: eastern)),
  u: (text: (fill: olive), underline: true),
  line-through: (text: (fill: gray)),
  overline: (text: (fill: gray)),
  sub: (text: (fill: red)),
  sup: (text: (fill: red)),
  codeph: (highlight: luma(235), text: (font: "New Computer Modern Mono", fill: purple)),
  uicontrol: (text: (weight: "regular", fill: orange)),
  term: (text: (style: "normal"), upper: true),
)
#let figure-caption-position = top
#let table-caption-position = bottom
#let list-markers = ([–], [\*])
#let enum-formats = ("1)", "(A)")
#let definition-list-layout = "stacked"
#let menu-separator-content = [ → ]
#let title-numbering-depth = 3
#let link-urls = true
#let code-line-numbers = true
#let chapter-contents = true
#let chapter-contents-depth = 2
