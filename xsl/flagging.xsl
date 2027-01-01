<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:ast="com.elovirta.typst.ast"
                xmlns:code="com.elovirta.typst.code"
                xmlns:type="com.elovirta.typst.type"
                xmlns:model="com.elovirta.typst.model"
                xmlns:layout="com.elovirta.typst.layout"
                xmlns:visualize="com.elovirta.typst.visualize"
                xmlns:tpl="com.elovirta.typst.template"
                exclude-result-prefixes="#all"
                expand-text="yes"
                version="3.0">

  <!--
    Move DITAVAL flags from elements that DITA-OT adds inside flagged content to attributes of the flagged element.
    The attributes don't change the position of other elements, and stay when an element is divided.
  -->
  <xsl:mode name="flags" on-no-match="shallow-copy"/>

  <xsl:template match="*[*[contains-token(@class, 'ditaot-d/ditaval-startprop')]]" mode="flags">
    <xsl:variable name="start" select="*[contains-token(@class, 'ditaot-d/ditaval-startprop')]" as="element()+"/>
    <xsl:variable name="end" select="*[contains-token(@class, 'ditaot-d/ditaval-endprop')]" as="element()*"/>
    <xsl:variable name="css" select="string-join($start/@style, ';')" as="xs:string"/>
    <xsl:variable name="color" as="xs:string?"
                  select="typ:color((typ:css-value($css, 'color'), $start/(prop | revprop)/@color)[1])"/>
    <xsl:variable name="background" as="xs:string?"
                  select="typ:color((typ:css-value($css, 'background-color'), $start/(prop | revprop)/@backcolor)[1])"/>
    <xsl:variable name="bar" select="$start/revprop[@changebar][last()]" as="element()?"/>
    <xsl:copy>
      <xsl:copy-of select="@*"/>
      <xsl:attribute name="typ:flag" select="'true'"/>
      <xsl:if test="exists($color)">
        <xsl:attribute name="typ:color" select="$color"/>
      </xsl:if>
      <xsl:if test="exists($background)">
        <xsl:attribute name="typ:background" select="$background"/>
      </xsl:if>
      <xsl:if test="$start/(prop | revprop)/@style">
        <xsl:attribute name="typ:style" select="distinct-values($start/(prop | revprop)/@style/tokenize(.))"/>
      </xsl:if>
      <xsl:if test="exists($bar)">
        <xsl:attribute name="typ:bar" select="(typ:color($bar/@color), '#000000')[1]"/>
      </xsl:if>
      <xsl:if test="$start//startflag">
        <xsl:attribute name="typ:start" select="$start//startflag ! typ:flag-text(.)" separator="&#xA;"/>
      </xsl:if>
      <xsl:if test="$end//endflag">
        <xsl:attribute name="typ:end" select="$end//endflag ! typ:flag-text(.)" separator="&#xA;"/>
      </xsl:if>
      <xsl:apply-templates select="node() except ($start, $end)" mode="#current"/>
    </xsl:copy>
  </xsl:template>

  <!-- Get the image and the text of a start or an end flag, separated by a tab -->
  <xsl:function name="typ:flag-text" as="xs:string">
    <xsl:param name="flag" as="element()"/>
    <xsl:sequence select="$flag/@imageref || '&#x9;' || normalize-space($flag/alt-text)"/>
  </xsl:function>

  <xsl:function name="typ:css-value" as="xs:string?">
    <xsl:param name="css" as="xs:string"/>
    <xsl:param name="property" as="xs:string"/>
    <xsl:sequence select="(tokenize($css, ';')[normalize-space(substring-before(., ':')) = $property]
                           ! normalize-space(substring-after(., ':')))[last()]"/>
  </xsl:function>

  <!-- Color names in DITAVAL -->
  <xsl:variable name="colors" as="map(xs:string, xs:string)"
                select="map {
                          'aqua': '#00ffff', 'black': '#000000', 'blue': '#0000ff', 'fuchsia': '#ff00ff',
                          'gray': '#808080', 'grey': '#808080', 'green': '#008000', 'lime': '#00ff00',
                          'maroon': '#800000', 'navy': '#000080', 'olive': '#808000', 'orange': '#ffa500',
                          'purple': '#800080', 'red': '#ff0000', 'silver': '#c0c0c0', 'teal': '#008080',
                          'white': '#ffffff', 'yellow': '#ffff00'
                        }"/>

  <!-- Get a color as a hexadecimal number. Returns an empty sequence if the color is not known. -->
  <xsl:function name="typ:color" as="xs:string?">
    <xsl:param name="color" as="xs:string?"/>
    <xsl:variable name="value" select="lower-case(normalize-space($color))" as="xs:string"/>
    <xsl:choose>
      <xsl:when test="matches($value, '^#([0-9a-f]{3}|[0-9a-f]{6})$')">
        <xsl:sequence select="$value"/>
      </xsl:when>
      <xsl:when test="map:contains($colors, $value)" xmlns:map="http://www.w3.org/2005/xpath-functions/map">
        <xsl:sequence select="$colors($value)"/>
      </xsl:when>
      <xsl:when test="$value">
        <xsl:message>
          <xsl:processing-instruction name="level">WARN</xsl:processing-instruction>
          <xsl:value-of select="'Typst output does not support the flag color ''' || $color || '''.'"/>
        </xsl:message>
      </xsl:when>
    </xsl:choose>
  </xsl:function>

  <!-- Syntax tree -->

  <xsl:template match="*[@typ:flag][not(contains-token(@class, 'topic/topic'))]" mode="ast" priority="200">
    <xsl:variable name="content" as="node()*">
      <xsl:next-match/>
    </xsl:variable>
    <xsl:sequence select="typ:add-flag($content, .)"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/tbody') or contains-token(@class, 'topic/thead')][@typ:flag]
                       /*[contains-token(@class, 'topic/row')]"
                mode="ast" priority="210">
    <xsl:variable name="content" as="node()*">
      <xsl:next-match/>
    </xsl:variable>
    <xsl:sequence select="typ:add-flag($content, ..)"/>
  </xsl:template>

  <!-- Convert the content of an element that has no template of its own, such as a term of a definition list -->
  <xsl:template name="typ:flagged-content">
    <xsl:variable name="content" as="node()*">
      <xsl:apply-templates mode="ast"/>
    </xsl:variable>
    <xsl:variable name="container" as="element()">
      <type:content>
        <xsl:sequence select="$content"/>
      </type:content>
    </xsl:variable>
    <xsl:sequence select="if (@typ:flag) then typ:flag-container($container, ., true(), true())/node() else $content"/>
  </xsl:template>

  <!-- Add a flag to Typst elements. Elements that have a fixed parent get the flag inside them. -->
  <xsl:function name="typ:add-flag" as="node()*">
    <xsl:param name="content" as="node()*"/>
    <xsl:param name="source" as="element()"/>
    <xsl:choose>
      <xsl:when test="exists($content/self::model:table.cell)">
        <xsl:sequence select="typ:flag-row($content, $source)"/>
      </xsl:when>
      <xsl:when test="count($content[self::*]) eq 1 and $content/self::model:table.header">
        <model:table.header>
          <xsl:sequence select="$content/@*, typ:flag-row($content/model:table.cell, $source)"/>
        </model:table.header>
      </xsl:when>
      <xsl:when test="count($content[self::*]) eq 1 and
                      $content/(self::model:list.item | self::model:enum.item | self::model:terms.item |
                                self::model:heading | self::tpl:section-title)">
        <xsl:sequence select="$content ! (if (self::*) then typ:flag-container(., $source, true(), true()) else .)"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="typ:wrap-flag($content, $source, true(), true())"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <!-- Flag each cell of a row. The marks for the start and the end are in the first and the last cell. -->
  <xsl:function name="typ:flag-row" as="element()*">
    <xsl:param name="cells" as="element()*"/>
    <xsl:param name="source" as="element()"/>
    <xsl:for-each select="$cells">
      <xsl:sequence select="typ:flag-container(., $source, position() eq 1, position() eq last())"/>
    </xsl:for-each>
  </xsl:function>

  <!-- Add a flag inside an element, and the marks for the start and the end if they are in this element -->
  <xsl:function name="typ:flag-container" as="element()">
    <xsl:param name="container" as="element()"/>
    <xsl:param name="source" as="element()"/>
    <xsl:param name="start" as="xs:boolean"/>
    <xsl:param name="end" as="xs:boolean"/>
    <xsl:apply-templates select="$container" mode="flag-container">
      <xsl:with-param name="source" select="$source" tunnel="yes"/>
      <xsl:with-param name="start" select="$start" tunnel="yes"/>
      <xsl:with-param name="end" select="$end" tunnel="yes"/>
    </xsl:apply-templates>
  </xsl:function>

  <xsl:mode name="flag-container" on-no-match="shallow-copy"/>

  <xsl:template match="type:content | model:list.item | model:enum.item | model:heading | tpl:section-title | tpl:header-cell |
                       layout:rotate | model:table.cell"
                mode="flag-container">
    <xsl:copy>
      <xsl:sequence select="@*, code:argument"/>
      <xsl:call-template name="typ:flagged-body"/>
    </xsl:copy>
  </xsl:template>

  <!-- The argument without a name has the content of a cell that is rotated or in a header -->
  <xsl:template match="(model:table.cell | layout:rotate)[code:argument[not(@name)]/(layout:rotate | tpl:header-cell)]"
                mode="flag-container" priority="1">
    <xsl:copy>
      <xsl:sequence select="@*"/>
      <xsl:apply-templates select="code:argument" mode="#current"/>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="model:terms.item" mode="flag-container">
    <xsl:copy>
      <xsl:sequence select="@*"/>
      <xsl:apply-templates select="code:argument" mode="#current">
        <xsl:with-param name="end" select="false()" tunnel="yes"/>
      </xsl:apply-templates>
      <xsl:call-template name="typ:flagged-body">
        <xsl:with-param name="start" select="false()" tunnel="yes"/>
      </xsl:call-template>
    </xsl:copy>
  </xsl:template>

  <!-- The background color of a flag fills the cell -->
  <xsl:template match="model:table.cell[empty(code:argument[@name = 'fill'])]" mode="flag-container" priority="2">
    <xsl:param name="source" as="element()" tunnel="yes"/>
    <xsl:variable name="cell" as="element()">
      <xsl:next-match/>
    </xsl:variable>
    <xsl:copy>
      <xsl:sequence select="$cell/(@*, code:argument[@name])"/>
      <xsl:if test="$source/@typ:background">
        <code:argument name="fill">
          <visualize:rgb>
            <code:argument>
              <type:str>{$source/@typ:background}</type:str>
            </code:argument>
          </visualize:rgb>
        </code:argument>
      </xsl:if>
      <xsl:sequence select="$cell/(code:argument[not(@name)], ast:body(.))"/>
    </xsl:copy>
  </xsl:template>

  <!-- Write the body of an element in a flag. A flag inside the paragraph keeps a list tight. -->
  <xsl:template name="typ:flagged-body">
    <xsl:param name="source" as="element()" tunnel="yes"/>
    <xsl:param name="start" as="xs:boolean" tunnel="yes"/>
    <xsl:param name="end" as="xs:boolean" tunnel="yes"/>
    <xsl:variable name="body" select="ast:body(.)" as="node()*"/>
    <xsl:variable name="paragraph" as="element()?"
                  select="$body/self::model:par[count($body[self::* or normalize-space()]) eq 1]"/>
    <xsl:choose>
      <xsl:when test="exists($paragraph)">
        <model:par>
          <xsl:sequence select="$paragraph/@*, typ:wrap-flag($paragraph/node(), $source, $start, $end)"/>
        </model:par>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="typ:wrap-flag($body, $source, $start, $end)"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Wrap content in a flag, and add the image or text at the start and at the end -->
  <xsl:function name="typ:wrap-flag" as="node()*">
    <xsl:param name="content" as="node()*"/>
    <xsl:param name="source" as="element()"/>
    <xsl:param name="start" as="xs:boolean"/>
    <xsl:param name="end" as="xs:boolean"/>
    <xsl:variable name="block" select="exists($content[ast:is-block(.)])" as="xs:boolean"/>
    <xsl:variable name="start-content" select="if ($start) then typ:flag-marks($source/@typ:start) else ()" as="node()*"/>
    <xsl:variable name="end-content" select="if ($end) then typ:flag-marks($source/@typ:end) else ()" as="node()*"/>
    <xsl:variable name="elements" select="$content[self::*]" as="element()*"/>
    <xsl:variable name="marked" as="node()*">
      <xsl:choose>
        <xsl:when test="$block">
          <xsl:if test="exists($start-content) and not(typ:is-paragraph($elements[1]))">
            <model:par>
              <xsl:sequence select="$start-content"/>
            </model:par>
          </xsl:if>
          <xsl:for-each select="$content">
            <xsl:choose>
              <xsl:when test="typ:is-paragraph(.) and (. is $elements[1] or . is $elements[last()])">
                <xsl:apply-templates select="." mode="flag-marks">
                  <xsl:with-param name="start-content" select="$start-content[current() is $elements[1]]" tunnel="yes"/>
                  <xsl:with-param name="end-content" select="$end-content[current() is $elements[last()]]" tunnel="yes"/>
                </xsl:apply-templates>
              </xsl:when>
              <xsl:otherwise>
                <xsl:sequence select="."/>
              </xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
          <xsl:if test="exists($end-content) and not(typ:is-paragraph($elements[last()]))">
            <model:par>
              <xsl:sequence select="$end-content"/>
            </model:par>
          </xsl:if>
        </xsl:when>
        <xsl:otherwise>
          <xsl:sequence select="$start-content, $content, $end-content"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="empty($marked) or empty($source/(@typ:color, @typ:background, @typ:style, @typ:bar))">
        <xsl:sequence select="$marked"/>
      </xsl:when>
      <xsl:otherwise>
        <tpl:flag>
          <xsl:for-each select="$source/(@typ:color, @typ:background, @typ:bar)">
            <code:argument name="{local-name()}">
              <type:str>{.}</type:str>
            </code:argument>
          </xsl:for-each>
          <xsl:for-each select="$source/@typ:style">
            <code:argument name="style">
              <type:array>
                <xsl:for-each select="tokenize(.)">
                  <type:str>{.}</type:str>
                </xsl:for-each>
              </type:array>
            </code:argument>
          </xsl:for-each>
          <xsl:if test="$block">
            <code:argument name="block">
              <type:bool>true</type:bool>
            </code:argument>
          </xsl:if>
          <xsl:sequence select="$marked"/>
        </tpl:flag>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <!-- Test if an element is a paragraph, which can have a name for its style -->
  <xsl:function name="typ:is-paragraph" as="xs:boolean">
    <xsl:param name="node" as="node()?"/>
    <xsl:sequence select="exists($node/(self::model:par | self::tpl:block-element/model:par))"/>
  </xsl:function>

  <!-- Add the marks for the start and the end inside a paragraph -->
  <xsl:mode name="flag-marks" on-no-match="shallow-copy"/>

  <xsl:template match="model:par" mode="flag-marks">
    <xsl:param name="start-content" as="node()*" tunnel="yes"/>
    <xsl:param name="end-content" as="node()*" tunnel="yes"/>
    <xsl:copy>
      <xsl:sequence select="@*, $start-content, node(), $end-content"/>
    </xsl:copy>
  </xsl:template>

  <!-- Convert start or end flags to images, or to text in brackets -->
  <xsl:function name="typ:flag-marks" as="node()*">
    <xsl:param name="flags" as="xs:string?"/>
    <xsl:for-each select="tokenize($flags, '\n')">
      <xsl:variable name="image" select="substring-before(., '&#x9;')" as="xs:string"/>
      <xsl:variable name="text" select="substring-after(., '&#x9;')" as="xs:string"/>
      <xsl:choose>
        <xsl:when test="$image">
          <tpl:inline-image>
            <code:argument>
              <tpl:dita-image>
                <code:argument>
                  <type:str>{$image}</type:str>
                </code:argument>
                <xsl:if test="$text">
                  <code:argument name="alt">
                    <type:str>{$text}</type:str>
                  </code:argument>
                </xsl:if>
              </tpl:dita-image>
            </code:argument>
          </tpl:inline-image>
        </xsl:when>
        <xsl:when test="$text">
          <xsl:value-of select="' [' || $text || '] '"/>
        </xsl:when>
      </xsl:choose>
    </xsl:for-each>
  </xsl:function>

</xsl:stylesheet>
