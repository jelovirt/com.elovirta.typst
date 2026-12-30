// Heading numbers at the page margin, with the titles aligned with the body text.
#import "base.typ": configure

// Distance of the body text and the titles from the page margin.
#let indent = 40pt

// The number and the title, or only the title if it has no number, for example in a preface.
#let numbered = (content: it => if it.number == none { it.title } else [#it.number#h(0.6em)#it.title])

// The number in a space that is as wide as the indentation, or wider if the number is long.
#let hanging = (content: it => if it.number == none { it.title } else {
  context box(width: calc.max(indent, measure(it.number).width + 0.6em.to-absolute()), it.number)
  it.title
})

#let levels = range(1, 7).map(str)

// Generated documents call these functions, so a template must define all of them.
#let (
  inline-element,
  block-element,
  menu-separator,
  numbered-code,
  chapter-label,
  page-reference,
  display,
  table-rules,
  table-of-contents,
  document-template,
  list-of-figures,
  list-of-tables,
  index-list,
  header-cell,
  dita-image,
  inline-image,
  flag,
  note,
) = configure((
  body-indent: indent,
  styles: levels.map(level => ("h" + level, hanging)).to-dict()
    + levels.map(level => ("toc-" + level, numbered)).to-dict()
    // Align section titles with the body text
    + (section-title: (pad: (left: 0pt))),
))
