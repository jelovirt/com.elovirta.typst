<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:ast="com.elovirta.typst.ast"
                xmlns:code="com.elovirta.typst.code"
                xmlns:type="com.elovirta.typst.type"
                xmlns:op="com.elovirta.typst.operator"
                xmlns:model="com.elovirta.typst.model"
                xmlns:layout="com.elovirta.typst.layout"
                xmlns:tpl="com.elovirta.typst.template"
                exclude-result-prefixes="#all"
                expand-text="yes"
                version="3.0"
                default-mode="ast">

  <xsl:mode name="ast"/>

  <!-- CALS table -->

  <xsl:template match="*[contains-token(@class, 'topic/table')]">
    <xsl:choose>
      <xsl:when test="*[contains-token(@class, 'topic/title')]">
        <xsl:call-template name="typ:index-markers">
          <xsl:with-param name="content" select="*[contains-token(@class, 'topic/title')]"/>
        </xsl:call-template>
        <xsl:call-template name="typ:figure">
          <xsl:with-param name="kind" select="'table'"/>
          <xsl:with-param name="body" as="node()*">
            <xsl:call-template name="typ:description"/>
            <xsl:apply-templates select="*[contains-token(@class, 'topic/tgroup')]"/>
          </xsl:with-param>
        </xsl:call-template>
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
    <tpl:dita-table>
      <xsl:if test="not(../*[contains-token(@class, 'topic/title')])">
        <xsl:apply-templates select="../@id"/>
      </xsl:if>
      <xsl:call-template name="typ:table-arguments">
        <xsl:with-param name="columns" select="for $i in 1 to $cols return typ:column-width($colspecs[$i]/@colwidth)"/>
        <xsl:with-param name="header-rows" select="count(*[contains-token(@class, 'topic/thead')]/*)"/>
        <xsl:with-param name="has-rules" select="typ:has-rules(.)"/>
      </xsl:call-template>
      <xsl:for-each select="*[contains-token(@class, 'topic/thead')]">
        <model:table.header break="true">
          <xsl:apply-templates select="*"/>
        </model:table.header>
      </xsl:for-each>
      <xsl:apply-templates select="*[contains-token(@class, 'topic/tbody')]/*"/>
    </tpl:dita-table>
  </xsl:template>

  <!-- Write the arguments of a table, each on its own line. Cells set the rules if the template doesn't. -->
  <xsl:template name="typ:table-arguments">
    <xsl:param name="columns" as="element()*"/>
    <xsl:param name="header-rows" as="xs:integer"/>
    <xsl:param name="has-rules" as="xs:boolean"/>
    <code:argument name="columns" break="true">
      <type:array>
        <xsl:sequence select="$columns"/>
      </type:array>
    </code:argument>
    <xsl:if test="$header-rows gt 0">
      <code:argument name="header-rows" break="true">
        <type:int>{$header-rows}</type:int>
      </code:argument>
    </xsl:if>
    <xsl:if test="$has-rules">
      <code:argument name="stroke" break="true">
        <type:none/>
      </code:argument>
    </xsl:if>
  </xsl:template>

  <!-- Test if a table sets its rules. A table that doesn't has the rules of the template. -->
  <xsl:function name="typ:has-rules" as="xs:boolean">
    <xsl:param name="tgroup" as="element()"/>
    <xsl:sequence select="$tgroup/../@frame != 'all' or
                          $tgroup/(.. | descendant-or-self::*[ancestor-or-self::*[contains-token(@class, 'topic/tgroup')][1] is $tgroup])
                            /(@colsep, @rowsep) = '0'"/>
  </xsl:function>

  <xsl:template match="*[contains-token(@class, 'topic/row')]">
    <xsl:call-template name="typ:row">
      <xsl:with-param name="cells" as="element()*">
        <xsl:apply-templates select="*[contains-token(@class, 'topic/entry')]"/>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- Write the cells of a row, which starts on its own line. A Typst table has no elements for rows. -->
  <xsl:template name="typ:row">
    <xsl:param name="cells" as="element()*"/>
    <xsl:for-each select="$cells">
      <xsl:copy>
        <xsl:if test="position() eq 1">
          <xsl:attribute name="break" select="'true'"/>
        </xsl:if>
        <xsl:sequence select="@*, node()"/>
      </xsl:copy>
    </xsl:for-each>
  </xsl:template>

  <!-- Write the content of a cell. Typst ignores show rules for table.header in PDF output, so the template styles each header cell. -->
  <xsl:template name="typ:cell-content">
    <xsl:param name="is-header" as="xs:boolean"/>
    <xsl:param name="content" as="node()*">
      <xsl:apply-templates/>
    </xsl:param>
    <xsl:choose>
      <xsl:when test="$is-header">
        <code:argument>
          <tpl:header-cell>
            <xsl:sequence select="$content"/>
          </tpl:header-cell>
        </code:argument>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$content"/>
      </xsl:otherwise>
    </xsl:choose>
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
    <xsl:variable name="alignment" as="element(code:variable)*">
      <xsl:for-each select="$align[. = ('left', 'center', 'right')],
                            if ($valign = 'middle') then 'horizon' else $valign[. = ('top', 'bottom')]">
        <code:variable name="{.}"/>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="colspan" select="if ($end gt $start) then $end - $start + 1 else 1" as="xs:integer"/>
    <model:table.cell>
      <xsl:apply-templates select="(@id, ..[current() is *[1]]/@id)[1]"/>
      <xsl:if test="$colspan gt 1">
        <code:argument name="colspan">
          <type:int>{$colspan}</type:int>
        </code:argument>
      </xsl:if>
      <xsl:if test="@morerows castable as xs:integer and xs:integer(@morerows) gt 0">
        <code:argument name="rowspan">
          <type:int>{xs:integer(@morerows) + 1}</type:int>
        </code:argument>
      </xsl:if>
      <xsl:if test="exists($alignment)">
        <code:argument name="align">
          <xsl:choose>
            <xsl:when test="count($alignment) gt 1">
              <op:add>
                <xsl:sequence select="$alignment"/>
              </op:add>
            </xsl:when>
            <xsl:otherwise>
              <xsl:sequence select="$alignment"/>
            </xsl:otherwise>
          </xsl:choose>
        </code:argument>
      </xsl:if>
      <xsl:if test="typ:has-rules($tgroup)">
        <xsl:sequence select="typ:rules(typ:entry-rules(., $colspec, $tgroup, $colspan))"/>
      </xsl:if>
      <xsl:variable name="is-header" as="xs:boolean"
                    select="exists(ancestor::*[contains-token(@class, 'topic/thead')]) or
                            $tgroup/../@rowheader = 'firstcol' and exists($names) and (@colname, @namest) = $names[1]"/>
      <xsl:choose>
        <xsl:when test="@rotate = '1'">
          <code:argument>
            <layout:rotate>
              <code:argument>
                <type:angle>-90deg</type:angle>
              </code:argument>
              <code:argument name="reflow">
                <type:bool>true</type:bool>
              </code:argument>
              <xsl:call-template name="typ:cell-content">
                <xsl:with-param name="is-header" select="$is-header"/>
              </xsl:call-template>
            </layout:rotate>
          </code:argument>
        </xsl:when>
        <xsl:otherwise>
          <xsl:call-template name="typ:cell-content">
            <xsl:with-param name="is-header" select="$is-header"/>
          </xsl:call-template>
        </xsl:otherwise>
      </xsl:choose>
    </model:table.cell>
  </xsl:template>

  <!-- Convert a CALS column width to a Typst column width -->
  <xsl:function name="typ:column-width" as="element()">
    <xsl:param name="width" as="xs:string?"/>
    <xsl:variable name="value" select="lower-case(replace($width, '\s', ''))" as="xs:string"/>
    <xsl:variable name="number" select="replace($value, '[^\d.]', '')[. castable as xs:decimal] ! xs:decimal(.)" as="xs:decimal?"/>
    <xsl:choose>
      <xsl:when test="matches($value, '^\d*\.?\d+\*$')">
        <type:fraction>{$number}fr</type:fraction>
      </xsl:when>
      <xsl:when test="matches($value, '^\d*\.?\d+(pt|cm|mm|in)$')">
        <type:length>{$number}{replace($value, '[\d.]', '')}</type:length>
      </xsl:when>
      <xsl:when test="matches($value, '^\d*\.?\d+(pi|pc)$')">
        <type:length>{$number * 12}pt</type:length>
      </xsl:when>
      <xsl:when test="matches($value, '^\d*\.?\d+(px)?$')">
        <type:length>{$number * 0.75}pt</type:length>
      </xsl:when>
      <xsl:otherwise>
        <type:fraction>1fr</type:fraction>
      </xsl:otherwise>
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
          <model:table.cell>
            <xsl:sequence select="$cells/@*, $cells/code:argument, $cells/ast:body(.)"/>
          </model:table.cell>
        </xsl:when>
        <xsl:otherwise>
          <model:table.cell>
            <xsl:call-template name="typ:cell-content">
              <xsl:with-param name="is-header" select="contains-token($row/@class, 'topic/sthead')"/>
              <xsl:with-param name="content" select="()"/>
            </xsl:call-template>
          </model:table.cell>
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
      <tpl:dita-table>
        <xsl:if test="not(*[contains-token(@class, 'topic/title')])">
          <xsl:apply-templates select="@id"/>
        </xsl:if>
        <xsl:variable name="generates-header" as="xs:boolean"
                      select="contains-token(@class, 'task/choicetable') and empty(*[contains-token(@class, 'topic/sthead')])"/>
        <xsl:call-template name="typ:table-arguments">
          <xsl:with-param name="columns" as="element()*">
            <xsl:choose>
              <xsl:when test="count($widths) eq $columns">
                <xsl:sequence select="$widths ! typ:column-width(.)"/>
              </xsl:when>
              <xsl:otherwise>
                <xsl:for-each select="1 to $columns">
                  <type:auto/>
                </xsl:for-each>
              </xsl:otherwise>
            </xsl:choose>
          </xsl:with-param>
          <xsl:with-param name="header-rows"
                          select="if ($generates-header) then 1 else count(*[contains-token(@class, 'topic/sthead')])"/>
          <xsl:with-param name="has-rules" select="@frame != 'all'"/>
        </xsl:call-template>
        <xsl:apply-templates select="*[contains-token(@class, 'topic/sthead')]"/>
        <xsl:if test="$generates-header">
          <model:table.header break="true">
            <xsl:for-each select="typ:variable(., 'Option'), typ:variable(., 'Description')">
              <model:table.cell>
                <xsl:if test="position() eq 1">
                  <xsl:attribute name="break" select="'true'"/>
                </xsl:if>
                <xsl:call-template name="typ:cell-content">
                  <xsl:with-param name="is-header" select="true()"/>
                  <xsl:with-param name="content">{.}</xsl:with-param>
                </xsl:call-template>
              </model:table.cell>
            </xsl:for-each>
          </model:table.header>
        </xsl:if>
        <xsl:apply-templates select="*[contains-token(@class, 'topic/strow')]"/>
      </tpl:dita-table>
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
        <xsl:call-template name="typ:figure">
          <xsl:with-param name="kind" select="'table'"/>
          <xsl:with-param name="body" select="$table"/>
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$table"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/sthead')]">
    <model:table.header break="true">
      <xsl:call-template name="typ:simple-row"/>
    </model:table.header>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/strow')]" name="typ:simple-row">
    <xsl:call-template name="typ:row">
      <xsl:with-param name="cells" as="element()*">
        <xsl:apply-templates select="." mode="cells"/>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/stentry')]">
    <model:table.cell>
      <xsl:apply-templates select="(@id, ..[current() is *[1]]/@id)[1]"/>
      <xsl:for-each select="@rowspan, @colspan">
        <code:argument name="{name()}">
          <type:int>{.}</type:int>
        </code:argument>
      </xsl:for-each>
      <xsl:call-template name="typ:cell-content">
        <xsl:with-param name="is-header"
                        select="contains-token(../@class, 'topic/sthead') or
                                ../../@keycol = string(count(preceding-sibling::*) + 1)"/>
      </xsl:call-template>
    </model:table.cell>
  </xsl:template>

</xsl:stylesheet>
