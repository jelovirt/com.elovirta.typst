"""Generate resources/fonts/LineBreakArrow.ttf. Requires fontTools.

The font draws the hyphen as an arrow. Typst takes the hyphen at the end of a
broken line from the font of the text, and has no setting for the character.
"""

from pathlib import Path

from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

FAMILY = "Line Break Arrow"
WIDTH = 602  # Same as in DejaVu Sans Mono, in 1/1000 em


def glyph(*polygons):
    pen = TTGlyphPen(None)
    for first, *rest in polygons:
        pen.moveTo(first)
        for point in rest:
            pen.lineTo(point)
        pen.closePath()
    return pen.glyph()


arrow = glyph(
    [(470, 620), (530, 620), (530, 240), (470, 240)],
    [(200, 300), (530, 300), (530, 240), (200, 240)],
    [(60, 270), (220, 390), (220, 150)],
)

font = FontBuilder(1000, isTTF=True)
font.setupGlyphOrder([".notdef", "space", "arrow"])
font.setupCharacterMap({0x20: "space", 0x2D: "arrow"})
font.setupGlyf({".notdef": glyph(), "space": glyph(), "arrow": arrow})
font.setupHorizontalMetrics({".notdef": (WIDTH, 0), "space": (WIDTH, 0), "arrow": (WIDTH, 60)})
font.setupHorizontalHeader(ascent=800, descent=-200)
font.setupNameTable(
    dict(
        familyName=FAMILY,
        styleName="Regular",
        uniqueFontIdentifier="LineBreakArrow",
        fullName=FAMILY,
        psName="LineBreakArrow-Regular",
        version="Version 1.0",
    )
)
font.setupOS2(sTypoAscender=800, sTypoDescender=-200, usWinAscent=800, usWinDescent=200, sxHeight=500, sCapHeight=700)
font.setupPost(isFixedPitch=1)
font.font.recalcTimestamp = False
font.font["head"].created = font.font["head"].modified = 0
font.save(Path(__file__).parent.parent / "resources/fonts/LineBreakArrow.ttf")
