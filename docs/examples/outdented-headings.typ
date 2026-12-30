// Numbered headings at the page margin, with the body text and section titles moved to the right.
#import "base.typ": *

// Distance of the body text from the page margin.
#let indent = 40pt

// Block that starts at the page margin.
#let outdented(body) = block(above: 1.6em, below: 0.9em, sticky: true, pad(left: -indent, body))

// Number and title of a heading.
#let numbered-title(it) = {
  let number = heading-number(it)
  if number != none {
    number
    h(0.6em)
  }
  it.body
}

#let theme(body) = {
  set page(margin: (left: 2.5cm + indent, rest: 2.5cm))
  set heading(numbering: topic-number)
  show heading.where(outlined: true): it => outdented(numbered-title(it))
  show outline: it => {
    show heading: it => outdented(it.body)
    it
  }
  body
}

#let document-template = document-template.with(
  theme: theme,
  chapter-prefix: it => [#it.number#h(0.6em)],
)
