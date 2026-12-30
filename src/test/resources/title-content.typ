// Checks the fields that styles of titles get. An assertion that fails is a compilation error.
#import "base.typ": configure

#let record(name) = (content: it => [#metadata((it.number, it.label))#label(name)#it.number #it.title])
#let levels = range(1, 7).map(str)
#let (document-template, table-of-contents, chapter-label) = configure((
  styles: levels.map(level => ("h" + level, record("title"))).to-dict()
    + levels.map(level => ("toc-" + level, record("entry"))).to-dict(),
))

#let is-bookmap = sys.inputs.at("bookmap", default: "false") == "true"
#show: document-template.with(title: [Test], toc: not is-bookmap)

#let expected = if is-bookmap {
  (
    (none, none),
    ("I", [Part I]),
    ("1", [Chapter 1]),
    ("1.1", none),
    ("1.1.1", none),
    ("1.2", none),
    ("2", [Chapter 2]),
    ("2.1", none),
    ("A", [Appendix A]),
    ("A.1", none),
  )
} else {
  (("1", none), ("1.1", none), ("1.1.1", none), ("1.2", none), ("2", none), ("2.1", none))
}

#if is-bookmap {
  table-of-contents()
  heading(level: 1)[Preface]
  heading(level: 1, supplement: chapter-label("part", "I", [Part I]))[Part]
  heading(level: 2, supplement: chapter-label("chapter", "1", [Chapter 1]))[Chapter]
  heading(level: 3)[Topic]
  heading(level: 4)[Subtopic]
  heading(level: 3)[Topic]
  heading(level: 2, supplement: chapter-label("chapter", "2", [Chapter 2]))[Chapter]
  heading(level: 3)[Topic]
  heading(level: 1, supplement: chapter-label("appendix", "A", [Appendix A]))[Appendix]
  heading(level: 2)[Topic]
} else {
  for level in (1, 2, 3, 2, 1, 2) {
    heading(level: level)[Topic]
  }
}

// The label of a chapter also has its kind and number, as metadata
#let label-text(label) = if label != none { label.children.last() }
#context for name in ("title", "entry") {
  let fields = query(label(name)).map(it => (it.value.at(0), label-text(it.value.at(1))))
  assert.eq(fields, expected, message: name + ": " + repr(fields))
}
