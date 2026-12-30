<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:dita-ot="http://dita-ot.sourceforge.net/ns/201007/dita-ot"
                exclude-result-prefixes="xs typ dita-ot"
                version="3.0"
                default-mode="model">

  <!-- Display attributes, and the rules of tables -->

  <xsl:template match="*[contains(@class, ' topic/fig ') or contains(@class, ' topic/pre ') or
                         contains(@class, ' topic/lines ') or contains(@class, ' topic/table ') or
                         contains(@class, ' topic/simpletable ')]
                        [exists(typ:display-attributes(.))]"
                priority="150">
    <typ:display block="true">
      <xsl:sequence select="typ:display-attributes(.)"/>
      <xsl:next-match/>
    </typ:display>
  </xsl:template>

  <!-- Get the attributes that apply to a whole element. The frame of a table sets its outer rules instead. -->
  <xsl:function name="typ:display-attributes" as="attribute()*">
    <xsl:param name="element" as="element()"/>
    <xsl:variable name="is-table" as="xs:boolean"
                  select="contains($element/@class, ' topic/table ') or contains($element/@class, ' topic/simpletable ')"/>
    <xsl:sequence select="$element/@scale[. castable as xs:double][xs:double(.) gt 0],
                          $element/@frame[not($is-table)][. = ('all', 'sides', 'top', 'bottom', 'topbot')],
                          $element/@orient[. = 'land']"/>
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

  <!-- Whether a CALS table sets its rules. Other tables have the rules of the template. -->
  <xsl:function name="typ:has-rules" as="xs:boolean">
    <xsl:param name="tgroup" as="element()"/>
    <xsl:sequence select="$tgroup/../@frame != 'all' or
                          $tgroup/(.. | descendant-or-self::*[ancestor-or-self::*[contains(@class, ' topic/tgroup ')][1] is $tgroup])
                            /(@colsep, @rowsep) = '0'"/>
  </xsl:function>

  <xsl:function name="typ:entry-rules" as="xs:string*">
    <xsl:param name="entry" as="element()"/>
    <xsl:param name="colspec" as="element()?"/>
    <xsl:param name="tgroup" as="element()"/>
    <xsl:param name="colspan" as="xs:integer"/>
    <xsl:variable name="rows" as="element()+"
                  select="$tgroup/(*[contains(@class, ' topic/thead ')], *[contains(@class, ' topic/tbody ')])/*"/>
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

  <!-- Add the frame of a simple table to the cells of its model -->
  <xsl:mode name="simple-frame" on-no-match="shallow-copy"/>

  <xsl:template match="typ:cell" mode="simple-frame">
    <xsl:param name="frame" as="xs:string" tunnel="yes"/>
    <xsl:copy>
      <xsl:copy-of select="@*"/>
      <xsl:attribute name="rules"
                     select="typ:cell-rules($frame,
                                            empty(preceding-sibling::typ:cell),
                                            empty(following-sibling::typ:cell),
                                            empty(preceding::typ:row[ancestor::typ:table[1] is
                                                                     current()/ancestor::typ:table[1]]),
                                            empty(following::typ:row[ancestor::typ:table[1] is
                                                                     current()/ancestor::typ:table[1]]),
                                            true(), true())"/>
      <xsl:copy-of select="node()"/>
    </xsl:copy>
  </xsl:template>

</xsl:stylesheet>
