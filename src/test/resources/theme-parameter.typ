#import "base.typ": *

#let theme(body) = {
  set page(paper: "a5")
  body
}

#let document-template = document-template.with(theme: body => {
  set page(paper: "us-letter")
  body
})
