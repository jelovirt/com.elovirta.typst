# Mapping from PDF theme files to the Typst template

[PDF theme files](https://github.com/jelovirt/pdf-generator/wiki) configure the `com.elovirta.pdf` plug-in with keys that are mostly XSL-FO properties. This page shows which keys have an equivalent setting in the Typst template. This plug-in doesn't read theme files. The mapping is the basis for a converter, and a guide for converting a theme by hand.

The mapping covers the keys in the wiki, the theme schema, and the `default` theme of version `12f4ab6` (February 2025).

Status:

- **Yes**: the template has a setting with the same effect.
- **Partly**: the template has a setting, with the difference that is described.
- **No**: there is no setting yet. See [Not supported yet](#not-supported-yet).

## What a converter generates

A converter writes a template that has only the settings of the theme, and sets `typst.template` to it. The functions that apply the settings, such as those for headers and title numbers, are in `resources/base.typ`, which the plug-in copies next to the template. The generated file has the same structure as `resources/template.typ`, with the settings in the call of `configure`. An unknown setting is an error, but an unknown style is not.

## How styles work

A theme has a flat list of XSL-FO properties for each style. The template groups them by the Typst function that takes them:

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
styles: (
  h1: (
    text: (size: 22pt, fill: navy),
    block: (stroke: (bottom: 1pt + navy), inset: (bottom: 4pt), below: 12pt),
  ),
)
```

The names of the styles are the same as in a theme, unless this page says otherwise. A style adds to the default style in `base.typ`. To remove a default value, set it to the Typst default, such as `block: (fill: none)`.

Values can be any Typst expression, so these theme features need no support in the template:

| Theme | Typst |
|---|---|
| Variables, such as `$brand-primary-color` | `#let brand-primary-color = orange` |
| Expressions, such as `2 * $brand-toc-indent` | `2 * brand-toc-indent` |
| `extends` for a theme or a style | A converter must resolve it |
| Shorthand, such as `padding`, `border`, and nested keys | A converter must expand it |

## Properties

| XSL-FO property | Key in a style | Status and differences |
|---|---|---|
| `font-family` | `text.font` | Yes. Generic names, such as `serif` and `monospace`, need a font name. |
| `font-size` | `text.size` | Yes. In headings, `em` is relative to the default size of the level, so use `pt`. Convert a percentage to `em`. |
| `font-weight` | `text.weight` | Yes. `bolder` and `lighter` are a delta on `strong` in Typst. |
| `font-style` | `text.style` | Yes. `backslant` has no equivalent. |
| `font-stretch`, `letter-spacing`, `word-spacing` | `text.stretch`, `text.tracking`, `text.spacing` | Yes |
| `color` | `text.fill` | Yes. Typst has no names for some colors, such as `gold`. Use `rgb("#…")`. |
| `text-decoration` | `underline`, `strike`, `overline` | Yes |
| `text-transform` | `upper` | Partly. Only `uppercase`. |
| `baseline-shift` | `text.baseline` | Partly. `sub` and `super` are always raised or lowered by Typst. |
| `line-height` | `par.leading` | Partly. See [Line height](#line-height). |
| `text-align` | `align`, or `par.justify` for `justify` | Yes |
| `text-indent` | `par.first-line-indent` | Yes. Typst needs `(amount: …, all: true)` to indent the first paragraph too. |
| `space-before`, `space-after` | `block.above`, `block.below` | Yes. Both use the larger of two adjacent spaces. For `body`, use `par.spacing`. |
| `start-indent`, `end-indent` | `pad.left`, `pad.right`, and `body-indent` | Partly. See [Indentation](#indentation). |
| `padding-*` | `block.inset` | Yes |
| `border-*` | `block.stroke` | Partly. The styles are `solid`, `dotted`, and `dashed`. |
| `background-color` | `block.fill`, or `highlight` for text in a line | Yes |
| `background-image` | `page.background` of `cover`, or an image in `content` of a header | Partly. See [Images](#images). |
| `keep-together`, `keep-with-next` | `block.breakable`, `block.sticky` | Yes. `keep-with-previous` has no equivalent. |
| `break-before` | None, except `chapter-start` for chapters | Partly |
| `hyphenate` | `text.hyphenate` | Yes |
| `widows`, `orphans` | `text.costs` | Partly. Typst has a cost, not a number of lines. |

Other XSL-FO properties are not mapped.

### Indentation

This is the largest difference between the two.

- In XSL-FO, `start-indent` is the distance from the edge of the text area to the *content* of a block. Nested blocks inherit it, and a new value replaces it. Padding and borders are outside of the indentation, so a block with a background extends to the left of its text.
- In Typst, `pad` is the distance from the *containing block*, and nested values add up. `inset` moves the content, not the edge of the background.

To convert, calculate the distance from the containing block, and subtract the padding and the border:

```
pad.left = start-indent − start-indent of the parent − padding-start − border-start-width
```

| Theme | `pad.left` |
|---|---|
| `start-indent: 40pt`, where `body` has `25pt` | `15pt` |
| `start-indent: 6pt + from-parent(start-indent)` and `padding: 6pt` | `0pt`. The background is aligned with the text around it. |
| `start-indent: 60pt + from-parent(start-indent)` and `padding-start: 72pt` | `-12pt` |
| `start-indent: from-parent(start-indent)` and `padding: 6pt` | `-6pt` |

An absolute `start-indent`, without `from-parent`, puts the block at the same position also inside a list. Typst can't do this, because the template doesn't know the position of the list. A converter can use the indentation of `body` as the parent.

The indentation of `body` is a special case, because titles don't have it. Set `body-indent`. The template then makes the margin wider and moves titles back to the edge. This has no effect in two cases: if the page has columns, or if `mirror-margins` is `true` and the inside and outside margins differ. In the second case the margin would have to be on alternate sides, but the indentation is always on the left.

`end-indent` works the same way, with `pad.right`.

### Line height

`line-height` in XSL-FO is the distance between two baselines. `leading` in Typst is the space between the bottom of one line and the top of the next, measured by default from the baseline to the height of capital letters. To convert, subtract the height of the capital letters:

```
leading = line-height × font-size − cap height
```

For most fonts, the cap height is 0.65–0.75 em, so `line-height: 1.2` is a `leading` of about `0.5em`.

### Images

The plug-in copies only the template and `base.typ`, so a template can't refer to an image file. An SVG image can be in the template as text: `image(bytes("<svg …>"), format: "svg")`.

## Page

| Theme key | Template | Status and differences |
|---|---|---|
| `page.size` | `page-size` | Yes. Paper names differ, such as `us-letter` for `Letter`, `us-tabloid` for `Tabloid`, and `jis-b5` for `JIS B5`. |
| `page.width`, `page.height` | `page-size` | Yes |
| `page.orientation` | `page-landscape` | Yes |
| `page.top`, `bottom`, `inside`, `outside` | `page-margin` | Yes |
| `page.mirror-margins` | `mirror-margins` | Yes. The first page after the cover is then a right-hand page. |
| `body-column-count`, `index-column-count`, `column-gap` | `page-columns`, `index-columns`, `column-gap` | Partly. With more than one page column, the index has the same columns as the page. |
| `force-page-count` | `chapter-start` | Partly. The template sets the page on which chapters start: `odd` and `even` pages, or the next page. |
| `blank-pages` | None | No. Blank pages have a header and a footer. |
| `chapter-layout`, `part-layout`, `appendix-layout` | `chapter-contents` | Partly. One setting for all three. |

## Header and footer

The settings `header` and `footer` have the keys `odd` and `even`, like a theme. `even: auto` means the same as `odd`.

| Theme key | Key in the template | Status and differences |
|---|---|---|
| `content` | `content` | Yes. A function that gets the fields: `'{title} — {chapter}'` is `fields => [#fields.title — #fields.chapter]`. |
| `text-align` | `align` | Yes |
| Font and color properties | `text` | Yes |
| `border-*`, `padding-*`, `background-color` | `block` | Yes |
| `start-indent`, `end-indent` | `pad` in a style that has `block` | Partly. In a theme, the distance is from the edge of the page. In Typst, it is from the page margin, so subtract the margin. |
| `extent`, `display-align` | `header-distance`, `footer-distance` | Partly. Typst sets the distance from the text, not the height of the area. |
| `background-image` | An image in `content` | Partly. See [Images](#images). |

| Field | Template field | Status |
|---|---|---|
| `title` | `title` | Yes |
| `chapter`, `chapter-title`, `chapter-number` | The same | Yes. The number of a chapter has the label, such as "Chapter 1", in `chapter`. |
| The same for `part` and `appendix` | The same | Yes |
| `chapter-or-part-or-appendix` | The same | Yes |
| `folio`, `page-number`, `page-count`, `folio-with-total`, `year` | The same | Yes |
| DITA-OT variables, such as `{#copyright}` | None | No. Write the text in the template. |

In a map that has no chapters, the `chapter` fields are for the topics at the first level.

## Block styles

| Theme style | Template | Status and differences |
|---|---|---|
| `body` | `styles.body` | Yes, `text` and `par` only |
| `h1` – `h6`, `topic`, `topic-topic`, … | `styles.h1` – `h6` | Yes |
| `chapter`, `part`, `appendix` | The same | Yes. They add to the style of the level. The label is `chapter-label`. |
| `title-numbering` | `content` in the styles of titles and `toc-…` entries, or `title-numbering-depth` | Yes. For `chapter`, `content: it => [#it.label #it.title]` gives "Chapter 1 Title". For `h1` – `h6`, `content: it => [#it.number #it.title]` gives "1.2 Title". A title can have no number, for example in a preface, so check for `none`. |
| `chapter.numbering` | None | No. Chapter numbers continue through parts. |
| `cover` | `styles.cover` | Yes. The background of the page is `page: (fill: …)`. |
| `cover-title`, `cover-titlealt` | The same | Partly. `content` can change the title, but has no other fields. |
| `cover-image-metadata`, `cover-image-topic` | None | No |
| `toc` | `styles.toc` | Yes. Also for the titles of lists of figures and tables. |
| `toc-1` – `toc-6`, `toc-chapter`, `toc-part`, `toc-appendix` | The same | Yes |
| `toc.maximum-level` | `contents-depth` | Yes |
| `chapter-toc`, `part-toc`, `appendix-toc` | `chapter-contents-depth` | Partly. The entries have the styles of the main table of contents. |
| `shortdesc` | The same | Yes. An `abstract` has no style of its own. |
| `section-title` | The same | Yes |
| `section`, `example`, `example-title` | `section-title` for `example-title` | No for `section` and `example` |
| `note`, `note-<type>`, `note-label`, `note-<type>-label` | The same | Yes |
| `note-label` `content` | `content` in `note-label` | Yes. A function: `label => [#label:]`. |
| `note` `background-image` | None | No |
| `hazardstatement`, `hazardstatement-label`, `hazardstatement-<type>-label` | `note-<type>` | Partly. The same style as notes. |
| `codeblock` | The same | Yes |
| `codeblock.line-numbering` | `code-line-numbers` | Yes |
| `codeblock.show-whitespace` | None | No |
| `pre`, `screen`, `msgblock` | `styles.codeblock` | Partly. The same style as `codeblock`. |
| `fig`, `fig-caption` | The same | Yes |
| `table`, `table-caption` | The same | Yes. The lines are `table-stroke`. |
| `table-header` | The same | Partly. Text only. For the background, add a [Typst rule](../README.md#add-typst-rules). |
| `caption-position` | `figure-caption-position`, `table-caption-position` | Yes |
| `caption-number` | None | No. Numbers continue through the document. |
| `fig-caption` and `table-caption` `content` | `content` | Partly. The function gets the number and the title as one value. |
| `table-continued` | None | No. Header rows are repeated on each page. |
| `ul`, `ol` | The same, `list-markers`, `enum-formats` | Yes. `ul-1` – `ul-4` and `ol-1` – `ol-4` are items in the arrays. `ol-before-n` and `ol-after-n` are parts of the format, such as `"(1)"`. |
| `li`, `sl` | `styles.ul` for `sl` | No for `li` |
| `dl`, `dl-type` | The same, `definition-list-layout` | Yes. `html` is `"stacked"`, `table` is `"table"`, and `list` is `"inline"`. |
| `parml`, `plentry`, `pt`, `pd` | `styles.dl`, `dt`, `dd` | Partly. The same style as `dl`. |
| `lq` | The same | Yes |
| `index` | The same | Yes, for the title |
| `glossary` | None | Partly. The style of its heading level. |
| `task-labels` | None | Use the DITA-OT parameter `args.gen.task.lbl`. |
| `lines`, `figgroup`, `fn`, `image` | None | No |

## Inline styles

| Theme style | Template | Status and differences |
|---|---|---|
| `b`, `i`, `u`, `sub`, `sup`, `line-through`, `overline`, `tt` | The same | Yes. `b` also applies to titles that are not headings, such as "Related information". |
| `uicontrol`, `wintitle`, `shortcut` | The same | Yes |
| `menucascade.separator-content` | `menu-separator-content` | Yes |
| `menucascade` | None | No. Use `uicontrol`. |
| `cmdname`, `varname`, `filepath`, `userinput`, `systemoutput`, `msgph`, `msgnum` | The same | Yes |
| `codeph`, `option`, `parmname`, `apiname` | The same | Yes |
| `kwd`, `var`, `oper`, `delim`, `sep`, `repsep`, `synph` | The same | Yes |
| `syntaxdiagram`, `synblk`, `fragment`, `fragref`, `groupseq`, `groupchoice`, `groupcomp`, `synnote`, `synnoteref` | None | No |
| `markupname`, `xmlelement`, `xmlatt`, `xmlnsname`, `xmlpi`, `textentity`, `parameterentity`, `numcharref` | The same | Yes |
| `term`, `cite` | The same | Yes |
| `keyword`, `ph`, `q` | None | No |
| `link` | The same | Yes. The text style also applies to numbers of figures and tables in links. |
| `link-external` | The same | Yes. It adds to `link`. |
| `link.link-page-number` | `page-references` | Yes |
| `link.link-url` | `link-urls` | Yes |
| `link.content` | None | No |
| `tm`, `symbol-scope` | None | No. The symbol is always written. |

The font of code is the setting `code-font`. To change the font of one element, set `text.font` in its style.

An element that is not in `styles` has no style of its own. For example, to make command names bold, add `cmdname: (text: (weight: "bold"))`.

## Not supported yet

These need changes to the stylesheets, because the Typst markup doesn't have the information:

1. Styles for `section`, `example`, `pre`, `screen`, `parml`, `keyword`, `tm`, hazard statements, and syntax diagram groups.
2. Cover images, and other metadata on the cover.
3. DITA-OT variables in headers, footers, and other content.

These need changes to `base.typ` only:

1. Figure and table numbers by chapter. The number in a cross-reference must come from the chapter of the target.
2. Separate styles for the list of topics in a chapter.
3. Blank pages without a header and a footer.
4. "Table continued" text.
5. Visible white space in code blocks.
6. The background of table header rows as a style.

This needs a change to `build.xml`:

1. Images that a template uses, for notes, headers, and the cover.
