<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                exclude-result-prefixes="xs typ"
                version="3.0"
                default-mode="model">

  <xsl:mode name="model"/>

  <!-- CALS table -->

  <xsl:template match="*[contains-token(@class, 'topic/table')]">
    <xsl:choose>
      <xsl:when test="*[contains-token(@class, 'topic/title')]">
        <xsl:call-template name="typ:index-markers">
          <xsl:with-param name="content" select="*[contains-token(@class, 'topic/title')]"/>
        </xsl:call-template>
        <typ:figure kind="table">
          <xsl:apply-templates select="@id"/>
          <xsl:apply-templates select="*[contains-token(@class, 'topic/title')]"/>
          <typ:content>
            <xsl:call-template name="typ:description"/>
            <xsl:apply-templates select="*[contains-token(@class, 'topic/tgroup')]"/>
          </typ:content>
        </typ:figure>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="typ:description"/>
        <xsl:apply-templates select="*[contains-token(@class, 'topic/tgroup')]"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/tgroup')]">
    <xsl:variable name="colspecs" select="*[contains-token(@class, 'topic/colspec')]" as="element()*"/>
    <xsl:variable name="cols" select="if (@cols castable as xs:integer) then xs:integer(@cols) else count($colspecs)" as="xs:integer"/>
    <typ:table>
      <xsl:attribute name="columns" separator=" ">
        <xsl:for-each select="1 to $cols">
          <xsl:variable name="position" select="." as="xs:integer"/>
          <xsl:sequence select="typ:column-width($colspecs[$position]/@colwidth)"/>
        </xsl:for-each>
      </xsl:attribute>
      <xsl:if test="not(../*[contains-token(@class, 'topic/title')])">
        <xsl:apply-templates select="../@id"/>
      </xsl:if>
      <xsl:for-each select="*[contains-token(@class, 'topic/thead')]">
        <typ:header>
          <xsl:apply-templates select="*"/>
        </typ:header>
      </xsl:for-each>
      <typ:body>
        <xsl:apply-templates select="*[contains-token(@class, 'topic/tbody')]/*"/>
      </typ:body>
    </typ:table>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/row')]">
    <typ:row>
      <xsl:apply-templates select="*[contains-token(@class, 'topic/entry')]"/>
    </typ:row>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/entry')]">
    <xsl:variable name="tgroup" select="ancestor::*[contains-token(@class, 'topic/tgroup')][1]" as="element()"/>
    <xsl:variable name="names" select="$tgroup/*[contains-token(@class, 'topic/colspec')]/@colname/string()" as="xs:string*"/>
    <xsl:variable name="start" select="index-of($names, string(@namest))[1]" as="xs:integer?"/>
    <xsl:variable name="end" select="index-of($names, string(@nameend))[1]" as="xs:integer?"/>
    <xsl:variable name="colspec" as="element()?"
                  select="$tgroup/*[contains-token(@class, 'topic/colspec')][@colname = (current()/@colname, current()/@namest)[1]][1]"/>
    <xsl:variable name="align" select="(@align, $colspec/@align, $tgroup/@align)[1]" as="xs:string?"/>
    <xsl:variable name="valign" select="(@valign, ../@valign, ../../@valign)[1]" as="xs:string?"/>
    <xsl:variable name="alignment" as="xs:string*"
                  select="$align[. = ('left', 'center', 'right')],
                          if ($valign = 'middle') then 'horizon' else $valign[. = ('top', 'bottom')]"/>
    <typ:cell>
      <xsl:if test="exists($start) and $end gt $start">
        <xsl:attribute name="colspan" select="$end - $start + 1"/>
      </xsl:if>
      <xsl:if test="@morerows castable as xs:integer and xs:integer(@morerows) gt 0">
        <xsl:attribute name="rowspan" select="xs:integer(@morerows) + 1"/>
      </xsl:if>
      <xsl:if test="exists($alignment)">
        <xsl:attribute name="align" select="$alignment" separator=" + "/>
      </xsl:if>
      <xsl:if test="@rotate = '1'">
        <xsl:attribute name="rotate" select="'true'"/>
      </xsl:if>
      <!-- A table that doesn't set its rules has the rules of the template -->
      <xsl:if test="$tgroup/../@frame != 'all' or
                    $tgroup/(.. | descendant-or-self::*[ancestor-or-self::*[contains-token(@class, 'topic/tgroup')][1] is $tgroup])
                      /(@colsep, @rowsep) = '0'">
        <xsl:attribute name="rules"
                       select="typ:entry-rules(., $colspec, $tgroup, if ($end gt $start) then $end - $start + 1 else 1)"/>
      </xsl:if>
      <xsl:if test="$tgroup/../@rowheader = 'firstcol' and exists($names) and (@colname, @namest) = $names[1]">
        <xsl:attribute name="header" select="'true'"/>
      </xsl:if>
      <xsl:apply-templates select="(@id, ..[current() is *[1]]/@id)[1]"/>
      <xsl:apply-templates/>
    </typ:cell>
  </xsl:template>

  <!-- Convert a CALS column width to a Typst column width -->
  <xsl:function name="typ:column-width" as="xs:string">
    <xsl:param name="width" as="xs:string?"/>
    <xsl:variable name="value" select="lower-case(replace($width, '\s', ''))" as="xs:string"/>
    <xsl:choose>
      <xsl:when test="matches($value, '^\d*\.?\d+\*$')">
        <xsl:sequence select="xs:decimal(substring-before($value, '*')) || 'fr'"/>
      </xsl:when>
      <xsl:when test="matches($value, '^\d*\.?\d+(pt|cm|mm|in)$')">
        <xsl:sequence select="xs:decimal(replace($value, '[a-z]', '')) || replace($value, '[\d.]', '')"/>
      </xsl:when>
      <xsl:when test="matches($value, '^\d*\.?\d+(pi|pc)$')">
        <xsl:sequence select="(xs:decimal(replace($value, '[a-z]', '')) * 12) || 'pt'"/>
      </xsl:when>
      <xsl:when test="matches($value, '^\d*\.?\d+(px)?$')">
        <xsl:sequence select="(xs:decimal(replace($value, '[a-z]', '')) * 0.75) || 'pt'"/>
      </xsl:when>
      <xsl:otherwise>1fr</xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <!-- Simple table -->

  <!-- Columns that a properties table uses. Rows can leave out cells. -->
  <xsl:function name="typ:property-columns" as="xs:string*">
    <xsl:param name="table" as="element()"/>
    <xsl:sequence select="('type', 'value', 'desc')
                          [$table/*/*/tokenize(@class) = ('reference/prop' || ., 'reference/prop' || . || 'hd')]"/>
  </xsl:function>

  <xsl:template match="*[contains-token(@class, 'reference/properties')]
                       /*[contains-token(@class, 'topic/sthead') or contains-token(@class, 'topic/strow')]"
                mode="cells">
    <xsl:variable name="row" select="." as="element()"/>
    <xsl:for-each select="typ:property-columns(..)">
      <xsl:variable name="cells" as="element()*">
        <xsl:apply-templates select="$row/*[tokenize(@class) = ('reference/prop' || current(),
                                                                   'reference/prop' || current() || 'hd')]"/>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="exists($cells)">
          <typ:cell>
            <xsl:sequence select="$cells/@*, $cells/node()"/>
          </typ:cell>
        </xsl:when>
        <xsl:otherwise>
          <typ:cell/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="*" mode="cells">
    <xsl:apply-templates select="*[contains-token(@class, 'topic/stentry')]"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/simpletable')]">
    <xsl:variable name="columns" as="xs:integer"
                  select="if (contains-token(@class, 'reference/properties'))
                          then max((1, count(typ:property-columns(.))))
                          else max((1, * ! sum(*[contains-token(@class, 'topic/stentry')] ! (@colspan, 1)[1] ! xs:integer(.))))"/>
    <xsl:variable name="widths" select="tokenize(@relcolwidth)" as="xs:string*"/>
    <xsl:variable name="content" as="element()">
      <typ:table>
        <xsl:attribute name="columns" separator=" "
                       select="if (count($widths) eq $columns)
                               then $widths ! typ:column-width(.)
                               else (1 to $columns) ! 'auto'"/>
        <xsl:if test="not(*[contains-token(@class, 'topic/title')])">
          <xsl:apply-templates select="@id"/>
        </xsl:if>
        <xsl:apply-templates select="*[contains-token(@class, 'topic/sthead')]"/>
        <xsl:if test="contains-token(@class, 'task/choicetable') and empty(*[contains-token(@class, 'topic/sthead')])">
          <typ:header>
            <typ:row>
              <typ:cell>
                <xsl:value-of select="typ:variable(., 'Option')"/>
              </typ:cell>
              <typ:cell>
                <xsl:value-of select="typ:variable(., 'Description')"/>
              </typ:cell>
            </typ:row>
          </typ:header>
        </xsl:if>
        <typ:body>
          <xsl:apply-templates select="*[contains-token(@class, 'topic/strow')]"/>
        </typ:body>
      </typ:table>
    </xsl:variable>
    <xsl:variable name="table" as="element()">
      <xsl:choose>
        <xsl:when test="@frame != 'all'">
          <xsl:apply-templates select="$content" mode="simple-frame">
            <xsl:with-param name="frame" select="string(@frame)" as="xs:string" tunnel="yes"/>
          </xsl:apply-templates>
        </xsl:when>
        <xsl:otherwise>
          <xsl:sequence select="$content"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="*[contains-token(@class, 'topic/title')]">
        <xsl:call-template name="typ:index-markers">
          <xsl:with-param name="content" select="*[contains-token(@class, 'topic/title')]"/>
        </xsl:call-template>
        <typ:figure kind="table">
          <xsl:apply-templates select="@id"/>
          <typ:caption>
            <xsl:for-each select="*[contains-token(@class, 'topic/title')]">
              <xsl:call-template name="typ:flagged-content"/>
            </xsl:for-each>
          </typ:caption>
          <typ:content>
            <xsl:sequence select="$table"/>
          </typ:content>
        </typ:figure>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$table"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/sthead')]">
    <typ:header>
      <typ:row>
        <xsl:apply-templates select="." mode="cells"/>
      </typ:row>
    </typ:header>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/strow')]">
    <typ:row>
      <xsl:apply-templates select="." mode="cells"/>
    </typ:row>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/stentry')]">
    <typ:cell>
      <xsl:copy-of select="@rowspan, @colspan"/>
      <xsl:if test="../../@keycol = string(count(preceding-sibling::*) + 1)">
        <xsl:attribute name="header" select="'true'"/>
      </xsl:if>
      <xsl:apply-templates select="(@id, ..[current() is *[1]]/@id)[1]"/>
      <xsl:apply-templates/>
    </typ:cell>
  </xsl:template>

</xsl:stylesheet>
