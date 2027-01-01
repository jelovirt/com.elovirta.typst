<?xml version="1.0" encoding="utf-8"?>
<!--
  Converts presentation MathML to the syntax tree of Typst math, see ../ast.xsl and
  https://typst.app/docs/reference/math/.

  Call mml:to-ast with an m:math element. The result is the content of an equation, so the caller chooses between an
  inline and a block equation. This stylesheet has no dependencies on DITA or DITA-OT.

  Paths have no prefix, because MathML is the default namespace. Only the wildcard m:* needs one.
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:m="http://www.w3.org/1998/Math/MathML"
                xmlns:mml="com.elovirta.typst.mathml"
                xmlns:code="com.elovirta.typst.code"
                xmlns:type="com.elovirta.typst.type"
                xmlns:layout="com.elovirta.typst.layout"
                xmlns:math="com.elovirta.typst.math"
                exclude-result-prefixes="#all"
                xpath-default-namespace="http://www.w3.org/1998/Math/MathML"
                expand-text="yes"
                version="3.0">

  <xsl:mode name="mml:ast" on-no-match="deep-skip"/>

  <!-- Invisible function application, times, separator, and plus -->
  <xsl:variable name="mml:invisible" select="'&#x2061;&#x2062;&#x2063;&#x2064;'" as="xs:string"/>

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
  <xsl:function name="mml:to-ast" as="element()+">
    <xsl:param name="math" as="element(math)"/>
    <xsl:sequence select="mml:or-empty(mml:node($math))"/>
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

  <xsl:function name="mml:node" as="element()*">
    <xsl:param name="node" as="node()?"/>
    <xsl:apply-templates select="$node" mode="mml:ast"/>
  </xsl:function>

  <xsl:function name="mml:argument" as="element()">
    <xsl:param name="node" as="node()?"/>
    <xsl:sequence select="mml:group(mml:node($node))"/>
  </xsl:function>

  <!-- Get an empty string if there is no content, because an operand can't be left out -->
  <xsl:function name="mml:or-empty" as="element()+">
    <xsl:param name="content" as="element()*"/>
    <xsl:choose>
      <xsl:when test="exists($content)">
        <xsl:sequence select="$content"/>
      </xsl:when>
      <xsl:otherwise>
        <type:str/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <!-- Group content to one argument -->
  <xsl:function name="mml:group" as="element()">
    <xsl:param name="content" as="element()*"/>
    <xsl:choose>
      <xsl:when test="count($content) gt 1">
        <math:sequence>
          <xsl:sequence select="$content"/>
        </math:sequence>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="mml:or-empty($content)"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <xsl:function name="mml:items" as="node()*">
    <xsl:param name="element" as="element()"/>
    <xsl:sequence select="$element/(* | text()[normalize-space()])"/>
  </xsl:function>

  <!-- Call a math function whose name depends on the input -->
  <xsl:function name="mml:call" as="element()">
    <xsl:param name="name" as="xs:string"/>
    <xsl:param name="arguments" as="element()*"/>
    <xsl:element name="math:{$name}">
      <xsl:sequence select="$arguments"/>
    </xsl:element>
  </xsl:function>

  <xsl:function name="mml:named" as="element()">
    <xsl:param name="name" as="xs:string"/>
    <xsl:param name="value" as="element()"/>
    <code:argument name="{$name}">
      <xsl:sequence select="$value"/>
    </code:argument>
  </xsl:function>

  <!-- Containers -->

  <xsl:template match="math | mrow | mtd | merror | mpadded" mode="mml:ast" as="element()*">
    <xsl:sequence select="mml:row(mml:items(.))"/>
  </xsl:template>

  <!-- Typst ignores line breaks in a matrix cell, so the lines are rows of a nested matrix -->
  <xsl:template match="mtd[(. | mrow)/mspace[@linebreak = 'newline']]" mode="mml:ast" as="element()*">
    <math:display>
      <math:mat>
        <code:argument name="delim">
          <type:none/>
        </code:argument>
        <code:argument name="align">
          <code:variable name="left"/>
        </code:argument>
        <xsl:for-each-group select="mml:items(.) ! (if (self::mrow) then mml:items(.) else .)"
                            group-ending-with="mspace[@linebreak = 'newline']">
          <math:row>
            <xsl:sequence select="mml:argument-row(current-group()[not(self::mspace[@linebreak = 'newline'])])"/>
          </math:row>
        </xsl:for-each-group>
      </math:mat>
    </math:display>
  </xsl:template>

  <xsl:template match="m:*" mode="mml:ast" priority="-1" as="element()*">
    <xsl:sequence select="if (*) then mml:row(mml:items(.)) else mml:token(mml:content(.), .)"/>
  </xsl:template>

  <!-- The name of an unknown empty element, such as an operator in content MathML, is the only sign of what is missing -->
  <xsl:template match="m:*[empty(node())]
                          [not(mml:is-supported(.))]
                          [not(self::mstack or self::mlongdiv or self::msgroup or self::msrow or self::mscarries or
                               self::mscarry or self::msline or self::mglyph)]"
                mode="mml:ast" as="element()*">
    <type:str>{local-name()}</type:str>
  </xsl:template>

  <xsl:template match="text()" mode="mml:ast" as="element()*">
    <xsl:sequence select="mml:token(mml:content(.), .)"/>
  </xsl:template>

  <xsl:template match="mstyle" mode="mml:ast" as="element()*">
    <xsl:variable name="content" select="mml:row(mml:items(.))" as="element()*"/>
    <xsl:sequence select="if (@displaystyle = 'true' and exists($content)) then mml:call('display', mml:group($content))
                          else if (@displaystyle = 'false' and exists($content)) then mml:call('inline', mml:group($content))
                          else $content"/>
  </xsl:template>

  <xsl:template match="mphantom" mode="mml:ast" as="element()*">
    <layout:hide>
      <xsl:sequence select="mml:argument-row(mml:items(.))"/>
    </layout:hide>
  </xsl:template>

  <xsl:function name="mml:argument-row" as="element()">
    <xsl:param name="nodes" as="node()*"/>
    <xsl:sequence select="mml:group(mml:row($nodes))"/>
  </xsl:function>

  <xsl:template match="maction" mode="mml:ast" as="element()*">
    <xsl:variable name="selection" select="if (@selection castable as xs:integer) then xs:integer(@selection) else 1"
                  as="xs:integer"/>
    <xsl:sequence select="(*[$selection], *[1])[1] ! mml:node(.)"/>
  </xsl:template>

  <xsl:template match="semantics" mode="mml:ast" as="element()*">
    <xsl:variable name="presentation" as="element()?"
                  select="(*[1][mml:is-supported(.)],
                           annotation-xml[@encoding = ('MathML-Presentation', 'application/mathml-presentation+xml')]/*,
                           *[1])[1]"/>
    <xsl:sequence select="$presentation ! mml:node(.)"/>
  </xsl:template>

  <xsl:template match="annotation | annotation-xml | maligngroup | malignmark | mprescripts | none"
                mode="mml:ast"/>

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
  <xsl:function name="mml:row" as="element()*">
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
    <xsl:choose>
      <xsl:when test="empty($start)">
        <xsl:sequence select="$nodes ! mml:node(.)"/>
      </xsl:when>
      <xsl:when test="exists($end)">
        <xsl:variable name="closing-node" select="$nodes[$end]" as="element()"/>
        <xsl:variable name="fence" select="$closing-node/(if (self::mo) then . else mml:core(*[1]))" as="element()"/>
        <xsl:variable name="fenced" as="element()*"
                      select="mml:fenced($operators[$start], subsequence($nodes, $start + 1, $end - $start - 1),
                                         $closing-operators[$end], not(($nodes[$start], $fence)/@stretchy = 'false'))"/>
        <xsl:sequence select="$nodes[position() lt $start] ! mml:node(.),
                              if ($closing-node/self::mo) then $fenced else mml:scripts($closing-node, mml:group($fenced)),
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
  <xsl:function name="mml:fenced" as="element()*">
    <xsl:param name="open" as="xs:string"/>
    <xsl:param name="nodes" as="node()*"/>
    <xsl:param name="close" as="xs:string"/>
    <xsl:param name="stretchy" as="xs:boolean"/>
    <xsl:param name="content" as="element()*"/>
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
    <xsl:variable name="pair" as="element()*"
                  select="mml:symbols(translate($open, '∥∣', '‖|')), $content, mml:symbols(translate($close, '∥∣', '‖|'))"/>
    <xsl:choose>
      <xsl:when test="exists($table) and exists($delimiter)">
        <xsl:sequence select="mml:matrix($table, $delimiter)"/>
      </xsl:when>
      <xsl:when test="exists($table) and ($open = '{' and $close = '' or $open = '' and $close = '}')">
        <xsl:sequence select="mml:cases($table, $open = '')"/>
      </xsl:when>
      <xsl:when test="$open = '(' and $close = ')' and count($nodes) eq 1 and exists(mml:zero-fraction($nodes))">
        <math:binom>
          <xsl:sequence select="mml:zero-fraction($nodes)/* ! mml:argument(.)"/>
        </math:binom>
      </xsl:when>
      <xsl:when test="not($stretchy) or $open = '' or $close = ''">
        <xsl:sequence select="$pair"/>
      </xsl:when>
      <xsl:when test="$delimiter = ('(', '[', '{') and exists($content)">
        <math:delimited open="{$open}" close="{$close}">
          <xsl:sequence select="$content"/>
        </math:delimited>
      </xsl:when>
      <xsl:otherwise>
        <math:lr>
          <xsl:sequence select="mml:group($pair)"/>
        </math:lr>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <xsl:function name="mml:fenced" as="element()*">
    <xsl:param name="open" as="xs:string"/>
    <xsl:param name="nodes" as="node()*"/>
    <xsl:param name="close" as="xs:string"/>
    <xsl:param name="stretchy" as="xs:boolean"/>
    <xsl:sequence select="mml:fenced($open, $nodes, $close, $stretchy, mml:row($nodes))"/>
  </xsl:function>

  <xsl:template match="mfenced" mode="mml:ast" as="element()*">
    <xsl:variable name="separators" as="xs:string*"
                  select="string-to-codepoints(replace((@separators, ',')[1], '\s', '')) ! codepoints-to-string(.)"/>
    <xsl:variable name="children" select="mml:items(.)" as="node()*"/>
    <xsl:variable name="content" as="element()*">
      <xsl:for-each select="$children">
        <xsl:variable name="i" select="position()" as="xs:integer"/>
        <xsl:if test="$i gt 1 and exists($separators)">
          <xsl:sequence select="mml:symbols($separators[min(($i - 1, count($separators)))])"/>
        </xsl:if>
        <xsl:sequence select="mml:node(.)"/>
      </xsl:for-each>
    </xsl:variable>
    <xsl:sequence select="mml:fenced((@open, '(')[1] => normalize-space(), $children,
                                     (@close, ')')[1] => normalize-space(), true(), $content)"/>
  </xsl:template>

  <!-- Tokens -->

  <!-- Get the text of a token. An image of a character is replaced with its alternative text. -->
  <xsl:function name="mml:content" as="xs:string">
    <xsl:param name="node" as="node()"/>
    <xsl:variable name="text" select="string-join($node/(descendant-or-self::text() | descendant-or-self::mglyph/@alt))"
                  as="xs:string"/>
    <xsl:sequence select="normalize-space(translate($text, $mml:invisible, ''))"/>
  </xsl:function>

  <xsl:function name="mml:string" as="element()">
    <xsl:param name="text" as="xs:string"/>
    <type:str>{$text}</type:str>
  </xsl:function>

  <!-- Write characters as symbols, with the math characters for a minus sign, an asterisk, and a prime -->
  <xsl:function name="mml:symbols" as="element()?">
    <xsl:param name="text" as="xs:string"/>
    <xsl:if test="$text">
      <math:symbol>{translate($text, '-*''', '−∗′')}</math:symbol>
    </xsl:if>
  </xsl:function>

  <!-- Content of an element that is not a presentation token -->
  <xsl:function name="mml:token" as="element()?">
    <xsl:param name="text" as="xs:string"/>
    <xsl:param name="node" as="node()"/>
    <xsl:choose>
      <xsl:when test="$text = ''"/>
      <xsl:when test="string-length($text) eq 1">
        <xsl:sequence select="mml:variant(mml:symbols($text), $node)"/>
      </xsl:when>
      <xsl:when test="matches($text, '^\d+(\.\d+)?$')">
        <xsl:sequence select="mml:variant(mml:number($text), $node)"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="mml:variant(mml:string($text), $node)"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <xsl:function name="mml:number" as="element()">
    <xsl:param name="text" as="xs:string"/>
    <math:number>{$text}</math:number>
  </xsl:function>

  <!-- Write a name that math defines, such as sin -->
  <xsl:function name="mml:variable" as="element()">
    <xsl:param name="name" as="xs:string"/>
    <math:variable name="{$name}"/>
  </xsl:function>

  <xsl:function name="mml:variant" as="element()">
    <xsl:param name="content" as="element()+"/>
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
    <xsl:sequence select="fold-right($functions, mml:group($content), mml:call#2)"/>
  </xsl:function>

  <xsl:template match="mi" mode="mml:ast" as="element()*">
    <xsl:variable name="text" select="mml:content(.)" as="xs:string"/>
    <xsl:sequence
        select="if ($text = '') then ()
                else if (string-length($text) eq 1) then mml:variant(mml:symbols($text), .)
                else if ($text = $mml:functions and not(@mathvariant != 'normal')) then mml:variable($text)
                else if (ancestor-or-self::m:*[@mathvariant]) then mml:variant(mml:string($text), .)
                else mml:call('upright', mml:string($text))"/>
  </xsl:template>

  <xsl:template match="mn" mode="mml:ast" as="element()*">
    <xsl:variable name="text" select="mml:content(.)" as="xs:string"/>
    <xsl:sequence select="if (matches($text, '^[\-−]\d+(\.\d+)?$'))
                          then mml:variant((mml:symbols('−'), mml:number(substring($text, 2))), .)
                          else mml:token($text, .)"/>
  </xsl:template>

  <xsl:template match="mo" mode="mml:ast" as="element()*">
    <xsl:variable name="text" select="mml:content(.)" as="xs:string"/>
    <xsl:sequence select="if ($text = '') then ()
                          else if ($text = $mml:functions) then mml:variable($text)
                          else if (matches($text, '\p{L}{2,}')) then mml:call('op', mml:string($text))
                          (: A string keeps the characters of an ASCII relation, such as != or ->, together :)
                          else if (matches($text, '^[!&lt;&gt;=:\-+~]{2,}$') and matches($text, '[&lt;&gt;=]'))
                          then mml:call('class', (mml:string('relation'), mml:string($text)))
                          else mml:variant(mml:symbols($text), .)"/>
  </xsl:template>

  <!-- Typst allows line breaks only in the main row of an equation -->
  <xsl:template match="mo[@linebreak = 'newline']
                         [empty(ancestor::m:*[not(self::math or self::mrow or self::mpadded or self::semantics or
                                                  self::mstyle)])]"
                mode="mml:ast" priority="10" as="element()*">
    <xsl:variable name="operator" as="element()*">
      <xsl:next-match/>
    </xsl:variable>
    <xsl:variable name="style" select="(@linebreakstyle, ancestor::m:*[@infixlinebreakstyle][1]/@infixlinebreakstyle)[1]"
                  as="xs:string?"/>
    <xsl:sequence select="$operator[$style = ('after', 'duplicate')],
                          mml:newline(),
                          $operator[not($style = 'after')]"/>
  </xsl:template>

  <!-- Line break. The empty string keeps the backslash from escaping what follows it. -->
  <xsl:function name="mml:newline" as="element()+">
    <math:linebreak/>
    <type:str/>
  </xsl:function>

  <xsl:template match="mtext" mode="mml:ast" as="element()*">
    <xsl:sequence select="mml:variant(mml:string(mml:content(.)), .)"/>
  </xsl:template>

  <xsl:template match="ms" mode="mml:ast" as="element()*">
    <xsl:sequence select="mml:variant(mml:string((@lquote, '&quot;')[1] || mml:content(.) || (@rquote, '&quot;')[1]), .)"/>
  </xsl:template>

  <xsl:template match="mspace" mode="mml:ast" as="element()*">
    <xsl:variable name="width" select="mml:length(string(@width))" as="element()?"/>
    <xsl:choose>
      <xsl:when test="@linebreak = 'newline'">
        <xsl:sequence select="mml:newline()"/>
      </xsl:when>
      <xsl:when test="exists($width)">
        <layout:h>
          <xsl:sequence select="$width"/>
        </layout:h>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- Convert a MathML length. Returns an empty sequence for zero, and for lengths that are not valid. -->
  <xsl:function name="mml:length" as="element(type:length)?">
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
          <type:length>
            <xsl:value-of select="if ($unit = 'ex') then ($number * 0.5) || 'em'
                                  else if ($unit = 'px') then ($number * 0.75) || 'pt'
                                  else if ($unit = 'pc') then ($number * 12) || 'pt'
                                  else $number || $unit"/>
          </type:length>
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

  <xsl:template match="mfrac" mode="mml:ast" as="element()*">
    <xsl:variable name="numerator" select="mml:argument(*[1])" as="element()"/>
    <xsl:variable name="denominator" select="mml:argument(*[2])" as="element()"/>
    <xsl:choose>
      <xsl:when test="exists(mml:zero-fraction(.))">
        <math:mat>
          <code:argument name="delim">
            <type:none/>
          </code:argument>
          <math:row>
            <xsl:sequence select="$numerator"/>
          </math:row>
          <math:row>
            <xsl:sequence select="$denominator"/>
          </math:row>
        </math:mat>
      </xsl:when>
      <xsl:otherwise>
        <math:frac>
          <xsl:if test="@bevelled = 'true'">
            <code:argument name="style">
              <type:str>skewed</type:str>
            </code:argument>
          </xsl:if>
          <xsl:sequence select="$numerator, $denominator"/>
        </math:frac>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="msqrt" mode="mml:ast" as="element()*">
    <math:sqrt>
      <xsl:sequence select="mml:argument-row(mml:items(.))"/>
    </math:sqrt>
  </xsl:template>

  <xsl:template match="mroot" mode="mml:ast" as="element()*">
    <math:root>
      <xsl:sequence select="mml:argument(*[2]), mml:argument(*[1])"/>
    </math:root>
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
  <xsl:function name="mml:script-base" as="element()">
    <xsl:param name="base" as="element()?"/>
    <xsl:sequence select="if (mml:is-large($base))
                          then mml:call('scripts', mml:argument($base))
                          else mml:argument($base)"/>
  </xsl:function>

  <!-- Place content above and below the base, except in inline math for operators with movable limits -->
  <xsl:function name="mml:limits-base" as="element()">
    <xsl:param name="base" as="element()?"/>
    <xsl:variable name="movable" select="mml:core($base)[self::mo | self::mi] ! mml:content(.) = $mml:movable-limits"
                  as="xs:boolean"/>
    <xsl:variable name="argument" as="element()"
                  select="if (mml:core($base)[not(@stretchy = 'false')] ! mml:operator(.) = $mml:arrows)
                          then mml:call('stretch', mml:argument($base))
                          else mml:argument($base)"/>
    <math:limits>
      <xsl:sequence select="$argument"/>
      <xsl:if test="$movable">
        <code:argument name="inline">
          <type:bool>false</type:bool>
        </code:argument>
      </xsl:if>
    </math:limits>
  </xsl:function>

  <!-- Attach the scripts of an msub, msup, or msubsup element to a base -->
  <xsl:function name="mml:scripts" as="element()">
    <xsl:param name="element" as="element()"/>
    <xsl:param name="base" as="element()"/>
    <xsl:variable name="script" as="xs:string?"
                  select="$element/self::msup/*[2] !
                          (mml:operator(mml:core(.)), mml:core(.)[self::mi] ! mml:content(.))[1]"/>
    <xsl:variable name="count" as="xs:integer"
                  select="if (matches($script, '^[′″‴'']+$'))
                          then sum(string-to-codepoints($script) ! (if (. = 8243) then 2 else if (. = 8244) then 3 else 1))
                          else 0"/>
    <xsl:choose>
      <xsl:when test="$count gt 0 and $base/self::math:symbol[matches(., '^\p{L}$')]">
        <math:primes count="{$count}">
          <xsl:sequence select="$base"/>
        </math:primes>
      </xsl:when>
      <xsl:otherwise>
        <math:attach>
          <xsl:sequence select="$base,
                                if ($count gt 0)
                                then mml:named('tr', mml:symbols(string-join((1 to $count) ! '′')))
                                else ($element[self::msub or self::msubsup] ! mml:named('b', mml:argument(*[2])),
                                      $element/self::msup ! mml:named('t', mml:argument(*[2])),
                                      $element/self::msubsup ! mml:named('t', mml:argument(*[3])))"/>
        </math:attach>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <xsl:template match="msub | msup | msubsup" mode="mml:ast" as="element()*">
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
                mode="mml:ast" priority="10" as="element()*">
    <xsl:sequence select="mml:call('overbrace', (mml:argument(mml:core(*[1])/*[1]), mml:argument(*[2])))"/>
  </xsl:template>

  <xsl:template match="munder[mml:accent(*[2]) != ('⏟', '︸')]
                               [mml:core(*[1])/self::munder[mml:accent(*[2]) = ('⏟', '︸')]]"
                mode="mml:ast" priority="10" as="element()*">
    <xsl:sequence select="mml:call('underbrace', (mml:argument(mml:core(*[1])/*[1]), mml:argument(*[2])))"/>
  </xsl:template>

  <xsl:template match="mover" mode="mml:ast" as="element()*">
    <xsl:variable name="accent" select="mml:accent(*[2])" as="xs:string"/>
    <xsl:variable name="function" select="$mml:over-accents($accent)" as="xs:string?"/>
    <xsl:sequence
        select="if (exists($function) and not(mml:is-large(*[1]))) then mml:call($function, mml:argument(*[1]))
                else if ($accent = ('←', '⟵')) then mml:call('accent', (mml:argument(*[1]), mml:variable('arrow.l')))
                else if ($accent = ('↔', '⟷') and not(mml:is-large(*[1])))
                then mml:call('accent', (mml:argument(*[1]), mml:variable('arrow.l.r')))
                else mml:call('attach', (mml:limits-base(*[1]), mml:named('t', mml:argument(*[2]))))"/>
  </xsl:template>

  <xsl:template match="munder" mode="mml:ast" as="element()*">
    <xsl:variable name="function" select="$mml:under-accents(mml:accent(*[2]))" as="xs:string?"/>
    <xsl:sequence
        select="if (exists($function) and not(mml:is-large(*[1]))) then mml:call($function, mml:argument(*[1]))
                else mml:call('attach', (mml:limits-base(*[1]), mml:named('b', mml:argument(*[2]))))"/>
  </xsl:template>

  <xsl:template match="munderover" mode="mml:ast" as="element()*">
    <xsl:sequence select="mml:call('attach', (mml:limits-base(*[1]), mml:named('b', mml:argument(*[2])),
                                              mml:named('t', mml:argument(*[3]))))"/>
  </xsl:template>

  <xsl:template match="mmultiscripts" mode="mml:ast" as="element()*">
    <xsl:variable name="separator" select="mprescripts[1]" as="element()?"/>
    <xsl:variable name="post" as="element()*"
                  select="*[position() gt 1][empty($separator) or . &lt;&lt; $separator]"/>
    <xsl:variable name="pre" select="*[exists($separator) and . >> $separator]" as="element()*"/>
    <xsl:sequence select="mml:call('attach', (mml:script-base(*[1]),
                            mml:script-row($pre, 1) ! mml:named('bl', .), mml:script-row($pre, 2) ! mml:named('tl', .),
                            mml:script-row($post, 1) ! mml:named('br', .), mml:script-row($post, 2) ! mml:named('tr', .)))"/>
  </xsl:template>

  <!--
    Get the subscripts (1) or superscripts (2) from pairs of scripts. A missing script takes the space of the other
    script in its pair, so that the pairs stay in order. Returns an empty sequence if there are no scripts.
  -->
  <xsl:function name="mml:script-row" as="element()?">
    <xsl:param name="scripts" as="element()*"/>
    <xsl:param name="offset" as="xs:integer"/>
    <xsl:variable name="row" as="element()*">
      <xsl:for-each select="$scripts[position() mod 2 eq 1]">
        <xsl:variable name="pair" select="., $scripts[index-of($scripts ! generate-id(), generate-id(current())) + 1]"
                      as="element()+"/>
        <xsl:variable name="script" select="$pair[$offset] ! mml:node(.)" as="element()*"/>
        <xsl:variable name="other" select="$pair[3 - $offset] ! mml:node(.)" as="element()*"/>
        <xsl:choose>
          <xsl:when test="exists($script)">
            <xsl:sequence select="$script"/>
          </xsl:when>
          <xsl:when test="exists($other)">
            <layout:hide>
              <xsl:sequence select="mml:group($other)"/>
            </layout:hide>
          </xsl:when>
        </xsl:choose>
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="exists($scripts[position() mod 2 eq $offset mod 2] ! mml:node(.))">
      <xsl:sequence select="mml:group($row)"/>
    </xsl:if>
  </xsl:function>

  <!-- Tables -->

  <!-- Get the cells of a row without its label, each in a math:sequence -->
  <xsl:function name="mml:cells" as="element(math:sequence)*">
    <xsl:param name="row" as="element()"/>
    <xsl:sequence select="if ($row/self::mtr) then $row/* ! mml:cell(.)
                          else if ($row/self::mlabeledtr) then $row/*[position() gt 1] ! mml:cell(.)
                          else mml:cell($row)"/>
  </xsl:function>

  <xsl:function name="mml:cell" as="element(math:sequence)">
    <xsl:param name="cell" as="element()"/>
    <math:sequence>
      <xsl:sequence select="mml:node($cell)"/>
    </math:sequence>
  </xsl:function>

  <!-- Get the cells of a row and its label, which is a cell at the side that the table defines -->
  <xsl:function name="mml:labeled-cells" as="element(math:sequence)*">
    <xsl:param name="row" as="element()"/>
    <xsl:variable name="label" select="$row/self::mlabeledtr/*[1] ! mml:cell(.)[*]" as="element()?"/>
    <xsl:variable name="left" select="$row/../@side = ('left', 'leftoverlap')" as="xs:boolean"/>
    <xsl:sequence select="$label[$left], mml:cells($row), $label[not($left)]"/>
  </xsl:function>

  <!-- Get the label of a row as an additional part of its last cell -->
  <xsl:function name="mml:row-label" as="element()*">
    <xsl:param name="row" as="element()"/>
    <xsl:variable name="label" select="$row/self::mlabeledtr/*[1] ! mml:node(.)" as="element()*"/>
    <xsl:sequence select="if (exists($label)) then (mml:variable('quad'), $label) else ()"/>
  </xsl:function>

  <xsl:function name="mml:column-align" as="xs:string*">
    <xsl:param name="table" as="element(mtable)"/>
    <xsl:sequence select="tokenize(normalize-space(($table/@columnalign, $table/*[1]/@columnalign)[1]), ' ')[.]"/>
  </xsl:function>

  <xsl:function name="mml:matrix" as="element()">
    <xsl:param name="table" as="element(mtable)"/>
    <xsl:param name="delimiter" as="xs:string?"/>
    <xsl:variable name="align" select="distinct-values(mml:column-align($table))" as="xs:string*"/>
    <math:mat>
      <code:argument name="delim">
        <xsl:choose>
          <xsl:when test="exists($delimiter)">
            <type:str>{$delimiter}</type:str>
          </xsl:when>
          <xsl:otherwise>
            <type:none/>
          </xsl:otherwise>
        </xsl:choose>
      </code:argument>
      <xsl:for-each select="$align[count($align) eq 1 and . = ('left', 'right')]">
        <code:argument name="align">
          <code:variable name="{.}"/>
        </code:argument>
      </xsl:for-each>
      <xsl:for-each select="$table/*">
        <math:row>
          <xsl:sequence select="mml:labeled-cells(.) ! mml:group(*)"/>
        </math:row>
      </xsl:for-each>
    </math:mat>
  </xsl:function>

  <xsl:function name="mml:cases" as="element()">
    <xsl:param name="table" as="element(mtable)"/>
    <xsl:param name="reverse" as="xs:boolean"/>
    <math:cases>
      <xsl:if test="$reverse">
        <code:argument name="reverse">
          <type:bool>true</type:bool>
        </code:argument>
      </xsl:if>
      <xsl:for-each select="$table/*">
        <xsl:variable name="label" select="mml:row-label(.)" as="element()*"/>
        <xsl:sequence select="mml:group((mml:aligned(mml:cells(.)[*]),
                                         $label[1][exists(current() ! mml:cells(.)[*])] ! mml:align-point(),
                                         $label))"/>
      </xsl:for-each>
    </math:cases>
  </xsl:function>

  <xsl:function name="mml:align-point" as="element()">
    <math:align-point/>
  </xsl:function>

  <!-- Write cells in a line, with an alignment point between them -->
  <xsl:function name="mml:aligned" as="element()*">
    <xsl:param name="cells" as="element(math:sequence)*"/>
    <xsl:for-each select="$cells">
      <xsl:if test="position() ne 1">
        <math:align-point/>
      </xsl:if>
      <xsl:sequence select="*"/>
    </xsl:for-each>
  </xsl:function>

  <!--
    A table that alternates right and left alignment is an equation on multiple lines. Typst alignment points
    alternate the same way. In "right center left" tables, the relation and the right side are one part.
  -->
  <xsl:template match="mtable" mode="mml:ast" as="element()*">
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
        <xsl:for-each select="*">
          <xsl:variable name="cells" select="mml:cells(.)" as="element()*"/>
          <xsl:if test="position() ne 1">
            <math:linebreak/>
          </xsl:if>
          <xsl:choose>
            <xsl:when test="$centered">
              <xsl:sequence select="$cells[1]/*"/>
              <math:align-point/>
              <xsl:sequence select="$cells[position() gt 1]/*"/>
            </xsl:when>
            <xsl:otherwise>
              <xsl:sequence select="mml:aligned($cells)"/>
            </xsl:otherwise>
          </xsl:choose>
          <xsl:sequence select="mml:row-label(.)"/>
        </xsl:for-each>
      </xsl:when>
      <!-- Lines of an equation can break across pages. Two alignment points before a column align it to the left. -->
      <xsl:when test="count(*) gt $mml:tall-table-rows and $is-equation">
        <xsl:for-each select="*">
          <xsl:if test="position() ne 1">
            <math:linebreak/>
          </xsl:if>
          <math:align-point/>
          <xsl:for-each select="mml:labeled-cells(.)">
            <xsl:if test="position() ne 1">
              <layout:h>
                <type:length>1em</type:length>
              </layout:h>
              <math:align-point/>
              <math:align-point/>
            </xsl:if>
            <xsl:sequence select="mml:or-empty(*)"/>
          </xsl:for-each>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="mml:matrix(., ())"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Enclosures -->

  <xsl:template match="menclose" mode="mml:ast" as="element()*">
    <xsl:variable name="notations" select="tokenize((@notation, 'longdiv')[1])" as="xs:string*"/>
    <xsl:variable name="content" select="mml:argument-row(mml:items(.))" as="element()"/>
    <xsl:variable name="bordered" select="$notations = ('box', 'roundedbox', 'circle')" as="xs:boolean"/>
    <xsl:variable name="sides" as="xs:string*"
                  select="'left'[$notations = ('left', 'longdiv')],
                          'right'[$notations = ('right', 'actuarial', 'madruwb')],
                          'top'[$notations = ('top', 'actuarial', 'longdiv')],
                          'bottom'[$notations = ('bottom', 'madruwb')]"/>
    <xsl:variable name="boxed" as="element()">
      <xsl:choose>
        <xsl:when test="$bordered or exists($sides)">
          <layout:box>
            <code:argument name="stroke">
              <xsl:choose>
                <xsl:when test="$bordered">
                  <type:length>0.5pt</type:length>
                </xsl:when>
                <xsl:otherwise>
                  <type:dictionary>
                    <xsl:for-each select="$sides">
                      <type:pair key="{.}">
                        <type:length>0.5pt</type:length>
                      </type:pair>
                    </xsl:for-each>
                  </type:dictionary>
                </xsl:otherwise>
              </xsl:choose>
            </code:argument>
            <xsl:if test="$notations = ('roundedbox', 'circle')">
              <code:argument name="radius">
                <type:length>0.3em</type:length>
              </code:argument>
            </xsl:if>
            <code:argument name="inset">
              <type:dictionary>
                <type:pair key="x">
                  <type:length>0.2em</type:length>
                </type:pair>
              </type:dictionary>
            </code:argument>
            <code:argument name="outset">
              <type:dictionary>
                <type:pair key="y">
                  <type:length>0.2em</type:length>
                </type:pair>
              </type:dictionary>
            </code:argument>
            <math:equation>
              <xsl:sequence select="$content"/>
            </math:equation>
          </layout:box>
        </xsl:when>
        <xsl:otherwise>
          <xsl:sequence select="$content"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="rooted" select="if ($notations = 'radical') then mml:call('sqrt', $boxed) else $boxed"
                  as="element()"/>
    <xsl:variable name="diagonals" select="'updiagonalstrike', 'downdiagonalstrike'" as="xs:string+"/>
    <xsl:variable name="strikes" as="xs:string*"
                  select="if (every $diagonal in $diagonals satisfies $notations = $diagonal) then 'crossstrike'
                          else $diagonals[. = $notations],
                          ('horizontalstrike', 'verticalstrike')[. = $notations]"/>
    <xsl:sequence select="fold-left($strikes, $rooted, mml:cancel#2)"/>
  </xsl:template>

  <!-- Write a line across content. Without arguments, the line goes up. -->
  <xsl:function name="mml:cancel" as="element()">
    <xsl:param name="content" as="element()"/>
    <xsl:param name="strike" as="xs:string"/>
    <math:cancel>
      <xsl:choose>
        <xsl:when test="$strike = 'crossstrike'">
          <code:argument name="cross">
            <type:bool>true</type:bool>
          </code:argument>
        </xsl:when>
        <xsl:when test="$strike = 'downdiagonalstrike'">
          <code:argument name="inverted">
            <type:bool>true</type:bool>
          </code:argument>
        </xsl:when>
        <xsl:when test="$strike = ('horizontalstrike', 'verticalstrike')">
          <code:argument name="angle">
            <type:angle>{if ($strike = 'horizontalstrike') then 90 else 0}deg</type:angle>
          </code:argument>
        </xsl:when>
      </xsl:choose>
      <xsl:sequence select="$content"/>
    </math:cancel>
  </xsl:function>

</xsl:stylesheet>
