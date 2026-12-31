# Mapping from PDF theme files to Typst

[PDF theme files](https://github.com/jelovirt/pdf-generator/wiki) configure the `com.elovirta.pdf` plug-in with keys that are mostly XSL-FO properties. This page shows the Typst rules that have the same effect, for converting a theme by hand or with a tool. The `com.elovirta.pdf` plug-in converts a theme during the build when you set the `theme` parameter.

Templates follow Typst conventions, not the structure of theme files. A theme key can therefore become a `set` rule, a `show` rule, a parameter, or a function. The mapping covers the wiki, the theme schema, and the `default` theme of version `12f4ab6` (February 2025).

A tool that converts themes writes a template that has the same structure as `resources/template.typ`, and sets `typst.template` to it:

| Theme | Template |
|---|---|
| Variables and expressions, such as `2 * $brand-toc-indent` | `#let brand-toc-indent = 1em`, `2 * brand-toc-indent` |
| `page`, `header`, `footer`, `style` | Rules in the `theme` function |
| `title-numbering`, `content`, and layout keys | Parameters of `document-template`, and functions |
| `extends`, and shorthand such as `padding` and `border` | None. The tool must resolve them. |

For example:

```yaml
style:
  h1:
    font-size: 22pt
    color: navy
    border-after: solid 1pt navy
    padding-after: 4pt
    space-after: 12pt
```

```typst
show heading.where(level: 1): set text(size: 22pt, fill: navy)
show heading.where(level: 1): set block(stroke: (bottom: 1pt + navy), inset: (bottom: 4pt), below: 12pt)
```

## Properties

| XSL-FO property | Typst | Differences |
|---|---|---|
| `font-family` | `text.font` | Generic names, such as `serif`, need a font name. |
| `font-size` | `text.size` | In headings, `em` is relative to the default size of the level, so use `pt`. |
| `font-weight`, `font-style`, `font-stretch` | `text.weight`, `text.style`, `text.stretch` | |
| `letter-spacing`, `word-spacing` | `text.tracking`, `text.spacing` | |
| `color` | `text.fill` | Typst has no names for some colors, such as `gold`. Use `rgb("#…")`. |
| `text-decoration` | `underline`, `strike`, `overline` | Functions, for example `show link: it => underline(it)` |
| `text-transform` | `upper`, `lower`, `smallcaps` | Functions |
| `baseline-shift` | `text.baseline`, `sub`, `super` | |
| `line-height` | `par.leading` | See [Line height](#line-height). |
| `text-align` | `align`, or `par.justify` for `justify` | |
| `text-indent` | `par.first-line-indent` | To indent the first paragraph too, use `(amount: …, all: true)`. |
| `space-before`, `space-after` | `block.above`, `block.below` | Both use the larger of two adjacent spaces. For `body`, use `par.spacing`. |
| `start-indent`, `end-indent` | `pad`, or page margins | See [Indentation](#indentation). |
| `padding-*`, `border-*` | `block.inset`, `block.stroke` | The line styles are `solid`, `dotted`, and `dashed`. |
| `background-color` | `block.fill`, or `highlight` for text in a line | |
| `background-image` | `page.background` | See [Images](#images). |
| `keep-together`, `keep-with-next` | `block.breakable`, `block.sticky` | `keep-with-previous` has no equivalent. |
| `break-before` | `pagebreak` | Not in a rule for headings that are in other content |
| `hyphenate` | `text.hyphenate` | |
| `widows`, `orphans` | `text.costs` | A cost, not a number of lines |

A `set block` rule for an element also applies to blocks inside the element. If an element can contain other blocks, such as a figure, wrap it instead: `show figure: it => block(stroke: 0.5pt, inset: 6pt, it)`.

### Indentation

- In XSL-FO, `start-indent` is the distance from the edge of the text area to the *content* of a block. Nested blocks inherit it, and a new value replaces it. Padding and borders are outside of the indentation.
- In Typst, `pad` is the distance from the *containing block*, and nested values add up. `inset` moves the content, not the edge of the background.

To convert, calculate the distance from the containing block, and subtract the padding and the border:

```
pad.left = start-indent − start-indent of the parent − padding-start − border-start-width
```

| Theme | `pad.left` |
|---|---|
| `start-indent: 40pt`, where `body` has `25pt` | `15pt` |
| `start-indent: 6pt + from-parent(start-indent)` and `padding: 6pt` | `0pt`. The background is aligned with the text around it. |
| `start-indent: from-parent(start-indent)` and `padding: 6pt` | `-6pt` |

An absolute `start-indent` puts a block at the same position also inside a list. Typst has no equivalent.

The indentation of `body` is a special case, because titles don't have it. In Typst, make the left page margin wider and move the headings back. See [`outdented-headings.typ`](examples/outdented-headings.typ).

### Line height

`line-height` in XSL-FO is the distance between two baselines. `leading` in Typst is the space between two lines, by default from the baseline to the height of capital letters:

```
leading = line-height × font-size − cap height
```

For most fonts, the cap height is 0.65–0.75 em, so `line-height: 1.2` is a `leading` of about `0.5em`.

### Images

The plug-in copies only the template and `base.typ`, so a template can't refer to other image files, unless the tool that generates the template also copies them to the project directory. An SVG image can be in the template as text: `image(bytes("<svg …>"), format: "svg")`.

## Page, header, and footer

| Theme key | Typst |
|---|---|
| `page.size` | `set page(paper: "a4")`. The names of other sizes differ, such as `us-letter`, `us-tabloid`, and `jis-b5`. |
| `page.width`, `height`, `orientation` | `set page(width: …, height: …, flipped: true)` |
| `page.top`, `bottom`, `inside`, `outside` | `set page(margin: (top: …, left: …, …))` |
| `page.mirror-margins` | `set page(margin: (inside: …, outside: …))`, and the parameter `chapter-start: "odd"`, so that the first page after the cover is a right-hand page |
| `body-column-count`, `column-gap` | `set page(columns: 2)`, `set columns(gutter: …)` |
| `index-column-count` | `index-list.with(columns: 2)`. If the page has columns, use `1`. |
| `force-page-count`, `blank-pages` | Parameters `chapter-start` and `separate-pages`. Pages that they add are blank. Text on blank pages is not supported. |
| `header`, `footer` | `set page(header: context …, footer: context …)` |
| `header.odd`, `header.even` | `if calc.odd(here().page()) { … } else { … }` |
| `content` with fields | `running-fields()`. The names are the same as in a theme. Variables such as `{#copyright}` are not supported. |
| `extent`, `display-align` | `header-ascent`, `footer-descent` |
| `chapter-layout`, `part-layout`, `appendix-layout` | Function `chapter-introduction`, which gets `kind`. For `MINITOC`: `body + topics-in-chapter()` |

## Block styles

| Theme style | Typst |
|---|---|
| `body` | `set text(…)`, `set par(…)` |
| `h1` – `h6`, `topic`, `topic-topic`, … | `show heading.where(level: 1): set …`. If the map has chapters in parts, the level isn't the depth in the chapter. Use `topic-fields(it).depth` in a function. |
| `chapter`, `part`, `appendix` | Parameter `chapter-title`, a function that gets `kind` |
| `title-numbering` of `h1` – `h6` | `set heading(numbering: topic-number)`. For some levels only: `show heading.where(level: 2): set heading(numbering: topic-number)` |
| `title-numbering` of `chapter`, `part`, `appendix` | `chapter-title: it => [#it.label #it.title]` for "Chapter 1 Title", `chapter-title: it => it.title` for none. The same for `chapter-prefix`. |
| `chapter.numbering` | Not supported. Chapter numbers continue through parts. |
| `cover`, `cover-title`, `cover-titlealt` | Parameter `title-page`. For the title only: `show title: set …` |
| `cover-image-metadata`, `cover-image-topic` | Not supported |
| `toc` | `show outline: …`. For the title, see [Style DITA elements](../README.md#style-dita-elements). |
| `toc-1` – `toc-6`, `toc-chapter`, `toc-part`, `toc-appendix` | `show outline.entry: it => { … }` with `topic-fields(it.element)`. See [Style DITA elements](../README.md#style-dita-elements). |
| `toc.maximum-level` | `set outline(depth: 3)` |
| `chapter-toc`, `part-toc`, `appendix-toc` | `topics-in-chapter(depth: 2)` in the function `chapter-introduction` |
| `shortdesc` | `show <dita:shortdesc>: set …` |
| `section-title`, `example-title` | `show <dita:section-title>: set …`, `show <dita:example-title>: set …` |
| `section`, `example` | Not supported |
| `note`, `note-label` | `show <dita:note>: set …`, `show <dita:note-label>: set …` |
| `note-<type>` | `note.with(color: type => …, fill: type => …, stroke: type => …)` |
| `hazardstatement` | Function `hazard-statement`. For the parts: `show <dita:typeofhazard>: set …` |
| `codeblock`, `pre`, `screen`, `msgblock` | `show <dita:codeblock>: set …`, and so on. For all of them: `show raw.where(block: true): set …` |
| `codeblock.line-numbering` | Only for code blocks that have it in the source |
| `codeblock.show-whitespace` | Not supported |
| `fig`, `table` | `show figure.where(kind: image): …`, `show figure.where(kind: table): …`, `set table(…)`, `dita-table.with(border: …)` |
| `fig-caption`, `table-caption` | `show figure.caption: set …` |
| `caption-position` | `show figure.where(kind: table): set figure.caption(position: bottom)` |
| `caption-number: chapter` | `set figure(numbering: chapter-figure-number)`, and the parameter `restart-figures` |
| `caption-number: none` | `show figure.caption: it => it.body`. Don't set `numbering` to `none`, because references to figures need the number. |
| `table-header` | `show <dita:table-header>: set text(…)`, `dita-table.with(header-fill: …)` |
| `table-continued` | Not supported. Header rows are repeated on each page. |
| `ul`, `ul-1` – `ul-4` | `set list(marker: ([•], [–]))` |
| `ol`, `ol-1` – `ol-4`, `ol-before-n`, `ol-after-n` | `set enum(numbering: "1.a)")` |
| `dl`, `parml` | `show <dita:dl>: it => { show terms: …; it }`, and the same for `parml` |
| `dl-type: html` | `show terms: it => for item in it.children { … }` |
| `lq` | `show quote.where(block: true): …` |
| `index`, `glossary` | `show <dita:index-title>: set …`. Glossary: rules for headings. |

## Inline styles

| Theme style | Typst |
|---|---|
| `b`, `i`, `sub`, `sup` | `show strong: …`, `show emph: …`, `show sub: …`, `show super: …` |
| `u`, `line-through`, `overline`, `tt` | `show <dita:u>: …`, and so on |
| Programming, software, UI, markup, and XML mention domains, `term`, `cite` | `show <dita:NAME>: …` |
| Syntax diagram groups and `synblk`, `fragment`, `synnote` | Not supported |
| `keyword`, `ph`, `q`, `tm` | Not supported |
| `menucascade.separator-content` | `#let menu-separator() = [ → ]` |
| `link` | `show link: set …`, and `show ref: set …` for numbers of figures and tables |
| `link-external` | `show link: it => if type(it.dest) == str { … } else { it }` |
| `link.link-page-number: false` | `#let page-reference(..args) = none` |
| `link.link-url: true` | `show link: it => if type(it.dest) == str [#it (#it.dest)] else { it }` |
