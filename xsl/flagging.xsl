<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                exclude-result-prefixes="xs typ"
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

  <!-- Model -->

  <xsl:template match="*[@typ:flag][not(contains-token(@class, 'topic/topic'))]" mode="model" priority="200">
    <xsl:variable name="content" as="node()*">
      <xsl:next-match/>
    </xsl:variable>
    <xsl:sequence select="typ:add-flag($content, .)"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/tbody') or contains-token(@class, 'topic/thead')][@typ:flag]
                       /*[contains-token(@class, 'topic/row')]"
                mode="model" priority="210">
    <xsl:variable name="content" as="node()*">
      <xsl:next-match/>
    </xsl:variable>
    <xsl:sequence select="typ:add-flag($content, ..)"/>
  </xsl:template>

  <!-- Convert the content of an element that has no template of its own, such as a term of a definition list -->
  <xsl:template name="typ:flagged-content">
    <xsl:variable name="content" as="node()*">
      <xsl:apply-templates mode="model"/>
    </xsl:variable>
    <xsl:variable name="container" as="element()">
      <typ:content>
        <xsl:sequence select="$content"/>
      </typ:content>
    </xsl:variable>
    <xsl:sequence select="if (@typ:flag) then typ:flag-container($container, ., true(), true())/node() else $content"/>
  </xsl:template>

  <!-- Add a flag to model elements. Elements that have a fixed parent get the flag inside them. -->
  <xsl:function name="typ:add-flag" as="node()*">
    <xsl:param name="content" as="node()*"/>
    <xsl:param name="source" as="element()"/>
    <xsl:choose>
      <xsl:when test="exists($content[self::typ:row | self::typ:header | self::typ:item | self::typ:cell |
                                            self::typ:caption | self::typ:heading])
                      and count($content[self::*]) eq 1">
        <xsl:for-each select="$content">
          <xsl:choose>
            <xsl:when test="self::typ:row | self::typ:header/typ:row">
              <xsl:variable name="cells" select="descendant-or-self::typ:row/typ:cell" as="element()*"/>
              <xsl:variable name="row" as="element()">
                <typ:row>
                  <xsl:for-each select="$cells">
                    <xsl:variable name="first" select="position() eq 1" as="xs:boolean"/>
                    <xsl:variable name="last" select="position() eq last()" as="xs:boolean"/>
                    <xsl:sequence select="typ:flag-container(., $source, $first, $last)"/>
                  </xsl:for-each>
                </typ:row>
              </xsl:variable>
              <xsl:choose>
                <xsl:when test="self::typ:header">
                  <typ:header>
                    <xsl:sequence select="$row"/>
                  </typ:header>
                </xsl:when>
                <xsl:otherwise>
                  <xsl:sequence select="$row"/>
                </xsl:otherwise>
              </xsl:choose>
            </xsl:when>
            <xsl:when test="self::typ:item[typ:term]">
              <typ:item>
                <xsl:copy-of select="@*"/>
                <xsl:sequence select="typ:flag-container(typ:term, $source, true(), false()),
                                      typ:description ! typ:flag-container(., $source, false(), true())"/>
              </typ:item>
            </xsl:when>
            <xsl:when test="self::*">
              <xsl:sequence select="typ:flag-container(., $source, true(), true())"/>
            </xsl:when>
            <xsl:otherwise>
              <xsl:sequence select="."/>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="typ:wrap-flag($content, $source, true(), true())"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <xsl:function name="typ:flag-container" as="element()">
    <xsl:param name="container" as="element()"/>
    <xsl:param name="source" as="element()"/>
    <xsl:param name="start" as="xs:boolean"/>
    <xsl:param name="end" as="xs:boolean"/>
    <xsl:element name="{name($container)}" namespace="{namespace-uri($container)}">
      <xsl:copy-of select="$container/@*"/>
      <xsl:if test="$container/self::typ:cell and $source/@typ:background and not($container/@fill)">
        <xsl:attribute name="fill" select="$source/@typ:background"/>
      </xsl:if>
      <xsl:variable name="content" select="$container/node()" as="node()*"/>
      <xsl:variable name="paragraph" as="element()?"
                    select="$content/self::typ:par[count($content[self::* or normalize-space()]) eq 1]"/>
      <xsl:choose>
        <!-- A flag inside the paragraph keeps the list tight -->
        <xsl:when test="exists($paragraph)">
          <typ:par>
            <xsl:copy-of select="$paragraph/@*"/>
            <xsl:sequence select="typ:wrap-flag($paragraph/node(), $source, $start, $end)"/>
          </typ:par>
        </xsl:when>
        <xsl:otherwise>
          <xsl:sequence select="typ:wrap-flag($content, $source, $start, $end)"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:element>
  </xsl:function>

  <!-- Wrap content in a flag, and add the image or text at the start and at the end -->
  <xsl:function name="typ:wrap-flag" as="node()*">
    <xsl:param name="content" as="node()*"/>
    <xsl:param name="source" as="element()"/>
    <xsl:param name="start" as="xs:boolean"/>
    <xsl:param name="end" as="xs:boolean"/>
    <xsl:variable name="block" as="xs:boolean"
                  select="exists($content[self::typ:par | self::typ:heading | self::typ:figure | self::typ:list | self::typ:enum |
                                          self::typ:terms | self::typ:note | self::typ:table | self::typ:outline | self::typ:index |
                                          self::*[@block = 'true']])"/>
    <xsl:variable name="start-content" select="if ($start) then typ:flag-marks($source/@typ:start) else ()" as="node()*"/>
    <xsl:variable name="end-content" select="if ($end) then typ:flag-marks($source/@typ:end) else ()" as="node()*"/>
    <xsl:variable name="elements" select="$content[self::*]" as="element()*"/>
    <xsl:variable name="marked" as="node()*">
      <xsl:choose>
        <xsl:when test="$block">
          <xsl:if test="exists($start-content) and not($elements[1]/self::typ:par)">
            <typ:par>
              <xsl:sequence select="$start-content"/>
            </typ:par>
          </xsl:if>
          <xsl:for-each select="$content">
            <xsl:choose>
              <xsl:when test="self::typ:par and (. is $elements[1] or . is $elements[last()])">
                <typ:par>
                  <xsl:copy-of select="@*"/>
                  <xsl:sequence select="$start-content[current() is $elements[1]], node(),
                                        $end-content[current() is $elements[last()]]"/>
                </typ:par>
              </xsl:when>
              <xsl:otherwise>
                <xsl:sequence select="."/>
              </xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
          <xsl:if test="exists($end-content) and not($elements[last()]/self::typ:par)">
            <typ:par>
              <xsl:sequence select="$end-content"/>
            </typ:par>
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
        <typ:flag>
          <xsl:for-each select="$source/(@typ:color, @typ:background, @typ:style, @typ:bar)">
            <xsl:attribute name="{local-name()}" select="."/>
          </xsl:for-each>
          <xsl:if test="$block">
            <xsl:attribute name="block" select="'true'"/>
          </xsl:if>
          <xsl:sequence select="$marked"/>
        </typ:flag>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <!-- Convert start or end flags to images, or to text in brackets -->
  <xsl:function name="typ:flag-marks" as="node()*">
    <xsl:param name="flags" as="xs:string?"/>
    <xsl:for-each select="tokenize($flags, '\n')">
      <xsl:variable name="image" select="substring-before(., '&#x9;')" as="xs:string"/>
      <xsl:variable name="text" select="substring-after(., '&#x9;')" as="xs:string"/>
      <xsl:choose>
        <xsl:when test="$image">
          <typ:image src="{$image}">
            <xsl:if test="$text">
              <xsl:attribute name="alt" select="$text"/>
            </xsl:if>
          </typ:image>
        </xsl:when>
        <xsl:when test="$text">
          <xsl:value-of select="' [' || $text || '] '"/>
        </xsl:when>
      </xsl:choose>
    </xsl:for-each>
  </xsl:function>

</xsl:stylesheet>
