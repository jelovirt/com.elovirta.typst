// Checks the translated titles. An assertion that fails is a compilation error.
#import "base.typ": *

#let is-translated = sys.inputs.at("translated", default: "false") == "true"
#let texts = if is-translated {
  (contents: [Sisällys], brief-contents: [Lyhyesti], chapter-topics: [Aiheet:])
} else {
  (:)
}
#show: document-template.with(title: [Test], lang: "fi", texts: texts)
#show strong: it => [#metadata(it.body)<strong>#it]

#table-of-contents(brief-depth: 1)
= Chapter
#topics-in-chapter()
#topics-in-chapter(title: [Own title])
== Topic
#table-of-contents(brief-depth: 1, brief-title: [Own title])

#context {
  let titles = query(outline).map(it => it.title)
  let topics = query(<strong>).map(it => it.value)
  let expected = if is-translated {
    ([Lyhyesti], [Sisällys], none, none, [Own title], [Sisällys])
  } else {
    (none, auto, none, none, [Own title], auto)
  }
  assert.eq(titles, expected, message: repr(titles))
  assert.eq(topics, if is-translated { ([Aiheet:], [Own title]) } else { ([Own title],) }, message: repr(topics))
}
