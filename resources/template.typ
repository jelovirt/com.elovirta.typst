// Default template for DITA output.
//
// To change the layout, copy this file, add settings to the copy, and set the typst.template
// parameter to it. For the settings, see default-settings in base.typ. For example:
//
//   configure((
//     page-size: (paper: "us-letter"),
//     styles: (h1: (text: (fill: navy))),
//   ))
//
// The plug-in puts base.typ in the same directory as the template.
#import "base.typ": configure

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
) = configure((:))
