<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                exclude-result-prefixes="xs typ"
                version="3.0">

  <xsl:output method="text"/>

  <xsl:key name="typ:target" match="*[@label][not(self::typ:link | self::typ:ref)]" use="@label"/>
  <xsl:key name="typ:reference" match="typ:link[@label] | typ:ref[@label]" use="@label"/>

  <xsl:template match="/">
    <xsl:apply-templates select="*"/>
  </xsl:template>

  <xsl:template match="typ:document">
    <xsl:call-template name="blocks"/>
    <xsl:text>&#xA;</xsl:text>
  </xsl:template>

  <!-- Block -->

  <xsl:function name="typ:is-block" as="xs:boolean">
    <xsl:param name="node" as="node()"/>
    <xsl:sequence select="exists($node[self::typ:par | self::typ:heading | self::typ:figure | self::typ:list | self::typ:enum |
                                       self::typ:terms | self::typ:note | self::typ:table | self::typ:outline | self::typ:index |
                                       self::typ:raw[@block = 'true'] | self::typ:quote[@block = 'true'] |
                                       self::typ:image[@block = 'true'] | self::typ:flag[@block = 'true'] |
                                       self::typ:math[@block = 'true'] | self::typ:display])"/>
  </xsl:function>

  <!--
    Write the content of a container, with a blank line between blocks.
    Lists that follow a paragraph in a list item stay next to it, because a blank line makes the list wide.
  -->
  <xsl:template name="blocks">
    <xsl:param name="indent" select="0" as="xs:integer" tunnel="yes"/>
    <xsl:variable name="container" select="." as="element()"/>
    <xsl:for-each-group select="node() except typ:attribution"
                        group-adjacent="if (typ:is-block(.)) then generate-id(.) else ''">
      <xsl:if test="position() ne 1">
        <xsl:value-of select="if ($container/self::typ:item and self::*[self::typ:list | self::typ:enum])
                              then '&#xA;'
                              else '&#xA;&#xA;'"/>
        <xsl:value-of select="typ:indent($indent)"/>
      </xsl:if>
      <xsl:choose>
        <xsl:when test="(self::typ:list | self::typ:enum | self::typ:terms) and name(preceding-sibling::*[1]) = name()">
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
    <xsl:variable name="inline" select="count(*) le 1 and not(* except typ:par) or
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

  <xsl:template match="typ:heading">
    <xsl:choose>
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
        <xsl:text>, supplement: [</xsl:text>
        <xsl:value-of select="typ:escape(@supplement)"/>
        <xsl:text>])[</xsl:text>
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

  <xsl:template match="typ:par">
    <xsl:call-template name="anchor"/>
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="typ:figure">
    <xsl:text>#figure(kind: </xsl:text>
    <xsl:value-of select="@kind"/>
    <xsl:if test="typ:caption">
      <xsl:text>, caption: [</xsl:text>
      <xsl:apply-templates select="typ:caption/node()"/>
      <xsl:text>]</xsl:text>
    </xsl:if>
    <xsl:text>)</xsl:text>
    <xsl:for-each select="typ:content">
      <xsl:call-template name="body-block"/>
    </xsl:for-each>
    <xsl:call-template name="label"/>
  </xsl:template>

  <xsl:template match="typ:note">
    <xsl:text>#note(type: </xsl:text>
    <xsl:value-of select="typ:string(@type)"/>
    <xsl:text>, label: [</xsl:text>
    <xsl:value-of select="typ:escape(@label-text)"/>
    <xsl:text>])</xsl:text>
    <xsl:call-template name="body-block"/>
    <xsl:call-template name="label-if-referenced"/>
  </xsl:template>

  <xsl:template match="typ:quote[@block = 'true']">
    <xsl:text>#quote(block: true</xsl:text>
    <xsl:for-each select="typ:attribution">
      <xsl:text>, attribution: [</xsl:text>
      <xsl:apply-templates/>
      <xsl:text>]</xsl:text>
    </xsl:for-each>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="body-block"/>
    <xsl:call-template name="label-if-referenced"/>
  </xsl:template>

  <xsl:template match="typ:outline">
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

  <xsl:template match="typ:index">
    <xsl:text>#index-list(title: [</xsl:text>
    <xsl:value-of select="typ:escape(@title)"/>
    <xsl:text>], see: </xsl:text>
    <xsl:value-of select="typ:string(@see)"/>
    <xsl:text>, see-also: </xsl:text>
    <xsl:value-of select="typ:string(@see-also)"/>
    <xsl:text>, (&#xA;</xsl:text>
    <xsl:for-each select="typ:group">
      <xsl:text>  (label: [</xsl:text>
      <xsl:value-of select="typ:escape(@title)"/>
      <xsl:text>], entries: (&#xA;</xsl:text>
      <xsl:apply-templates select="typ:entry">
        <xsl:with-param name="indent" select="2" as="xs:integer" tunnel="yes"/>
      </xsl:apply-templates>
      <xsl:text>  )),&#xA;</xsl:text>
    </xsl:for-each>
    <xsl:text>))</xsl:text>
  </xsl:template>

  <xsl:key name="typ:index-reference" match="typ:target[@ref]" use="@ref"/>

  <xsl:template match="typ:entry">
    <xsl:param name="indent" as="xs:integer" tunnel="yes"/>
    <xsl:value-of select="typ:indent($indent)"/>
    <xsl:text>(body: </xsl:text>
    <xsl:call-template name="index-text"/>
    <xsl:text>, keys: (</xsl:text>
    <xsl:value-of select="typ:key/@value ! (typ:string(.) || ',')" separator=" "/>
    <xsl:text>)</xsl:text>
    <xsl:if test="exists(key('typ:index-reference', @ref))">
      <xsl:text>, id: </xsl:text>
      <xsl:value-of select="typ:string(@ref)"/>
    </xsl:if>
    <xsl:for-each select="typ:see | typ:see-also">
      <xsl:value-of select="', ' || local-name() || ': ('"/>
      <xsl:for-each select="typ:target">
        <xsl:if test="position() ne 1">
          <xsl:text> </xsl:text>
        </xsl:if>
        <xsl:text>(body: </xsl:text>
        <xsl:call-template name="index-text"/>
        <xsl:value-of select="', id: ' || (if (@ref) then typ:string(@ref) else 'none') || '),'"/>
      </xsl:for-each>
      <xsl:text>)</xsl:text>
    </xsl:for-each>
    <xsl:if test="typ:entry">
      <xsl:text>, entries: (&#xA;</xsl:text>
      <xsl:apply-templates select="typ:entry">
        <xsl:with-param name="indent" select="$indent + 1" as="xs:integer" tunnel="yes"/>
      </xsl:apply-templates>
      <xsl:value-of select="typ:indent($indent)"/>
      <xsl:text>)</xsl:text>
    </xsl:if>
    <xsl:text>),&#xA;</xsl:text>
  </xsl:template>

  <xsl:template name="index-text">
    <xsl:text>[</xsl:text>
    <xsl:for-each select="typ:text">
      <xsl:if test="position() ne 1">
        <xsl:text>, </xsl:text>
      </xsl:if>
      <xsl:apply-templates/>
    </xsl:for-each>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template match="typ:raw[@block = 'true']" priority="10">
    <xsl:value-of select="if (@line-numbers) then '#numbered-code(' else '#raw('"/>
    <xsl:value-of select="typ:string(.)"/>
    <xsl:if test="not(@line-numbers)">
      <xsl:text>, block: true</xsl:text>
    </xsl:if>
    <xsl:if test="@lang">
      <xsl:text>, lang: </xsl:text>
      <xsl:value-of select="typ:string(@lang)"/>
    </xsl:if>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="label-if-referenced"/>
  </xsl:template>

  <xsl:template match="typ:list | typ:enum | typ:terms">
    <xsl:param name="indent" select="0" as="xs:integer" tunnel="yes"/>
    <xsl:variable name="tight" as="xs:boolean"
                  select="every $item in typ:item/(self::*[not(typ:description)] | typ:description)
                          satisfies count($item/typ:par) le 1 and
                                    empty($item/* except $item/(typ:par | typ:list | typ:enum | typ:anchor | typ:index-marker))"/>
    <xsl:for-each select="typ:item">
      <xsl:if test="position() ne 1">
        <xsl:value-of select="if ($tight) then '&#xA;' else '&#xA;&#xA;'"/>
        <xsl:value-of select="typ:indent($indent)"/>
      </xsl:if>
      <xsl:apply-templates select=".">
        <xsl:with-param name="indent" select="$indent + 1" as="xs:integer" tunnel="yes"/>
      </xsl:apply-templates>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="typ:list[@marker = 'none']" priority="10">
    <xsl:text>#list(marker: none, body-indent: 0pt</xsl:text>
    <xsl:for-each select="typ:item">
      <xsl:text>, </xsl:text>
      <xsl:call-template name="content-block"/>
    </xsl:for-each>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template match="typ:list/typ:item">
    <xsl:text>- </xsl:text>
    <xsl:call-template name="anchor"/>
    <xsl:call-template name="blocks"/>
  </xsl:template>

  <xsl:template match="typ:enum/typ:item">
    <xsl:value-of select="if (../@start and empty(preceding-sibling::typ:item)) then ../@start || '. ' else '+ '"/>
    <xsl:call-template name="anchor"/>
    <xsl:call-template name="blocks"/>
  </xsl:template>

  <xsl:template match="typ:terms/typ:item">
    <xsl:text>/ </xsl:text>
    <xsl:apply-templates select="typ:term/node()"/>
    <xsl:text>: </xsl:text>
    <xsl:call-template name="anchor"/>
    <xsl:for-each select="typ:description">
      <xsl:call-template name="blocks"/>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="typ:table">
    <xsl:text>#table(&#xA;  columns: (</xsl:text>
    <xsl:variable name="columns" select="tokenize(@columns)" as="xs:string*"/>
    <xsl:value-of select="$columns" separator=", "/>
    <xsl:if test="count($columns) eq 1">,</xsl:if>
    <xsl:text>),&#xA;</xsl:text>
    <xsl:if test="*/typ:row/typ:cell/@rules">
      <xsl:text>  stroke: none,&#xA;</xsl:text>
    </xsl:if>
    <xsl:if test="typ:header/typ:row">
      <xsl:text>  table.header(&#xA;</xsl:text>
      <xsl:apply-templates select="typ:header/typ:row">
        <xsl:with-param name="row-indent" select="2" as="xs:integer"/>
      </xsl:apply-templates>
      <xsl:text>  ),&#xA;</xsl:text>
    </xsl:if>
    <xsl:apply-templates select="typ:body/typ:row"/>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="label-if-referenced"/>
  </xsl:template>

  <xsl:template match="typ:row">
    <xsl:param name="row-indent" select="1" as="xs:integer"/>
    <xsl:if test="typ:cell">
      <xsl:value-of select="typ:indent($row-indent)"/>
      <xsl:for-each select="typ:cell">
        <xsl:if test="position() ne 1">
          <xsl:text> </xsl:text>
        </xsl:if>
        <xsl:apply-templates select="."/>
        <xsl:text>,</xsl:text>
      </xsl:for-each>
      <xsl:text>&#xA;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="typ:cell">
    <xsl:variable name="arguments" as="xs:string*"
                  select="(@colspan, @rowspan, @align) ! (name() || ': ' || .), @fill ! ('fill: rgb(' || typ:string(.) || ')'),
                          @rules[normalize-space()] ! ('stroke: table-rules(' || string-join(tokenize(.) ! typ:string(.), ', ') || ')')"/>
    <xsl:variable name="content">
      <!-- Typst ignores show rules for table.header in PDF output, so the template styles each header cell -->
      <xsl:if test="@rotate">rotate(-90deg, reflow: true, </xsl:if>
      <xsl:if test="ancestor::typ:header or @header">header-cell</xsl:if>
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

  <xsl:template match="typ:display">
    <xsl:variable name="nested" as="xs:boolean"
                  select="exists(ancestor::*[self::typ:item or self::typ:cell or self::typ:content or self::typ:note or
                                             self::typ:quote or self::typ:flag or self::typ:display])"/>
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

  <xsl:template match="typ:link[@label][exists(key('typ:target', @label))]" priority="10">
    <xsl:variable name="target" select="key('typ:target', @label)[1]" as="element()"/>
    <xsl:text>#link(</xsl:text>
    <xsl:value-of select="typ:label(@label)"/>
    <xsl:text>)[</xsl:text>
    <xsl:choose>
      <xsl:when test="normalize-space()">
        <xsl:apply-templates/>
      </xsl:when>
      <!-- The source of an equation must not be escaped -->
      <xsl:when test="$target[self::typ:heading or typ:caption]/descendant::typ:math">
        <xsl:apply-templates select="$target/(self::typ:heading/node() | typ:caption/node())[not(self::typ:footnote)]"/>
      </xsl:when>
      <xsl:when test="$target/self::typ:heading">
        <xsl:value-of select="typ:escape($target)"/>
      </xsl:when>
      <xsl:when test="$target/typ:term">
        <xsl:value-of select="typ:escape($target/typ:term)"/>
      </xsl:when>
      <xsl:when test="$target/typ:caption">
        <xsl:value-of select="typ:escape($target/typ:caption)"/>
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

  <xsl:template match="typ:link[@dest]">
    <xsl:text>#link(</xsl:text>
    <xsl:value-of select="typ:string(@dest)"/>
    <xsl:text>)</xsl:text>
    <xsl:if test="normalize-space() or typ:image">
      <xsl:text>[</xsl:text>
      <xsl:apply-templates/>
      <xsl:text>]</xsl:text>
    </xsl:if>
    <xsl:call-template name="end-call"/>
  </xsl:template>

  <!-- Typst writes the number of an equation in a reference -->
  <xsl:template match="typ:link[@label][not(normalize-space())][key('typ:target', @label)[1]/self::typ:math[typ:number]]"
                priority="20">
    <xsl:text>#ref(</xsl:text>
    <xsl:value-of select="typ:label(@label)"/>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="page-reference"/>
    <xsl:call-template name="end-call"/>
  </xsl:template>

  <!-- Typst stops at a link to a label that doesn't exist -->
  <xsl:template match="typ:link">
    <xsl:message>
      <xsl:processing-instruction name="level">WARN</xsl:processing-instruction>
      <xsl:text>Link target '</xsl:text>
      <xsl:value-of select="@label"/>
      <xsl:text>' is not in the output, writing link text without a link.</xsl:text>
    </xsl:message>
    <xsl:apply-templates/>
  </xsl:template>

  <!-- Reference with a generated number, which Typst supports for figures but not for headings without numbers -->
  <xsl:template match="typ:ref[key('typ:target', @label)[1]/self::typ:figure]">
    <xsl:text>#ref(</xsl:text>
    <xsl:value-of select="typ:label(@label)"/>
    <xsl:text>)</xsl:text>
    <xsl:call-template name="page-reference"/>
    <xsl:call-template name="end-call"/>
  </xsl:template>

  <xsl:template match="typ:ref">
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

  <xsl:template match="typ:raw">
    <xsl:choose>
      <xsl:when test="not(string(.))"/>
      <xsl:when test="typ:has-padding(.) and not(matches(., '[`\n]'))">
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

  <xsl:template match="typ:strong | typ:emph">
    <xsl:variable name="marker" select="if (self::typ:strong) then '*' else '_'" as="xs:string"/>
    <xsl:variable name="nested" select="ancestor::*/name() = name()" as="xs:boolean"/>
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

  <xsl:template match="typ:strong[@hyphenate = 'false']" priority="10">
    <xsl:if test="node()">
      <xsl:text>#text(hyphenate: false, strong[</xsl:text>
      <xsl:apply-templates/>
      <xsl:text>])</xsl:text>
      <xsl:call-template name="end-call"/>
    </xsl:if>
  </xsl:template>

  <xsl:template match="typ:sub | typ:super | typ:underline | typ:strike | typ:overline | typ:quote">
    <xsl:call-template name="call">
      <xsl:with-param name="function" select="local-name()"/>
    </xsl:call-template>
  </xsl:template>

  <!-- DITAVAL flag -->
  <xsl:template match="typ:flag">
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

  <xsl:template match="typ:footnote">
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
  <xsl:template match="typ:math">
    <xsl:variable name="source" as="xs:string"
                  select="if (@block = 'true') then '$ ' || typ:source || ' $' else '$' || typ:source || '$'"/>
    <xsl:choose>
      <xsl:when test="typ:number">
        <xsl:text>#math.equation(block: true, numbering: </xsl:text>
        <xsl:choose>
          <xsl:when test="typ:number/node()">
            <xsl:text>_ => [(</xsl:text>
            <xsl:apply-templates select="typ:number/node()"/>
            <xsl:text>)]</xsl:text>
          </xsl:when>
          <xsl:otherwise>"(1)"</xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="', ' || $source || ')'"/>
        <xsl:call-template name="label-if-referenced"/>
        <!-- An equation with its own number does not use a generated one -->
        <xsl:if test="typ:number/node()">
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

  <xsl:template match="typ:anchor">
    <xsl:call-template name="anchor"/>
  </xsl:template>

  <!-- Invisible marker that the index uses to find the page of a term -->
  <xsl:template match="typ:index-marker">
    <xsl:text>#metadata((key: </xsl:text>
    <xsl:value-of select="typ:string(@key)"/>
    <xsl:if test="@range">
      <xsl:value-of select="', range: ' || typ:string(@range)"/>
    </xsl:if>
    <xsl:text>))&lt;dita-index></xsl:text>
  </xsl:template>

  <xsl:template match="typ:linebreak">
    <xsl:text>\ </xsl:text>
  </xsl:template>

  <xsl:template match="typ:image">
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
  <xsl:template match="typ:term//text()">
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
