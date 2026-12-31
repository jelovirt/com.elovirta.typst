// Checks the numbers of headings and figures. An assertion that fails is a compilation error.
#import "base.typ": *

#let theme(body) = {
  set heading(numbering: topic-number)
  set figure(numbering: chapter-figure-number)
  show heading.where(outlined: true): it => [#metadata(heading-number(it))<number>#metadata(topic-fields(it))<fields>#it]
  show figure.caption: it => context [#metadata(it.counter.display(it.numbering))<figure-number>#it]
  body
}

#let is-bookmap = sys.inputs.at("bookmap", default: "false") == "true"
#show: document-template.with(title: [Test], bookmap: is-bookmap, theme: theme, restart-figures: true)

#let test-figure = figure(kind: image, supplement: [Figure], caption: [Title])[Content]

#if is-bookmap {
  heading(level: 1)[Preface]
  heading(level: 1, supplement: chapter-label("part", "I", [Part I]))[Part]
  heading(level: 2, supplement: chapter-label("chapter", "1", [Chapter 1]))[Chapter]
  test-figure
  heading(level: 3)[Topic]
  test-figure
  heading(level: 4)[Subtopic]
  heading(level: 3)[Topic]
  heading(level: 2, supplement: chapter-label("chapter", "2", [Chapter 2]))[Chapter]
  test-figure
  heading(level: 3)[Topic]
  heading(level: 1, supplement: chapter-label("appendix", "A", [Appendix A]))[Appendix]
  heading(level: 2)[Topic]
} else {
  for level in (1, 2, 3, 2, 1, 2) {
    heading(level: level)[Topic]
  }
}

#let expected = if is-bookmap {
  (none, "I", "1", "1.1", "1.1.1", "1.2", "2", "2.1", "A", "A.1")
} else {
  ("1", "1.1", "1.1.1", "1.2", "2", "2.1")
}
#let expected-fields = if is-bookmap {
  ("topic 1", "part 0", "chapter 0", "topic 1", "topic 2", "topic 1", "chapter 0", "topic 1", "appendix 0", "topic 1")
} else {
  ("topic 1", "topic 2", "topic 3", "topic 2", "topic 1", "topic 2")
}
#context {
  assert.eq(query(<number>).map(it => it.value), expected)
  assert.eq(query(<fields>).map(it => it.value.kind + " " + str(it.value.depth)), expected-fields)
  if is-bookmap {
    let figures = query(<figure-number>).map(it => it.value)
    assert.eq(figures, ([1\-1], [1\-2], [2\-1]), message: repr(figures))
  }
}
