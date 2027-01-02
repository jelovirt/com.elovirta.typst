// Checks the translated titles. An assertion that fails is a compilation error.
#import "base.typ": *

#let is-translated = sys.inputs.at("translated", default: "false") == "true"
#let texts = if is-translated {
  (
    contents: [Sisällys],
    brief-contents: [Lyhyesti],
    chapter-topics: [Aiheet:],
    menu-separator: " > ",
    note-separator: " : ",
    figure: (supplement: "", separator: ". kuva: ", suffix: ". kuva"),
    table: (supplement: "Taulukko", separator: ". ", suffix: ""),
  )
} else {
  (:)
}
#show: document-template.with(title: [Test], lang: "fi", texts: texts)
#show figure.caption: it => [#metadata((it.supplement, it.separator))<caption>#it]
#show strong: it => [#metadata(it.body)<strong>#it]

#table-of-contents(brief-depth: 1)
= Chapter
#topics-in-chapter()
#topics-in-chapter(title: [Own title])
#figure(kind: image, caption: [Title])[A] <figure>
#figure(kind: table, caption: [Title])[A] <table>
@figure and @table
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
  if is-translated {
    let captions = query(<caption>).map(it => it.value.map(part => part.at("text", default: "")))
    assert.eq(captions, (("", ". kuva: "), ("Taulukko", ". ")), message: repr(captions))
  }
}
