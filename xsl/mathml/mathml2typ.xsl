<?xml version="1.0" encoding="utf-8"?>
<!--
  Converts presentation MathML to Typst math markup, see https://typst.app/docs/reference/math/.

  Call mml:to-typst with an m:math element. The result has no dollar signs and no surrounding whitespace, so the caller
  chooses between an inline and a block equation. This stylesheet has no dependencies on DITA or DITA-OT. Every
  construct becomes a function call or an escaped character, because Typst reads many character sequences in math as syntax.

  Paths have no prefix, because MathML is the default namespace. Only the wildcard m:* needs one.
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:m="http://www.w3.org/1998/Math/MathML"
                xmlns:mml="com.elovirta.typst.mathml"
                exclude-result-prefixes="xs m mml"
                xpath-default-namespace="http://www.w3.org/1998/Math/MathML"
                version="3.0">

  <xsl:mode name="mml:typst" on-no-match="deep-skip"/>

  <!-- Invisible function application, times, separator, and plus -->
  <xsl:variable name="mml:invisible" select="'&#x2061;&#x2062;&#x2063;&#x2064;'" as="xs:string"/>

  <!-- The full name, because a template can have its own function with the name display -->
  <xsl:variable name="mml:display" select="'std.math.display'" as="xs:string"/>

  <!-- Line break. The empty string keeps the backslash from escaping what follows it. -->
  <xsl:variable name="mml:newline" select="'\ &quot;&quot;'" as="xs:string"/>

  <xsl:variable name="mml:openers" as="xs:string+" select="'(', '[', '{', '⟨', '〈', '⌊', '⌈', '⟦', '⟪', '⎰'"/>
  <xsl:variable name="mml:closers" as="xs:string+" select="')', ']', '}', '⟩', '〉', '⌋', '⌉', '⟧', '⟫', '⎱'"/>
  <!-- Fences that are the same at both ends -->
  <xsl:variable name="mml:bars" as="xs:string+" select="'|', '∣', '‖', '∥'"/>

  <xsl:variable name="mml:functions" as="xs:string+"
                select="'arccos', 'arcsin', 'arctan', 'arg', 'cos', 'cosh', 'cot', 'coth', 'csc', 'csch', 'ctg', 'deg',
                        'det', 'dim', 'exp', 'gcd', 'lcm', 'hom', 'id', 'im', 'inf', 'ker', 'lg', 'lim', 'liminf',
                        'limsup', 'ln', 'log', 'max', 'min', 'mod', 'Pr', 'sec', 'sech', 'sin', 'sinc', 'sinh', 'sup',
                        'tan', 'tanh', 'tg', 'tr'"/>

  <!-- Arrows that stretch to the width of their labels -->
  <xsl:variable name="mml:arrows" as="xs:string+"
                select="'←', '→', '↔', '⇐', '⇒', '⇔', '⟵', '⟶', '⟷', '⟸', '⟹', '⟺', '↦', '⟼', '↩', '↪', '↞', '↠',
                        '↼', '↽', '⇀', '⇁', '⇋', '⇌'"/>

  <!-- Number of rows in a table that may not fit on a page. A Typst matrix does not break across pages. -->
  <xsl:variable name="mml:tall-table-rows" select="30" as="xs:integer"/>

  <xsl:variable name="mml:integrals" as="xs:string+" select="'∫', '∬', '∭', '∮', '∯', '∰'"/>

  <!-- Operators whose limits become scripts in inline math -->
  <xsl:variable name="mml:movable-limits" as="xs:string+"
                select="'∑', '∏', '∐', '⋃', '⋂', '⋁', '⋀', '⨁', '⨂', '⨀', '⨄', '⨆',
                        'lim', 'liminf', 'limsup', 'max', 'min', 'sup', 'inf', 'det', 'gcd', 'Pr'"/>

  <xsl:variable name="mml:over-accents" as="map(xs:string, xs:string)"
                select="map {
                          '^': 'hat', 'ˆ': 'hat', '&#x302;': 'hat',
                          '~': 'tilde', '˜': 'tilde', '∼': 'tilde', '&#x303;': 'tilde',
                          '¯': 'overline', '‾': 'overline', '―': 'overline', '_': 'overline', '−': 'overline',
                          '-': 'overline', '&#x304;': 'overline', '&#x305;': 'overline',
                          '→': 'arrow', '⟶': 'arrow', '&#x20D7;': 'arrow',
                          '˙': 'dot', '.': 'dot', '&#x307;': 'dot',
                          '¨': 'dot.double', '..': 'dot.double', '&#x308;': 'dot.double',
                          'ˇ': 'caron', '˘': 'breve', '´': 'acute', '`': 'grave', '˚': 'circle', '°': 'circle',
                          '⏞': 'overbrace', '︷': 'overbrace', '⏜': 'overparen', '⎴': 'overbracket'
                        }"/>

  <xsl:variable name="mml:under-accents" as="map(xs:string, xs:string)"
                select="map {
                          '¯': 'underline', '‾': 'underline', '―': 'underline', '_': 'underline', '−': 'underline',
                          '-': 'underline', '&#x332;': 'underline',
                          '⏟': 'underbrace', '︸': 'underbrace', '⏝': 'underparen', '⎵': 'underbracket'
                        }"/>

  <!-- Convert an equation. Elements that are not supported keep their content. -->
  <xsl:function name="mml:to-typst" as="xs:string">
    <xsl:param name="math" as="element(math)"/>
    <xsl:sequence select="mml:argument($math)"/>
  </xsl:function>

  <!-- Get the names of elements in an equation that are not supported, so that the caller can report them -->
  <xsl:function name="mml:unsupported-elements" as="xs:string*">
    <xsl:param name="math" as="element(math)"/>
    <xsl:sequence select="distinct-values($math//*[not(ancestor-or-self::annotation-xml or ancestor-or-self::annotation)]
                                                  [not(mml:is-supported(.))]/local-name())"/>
  </xsl:function>

  <!-- Test if an element is a presentation element that the conversion supports -->
  <xsl:function name="mml:is-supported" as="xs:boolean">
    <xsl:param name="element" as="element()"/>
    <xsl:sequence select="exists($element/(self::math | self::mrow | self::mi | self::mn | self::mo | self::mtext |
                                           self::mspace | self::ms | self::mfrac | self::msqrt | self::mroot |
                                           self::msub | self::msup | self::msubsup | self::munder | self::mover |
                                           self::munderover | self::mmultiscripts | self::mprescripts | self::none |
                                           self::mtable | self::mtr | self::mlabeledtr | self::mtd | self::mfenced |
                                           self::menclose | self::mphantom | self::mstyle | self::merror |
                                           self::mpadded | self::maction | self::semantics | self::annotation |
                                           self::annotation-xml | self::maligngroup | self::malignmark))"/>
  </xsl:function>

  <xsl:function name="mml:node" as="xs:string">
    <xsl:param name="node" as="node()"/>
    <xsl:variable name="result" as="xs:string*">
      <xsl:apply-templates select="$node" mode="mml:typst"/>
    </xsl:variable>
    <xsl:sequence select="string-join($result)"/>
  </xsl:function>

  <!-- Convert an operand, which is an empty string literal if it has no content -->
  <xsl:function name="mml:argument" as="xs:string">
    <xsl:param name="node" as="node()?"/>
    <xsl:variable name="result" select="if (exists($node)) then mml:node($node) else ''" as="xs:string"/>
    <xsl:sequence select="if ($result) then $result else '&quot;&quot;'"/>
  </xsl:function>

  <xsl:function name="mml:items" as="node()*">
    <xsl:param name="element" as="element()"/>
    <xsl:sequence select="$element/(* | text()[normalize-space()])"/>
  </xsl:function>

  <xsl:function name="mml:call" as="xs:string">
    <xsl:param name="name" as="xs:string"/>
    <xsl:param name="arguments" as="xs:string*"/>
    <xsl:sequence select="$name || '(' || string-join($arguments, ', ') || ')'"/>
  </xsl:function>

  <!-- Containers -->

  <xsl:template match="math | mrow | mtd | merror | mpadded" mode="mml:typst" as="xs:string">
    <xsl:sequence select="mml:row(mml:items(.))"/>
  </xsl:template>

  <!-- Typst ignores line breaks in a matrix cell, so the lines are rows of a nested matrix -->
  <xsl:template match="mtd[(. | mrow)/mspace[@linebreak = 'newline']]" mode="mml:typst" as="xs:string">
    <xsl:variable name="lines" as="xs:string*">
      <xsl:for-each-group select="mml:items(.) ! (if (self::mrow) then mml:items(.) else .)"
                          group-ending-with="mspace[@linebreak = 'newline']">
        <xsl:sequence select="mml:argument-row(current-group()[not(self::mspace[@linebreak = 'newline'])])"/>
      </xsl:for-each-group>
    </xsl:variable>
    <xsl:sequence select="mml:call($mml:display, 'mat(delim: #none, align: #left, ' || string-join($lines, '; ') || ')')"/>
  </xsl:template>

  <xsl:template match="m:*" mode="mml:typst" priority="-1" as="xs:string">
    <xsl:sequence select="if (*) then mml:row(mml:items(.)) else mml:token(mml:content(.), .)"/>
  </xsl:template>

  <!-- The name of an unknown empty element, such as an operator in content MathML, is the only sign of what is missing -->
  <xsl:template match="m:*[empty(node())]
                          [not(mml:is-supported(.))]
                          [not(self::mstack or self::mlongdiv or self::msgroup or self::msrow or self::mscarries or
                               self::mscarry or self::msline or self::mglyph)]"
                mode="mml:typst" as="xs:string">
    <xsl:sequence select="mml:string(local-name())"/>
  </xsl:template>

  <xsl:template match="text()" mode="mml:typst" as="xs:string">
    <xsl:sequence select="mml:token(mml:content(.), .)"/>
  </xsl:template>

  <xsl:template match="mstyle" mode="mml:typst" as="xs:string">
    <xsl:variable name="content" select="mml:row(mml:items(.))" as="xs:string"/>
    <xsl:sequence select="if (@displaystyle = 'true' and $content) then mml:call($mml:display, $content)
                          else if (@displaystyle = 'false' and $content) then mml:call('inline', $content)
                          else $content"/>
  </xsl:template>

  <xsl:template match="mphantom" mode="mml:typst" as="xs:string">
    <xsl:sequence select="mml:call('std.hide', mml:argument-row(mml:items(.)))"/>
  </xsl:template>

  <xsl:function name="mml:argument-row" as="xs:string">
    <xsl:param name="nodes" as="node()*"/>
    <xsl:variable name="result" select="mml:row($nodes)" as="xs:string"/>
    <xsl:sequence select="if ($result) then $result else '&quot;&quot;'"/>
  </xsl:function>

  <xsl:template match="maction" mode="mml:typst" as="xs:string">
    <xsl:variable name="selection" select="if (@selection castable as xs:integer) then xs:integer(@selection) else 1"
                  as="xs:integer"/>
    <xsl:sequence select="string-join((*[$selection], *[1])[1] ! mml:node(.))"/>
  </xsl:template>

  <xsl:template match="semantics" mode="mml:typst" as="xs:string">
    <xsl:variable name="presentation" as="element()?"
                  select="(*[1][mml:is-supported(.)],
                           annotation-xml[@encoding = ('MathML-Presentation', 'application/mathml-presentation+xml')]/*,
                           *[1])[1]"/>
    <xsl:sequence select="string-join($presentation ! mml:node(.))"/>
  </xsl:template>

  <xsl:template match="annotation | annotation-xml | maligngroup | malignmark | mprescripts | none"
                mode="mml:typst"/>

  <!-- Rows and fences -->

  <!-- Get the text of an operator, or an empty sequence if the node is not an operator -->
  <xsl:function name="mml:operator" as="xs:string?">
    <xsl:param name="node" as="node()?"/>
    <xsl:sequence select="$node[self::mo] ! mml:content(.)"/>
  </xsl:function>

  <!-- Get the text of an operator that can close a fence, which can have scripts, as in (x)² -->
  <xsl:function name="mml:closing-operator" as="xs:string?">
    <xsl:param name="node" as="node()?"/>
    <xsl:sequence select="if ($node[self::msub or self::msup or self::msubsup])
                          then mml:operator(mml:core($node/*[1]))[. = ($mml:closers, $mml:bars)]
                          else mml:operator($node)"/>
  </xsl:function>

  <!-- Get the position of the fence that closes the fence at $start, or an empty sequence if there is none -->
  <xsl:function name="mml:closing" as="xs:integer?">
    <xsl:param name="nodes" as="node()*"/>
    <xsl:param name="start" as="xs:integer"/>
    <xsl:variable name="open" select="mml:operator($nodes[$start])" as="xs:string"/>
    <xsl:iterate select="$start + 1 to count($nodes)">
      <xsl:param name="depth" select="0" as="xs:integer"/>
      <xsl:variable name="operator" select="mml:closing-operator($nodes[current()])" as="xs:string?"/>
      <xsl:choose>
        <xsl:when test="$depth eq 0 and
                        (if ($open = $mml:bars) then $operator = $open else $operator = $mml:closers)">
          <xsl:sequence select="."/>
          <xsl:break/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:next-iteration>
            <xsl:with-param name="depth" select="if ($operator = $mml:openers) then $depth + 1
                                                 else if ($operator = $mml:closers) then $depth - 1
                                                 else $depth"/>
          </xsl:next-iteration>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:iterate>
  </xsl:function>

  <!-- Convert adjacent nodes, pairing the fences among them -->
  <xsl:function name="mml:row" as="xs:string">
    <xsl:param name="nodes" as="node()*"/>
    <xsl:variable name="operators" as="xs:string*"
                  select="for $node in $nodes return (mml:operator($node), '')[1]"/>
    <xsl:variable name="closing-operators" as="xs:string*"
                  select="for $node in $nodes return (mml:closing-operator($node), '')[1]"/>
    <!-- A single bar, as in a conditional probability, is not a fence -->
    <xsl:variable name="start" as="xs:integer?"
                  select="(for $i in 1 to count($nodes)
                           return $i[$operators[$i] = $mml:openers or
                                     ($operators[$i] = $mml:bars and
                                      count($closing-operators[. = $operators[$i]]) mod 2 = 0)])[1]"/>
    <xsl:variable name="end" select="$start ! mml:closing($nodes, .)" as="xs:integer?"/>
    <xsl:variable name="parts" as="xs:string*">
      <xsl:choose>
        <xsl:when test="empty($start)">
          <xsl:sequence select="$nodes ! mml:node(.)"/>
        </xsl:when>
        <xsl:when test="exists($end)">
          <xsl:variable name="closing-node" select="$nodes[$end]" as="element()"/>
          <xsl:variable name="fence" select="$closing-node/(if (self::mo) then . else mml:core(*[1]))" as="element()"/>
          <xsl:variable name="fenced" as="xs:string"
                        select="mml:fenced($operators[$start], subsequence($nodes, $start + 1, $end - $start - 1),
                                           $closing-operators[$end], not(($nodes[$start], $fence)/@stretchy = 'false'))"/>
          <xsl:sequence select="$nodes[position() lt $start] ! mml:node(.),
                                if ($closing-node/self::mo) then $fenced else mml:scripts($closing-node, $fenced),
                                mml:row($nodes[position() gt $end])"/>
        </xsl:when>
        <xsl:when test="$operators[$start] = '{' and exists(mml:table($nodes[$start + 1]))">
          <xsl:sequence select="$nodes[position() lt $start] ! mml:node(.),
                                mml:cases(mml:table($nodes[$start + 1]), false()),
                                mml:row($nodes[position() gt $start + 1])"/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:sequence select="$nodes[position() le $start] ! mml:node(.),
                                mml:row($nodes[position() gt $start])"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:sequence select="string-join($parts[.], ' ')"/>
  </xsl:function>

  <!-- Get the table that is the only content of a node -->
  <xsl:function name="mml:table" as="element(mtable)?">
    <xsl:param name="node" as="node()?"/>
    <xsl:sequence select="if ($node/self::mtable) then $node
                          else if ($node[self::mrow or self::mstyle or self::mpadded][count(*) eq 1])
                          then mml:table($node/*)
                          else ()"/>
  </xsl:function>

  <!--
    Write content between fences. Typst scales matching parentheses, brackets, and braces, and lr() scales
    other pairs. A single fence is written as it is.
  -->
  <xsl:function name="mml:fenced" as="xs:string">
    <xsl:param name="open" as="xs:string"/>
    <xsl:param name="nodes" as="node()*"/>
    <xsl:param name="close" as="xs:string"/>
    <xsl:param name="stretchy" as="xs:boolean"/>
    <xsl:param name="content" as="xs:string"/>
    <xsl:variable name="table" select="if (count($nodes) eq 1) then mml:table($nodes) else ()"
                  as="element(mtable)?"/>
    <xsl:variable name="delimiter" as="xs:string?"
                  select="if ($open = '(' and $close = ')') then '('
                          else if ($open = '[' and $close = ']') then '['
                          else if ($open = '{' and $close = '}') then '{'
                          else if ($open = ('|', '∣') and $close = $open) then '|'
                          else if ($open = ('‖', '∥') and $close = $open) then '‖'
                          else ()"/>
    <!-- The parallel and divides signs are spaced like relations, but bars are fences -->
    <xsl:variable name="pair" as="xs:string*"
                  select="mml:symbols(translate($open, '∥∣', '‖|')), $content[.], mml:symbols(translate($close, '∥∣', '‖|'))"/>
    <xsl:sequence
        select="if (exists($table) and exists($delimiter)) then mml:matrix($table, $delimiter)
                else if (exists($table) and $open = '{' and $close = '') then mml:cases($table, false())
                else if (exists($table) and $open = '' and $close = '}') then mml:cases($table, true())
                else if ($open = '(' and $close = ')' and count($nodes) eq 1 and exists(mml:zero-fraction($nodes)))
                then mml:call('binom', mml:zero-fraction($nodes)/* ! mml:argument(.))
                else if (not($stretchy) or $open = '' or $close = '')
                then string-join($pair[.], ' ')
                else if ($delimiter = ('(', '[', '{') and $content)
                then $open || $content || $close
                else mml:call('lr', string-join($pair, ' '))"/>
  </xsl:function>

  <xsl:function name="mml:fenced" as="xs:string">
    <xsl:param name="open" as="xs:string"/>
    <xsl:param name="nodes" as="node()*"/>
    <xsl:param name="close" as="xs:string"/>
    <xsl:param name="stretchy" as="xs:boolean"/>
    <xsl:sequence select="mml:fenced($open, $nodes, $close, $stretchy, mml:row($nodes))"/>
  </xsl:function>

  <xsl:template match="mfenced" mode="mml:typst" as="xs:string">
    <xsl:variable name="separators" as="xs:string*"
                  select="string-to-codepoints(replace((@separators, ',')[1], '\s', '')) ! codepoints-to-string(.)"/>
    <xsl:variable name="children" select="mml:items(.)" as="node()*"/>
    <xsl:variable name="content" as="xs:string*">
      <xsl:for-each select="$children">
        <xsl:variable name="i" select="position()" as="xs:integer"/>
        <xsl:if test="$i gt 1 and exists($separators)">
          <xsl:sequence select="mml:symbols($separators[min(($i - 1, count($separators)))])"/>
        </xsl:if>
        <xsl:sequence select="mml:node(.)"/>
      </xsl:for-each>
    </xsl:variable>
    <xsl:sequence select="mml:fenced((@open, '(')[1] => normalize-space(), $children,
                                     (@close, ')')[1] => normalize-space(), true(), string-join($content[.], ' '))"/>
  </xsl:template>

  <!-- Tokens -->

  <!-- Get the text of a token. An image of a character is replaced with its alternative text. -->
  <xsl:function name="mml:content" as="xs:string">
    <xsl:param name="node" as="node()"/>
    <xsl:variable name="text" select="string-join($node/(descendant-or-self::text() | descendant-or-self::mglyph/@alt))"
                  as="xs:string"/>
    <xsl:sequence select="normalize-space(translate($text, $mml:invisible, ''))"/>
  </xsl:function>

  <xsl:function name="mml:string" as="xs:string">
    <xsl:param name="text" as="xs:string"/>
    <xsl:sequence select="'&quot;' || replace($text, '[\\&quot;]', '\\$0') || '&quot;'"/>
  </xsl:function>

  <!-- Write characters as symbols, escaping those that have a meaning in Typst math -->
  <xsl:function name="mml:symbols" as="xs:string">
    <xsl:param name="text" as="xs:string"/>
    <xsl:variable name="characters" as="xs:string*">
      <xsl:for-each select="string-to-codepoints($text)">
        <xsl:variable name="c" select="codepoints-to-string(.)" as="xs:string"/>
        <xsl:choose>
          <xsl:when test="$c = '-'">−</xsl:when>
          <xsl:when test="$c = '*'">∗</xsl:when>
          <xsl:when test="$c = ''''">′</xsl:when>
          <xsl:when test="$c = ' '">
            <xsl:sequence select="' '"/>
          </xsl:when>
          <!-- Typst ignores a no-break space outside a string -->
          <xsl:when test="$c = '&#xA0;'">"&#xA0;"</xsl:when>
          <!-- ASCII punctuation, fences, and roots are syntax. Some fences are not in the categories Ps and Pe. -->
          <xsl:when test="(. lt 128 and not(matches($c, '[A-Za-z0-9]'))) or matches($c, '[\p{Ps}\p{Pe}⌈-⌋⌜-⌟⎰⎱√∛∜‖]')">
            <xsl:sequence select="'\' || $c"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:sequence select="$c"/>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:variable>
    <xsl:sequence select="string-join($characters)"/>
  </xsl:function>

  <!-- Content of an element that is not a presentation token -->
  <xsl:function name="mml:token" as="xs:string">
    <xsl:param name="text" as="xs:string"/>
    <xsl:param name="node" as="node()"/>
    <xsl:sequence select="if ($text = '') then ''
                          else if (string-length($text) eq 1) then mml:variant(mml:symbols($text), $node)
                          else if (matches($text, '^\d+(\.\d+)?$')) then mml:variant($text, $node)
                          else mml:variant(mml:string($text), $node)"/>
  </xsl:function>

  <xsl:function name="mml:variant" as="xs:string">
    <xsl:param name="content" as="xs:string"/>
    <xsl:param name="node" as="node()"/>
    <xsl:variable name="variant" select="string($node/ancestor-or-self::m:*[@mathvariant][1]/@mathvariant)"
                  as="xs:string"/>
    <xsl:variable name="functions" as="xs:string*"
                  select="if ($variant = 'normal') then 'upright'
                          else if ($variant = 'bold') then ('bold', 'upright')
                          else if ($variant = 'italic') then 'italic'
                          else if ($variant = 'bold-italic') then ('bold', 'italic')
                          else if ($variant = 'double-struck') then 'bb'
                          else if ($variant = 'script') then 'cal'
                          else if ($variant = 'bold-script') then ('bold', 'cal')
                          else if ($variant = 'fraktur') then 'frak'
                          else if ($variant = 'bold-fraktur') then ('bold', 'frak')
                          else if ($variant = 'sans-serif') then ('sans', 'upright')
                          else if ($variant = 'bold-sans-serif') then ('bold', 'sans', 'upright')
                          else if ($variant = 'sans-serif-italic') then ('sans', 'italic')
                          else if ($variant = 'sans-serif-bold-italic') then ('bold', 'sans', 'italic')
                          else if ($variant = 'monospace') then 'mono'
                          else ()"/>
    <xsl:sequence select="fold-right($functions, $content, function($name, $result) { $name || '(' || $result || ')' })"/>
  </xsl:function>

  <xsl:template match="mi" mode="mml:typst" as="xs:string">
    <xsl:variable name="text" select="mml:content(.)" as="xs:string"/>
    <xsl:sequence
        select="if ($text = '') then ''
                else if (string-length($text) eq 1) then mml:variant(mml:symbols($text), .)
                else if ($text = $mml:functions and not(@mathvariant != 'normal')) then $text
                else if (ancestor-or-self::m:*[@mathvariant]) then mml:variant(mml:string($text), .)
                else mml:call('upright', mml:string($text))"/>
  </xsl:template>

  <xsl:template match="mn" mode="mml:typst" as="xs:string">
    <xsl:variable name="text" select="mml:content(.)" as="xs:string"/>
    <xsl:sequence select="if (matches($text, '^[\-−]\d+(\.\d+)?$'))
                          then mml:variant('−' || substring($text, 2), .)
                          else mml:token($text, .)"/>
  </xsl:template>

  <xsl:template match="mo" mode="mml:typst" as="xs:string">
    <xsl:variable name="text" select="mml:content(.)" as="xs:string"/>
    <xsl:sequence select="if ($text = '') then ''
                          else if ($text = $mml:functions) then $text
                          else if (matches($text, '\p{L}{2,}')) then mml:call('op', mml:string($text))
                          (: A string keeps the characters of an ASCII relation, such as != or ->, together :)
                          else if (matches($text, '^[!&lt;&gt;=:\-+~]{2,}$') and matches($text, '[&lt;&gt;=]'))
                          then mml:call('class', ('&quot;relation&quot;', mml:string($text)))
                          else mml:variant(mml:symbols($text), .)"/>
  </xsl:template>

  <!-- Typst allows line breaks only in the main row of an equation -->
  <xsl:template match="mo[@linebreak = 'newline']
                         [empty(ancestor::m:*[not(self::math or self::mrow or self::mpadded or self::semantics or
                                                  self::mstyle)])]"
                mode="mml:typst" priority="10" as="xs:string">
    <xsl:variable name="operator" as="xs:string">
      <xsl:next-match/>
    </xsl:variable>
    <xsl:variable name="style" select="(@linebreakstyle, ancestor::m:*[@infixlinebreakstyle][1]/@infixlinebreakstyle)[1]"
                  as="xs:string?"/>
    <xsl:sequence select="string-join(if ($style = 'after') then ($operator[.], $mml:newline)
                                      else if ($style = 'duplicate') then ($operator[.], $mml:newline, $operator[.])
                                      else ($mml:newline, $operator[.]), ' ')"/>
  </xsl:template>

  <xsl:template match="mtext" mode="mml:typst" as="xs:string">
    <xsl:sequence select="mml:variant(mml:string(mml:content(.)), .)"/>
  </xsl:template>

  <xsl:template match="ms" mode="mml:typst" as="xs:string">
    <xsl:sequence select="mml:variant(mml:string((@lquote, '&quot;')[1] || mml:content(.) || (@rquote, '&quot;')[1]), .)"/>
  </xsl:template>

  <xsl:template match="mspace" mode="mml:typst" as="xs:string">
    <xsl:variable name="width" select="mml:length(string(@width))" as="xs:string?"/>
    <xsl:sequence select="if (@linebreak = 'newline') then $mml:newline
                          else if (exists($width)) then mml:call('std.h', if (starts-with($width, '-')) then '#(' || $width || ')' else '#' || $width)
                          else ''"/>
  </xsl:template>

  <!-- Convert a MathML length. Returns an empty sequence for zero, and for lengths that are not valid. -->
  <xsl:function name="mml:length" as="xs:string?">
    <xsl:param name="length" as="xs:string"/>
    <xsl:variable name="named" as="map(xs:string, xs:string)"
                  select="map {
                            'veryverythinmathspace': '0.056em', 'verythinmathspace': '0.111em',
                            'thinmathspace': '0.167em', 'mediummathspace': '0.222em',
                            'thickmathspace': '0.278em', 'verythickmathspace': '0.333em',
                            'veryverythickmathspace': '0.389em', 'negativeveryverythinmathspace': '-0.056em',
                            'negativeverythinmathspace': '-0.111em', 'negativethinmathspace': '-0.167em',
                            'negativemediummathspace': '-0.222em', 'negativethickmathspace': '-0.278em',
                            'negativeverythickmathspace': '-0.333em', 'negativeveryverythickmathspace': '-0.389em'
                          }"/>
    <xsl:analyze-string select="($named(normalize-space($length)), normalize-space($length))[1]"
                        regex="^(-?(\d+(\.\d+)?|\.\d+))\s*(em|ex|px|in|cm|mm|pt|pc)$">
      <xsl:matching-substring>
        <xsl:variable name="number" select="xs:decimal(regex-group(1))" as="xs:decimal"/>
        <xsl:variable name="unit" select="regex-group(4)" as="xs:string"/>
        <xsl:if test="$number ne 0">
          <xsl:sequence select="if ($unit = 'ex') then ($number * 0.5) || 'em'
                                else if ($unit = 'px') then ($number * 0.75) || 'pt'
                                else if ($unit = 'pc') then ($number * 12) || 'pt'
                                else $number || $unit"/>
        </xsl:if>
      </xsl:matching-substring>
    </xsl:analyze-string>
  </xsl:function>

  <!-- Fractions and roots -->

  <!-- Get the fraction without a line that is the only content of a node -->
  <xsl:function name="mml:zero-fraction" as="element(mfrac)?">
    <xsl:param name="node" as="node()"/>
    <xsl:sequence select="if ($node/self::mfrac[matches(@linethickness, '^\s*0(\.0*)?\s*([a-z]+|%)?\s*$')])
                          then $node
                          else if ($node[self::mrow or self::mstyle][count(*) eq 1])
                          then mml:zero-fraction($node/*)
                          else ()"/>
  </xsl:function>

  <xsl:template match="mfrac" mode="mml:typst" as="xs:string">
    <xsl:variable name="numerator" select="mml:argument(*[1])" as="xs:string"/>
    <xsl:variable name="denominator" select="mml:argument(*[2])" as="xs:string"/>
    <xsl:sequence select="if (exists(mml:zero-fraction(.)))
                          then 'mat(delim: #none, ' || $numerator || '; ' || $denominator || ')'
                          else if (@bevelled = 'true')
                          then mml:call('frac', ('style: &quot;skewed&quot;', $numerator, $denominator))
                          else mml:call('frac', ($numerator, $denominator))"/>
  </xsl:template>

  <xsl:template match="msqrt" mode="mml:typst" as="xs:string">
    <xsl:sequence select="mml:call('sqrt', mml:argument-row(mml:items(.)))"/>
  </xsl:template>

  <xsl:template match="mroot" mode="mml:typst" as="xs:string">
    <xsl:sequence select="mml:call('root', (mml:argument(*[2]), mml:argument(*[1])))"/>
  </xsl:template>

  <!-- Scripts, limits, and accents -->

  <!-- Get the element that decides how scripts are placed -->
  <xsl:function name="mml:core" as="element()?">
    <xsl:param name="node" as="element()?"/>
    <xsl:sequence select="if ($node[self::mrow or self::mstyle or self::mpadded][count(*) eq 1])
                          then mml:core($node/*)
                          else $node"/>
  </xsl:function>

  <xsl:function name="mml:is-large" as="xs:boolean">
    <xsl:param name="node" as="element()?"/>
    <xsl:sequence select="mml:core($node)[self::mo | self::mi] ! mml:content(.) =
                          ($mml:movable-limits, $mml:integrals)"/>
  </xsl:function>

  <!-- Keep the scripts of a large operator or a limit at its side -->
  <xsl:function name="mml:script-base" as="xs:string">
    <xsl:param name="base" as="element()?"/>
    <xsl:sequence select="if (mml:is-large($base))
                          then mml:call('scripts', mml:argument($base))
                          else mml:argument($base)"/>
  </xsl:function>

  <!-- Place content above and below the base, except in inline math for operators with movable limits -->
  <xsl:function name="mml:limits-base" as="xs:string">
    <xsl:param name="base" as="element()?"/>
    <xsl:variable name="movable" select="mml:core($base)[self::mo | self::mi] ! mml:content(.) = $mml:movable-limits"
                  as="xs:boolean"/>
    <xsl:variable name="argument" as="xs:string"
                  select="if (mml:core($base)[not(@stretchy = 'false')] ! mml:operator(.) = $mml:arrows)
                          then mml:call('stretch', mml:argument($base))
                          else mml:argument($base)"/>
    <xsl:sequence select="mml:call('limits', ($argument, 'inline: #false'[$movable]))"/>
  </xsl:function>

  <!-- Attach the scripts of an msub, msup, or msubsup element to a base -->
  <xsl:function name="mml:scripts" as="xs:string">
    <xsl:param name="element" as="element()"/>
    <xsl:param name="base" as="xs:string"/>
    <xsl:variable name="script" as="xs:string?"
                  select="$element/self::msup/*[2] !
                          (mml:operator(mml:core(.)), mml:core(.)[self::mi] ! mml:content(.))[1]"/>
    <xsl:variable name="count" as="xs:integer"
                  select="if (matches($script, '^[′″‴'']+$'))
                          then sum(string-to-codepoints($script) ! (if (. = 8243) then 2 else if (. = 8244) then 3 else 1))
                          else 0"/>
    <xsl:sequence
        select="if ($count gt 0 and string-length($base) eq 1 and matches($base, '\p{L}'))
                then $base || string-join((1 to $count) ! '''')
                else if ($count gt 0)
                then mml:call('attach', ($base, 'tr: ' || string-join((1 to $count) ! '′')))
                else mml:call('attach', ($base,
                                         $element[self::msub or self::msubsup] ! ('b: ' || mml:argument(*[2])),
                                         $element/self::msup ! ('t: ' || mml:argument(*[2])),
                                         $element/self::msubsup ! ('t: ' || mml:argument(*[3]))))"/>
  </xsl:function>

  <xsl:template match="msub | msup | msubsup" mode="mml:typst" as="xs:string">
    <xsl:sequence select="mml:scripts(., mml:script-base(*[1]))"/>
  </xsl:template>

  <!-- Get the text of an accent, which may be an operator, identifier, or text -->
  <xsl:function name="mml:accent" as="xs:string">
    <xsl:param name="node" as="element()?"/>
    <xsl:sequence select="string(mml:core($node)[self::mo | self::mi | self::mtext] ! mml:content(.))"/>
  </xsl:function>

  <!-- A brace can have its label around it, as in mover(mover(x, ⏞), label) -->
  <xsl:template match="mover[mml:accent(*[2]) != ('⏞', '︷')]
                              [mml:core(*[1])/self::mover[mml:accent(*[2]) = ('⏞', '︷')]]"
                mode="mml:typst" priority="10" as="xs:string">
    <xsl:sequence select="mml:call('overbrace', (mml:argument(mml:core(*[1])/*[1]), mml:argument(*[2])))"/>
  </xsl:template>

  <xsl:template match="munder[mml:accent(*[2]) != ('⏟', '︸')]
                               [mml:core(*[1])/self::munder[mml:accent(*[2]) = ('⏟', '︸')]]"
                mode="mml:typst" priority="10" as="xs:string">
    <xsl:sequence select="mml:call('underbrace', (mml:argument(mml:core(*[1])/*[1]), mml:argument(*[2])))"/>
  </xsl:template>

  <xsl:template match="mover" mode="mml:typst" as="xs:string">
    <xsl:variable name="accent" select="mml:accent(*[2])" as="xs:string"/>
    <xsl:variable name="function" select="$mml:over-accents($accent)" as="xs:string?"/>
    <xsl:sequence
        select="if (exists($function) and not(mml:is-large(*[1]))) then mml:call($function, mml:argument(*[1]))
                else if ($accent = ('←', '⟵')) then mml:call('accent', (mml:argument(*[1]), 'arrow.l'))
                else if ($accent = ('↔', '⟷') and not(mml:is-large(*[1])))
                then mml:call('accent', (mml:argument(*[1]), 'arrow.l.r'))
                else mml:call('attach', (mml:limits-base(*[1]), 't: ' || mml:argument(*[2])))"/>
  </xsl:template>

  <xsl:template match="munder" mode="mml:typst" as="xs:string">
    <xsl:variable name="function" select="$mml:under-accents(mml:accent(*[2]))" as="xs:string?"/>
    <xsl:sequence
        select="if (exists($function) and not(mml:is-large(*[1]))) then mml:call($function, mml:argument(*[1]))
                else mml:call('attach', (mml:limits-base(*[1]), 'b: ' || mml:argument(*[2])))"/>
  </xsl:template>

  <xsl:template match="munderover" mode="mml:typst" as="xs:string">
    <xsl:sequence select="mml:call('attach', (mml:limits-base(*[1]), 'b: ' || mml:argument(*[2]),
                                              't: ' || mml:argument(*[3])))"/>
  </xsl:template>

  <xsl:template match="mmultiscripts" mode="mml:typst" as="xs:string">
    <xsl:variable name="separator" select="mprescripts[1]" as="element()?"/>
    <xsl:variable name="post" as="element()*"
                  select="*[position() gt 1][empty($separator) or . &lt;&lt; $separator]"/>
    <xsl:variable name="pre" select="*[exists($separator) and . >> $separator]" as="element()*"/>
    <xsl:sequence select="mml:call('attach', (mml:script-base(*[1]),
                            mml:script-row($pre, 1) ! ('bl: ' || .), mml:script-row($pre, 2) ! ('tl: ' || .),
                            mml:script-row($post, 1) ! ('br: ' || .), mml:script-row($post, 2) ! ('tr: ' || .)))"/>
  </xsl:template>

  <!--
    Get the subscripts (1) or superscripts (2) from pairs of scripts. A missing script takes the space of the other
    script in its pair, so that the pairs stay in order. Returns an empty sequence if there are no scripts.
  -->
  <xsl:function name="mml:script-row" as="xs:string?">
    <xsl:param name="scripts" as="element()*"/>
    <xsl:param name="offset" as="xs:integer"/>
    <xsl:variable name="converted" select="$scripts ! mml:node(.)" as="xs:string*"/>
    <xsl:variable name="pairs" select="(count($scripts) + 1) idiv 2" as="xs:integer"/>
    <xsl:variable name="row" as="xs:string*"
                  select="for $i in 1 to $pairs
                          return ($converted[2 * ($i - 1) + $offset][.],
                                  $converted[2 * ($i - 1) + 3 - $offset][.] ! mml:call('std.hide', .))[1]"/>
    <xsl:sequence select="if ($converted[position() mod 2 eq $offset mod 2] != '') then string-join($row, ' ') else ()"/>
  </xsl:function>

  <!-- Tables -->

  <xsl:function name="mml:cells" as="xs:string*">
    <xsl:param name="row" as="element()"/>
    <xsl:sequence select="if ($row/self::mtr) then $row/* ! mml:node(.)
                          else if ($row/self::mlabeledtr) then $row/*[position() gt 1] ! mml:node(.)
                          else mml:node($row)"/>
  </xsl:function>

  <!-- Get the cells of a row and its label, which is a cell at the side that the table defines -->
  <xsl:function name="mml:labeled-cells" as="xs:string*">
    <xsl:param name="row" as="element()"/>
    <xsl:variable name="label" select="$row/self::mlabeledtr/*[1] ! mml:node(.)[.]" as="xs:string?"/>
    <xsl:variable name="left" select="$row/../@side = ('left', 'leftoverlap')" as="xs:boolean"/>
    <xsl:sequence select="($label[$left], mml:cells($row), $label[not($left)]) ! (if (.) then . else '&quot;&quot;')"/>
  </xsl:function>

  <!-- Get the label of a row as an additional part of its last cell -->
  <xsl:function name="mml:row-label" as="xs:string?">
    <xsl:param name="row" as="element()"/>
    <xsl:sequence select="$row/self::mlabeledtr/*[1] ! mml:node(.)[.] ! ('quad ' || .)"/>
  </xsl:function>

  <xsl:function name="mml:column-align" as="xs:string*">
    <xsl:param name="table" as="element(mtable)"/>
    <xsl:sequence select="tokenize(normalize-space(($table/@columnalign, $table/*[1]/@columnalign)[1]), ' ')[.]"/>
  </xsl:function>

  <!--
    Get the matrix arguments, with a semicolon between rows. A colon is escaped in cells, so that the arguments
    are not read as named arguments.
  -->
  <xsl:function name="mml:matrix" as="xs:string">
    <xsl:param name="table" as="element(mtable)"/>
    <xsl:param name="delimiter" as="xs:string?"/>
    <xsl:variable name="align" select="distinct-values(mml:column-align($table))" as="xs:string*"/>
    <xsl:variable name="rows" select="$table/* ! string-join(mml:labeled-cells(.), ', ')" as="xs:string*"/>
    <xsl:variable name="arguments" as="xs:string*"
                  select="'delim: ' || (if (empty($delimiter)) then '#none' else '&quot;' || $delimiter || '&quot;'),
                          $align[count($align) eq 1 and . = ('left', 'right')] ! ('align: #' || .)"/>
    <xsl:sequence select="'mat(' || string-join($arguments, ', ') || ', ' || string-join($rows, '; ') || ')'"/>
  </xsl:function>

  <xsl:function name="mml:cases" as="xs:string">
    <xsl:param name="table" as="element(mtable)"/>
    <xsl:param name="reverse" as="xs:boolean"/>
    <xsl:variable name="rows" as="xs:string*">
      <xsl:for-each select="$table/*">
        <xsl:variable name="row" select="string-join((mml:cells(.)[.], mml:row-label(.)), ' &amp; ')" as="xs:string"/>
        <xsl:sequence select="if ($row) then $row else '&quot;&quot;'"/>
      </xsl:for-each>
    </xsl:variable>
    <xsl:sequence select="mml:call('cases', ('reverse: #true'[$reverse], $rows))"/>
  </xsl:function>

  <!--
    A table that alternates right and left alignment is an equation on multiple lines. Typst alignment points
    alternate the same way. In "right center left" tables, the relation and the right side are one part.
  -->
  <xsl:template match="mtable" mode="mml:typst" as="xs:string">
    <xsl:variable name="align" select="mml:column-align(.)" as="xs:string*"/>
    <xsl:variable name="centered" select="deep-equal(subsequence($align, 1, 3), ('right', 'center', 'left'))"
                  as="xs:boolean"/>
    <!-- Only a table that is the whole equation can use alignment points and line breaks -->
    <xsl:variable name="is-equation" as="xs:boolean"
                  select="every $ancestor in ancestor::m:*
                          satisfies $ancestor[self::math or self::mrow or self::mpadded or self::semantics or
                                              self::mstyle]
                                             [count(* except (annotation | annotation-xml)) eq 1]"/>
    <xsl:choose>
      <xsl:when test="(deep-equal(subsequence($align, 1, 2), ('right', 'left')) or $centered) and $is-equation">
        <xsl:variable name="rows" as="xs:string*">
          <xsl:for-each select="*">
            <xsl:variable name="cells" select="mml:cells(.)" as="xs:string*"/>
            <xsl:variable name="parts" as="xs:string*"
                          select="if ($centered)
                                  then ($cells[1], string-join(subsequence($cells, 2)[.], ' '))
                                  else $cells"/>
            <xsl:sequence select="string-join((string-join($parts, ' &amp; '), mml:row-label(.)), ' ')"/>
          </xsl:for-each>
        </xsl:variable>
        <xsl:sequence select="string-join($rows, ' \ ')"/>
      </xsl:when>
      <!-- Lines of an equation can break across pages. Two alignment points before a column align it to the left. -->
      <xsl:when test="count(*) gt $mml:tall-table-rows and $is-equation">
        <xsl:sequence select="string-join(* ! ('&amp; ' || string-join(mml:labeled-cells(.), ' std.h(#1em) &amp;&amp; ')),
                                          ' \ ')"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="mml:matrix(., ())"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Enclosures -->

  <xsl:template match="menclose" mode="mml:typst" as="xs:string">
    <xsl:variable name="notations" select="tokenize((@notation, 'longdiv')[1])" as="xs:string*"/>
    <xsl:variable name="content" select="mml:argument-row(mml:items(.))" as="xs:string"/>
    <xsl:variable name="bordered" select="$notations = ('box', 'roundedbox', 'circle')" as="xs:boolean"/>
    <xsl:variable name="sides" as="xs:string*"
                  select="('left: 0.5pt'[$notations = ('left', 'longdiv')],
                           'right: 0.5pt'[$notations = ('right', 'actuarial', 'madruwb')],
                           'top: 0.5pt'[$notations = ('top', 'actuarial', 'longdiv')],
                           'bottom: 0.5pt'[$notations = ('bottom', 'madruwb')])"/>
    <xsl:variable name="boxed" as="xs:string"
                  select="if ($bordered or exists($sides))
                          then mml:call('std.box', (
                                 'stroke: #' || (if ($bordered) then '0.5pt' else '(' || string-join($sides, ', ') || ')'),
                                 'radius: #0.3em'[$notations = ('roundedbox', 'circle')],
                                 'inset: #(x: 0.2em)',
                                 'outset: #(y: 0.2em)',
                                 '#$' || $content || '$'))
                          else $content"/>
    <xsl:variable name="rooted" select="if ($notations = 'radical') then mml:call('sqrt', $boxed) else $boxed"
                  as="xs:string"/>
    <xsl:variable name="cancels" as="xs:string*"
                  select="if ($notations = 'updiagonalstrike' and $notations = 'downdiagonalstrike')
                          then 'cross: #true'
                          else (''[$notations = 'updiagonalstrike'],
                                'inverted: #true'[$notations = 'downdiagonalstrike']),
                          'angle: #90deg'[$notations = 'horizontalstrike'],
                          'angle: #0deg'[$notations = 'verticalstrike']"/>
    <xsl:sequence select="fold-left($cancels, $rooted, function($inner, $argument) {
                            mml:call('cancel', ($argument[.], $inner))
                          })"/>
  </xsl:template>

</xsl:stylesheet>
