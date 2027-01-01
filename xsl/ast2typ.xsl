<?xml version="1.0" encoding="utf-8"?>
<!--
  Writes the syntax tree of Typst (see ast.xsl) as Typst source. This is the only stylesheet that writes Typst syntax.

  Typst has three modes, see https://typst.app/docs/reference/syntax/. Each of them is an XSLT mode here: markup, code,
  and math. An element is written in the mode of its position. For example, a function call in markup gets a number sign.
  Elements that aren't a part of the syntax tree are an error.
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:ast="com.elovirta.typst.ast"
                xmlns:code="com.elovirta.typst.code"
                xmlns:type="com.elovirta.typst.type"
                xmlns:op="com.elovirta.typst.operator"
                xmlns:model="com.elovirta.typst.model"
                xmlns:text="com.elovirta.typst.text"
                xmlns:layout="com.elovirta.typst.layout"
                xmlns:visualize="com.elovirta.typst.visualize"
                xmlns:introspection="com.elovirta.typst.introspection"
                xmlns:math="com.elovirta.typst.math"
                xmlns:tpl="com.elovirta.typst.template"
                exclude-result-prefixes="#all"
                expand-text="yes"
                version="3.0">

  <xsl:output method="text"/>

  <xsl:mode name="markup" on-no-match="fail"/>
  <xsl:mode name="code" on-no-match="fail"/>
  <xsl:mode name="math" on-no-match="fail"/>

  <!-- Markup -->

  <xsl:template match="model:document" mode="markup">
    <xsl:call-template name="ast:nodes"/>
    <xsl:text>&#xA;</xsl:text>
  </xsl:template>

  <!--
    Write nodes, with a blank line between blocks. A list in a list item stays next to the text before it, because a blank
    line makes the outer list wide. A counter update has no content, so it stays next to the element before it.
  -->
  <xsl:template name="ast:nodes">
    <xsl:param name="nodes" select="ast:body(.)" as="node()*"/>
    <xsl:param name="indent" select="''" as="xs:string" tunnel="yes"/>
    <xsl:variable name="in-item" select="exists(self::model:list.item | self::model:enum.item)" as="xs:boolean"/>
    <xsl:for-each select="$nodes">
      <xsl:variable name="position" select="position()" as="xs:integer"/>
      <xsl:variable name="previous" select="$nodes[$position - 1]" as="node()?"/>
      <xsl:if test="exists($previous) and not(self::code:method) and
                    (ast:is-block(.) or ast:is-block($previous) or
                     $previous/self::code:method/preceding-sibling::node()[1][ast:is-block(.)])">
        <xsl:text>{if ($in-item and (self::model:list or self::model:enum)) then '&#xA;' else '&#xA;&#xA;'}{$indent}</xsl:text>
      </xsl:if>
      <xsl:apply-templates select="." mode="markup"/>
    </xsl:for-each>
  </xsl:template>

  <!-- A paragraph has no position for a label in markup, so an invisible element at its start has it -->
  <xsl:template match="model:par" mode="markup">
    <xsl:call-template name="ast:anchor"/>
    <xsl:apply-templates select="ast:body(.)" mode="#current"/>
  </xsl:template>

  <xsl:template name="ast:anchor">
    <xsl:if test="@label">
      <xsl:text>#metadata(none)</xsl:text>
      <xsl:call-template name="ast:label"/>
    </xsl:if>
  </xsl:template>

  <xsl:template name="ast:label">
    <xsl:variable name="label" as="element(type:label)">
      <type:label>{@label}</type:label>
    </xsl:variable>
    <xsl:text>{'#'[not(ast:is-plain-label($label))]}</xsl:text>
    <xsl:apply-templates select="$label" mode="code"/>
  </xsl:template>

  <!-- The label of a visible element is after a space -->
  <xsl:template match="*[@label][not(self::model:par)]" mode="markup" priority="10">
    <xsl:next-match/>
    <xsl:text>{' '[not(current()/self::introspection:metadata)]}</xsl:text>
    <xsl:call-template name="ast:label"/>
  </xsl:template>

  <xsl:template match="model:heading[every $argument in code:argument satisfies $argument/@name = 'level']" mode="markup">
    <xsl:text>{string-join((1 to xs:integer(code:argument)) ! '=')} </xsl:text>
    <xsl:call-template name="ast:nodes"/>
  </xsl:template>

  <!-- Test if an element is between spaces, or at the start or the end of its parent -->
  <xsl:function name="ast:has-padding" as="xs:boolean">
    <xsl:param name="element" as="element()"/>
    <xsl:variable name="previous" select="$element/preceding-sibling::node()[1][not(self::code:argument)]" as="node()?"/>
    <xsl:variable name="next" select="$element/following-sibling::node()[1]" as="node()?"/>
    <xsl:sequence select="(empty($previous) or exists($previous[self::text()][matches(., '\s$')])) and
                          (empty($next) or exists($next[self::text()][matches(., '^\s')]))"/>
  </xsl:function>

  <!-- Next to a slash, an asterisk starts or ends a comment -->
  <xsl:template match="model:strong[ast:has-padding(.)][not(ancestor::model:strong)][not(matches(ast:text(.), '^/|/$'))]"
                mode="markup">
    <xsl:text>*</xsl:text>
    <xsl:call-template name="ast:nodes"/>
    <xsl:text>*</xsl:text>
  </xsl:template>

  <xsl:template match="model:emph[ast:has-padding(.)][not(ancestor::model:emph)][not(matches(ast:text(.), '^/|/$'))]"
                mode="markup">
    <xsl:text>_</xsl:text>
    <xsl:call-template name="ast:nodes"/>
    <xsl:text>_</xsl:text>
  </xsl:template>

  <xsl:template match="text:raw[empty(code:argument)][ast:has-padding(.)][not(matches(., '[`\n]'))]" mode="markup">
    <xsl:text>`{.}`</xsl:text>
  </xsl:template>

  <xsl:template match="text:linebreak" mode="markup">
    <xsl:text>\ </xsl:text>
  </xsl:template>

  <!-- Without the content block, a list would continue the list before it -->
  <xsl:template match="model:list[preceding-sibling::*[1]/self::model:list] |
                       model:enum[preceding-sibling::*[1]/self::model:enum] |
                       model:terms[preceding-sibling::*[1]/self::model:terms]"
                mode="markup" priority="5">
    <xsl:param name="indent" select="''" as="xs:string" tunnel="yes"/>
    <xsl:text>#block[&#xA;{$indent}</xsl:text>
    <xsl:next-match/>
    <xsl:text>&#xA;{$indent}]</xsl:text>
  </xsl:template>

  <!-- A list with blank lines between items is wide -->
  <xsl:template match="model:list[empty(code:argument)] | model:enum | model:terms" mode="markup">
    <xsl:param name="indent" select="''" as="xs:string" tunnel="yes"/>
    <xsl:variable name="tight" as="xs:boolean"
                  select="every $item in *
                          satisfies count($item/model:par) le 1 and
                                    empty($item/(* except (code:argument | model:par | model:list | model:enum |
                                                           introspection:metadata)))"/>
    <xsl:for-each select="*">
      <xsl:if test="position() ne 1">
        <xsl:text>{if ($tight) then '&#xA;' else '&#xA;&#xA;'}{$indent}</xsl:text>
      </xsl:if>
      <xsl:apply-templates select="." mode="list-item">
        <xsl:with-param name="indent" select="$indent || '  '" as="xs:string" tunnel="yes"/>
      </xsl:apply-templates>
    </xsl:for-each>
  </xsl:template>

  <xsl:mode name="list-item" on-no-match="fail"/>

  <xsl:template match="model:list.item" mode="list-item">
    <xsl:text>- </xsl:text>
    <xsl:call-template name="ast:anchor"/>
    <xsl:call-template name="ast:nodes"/>
  </xsl:template>

  <!-- The only argument is the number -->
  <xsl:template match="model:enum.item" mode="list-item">
    <xsl:text>{if (code:argument) then code:argument || '.' else '+'} </xsl:text>
    <xsl:call-template name="ast:anchor"/>
    <xsl:call-template name="ast:nodes"/>
  </xsl:template>

  <!-- The only argument is the term, and the body is the description -->
  <xsl:template match="model:terms.item" mode="list-item">
    <xsl:text>/ </xsl:text>
    <xsl:apply-templates select="code:argument/type:content/node()" mode="markup"/>
    <xsl:text>: </xsl:text>
    <xsl:call-template name="ast:anchor"/>
    <xsl:call-template name="ast:nodes"/>
  </xsl:template>

  <xsl:template match="text()" mode="markup">
    <xsl:value-of select="ast:escape(.)"/>
  </xsl:template>

  <!-- A colon ends the term in a term list -->
  <xsl:template match="model:terms.item/code:argument//text()" mode="markup">
    <xsl:value-of select="replace(ast:escape(.), ':', '\\:')"/>
  </xsl:template>

  <!-- Escape text for markup, see https://typst.app/docs/reference/syntax/#markup and symbol shorthands -->
  <xsl:function name="ast:escape" as="xs:string">
    <xsl:param name="text" as="xs:string"/>
    <xsl:sequence select="$text
                          => replace('[\\`@#\[\]*_$&lt;~]', '\\$0')
                          => replace('-([\d?])', '\\-$1')
                          => replace('--', '\\-\\-')
                          => replace('\.\.\.', '\\...')
                          => replace('//', '\\/\\/')
                          => replace('^([=+/\-]+)(\s|$)', '\\$1$2')
                          => replace('^(\d+)\.(\s|$)', '$1\\.$2')"/>
  </xsl:function>

  <!--
    Code in markup. Typst reads a period and a letter, a parenthesis, or a semicolon after an expression as a part of the
    expression, so a semicolon ends it.
  -->
  <xsl:template match="*" mode="markup" priority="-0.5">
    <xsl:call-template name="ast:embedded-code"/>
    <xsl:if test="empty(@label) and following-sibling::node()[1][self::text()][matches(., '^(\.\p{L}|[(;])')]">;</xsl:if>
  </xsl:template>

  <!-- Code in markup or math. An expression that could continue after its first part needs parentheses. -->
  <xsl:template name="ast:embedded-code">
    <xsl:variable name="parentheses" select="ast:precedence(.) lt 8" as="xs:boolean"/>
    <xsl:text>#{'('[$parentheses]}</xsl:text>
    <xsl:apply-templates select="." mode="code">
      <xsl:with-param name="code-indent" select="''" as="xs:string" tunnel="yes"/>
    </xsl:apply-templates>
    <xsl:text>{')'[$parentheses]}</xsl:text>
  </xsl:template>

  <!-- Code -->

  <xsl:template match="code:import" mode="code">
    <xsl:text>import {ast:string(@source)}: *</xsl:text>
  </xsl:template>

  <xsl:template match="code:let" mode="code">
    <xsl:text>let {@name} = </xsl:text>
    <xsl:apply-templates select="*" mode="#current"/>
  </xsl:template>

  <xsl:template match="code:show" mode="code">
    <xsl:text>show: </xsl:text>
    <xsl:apply-templates select="*" mode="#current"/>
  </xsl:template>

  <xsl:template match="code:variable" mode="code">
    <xsl:value-of select="@name"/>
  </xsl:template>

  <xsl:template match="code:field" mode="code">
    <xsl:apply-templates select="*" mode="#current"/>
    <xsl:text>.{@name}</xsl:text>
  </xsl:template>

  <!-- The child that isn't an argument is the value that has the method -->
  <xsl:template match="code:method" mode="code">
    <xsl:apply-templates select="* except code:argument" mode="#current"/>
    <xsl:text>.{@name}</xsl:text>
    <xsl:call-template name="ast:items">
      <xsl:with-param name="items" select="code:argument"/>
    </xsl:call-template>
  </xsl:template>

  <!-- Function without a name -->
  <xsl:template match="code:function" mode="code">
    <xsl:variable name="parameters" select="code:parameter/@name" as="attribute()*"/>
    <xsl:value-of select="if (count($parameters) eq 1) then $parameters else '(' || string-join($parameters, ', ') || ')'"/>
    <xsl:text> => </xsl:text>
    <xsl:apply-templates select="* except code:parameter" mode="#current"/>
  </xsl:template>

  <xsl:template match="code:argument" mode="code math">
    <xsl:text>{@name ! (. || ': ')}</xsl:text>
    <xsl:apply-templates select="*" mode="#current"/>
  </xsl:template>

  <!-- Function calls -->

  <xsl:template match="model:* | text:* | layout:* | visualize:* | introspection:* | tpl:*" mode="code">
    <xsl:variable name="body" select="ast:body(.)" as="node()*"/>
    <xsl:variable name="arguments" select="* except $body" as="element()*"/>
    <xsl:value-of select="local-name()"/>
    <xsl:if test="exists($arguments) or empty($body)">
      <xsl:call-template name="ast:items">
        <xsl:with-param name="items" select="$arguments"/>
      </xsl:call-template>
    </xsl:if>
    <xsl:if test="exists($body)">
      <xsl:call-template name="ast:content-block"/>
    </xsl:if>
  </xsl:template>

  <!-- The body of raw text is a string -->
  <xsl:template match="text:raw" mode="code">
    <xsl:text>raw({string-join((ast:string(string-join(text())), code:argument ! ast:code(.)), ', ')})</xsl:text>
  </xsl:template>

  <xsl:function name="ast:code" as="xs:string">
    <xsl:param name="node" as="element()"/>
    <xsl:value-of>
      <xsl:apply-templates select="$node" mode="code"/>
    </xsl:value-of>
  </xsl:function>

  <xsl:template match="model:list.item" mode="code">
    <xsl:call-template name="ast:content-block"/>
  </xsl:template>

  <!-- A table cell with only content needs no function call -->
  <xsl:template match="model:table.cell" mode="code">
    <xsl:variable name="content" as="xs:string">
      <xsl:value-of>
        <xsl:choose>
          <xsl:when test="code:argument[not(@name)]">
            <xsl:apply-templates select="code:argument[not(@name)]" mode="#current"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:call-template name="ast:content-block"/>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:value-of>
    </xsl:variable>
    <xsl:variable name="arguments" select="code:argument[@name] ! ast:code(.), $content" as="xs:string+"/>
    <xsl:text>{if (count($arguments) eq 1) then $content else 'table.cell(' || string-join($arguments, ', ') || ')'}</xsl:text>
  </xsl:template>

  <!-- Write the body of an element as content, with the brackets on separate lines if it has more than one paragraph -->
  <xsl:template name="ast:content-block">
    <xsl:variable name="body" select="ast:body(.)" as="node()*"/>
    <xsl:variable name="blocks" select="$body[ast:is-block(.)]" as="element()*"/>
    <xsl:variable name="break" select="if (count($body[self::*]) eq 1 and $blocks/self::model:par or empty($blocks)) then '' else '&#xA;'"
                  as="xs:string"/>
    <xsl:text>[{$break}</xsl:text>
    <xsl:if test="self::model:table.cell or self::model:list.item">
      <xsl:call-template name="ast:anchor"/>
    </xsl:if>
    <xsl:call-template name="ast:nodes">
      <xsl:with-param name="nodes" select="$body"/>
      <xsl:with-param name="indent" select="''" as="xs:string" tunnel="yes"/>
    </xsl:call-template>
    <xsl:text>{$break}]</xsl:text>
  </xsl:template>

  <!-- Write items in parentheses, with a comma between them -->
  <xsl:template name="ast:items">
    <xsl:param name="items" select="*" as="element()*"/>
    <xsl:param name="code-indent" select="''" as="xs:string" tunnel="yes"/>
    <xsl:variable name="inner-indent" select="if ($items/@break) then $code-indent || '  ' else $code-indent" as="xs:string"/>
    <xsl:text>(</xsl:text>
    <xsl:for-each select="$items">
      <xsl:if test="position() ne 1">,</xsl:if>
      <xsl:choose>
        <xsl:when test="@break">&#xA;{$inner-indent}</xsl:when>
        <xsl:when test="position() ne 1">
          <xsl:text> </xsl:text>
        </xsl:when>
      </xsl:choose>
      <xsl:apply-templates select="." mode="#current">
        <xsl:with-param name="code-indent" select="$inner-indent" as="xs:string" tunnel="yes"/>
      </xsl:apply-templates>
    </xsl:for-each>
    <xsl:if test="$items/@break">,&#xA;{$code-indent}</xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <!-- Values -->

  <xsl:template match="type:str" mode="code">
    <xsl:value-of select="ast:string(.)"/>
  </xsl:template>

  <xsl:function name="ast:string" as="xs:string">
    <xsl:param name="text" as="xs:string"/>
    <xsl:variable name="escaped" select="replace($text, '[\\&quot;]', '\\$0')" as="xs:string"/>
    <xsl:sequence select="'&quot;' ||
                          $escaped => replace('\r', '') => replace('\n', '\\n') => replace('\t', '\\t') ||
                          '&quot;'"/>
  </xsl:function>

  <xsl:template match="type:int | type:bool | type:length | type:ratio | type:angle | type:fraction" mode="code">
    <xsl:value-of select="."/>
  </xsl:template>

  <xsl:template match="type:none | type:auto" mode="code">
    <xsl:value-of select="local-name()"/>
  </xsl:template>

  <!-- Test if a label can be written in angle brackets -->
  <xsl:function name="ast:is-plain-label" as="xs:boolean">
    <xsl:param name="label" as="element(type:label)"/>
    <xsl:sequence select="matches($label, '^[\p{L}\p{N}_.:\-]*[\p{L}\p{N}_\-]$')"/>
  </xsl:function>

  <xsl:template match="type:label" mode="code">
    <xsl:text>label({ast:string(.)})</xsl:text>
  </xsl:template>

  <xsl:template match="type:label[ast:is-plain-label(.)]" mode="code">
    <xsl:text>&lt;{.}></xsl:text>
  </xsl:template>

  <xsl:template match="type:content" mode="code">
    <xsl:call-template name="ast:content-block"/>
  </xsl:template>

  <xsl:template match="type:array | type:dictionary" mode="code">
    <xsl:call-template name="ast:items"/>
  </xsl:template>

  <!-- An array with one item needs a comma, because parentheses alone only group -->
  <xsl:template match="type:array[count(*) eq 1][not(*/@break)]" mode="code">
    <xsl:text>(</xsl:text>
    <xsl:apply-templates select="*" mode="#current"/>
    <xsl:text>,)</xsl:text>
  </xsl:template>

  <xsl:template match="type:dictionary[empty(*)]" mode="code">
    <xsl:text>(:)</xsl:text>
  </xsl:template>

  <xsl:template match="type:pair" mode="code">
    <xsl:text>{@key}: </xsl:text>
    <xsl:apply-templates select="*" mode="#current"/>
  </xsl:template>

  <!-- Operators -->

  <!--
    All operators of Typst, with their precedence and their number of operands. An operator with a higher precedence
    applies first. For more operands, nest the operators. Typst starts from the left, so a + b + c is an add of (a + b)
    and c.
  -->
  <xsl:variable name="ast:operators" as="map(xs:string, map(xs:string, item()))" select="map{
    'negate':          map{ 'symbol': '-',      'precedence': 7, 'operands': 1 },
    'plus':            map{ 'symbol': '+',      'precedence': 7, 'operands': 1 },
    'multiply':        map{ 'symbol': '*',      'precedence': 6, 'operands': 2 },
    'divide':          map{ 'symbol': '/',      'precedence': 6, 'operands': 2 },
    'add':             map{ 'symbol': '+',      'precedence': 5, 'operands': 2 },
    'subtract':        map{ 'symbol': '-',      'precedence': 5, 'operands': 2 },
    'eq':              map{ 'symbol': '==',     'precedence': 4, 'operands': 2 },
    'ne':              map{ 'symbol': '!=',     'precedence': 4, 'operands': 2 },
    'lt':              map{ 'symbol': '&lt;',      'precedence': 4, 'operands': 2 },
    'le':              map{ 'symbol': '&lt;=',     'precedence': 4, 'operands': 2 },
    'gt':              map{ 'symbol': '>',      'precedence': 4, 'operands': 2 },
    'ge':              map{ 'symbol': '>=',     'precedence': 4, 'operands': 2 },
    'in':              map{ 'symbol': 'in',     'precedence': 4, 'operands': 2 },
    'not-in':          map{ 'symbol': 'not in', 'precedence': 4, 'operands': 2 },
    'not':             map{ 'symbol': 'not ',   'precedence': 3, 'operands': 1 },
    'and':             map{ 'symbol': 'and',    'precedence': 3, 'operands': 2 },
    'or':              map{ 'symbol': 'or',     'precedence': 2, 'operands': 2 },
    'assign':          map{ 'symbol': '=',      'precedence': 1, 'operands': 2 },
    'add-assign':      map{ 'symbol': '+=',     'precedence': 1, 'operands': 2 },
    'subtract-assign': map{ 'symbol': '-=',     'precedence': 1, 'operands': 2 },
    'multiply-assign': map{ 'symbol': '*=',     'precedence': 1, 'operands': 2 },
    'divide-assign':   map{ 'symbol': '/=',     'precedence': 1, 'operands': 2 }
  }"/>

  <xsl:template match="op:*" mode="code">
    <xsl:variable name="operator" select="$ast:operators(local-name())" as="map(xs:string, item())?"/>
    <xsl:choose>
      <xsl:when test="empty($operator)">
        <xsl:sequence select="error(xs:QName('ast:unknown-operator'), 'Unknown operator ' || name())"/>
      </xsl:when>
      <xsl:when test="count(*) ne $operator ?operands">
        <xsl:sequence select="error(xs:QName('ast:operand-count'), name() || ' can''t have ' || count(*) || ' operands')"/>
      </xsl:when>
      <xsl:when test="count(*) eq 1">
        <xsl:text>{$operator ?symbol}</xsl:text>
        <xsl:apply-templates select="*" mode="#current"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="*[1]" mode="#current"/>
        <xsl:text> {$operator ?symbol} </xsl:text>
        <xsl:apply-templates select="*[2]" mode="#current"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!--
    Precedence of an expression, from 0 to 8. A number or a length can be negative. A function extends as far as possible,
    and other expressions are never split.
  -->
  <xsl:function name="ast:precedence" as="xs:integer">
    <xsl:param name="expression" as="element()"/>
    <xsl:sequence select="
      if ($expression/self::op:*) then ($ast:operators(local-name($expression)) ?precedence, 8)[1]
      else if ($expression/self::code:function) then 0
      else if ($expression[self::type:int or self::type:length or self::type:ratio or
                           self::type:angle or self::type:fraction][starts-with(., '-')])
      then $ast:operators ?negate ?precedence
      else 8"/>
  </xsl:function>

  <!-- Parentheses for expressions that would otherwise be split -->
  <xsl:template match="op:*/*[ast:precedence(.) lt ast:precedence(..)] |
                       op:*/*[ast:precedence(.) eq ast:precedence(..)][preceding-sibling::* or count(../*) eq 1] |
                       (code:method | code:field)/*[not(self::code:argument)][ast:precedence(.) lt 8]"
                mode="code" priority="2">
    <xsl:text>(</xsl:text>
    <xsl:next-match/>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <!-- Math. Spaces between nodes keep them separate, because adjacent letters are a name. -->

  <!-- An equation needs a function call only for arguments that the dollar signs can't express -->
  <xsl:template match="math:equation[code:argument[not(@name = 'block')]]" mode="code" priority="1">
    <xsl:text>math.equation({string-join(code:argument ! (ast:code(.) || ', '))}</xsl:text>
    <xsl:next-match/>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <!-- Spaces inside the dollar signs make a block equation -->
  <xsl:template match="math:equation" mode="code">
    <xsl:variable name="space" select="if (ast:is-block(.)) then ' ' else ''" as="xs:string"/>
    <xsl:text>${$space}</xsl:text>
    <xsl:call-template name="ast:math-nodes"/>
    <xsl:text>{$space}$</xsl:text>
  </xsl:template>

  <xsl:template match="math:equation[every $argument in code:argument satisfies $argument/@name = 'block']" mode="markup">
    <xsl:apply-templates select="." mode="code"/>
  </xsl:template>

  <xsl:template match="math:sequence" mode="math">
    <xsl:call-template name="ast:math-nodes"/>
  </xsl:template>

  <xsl:template name="ast:math-nodes">
    <xsl:for-each select="* except code:argument">
      <xsl:if test="position() ne 1 and not(self::math:align-point and preceding-sibling::*[1]/self::math:align-point)">
        <xsl:text> </xsl:text>
      </xsl:if>
      <xsl:apply-templates select="." mode="math"/>
    </xsl:for-each>
  </xsl:template>

  <!-- Characters, without spaces between them -->
  <xsl:template match="math:symbol" mode="math">
    <xsl:for-each select="string-to-codepoints(.)">
      <xsl:variable name="c" select="codepoints-to-string(.)" as="xs:string"/>
      <xsl:choose>
        <!-- Typst ignores a no-break space outside a string -->
        <xsl:when test="$c = '&#xA0;'">"&#xA0;"</xsl:when>
        <!-- ASCII punctuation, fences, and roots are syntax. Some fences are not in the categories Ps and Pe. -->
        <xsl:when test="(. lt 128 and not(matches($c, '[A-Za-z0-9 ]'))) or matches($c, '[\p{Ps}\p{Pe}⌈-⌋⌜-⌟⎰⎱√∛∜‖]')">
          <xsl:text>\{$c}</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>{$c}</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="math:number" mode="math">
    <xsl:value-of select="."/>
  </xsl:template>

  <!-- Name that is defined in math, such as sin or arrow.l -->
  <xsl:template match="math:variable" mode="math">
    <xsl:value-of select="@name"/>
  </xsl:template>

  <xsl:template match="math:align-point" mode="math">
    <xsl:text>&amp;</xsl:text>
  </xsl:template>

  <xsl:template match="math:linebreak" mode="math">
    <xsl:text>\</xsl:text>
  </xsl:template>

  <!-- Content between delimiters that Typst scales -->
  <xsl:template match="math:delimited" mode="math">
    <xsl:value-of select="@open"/>
    <xsl:call-template name="ast:math-nodes"/>
    <xsl:value-of select="@close"/>
  </xsl:template>

  <xsl:template match="math:primes" mode="math">
    <xsl:apply-templates select="*" mode="#current"/>
    <xsl:value-of select="string-join((1 to @count) ! '''')"/>
  </xsl:template>

  <xsl:template match="math:*" mode="math">
    <xsl:text>{local-name()}</xsl:text>
    <xsl:call-template name="ast:math-arguments"/>
  </xsl:template>

  <!-- The full name, because a template can have its own function with the name display -->
  <xsl:template match="math:display" mode="math">
    <xsl:text>std.math.display</xsl:text>
    <xsl:call-template name="ast:math-arguments"/>
  </xsl:template>

  <!-- Functions of other libraries are not in the scope of math -->
  <xsl:template match="layout:*" mode="math">
    <xsl:text>std.{local-name()}</xsl:text>
    <xsl:call-template name="ast:math-arguments"/>
  </xsl:template>

  <!-- Rows of a matrix have semicolons between them, and cells of a row have commas -->
  <xsl:template name="ast:math-arguments">
    <xsl:text>(</xsl:text>
    <xsl:for-each select="*">
      <xsl:if test="position() ne 1">
        <xsl:text>{if (self::math:row and preceding-sibling::*[1]/self::math:row) then ';' else ','} </xsl:text>
      </xsl:if>
      <xsl:apply-templates select="." mode="math"/>
    </xsl:for-each>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template match="math:row" mode="math">
    <xsl:for-each select="*">
      <xsl:if test="position() ne 1">, </xsl:if>
      <xsl:apply-templates select="." mode="#current"/>
    </xsl:for-each>
  </xsl:template>

  <!-- A string is the same in math and in code -->
  <xsl:template match="type:str" mode="math" priority="1">
    <xsl:apply-templates select="." mode="code"/>
  </xsl:template>

  <xsl:template match="code:variable | type:* | op:* | math:equation" mode="math">
    <xsl:call-template name="ast:embedded-code"/>
  </xsl:template>

</xsl:stylesheet>
