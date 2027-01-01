<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:dita-ot="http://dita-ot.sourceforge.net/ns/201007/dita-ot"
                xmlns:ast="com.elovirta.typst.ast"
                xmlns:code="com.elovirta.typst.code"
                xmlns:type="com.elovirta.typst.type"
                xmlns:model="com.elovirta.typst.model"
                xmlns:tpl="com.elovirta.typst.template"
                exclude-result-prefixes="#all"
                expand-text="yes"
                version="3.0"
                default-mode="ast">

  <!-- Display attributes, and the rules of tables -->

  <xsl:template match="*[contains-token(@class, 'topic/fig') or contains-token(@class, 'topic/pre') or
                         contains-token(@class, 'topic/lines') or contains-token(@class, 'topic/table') or
                         contains-token(@class, 'topic/simpletable')]
                        [exists(typ:display-attributes(.))]"
                priority="150">
    <tpl:display>
      <xsl:apply-templates select="typ:display-attributes(.)" mode="display"/>
      <xsl:next-match/>
    </tpl:display>
  </xsl:template>

  <!-- Get the attributes that apply to a whole element. The frame of a table sets its outer rules instead. -->
  <xsl:function name="typ:display-attributes" as="attribute()*">
    <xsl:param name="element" as="element()"/>
    <xsl:variable name="is-table" as="xs:boolean"
                  select="contains-token($element/@class, 'topic/table') or contains-token($element/@class, 'topic/simpletable')"/>
    <xsl:sequence select="$element/@scale[. castable as xs:double][xs:double(.) gt 0],
                          $element/@frame[not($is-table)][. = ('all', 'sides', 'top', 'bottom', 'topbot')],
                          $element/@orient[. = 'land']"/>
  </xsl:function>

  <xsl:mode name="display"/>

  <xsl:template match="@scale" mode="display">
    <code:argument name="scale">
      <type:ratio>{.}%</type:ratio>
    </code:argument>
  </xsl:template>

  <xsl:template match="@frame" mode="display">
    <code:argument name="frame">
      <type:str>{.}</type:str>
    </code:argument>
  </xsl:template>

  <xsl:template match="@orient" mode="display">
    <code:argument name="landscape">
      <type:str>page</type:str>
    </code:argument>
  </xsl:template>

  <!-- Get the argument for the sides of a cell that have a rule. A cell without rules needs no argument. -->
  <xsl:function name="typ:rules" as="element(code:argument)?">
    <xsl:param name="sides" as="xs:string*"/>
    <xsl:if test="exists($sides)">
      <code:argument name="stroke">
        <tpl:table-rules>
          <xsl:for-each select="$sides">
            <code:argument>
              <type:str>{.}</type:str>
            </code:argument>
          </xsl:for-each>
        </tpl:table-rules>
      </code:argument>
    </xsl:if>
  </xsl:function>

  <!-- Get the sides of a cell that have a rule. A rule between two cells belongs to the first cell. -->
  <xsl:function name="typ:cell-rules" as="xs:string*">
    <xsl:param name="frame" as="xs:string"/>
    <xsl:param name="first-column" as="xs:boolean"/>
    <xsl:param name="last-column" as="xs:boolean"/>
    <xsl:param name="first-row" as="xs:boolean"/>
    <xsl:param name="last-row" as="xs:boolean"/>
    <xsl:param name="colsep" as="xs:boolean"/>
    <xsl:param name="rowsep" as="xs:boolean"/>
    <xsl:variable name="sides" select="$frame = ('all', 'sides')" as="xs:boolean"/>
    <xsl:sequence select="'left'[$first-column and $sides],
                          'right'[if ($last-column) then $sides else $colsep],
                          'top'[$first-row and $frame = ('all', 'topbot', 'top')],
                          'bottom'[if ($last-row) then $frame = ('all', 'topbot', 'bottom') else $rowsep]"/>
  </xsl:function>

  <xsl:function name="typ:entry-rules" as="xs:string*">
    <xsl:param name="entry" as="element()"/>
    <xsl:param name="colspec" as="element()?"/>
    <xsl:param name="tgroup" as="element()"/>
    <xsl:param name="colspan" as="xs:integer"/>
    <xsl:variable name="rows" as="element()+"
                  select="$tgroup/(*[contains-token(@class, 'topic/thead')], *[contains-token(@class, 'topic/tbody')])/*"/>
    <xsl:variable name="row" select="index-of($rows ! generate-id(.), generate-id($entry/..))" as="xs:integer"/>
    <xsl:variable name="column" as="xs:integer"
                  select="xs:integer(($entry/@dita-ot:x, count($entry/preceding-sibling::*) + 1)[1])"/>
    <xsl:variable name="last-row" as="xs:integer"
                  select="$row + (if ($entry/@morerows castable as xs:integer) then xs:integer($entry/@morerows) else 0)"/>
    <xsl:sequence select="typ:cell-rules(($tgroup/../@frame, 'all')[1],
                                         $column eq 1,
                                         $column + $colspan - 1 ge xs:integer($tgroup/@cols),
                                         $row eq 1,
                                         $last-row ge count($rows),
                                         not(($entry/@colsep, $colspec/@colsep, $tgroup/@colsep, $tgroup/../@colsep)[1] = '0'),
                                         not(($entry/@rowsep, $entry/../@rowsep, $colspec/@rowsep, $tgroup/@rowsep,
                                              $tgroup/../@rowsep)[1] = '0'))"/>
  </xsl:function>

  <!-- Add the frame of a simple table to its cells. The first cell of a row is on a new line. -->
  <xsl:mode name="simple-frame" on-no-match="shallow-copy"/>

  <xsl:template match="model:table.cell" mode="simple-frame">
    <xsl:param name="frame" as="xs:string" tunnel="yes"/>
    <xsl:variable name="table" select="ancestor::tpl:dita-table[1]" as="element()"/>
    <xsl:variable name="cells" select="$table/(model:table.header/model:table.cell | model:table.cell)" as="element()+"/>
    <xsl:variable name="next" select="$cells[. >> current()]" as="element()*"/>
    <xsl:copy>
      <xsl:sequence select="@*, code:argument[@name],
                            typ:rules(typ:cell-rules($frame,
                                                     exists(@break),
                                                     empty($next) or exists($next[1]/@break),
                                                     count($cells[@break][not(. >> current())]) eq 1,
                                                     empty($next[@break]),
                                                     true(), true())),
                            code:argument[not(@name)], ast:body(.)"/>
    </xsl:copy>
  </xsl:template>

</xsl:stylesheet>
