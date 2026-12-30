// Default template for DITA output.
//
// To change the layout, copy this file, edit the copy, and set the typst.template parameter to
// it. The plug-in puts base.typ, which has the default look, in the same directory.
#import "base.typ": *

// Set and show rules that change the default look. For example:
//
//   set page(paper: "us-letter")
//   show heading.where(level: 1): set text(fill: navy)
//   show <dita:uicontrol>: set text(fill: navy)
#let theme(body) = {
  body
}

#let document-template = document-template.with(theme: theme)
