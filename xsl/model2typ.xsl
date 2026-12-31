<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                exclude-result-prefixes="xs typ"
                xpath-default-namespace="com.elovirta.typst"
                version="3.0">

  <xsl:output method="text"/>

  <xsl:key name="typ:target" match="*[@label][not(self::link | self::ref)]" use="@label"/>
  <xsl:key name="typ:reference" match="link[@label] | ref[@label]" use="@label"/>

  <xsl:template match="/">
    <xsl:apply-templates select="*"/>
  </xsl:template>

  <xsl:template match="document">
    <xsl:call-template name="blocks"/>
    <xsl:text>&#xA;</xsl:text>
  </xsl:template>

  <!-- Block -->

  <xsl:function name="typ:is-block" as="xs:boolean">
    <xsl:param name="node" as="node()"/>
    <xsl:sequence select="exists($node[self::par | self::heading | self::figure | self::list | self::enum | self::terms |
                                       self::note | self::table | self::outline | self::index | self::introduction |
                                       self::raw[@block = 'true'] | self::quote[@block = 'true'] |
                                       self::image[@block = 'true'] | self::flag[@block = 'true'] | self::math[@block = 'true'] | self::display])"/>
  </xsl:function>

  <!--
    Write the content of a container, with a blank line between blocks.
    Lists that follow a paragraph in a list item stay next to it, because a blank line makes the list wide.
  -->
  <xsl:template name="blocks">
    <xsl:param name="indent" select="0" as="xs:integer" tunnel="yes"/>
    <xsl:variable name="container" select="." as="element()"/>
    <xsl:for-each-group select="node() except (attribution | symbol)"
                        group-adjacent="if (typ:is-block(.)) then generate-id(.) else ''">
      <xsl:if test="position() ne 1">
        <xsl:value-of select="if ($container/self::item and self::*[self::list | self::enum])
                              then '&#xA;'
                              else '&#xA;&#xA;'"/>
        <xsl:value-of select="typ:indent($indent)"/>
      </xsl:if>
      <xsl:choose>
        <xsl:when test="self::list[preceding-sibling::*[1]/self::list] or
                        self::enum[preceding-sibling::*[1]/self::enum] or
                        self::terms[not(@role)][preceding-sibling::*[1]/self::terms[not(@role)]]">
          <xsl:text>#block[&#xA;</xsl:text>
          <xsl:value-of select="typ:indent($indent)"/>
          <xsl:apply-templates select="."/>
          <xsl:text>&#xA;</xsl:text>
          <xsl:value-of select="typ:indent($indent)"/>
          <xsl:text>]</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:apply-templates select="current-group()"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each-group>
  </xsl:template>

  <!-- Write a container as a content block -->
  <xsl:template name="content-block">
    <xsl:variable name="inline" select="count(*) le 1 and not(* except par) or
                                        not(node()[typ:is-block(.)])" as="xs:boolean"/>
    <xsl:text>[</xsl:text>
    <xsl:if test="not($inline)">
      <xsl:text>&#xA;</xsl:text>
    </xsl:if>
    <xsl:call-template name="anchor"/>
    <xsl:call-template name="blocks">
      <xsl:with-param name="indent" select="0" as="xs:integer" tunnel="yes"/>
    </xsl:call-template>
    <xsl:if test="not($inline)">
      <xsl:text>&#xA;</xsl:text>
    </xsl:if>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <!-- Write a container as a content block with the brackets on separate lines -->
  <xsl:template name="body-block">
    <xsl:text>[&#xA;</xsl:text>
    <xsl:call-template name="blocks">
      <xsl:with-param name="indent" select="0" as="xs:integer" tunnel="yes"/>
    </xsl:call-template>
    <xsl:text>&#xA;]</xsl:text>
  </xsl:template>

  <xsl:template match="heading">
    <xsl:if test="@kind = ('part', 'chapter') and not(preceding::heading/@kind = ('part', 'chapter'))">
      <xsl:text>#show: main-matter&#xA;&#xA;</xsl:text>
    </xsl:if>
    <xsl:choose>
      <xsl:when test="@outlined = 'false' and @role">
        <xsl:value-of select="'#section-title(' || typ:string(@role) || ', level: ' || @level || ')['"/>
        <xsl:apply-templates/>
        <xsl:text>]</xsl:text>
      </xsl:when>
      <xsl:when test="@outlined = 'false'">
        <xsl:text>#heading(level: </xsl:text>
        <xsl:value-of select="@level"/>
        <xsl:text>, outlined: false)[</xsl:text>
        <xsl:apply-templates/>
        <xsl:text>]</xsl:text>
      </xsl:when>
      <xsl:when test="@supplement">
        <xsl:text>#heading(level: </xsl:text>
        <xsl:value-of select="@level"/>
        <xsl:value-of select="', supplement: chapter-label(' || typ:string(@kind) || ', ' || typ:string(@number) || ', ['"/>
        <xsl:value-of select="typ:escape(@supplement)"/>
        <xsl:text>]))[</xsl:text>
        <xsl:apply-templates/>
        <xsl:text>]</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="string-join((1 to @level) ! '=')"/>
        <xsl:text> </xsl:text>
        <xsl:apply-templates/>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="label"/>
  </xsl:template>

  <xsl:template match="introduction">
    <xsl:value-of select="'#chapter-introduction(kind: ' || typ:string(@kind) || ')'"/>
    <xsl:choose>
      <xsl:when test="node()">
        <xsl:call-template name="body-block"/>
      </xsl:when>
      <xsl:otherwise>[]</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="par">
    <xsl:call-template name="anchor"/>
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="par[@role]" priority="5">
    <xsl:text>#block-element(</xsl:text>
    <xsl:value-of select="typ:string(@role)"/>
    <xsl:text>)[</xsl:text>
    <xsl:next-match/>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template match="figure">
    <xsl:text>#figure(kind: </xsl:text>
    <xsl:value-of select="@kind"/>
    <xsl:if test="caption">
      <xsl:text>, caption: [</xsl:text>
      <xsl:apply-templates select="caption/node()"/>
      <xsl:text>]</xsl:text>
    </xsl:if>
    <xsl:if test="empty(caption)">
      <xsl:text>, numbering: none, outlined: false</xsl:text>
    </xsl:if>
    <xsl:text>)</xsl:text>
    <xsl:for-each select="content">
      <xsl:call-template name="body-block"/>
    </xsl:for-each>
    <xsl:call-template name="label"/>
  </xsl:template>

  <xsl:template match="note">
    <xsl:value-of select="if (@role = 'hazardstatement') then '#hazard-statement' else '#note'"/>
    <xsl:text>(type: </xsl:text>
    <xsl:value-of select="typ:string(@type)"/>
    <xsl:text>, label: [</xsl:text>
    <xsl:value-of select="typ:escape(@label-text)"/>
    <xsl:text>]</xsl:text>
    <xsl:for-each select="symbol">
      <xsl:text>, symbol: </xsl:text>
      <xsl:call-template name="content-block"/>
    </xsl:for-each>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="body-block"/>
    <xsl:call-template name="label-if-referenced"/>
  </xsl:template>

  <xsl:template match="quote[@block = 'true']">
    <xsl:text>#quote(block: true</xsl:text>
    <xsl:for-each select="attribution">
      <xsl:text>, attribution: [</xsl:text>
      <xsl:apply-templates/>
      <xsl:text>]</xsl:text>
    </xsl:for-each>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="body-block"/>
    <xsl:call-template name="label-if-referenced"/>
  </xsl:template>

  <xsl:template match="outline">
    <xsl:choose>
      <xsl:when test="@target = 'image'">#list-of-figures</xsl:when>
      <xsl:when test="@target = 'table'">#list-of-tables</xsl:when>
      <xsl:otherwise>#table-of-contents</xsl:otherwise>
    </xsl:choose>
    <xsl:text>(</xsl:text>
    <xsl:if test="@title">
      <xsl:text>title: [</xsl:text>
      <xsl:value-of select="typ:escape(@title)"/>
      <xsl:text>]</xsl:text>
    </xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template match="index">
    <xsl:text>#index-list(title: [</xsl:text>
    <xsl:value-of select="typ:escape(@title)"/>
    <xsl:text>], see: </xsl:text>
    <xsl:value-of select="typ:string(@see)"/>
    <xsl:text>, see-also: </xsl:text>
    <xsl:value-of select="typ:string(@see-also)"/>
    <xsl:text>, (&#xA;</xsl:text>
    <xsl:for-each select="group">
      <xsl:text>  (label: [</xsl:text>
      <xsl:value-of select="typ:escape(@title)"/>
      <xsl:text>], entries: (&#xA;</xsl:text>
      <xsl:apply-templates select="entry">
        <xsl:with-param name="indent" select="2" as="xs:integer" tunnel="yes"/>
      </xsl:apply-templates>
      <xsl:text>  )),&#xA;</xsl:text>
    </xsl:for-each>
    <xsl:text>))</xsl:text>
  </xsl:template>

  <xsl:key name="typ:index-reference" match="target[@ref]" use="@ref"/>

  <xsl:template match="entry">
    <xsl:param name="indent" as="xs:integer" tunnel="yes"/>
    <xsl:value-of select="typ:indent($indent)"/>
    <xsl:text>(body: </xsl:text>
    <xsl:call-template name="index-text"/>
    <xsl:text>, keys: (</xsl:text>
    <xsl:value-of select="key/@value ! (typ:string(.) || ',')" separator=" "/>
    <xsl:text>)</xsl:text>
    <xsl:if test="exists(key('typ:index-reference', @ref))">
      <xsl:text>, id: </xsl:text>
      <xsl:value-of select="typ:string(@ref)"/>
    </xsl:if>
    <xsl:for-each select="see | see-also">
      <xsl:value-of select="', ' || local-name() || ': ('"/>
      <xsl:for-each select="target">
        <xsl:if test="position() ne 1">
          <xsl:text> </xsl:text>
        </xsl:if>
        <xsl:text>(body: </xsl:text>
        <xsl:call-template name="index-text"/>
        <xsl:value-of select="', id: ' || (if (@ref) then typ:string(@ref) else 'none') || '),'"/>
      </xsl:for-each>
      <xsl:text>)</xsl:text>
    </xsl:for-each>
    <xsl:if test="entry">
      <xsl:text>, entries: (&#xA;</xsl:text>
      <xsl:apply-templates select="entry">
        <xsl:with-param name="indent" select="$indent + 1" as="xs:integer" tunnel="yes"/>
      </xsl:apply-templates>
      <xsl:value-of select="typ:indent($indent)"/>
      <xsl:text>)</xsl:text>
    </xsl:if>
    <xsl:text>),&#xA;</xsl:text>
  </xsl:template>

  <xsl:template name="index-text">
    <xsl:text>[</xsl:text>
    <xsl:for-each select="text">
      <xsl:if test="position() ne 1">
        <xsl:text>, </xsl:text>
      </xsl:if>
      <xsl:apply-templates/>
    </xsl:for-each>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template match="raw[@block = 'true']" priority="10">
    <xsl:value-of select="if (@role) then '#code-block(' || typ:string(@role) || ', ' else '#raw('"/>
    <xsl:value-of select="typ:string(.)"/>
    <xsl:value-of select="if (not(@role)) then ', block: true' else if (@line-numbers) then ', line-numbers: true' else ()"/>
    <xsl:if test="@lang">
      <xsl:text>, lang: </xsl:text>
      <xsl:value-of select="typ:string(@lang)"/>
    </xsl:if>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="label-if-referenced"/>
  </xsl:template>

  <xsl:template match="list | enum | terms">
    <xsl:param name="indent" select="0" as="xs:integer" tunnel="yes"/>
    <xsl:variable name="tight" as="xs:boolean"
                  select="every $item in item/(self::*[not(description)] | description)
                          satisfies count($item/par) le 1 and empty($item/* except $item/(par | list | enum | anchor | index-marker))"/>
    <xsl:for-each select="item">
      <xsl:if test="position() ne 1">
        <xsl:value-of select="if ($tight) then '&#xA;' else '&#xA;&#xA;'"/>
        <xsl:value-of select="typ:indent($indent)"/>
      </xsl:if>
      <xsl:apply-templates select=".">
        <xsl:with-param name="indent" select="$indent + 1" as="xs:integer" tunnel="yes"/>
      </xsl:apply-templates>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="terms[@role]" priority="10">
    <xsl:value-of select="'#block-element(' || typ:string(@role) || ')[&#xA;'"/>
    <xsl:next-match>
      <xsl:with-param name="indent" select="0" as="xs:integer" tunnel="yes"/>
    </xsl:next-match>
    <xsl:text>&#xA;]</xsl:text>
  </xsl:template>

  <xsl:template match="list[@marker = 'none']" priority="10">
    <xsl:text>#list(marker: none, body-indent: 0pt</xsl:text>
    <xsl:for-each select="item">
      <xsl:text>, </xsl:text>
      <xsl:call-template name="content-block"/>
    </xsl:for-each>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template match="list/item">
    <xsl:text>- </xsl:text>
    <xsl:call-template name="anchor"/>
    <xsl:call-template name="blocks"/>
  </xsl:template>

  <xsl:template match="enum/item">
    <xsl:value-of select="if (../@start and empty(preceding-sibling::item)) then ../@start || '. ' else '+ '"/>
    <xsl:call-template name="anchor"/>
    <xsl:call-template name="blocks"/>
  </xsl:template>

  <xsl:template match="terms/item">
    <xsl:text>/ </xsl:text>
    <xsl:apply-templates select="term/node()"/>
    <xsl:text>: </xsl:text>
    <xsl:call-template name="anchor"/>
    <xsl:for-each select="description">
      <xsl:call-template name="blocks"/>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="table">
    <xsl:text>#dita-table(&#xA;  columns: (</xsl:text>
    <xsl:variable name="columns" select="tokenize(@columns)" as="xs:string*"/>
    <xsl:value-of select="$columns" separator=", "/>
    <xsl:if test="count($columns) eq 1">,</xsl:if>
    <xsl:text>),&#xA;</xsl:text>
    <xsl:if test="header/row">
      <xsl:value-of select="'  header-rows: ' || count(header/row) || ',&#xA;'"/>
    </xsl:if>
    <xsl:if test="*/row/cell/@rules">
      <xsl:text>  stroke: none,&#xA;</xsl:text>
    </xsl:if>
    <xsl:if test="header/row">
      <xsl:text>  table.header(&#xA;</xsl:text>
      <xsl:apply-templates select="header/row">
        <xsl:with-param name="row-indent" select="2" as="xs:integer"/>
      </xsl:apply-templates>
      <xsl:text>  ),&#xA;</xsl:text>
    </xsl:if>
    <xsl:apply-templates select="body/row"/>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="label-if-referenced"/>
  </xsl:template>

  <xsl:template match="row">
    <xsl:param name="row-indent" select="1" as="xs:integer"/>
    <xsl:if test="cell">
      <xsl:value-of select="typ:indent($row-indent)"/>
      <xsl:for-each select="cell">
        <xsl:if test="position() ne 1">
          <xsl:text> </xsl:text>
        </xsl:if>
        <xsl:apply-templates select="."/>
        <xsl:text>,</xsl:text>
      </xsl:for-each>
      <xsl:text>&#xA;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="cell">
    <xsl:variable name="arguments" as="xs:string*"
                  select="(@colspan, @rowspan, @align) ! (name() || ': ' || .), @fill ! ('fill: rgb(' || typ:string(.) || ')'),
                          @rules[normalize-space()] ! ('stroke: table-rules(' || string-join(tokenize(.) ! typ:string(.), ', ') || ')')"/>
    <xsl:variable name="content">
      <!-- Typst ignores show rules for table.header in PDF output, so the template styles each header cell -->
      <xsl:if test="@rotate">rotate(-90deg, reflow: true, </xsl:if>
      <xsl:if test="ancestor::header or @header">header-cell</xsl:if>
      <xsl:call-template name="content-block"/>
      <xsl:if test="@rotate">)</xsl:if>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="exists($arguments)">
        <xsl:text>table.cell(</xsl:text>
        <xsl:value-of select="$arguments, $content" separator=", "/>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$content"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="display">
    <xsl:variable name="nested" as="xs:boolean"
                  select="exists(ancestor::*[self::item or self::cell or self::content or self::note or self::quote or
                                             self::flag or self::display])"/>
    <xsl:text>#display(</xsl:text>
    <xsl:value-of select="@scale ! ('scale: ' || . || '%'),
                          @frame ! ('frame: ' || typ:string(.)),
                          @orient ! ('landscape: ' || (if ($nested) then '&quot;rotate&quot;' else '&quot;page&quot;'))"
                  separator=", "/>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="body-block"/>
  </xsl:template>

  <!-- Inline -->

  <xsl:function name="typ:has-padding" as="xs:boolean">
    <xsl:param name="current" as="element()"/>
    <xsl:sequence select="(empty($current/preceding-sibling::node()) or exists($current/preceding-sibling::node()[1][. instance of text()][matches(., '\s$')])) and
                          (empty($current/following-sibling::node()) or exists($current/following-sibling::node()[1][. instance of text()][matches(., '^\s')]))"/>
  </xsl:function>

  <!--
    End a function call in markup.
    Typst reads a period and a letter, a parenthesis, or a semicolon after a call as a part of the call.
  -->
  <xsl:template name="end-call">
    <xsl:if test="matches(following-sibling::node()[1][self::text()], '^(\.\p{L}|[(;])')">
      <xsl:text>;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="call">
    <xsl:param name="function" as="xs:string"/>
    <xsl:if test="node()">
      <xsl:text>#</xsl:text>
      <xsl:value-of select="$function"/>
      <xsl:text>[</xsl:text>
      <xsl:apply-templates/>
      <xsl:text>]</xsl:text>
      <xsl:call-template name="end-call"/>
    </xsl:if>
  </xsl:template>

  <xsl:template match="link[@label][exists(key('typ:target', @label))]" priority="10">
    <xsl:variable name="target" select="key('typ:target', @label)[1]" as="element()"/>
    <xsl:text>#link(</xsl:text>
    <xsl:value-of select="typ:label(@label)"/>
    <xsl:text>)[</xsl:text>
    <xsl:choose>
      <xsl:when test="normalize-space()">
        <xsl:apply-templates/>
      </xsl:when>
      <!-- The source of an equation must not be escaped -->
      <xsl:when test="$target[self::heading or caption]/descendant::math">
        <xsl:apply-templates select="$target/(self::heading/node() | caption/node())[not(self::footnote)]"/>
      </xsl:when>
      <xsl:when test="$target/self::heading">
        <xsl:value-of select="typ:escape($target)"/>
      </xsl:when>
      <xsl:when test="$target/term">
        <xsl:value-of select="typ:escape($target/term)"/>
      </xsl:when>
      <xsl:when test="$target/caption">
        <xsl:value-of select="typ:escape($target/caption)"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="typ:escape(@label)"/>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>]</xsl:text>
    <xsl:call-template name="page-reference"/>
    <xsl:call-template name="end-call"/>
  </xsl:template>

  <xsl:template name="page-reference">
    <xsl:if test="@page">
      <xsl:text>#page-reference(</xsl:text>
      <xsl:value-of select="typ:label(@label)"/>
      <xsl:text>)</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="link[@dest]">
    <xsl:text>#link(</xsl:text>
    <xsl:value-of select="typ:string(@dest)"/>
    <xsl:text>)</xsl:text>
    <xsl:if test="normalize-space() or image">
      <xsl:text>[</xsl:text>
      <xsl:apply-templates/>
      <xsl:text>]</xsl:text>
    </xsl:if>
    <xsl:call-template name="end-call"/>
  </xsl:template>

  <!-- Typst writes the number of an equation in a reference -->
  <xsl:template match="link[@label][not(normalize-space())][key('typ:target', @label)[1]/self::math[number]]"
                priority="20">
    <xsl:text>#ref(</xsl:text>
    <xsl:value-of select="typ:label(@label)"/>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="page-reference"/>
    <xsl:call-template name="end-call"/>
  </xsl:template>

  <!-- Typst stops at a link to a label that doesn't exist -->
  <xsl:template match="link">
    <xsl:message>
      <xsl:processing-instruction name="level">WARN</xsl:processing-instruction>
      <xsl:text>Link target '</xsl:text>
      <xsl:value-of select="@label"/>
      <xsl:text>' is not in the output, writing link text without a link.</xsl:text>
    </xsl:message>
    <xsl:apply-templates/>
  </xsl:template>

  <!-- Reference with a generated number, which Typst supports only for elements with a number -->
  <xsl:template match="ref[key('typ:target', @label)[1]/self::figure/caption]">
    <xsl:text>#ref(</xsl:text>
    <xsl:value-of select="typ:label(@label)"/>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="page-reference"/>
    <xsl:call-template name="end-call"/>
  </xsl:template>

  <xsl:template match="ref">
    <xsl:choose>
      <xsl:when test="exists(key('typ:target', @label))">
        <xsl:text>#link(</xsl:text>
        <xsl:value-of select="typ:label(@label)"/>
        <xsl:text>)[</xsl:text>
        <xsl:apply-templates/>
        <xsl:text>]</xsl:text>
        <xsl:call-template name="page-reference"/>
        <xsl:call-template name="end-call"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="raw">
    <xsl:choose>
      <xsl:when test="not(string(.))"/>
      <xsl:when test="(@role or typ:has-padding(.)) and not(matches(., '[`\n]'))">
        <xsl:text>`</xsl:text>
        <xsl:value-of select="."/>
        <xsl:text>`</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>#raw(</xsl:text>
        <xsl:value-of select="typ:string(.)"/>
        <xsl:text>)</xsl:text>
        <xsl:call-template name="end-call"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="strong | emph">
    <xsl:variable name="marker" select="if (self::strong) then '*' else '_'" as="xs:string"/>
    <xsl:variable name="nested" as="xs:boolean"
                  select="exists(if (self::strong) then ancestor::strong else ancestor::emph)"/>
    <xsl:choose>
      <xsl:when test="empty(node())"/>
      <!-- Next to a slash, an asterisk starts or ends a comment -->
      <xsl:when test="typ:has-padding(.) and not($nested) and not(matches(., '^/|/$'))">
        <xsl:value-of select="$marker"/>
        <xsl:apply-templates/>
        <xsl:value-of select="$marker"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="call">
          <xsl:with-param name="function" select="local-name()"/>
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The template of the document sets the style of the element -->
  <xsl:template match="(raw | strong | emph | underline | strike | overline)[@role]" priority="5">
    <xsl:if test="node()">
      <xsl:text>#inline-element(</xsl:text>
      <xsl:value-of select="typ:string(@role)"/>
      <xsl:text>)[</xsl:text>
      <xsl:choose>
        <xsl:when test="self::raw">
          <xsl:next-match/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:apply-templates/>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>]</xsl:text>
      <xsl:call-template name="end-call"/>
    </xsl:if>
  </xsl:template>

  <xsl:template match="menu-separator">
    <xsl:text>#menu-separator();</xsl:text>
  </xsl:template>

  <xsl:template match="sub | super | underline | strike | overline | quote">
    <xsl:call-template name="call">
      <xsl:with-param name="function" select="local-name()"/>
    </xsl:call-template>
  </xsl:template>

  <!-- DITAVAL flag -->
  <xsl:template match="flag">
    <xsl:text>#flag(</xsl:text>
    <xsl:value-of select="(@color, @background, @bar) ! (name() || ': ' || typ:string(.)),
                          @style ! ('style: (' || string-join(tokenize(.) ! (typ:string(.) || ',')) || ')'),
                          @block ! 'block: true'"
                  separator=", "/>
    <xsl:text>)</xsl:text>
    <xsl:choose>
      <xsl:when test="@block = 'true'">
        <xsl:call-template name="body-block"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>[</xsl:text>
        <xsl:apply-templates/>
        <xsl:text>]</xsl:text>
        <xsl:call-template name="end-call"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="footnote">
    <xsl:text>#footnote</xsl:text>
    <xsl:if test="@callout">
      <xsl:value-of select="'(numbering: _ => [' || typ:escape(@callout) || '])'"/>
    </xsl:if>
    <xsl:call-template name="content-block"/>
    <!-- A footnote with a callout does not use a number -->
    <xsl:if test="@callout">
      <xsl:text>#counter(footnote).update(n => n - 1)</xsl:text>
    </xsl:if>
    <xsl:call-template name="end-call"/>
  </xsl:template>

  <!-- Spaces inside the dollar signs make a block equation -->
  <xsl:template match="math">
    <xsl:variable name="source" as="xs:string"
                  select="if (@block = 'true') then '$ ' || source || ' $' else '$' || source || '$'"/>
    <xsl:choose>
      <xsl:when test="number">
        <xsl:text>#math.equation(block: true, numbering: </xsl:text>
        <xsl:choose>
          <xsl:when test="number/node()">
            <xsl:text>_ => [(</xsl:text>
            <xsl:apply-templates select="number/node()"/>
            <xsl:text>)]</xsl:text>
          </xsl:when>
          <xsl:otherwise>"(1)"</xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="', ' || $source || ')'"/>
        <xsl:call-template name="label-if-referenced"/>
        <!-- An equation with its own number does not use a generated one -->
        <xsl:if test="number/node()">
          <xsl:text>#counter(math.equation).update(n => n - 1)</xsl:text>
        </xsl:if>
        <xsl:call-template name="end-call"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$source"/>
        <xsl:call-template name="label-if-referenced"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="anchor">
    <xsl:call-template name="anchor"/>
  </xsl:template>

  <!-- Invisible marker that the index uses to find the page of a term -->
  <xsl:template match="index-marker">
    <xsl:text>#metadata((key: </xsl:text>
    <xsl:value-of select="typ:string(@key)"/>
    <xsl:if test="@range">
      <xsl:value-of select="', range: ' || typ:string(@range)"/>
    </xsl:if>
    <xsl:text>))&lt;dita-index></xsl:text>
  </xsl:template>

  <xsl:template match="linebreak">
    <xsl:text>\ </xsl:text>
  </xsl:template>

  <xsl:template match="image">
    <xsl:variable name="image" as="xs:string">
      <xsl:value-of>
        <xsl:text>dita-image(</xsl:text>
        <xsl:value-of select="typ:string(@src)"/>
        <xsl:if test="@width">, width: <xsl:value-of select="@width"/></xsl:if>
        <xsl:if test="@height">, height: <xsl:value-of select="@height"/></xsl:if>
        <xsl:if test="@width and @height">, fit: "stretch"</xsl:if>
        <xsl:if test="@alt">, alt: <xsl:value-of select="typ:string(@alt)"/></xsl:if>
        <xsl:text>)</xsl:text>
      </xsl:value-of>
    </xsl:variable>
    <xsl:variable name="scaled" as="xs:string"
                  select="if (@scale) then 'scale(' || @scale || '%, reflow: true, ' || $image || ')' else $image"/>
    <xsl:text>#</xsl:text>
    <xsl:choose>
      <xsl:when test="not(@block = 'true')">
        <xsl:value-of select="'inline-image(' || 'sized: true, '[current()/(@width, @height, @scale)] || $scaled || ')'"/>
        <xsl:call-template name="end-call"/>
      </xsl:when>
      <xsl:when test="@align">
        <xsl:value-of select="'align(' || @align || ', ' || $scaled || ')'"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="$scaled"/>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="label-if-referenced"/>
  </xsl:template>

  <xsl:template match="text()">
    <xsl:value-of select="typ:escape(.)"/>
  </xsl:template>

  <!-- A colon ends the term in a term list -->
  <xsl:template match="term//text()">
    <xsl:value-of select="replace(typ:escape(.), ':', '\\:')"/>
  </xsl:template>

  <!-- Labels -->

  <xsl:template name="label">
    <xsl:if test="@label and key('typ:target', @label)[1] is .">
      <xsl:text> </xsl:text>
      <xsl:value-of select="typ:label-target(@label)"/>
    </xsl:if>
  </xsl:template>

  <xsl:template name="label-if-referenced">
    <xsl:if test="@label and exists(key('typ:reference', @label))">
      <xsl:call-template name="label"/>
    </xsl:if>
  </xsl:template>

  <!--
    Write an invisible link target at the start of an element that has no Typst element of its own.
    Labels are attached only to the element before them.
  -->
  <xsl:template name="anchor">
    <xsl:if test="@label and exists(key('typ:reference', @label)) and key('typ:target', @label)[1] is .">
      <xsl:text>#metadata(none)</xsl:text>
      <xsl:value-of select="typ:label-target(@label)"/>
    </xsl:if>
  </xsl:template>

  <xsl:variable name="label-pattern" select="'^[\p{L}\p{N}_.:\-]*[\p{L}\p{N}_\-]$'" as="xs:string"/>

  <xsl:function name="typ:label-target" as="xs:string">
    <xsl:param name="label" as="xs:string"/>
    <xsl:sequence select="if (matches($label, $label-pattern))
                          then '&lt;' || $label || '>'
                          else '#label(' || typ:string($label) || ')'"/>
  </xsl:function>

  <xsl:function name="typ:label" as="xs:string">
    <xsl:param name="label" as="xs:string"/>
    <xsl:sequence select="if (matches($label, $label-pattern))
                          then '&lt;' || $label || '>'
                          else 'label(' || typ:string($label) || ')'"/>
  </xsl:function>

  <!-- Text -->

  <xsl:function name="typ:indent" as="xs:string">
    <xsl:param name="level" as="xs:integer"/>
    <xsl:sequence select="string-join((1 to $level) ! '  ')"/>
  </xsl:function>

  <!-- Write text as a string literal -->
  <xsl:function name="typ:string" as="xs:string">
    <xsl:param name="text" as="xs:string"/>
    <xsl:variable name="escaped" select="replace($text, '[\\&quot;]', '\\$0')" as="xs:string"/>
    <xsl:sequence select="'&quot;' ||
                          $escaped => replace('\r', '') => replace('\n', '\\n') => replace('\t', '\\t') ||
                          '&quot;'"/>
  </xsl:function>

  <!-- Escape text for markup, see https://typst.app/docs/reference/syntax/#markup and symbol shorthands -->
  <xsl:function name="typ:escape" as="xs:string">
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

</xsl:stylesheet>
