<?xml version="1.0" encoding="utf-8"?>
<!-- Convert the output of the org.dita.index plug-in: entries in the content, and sorted groups at the end of the file -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:ot-placeholder="http://suite-sol.com/namespaces/ot-placeholder"
                xmlns:opentopic-index="http://www.idiominc.com/opentopic/index"
                exclude-result-prefixes="xs typ ot-placeholder opentopic-index"
                version="3.0"
                default-mode="model">

  <xsl:mode name="model"/>

  <xsl:key name="typ:index-list" match="ot-placeholder:indexlist" use="'indexlist'"/>

  <!-- Entries in the index by the path of terms, for see and see also references -->
  <xsl:key name="typ:index-entry"
           match="opentopic-index:index.groups//opentopic-index:index.entry
                  [empty(ancestor::opentopic-index:see-childs | ancestor::opentopic-index:see-also-childs)]"
           use="typ:index-path(.)"/>

  <xsl:function name="typ:index-path" as="xs:string">
    <xsl:param name="entry" as="element()"/>
    <xsl:sequence select="string-join($entry/ancestor-or-self::opentopic-index:index.entry/@value, '&#x9;')"/>
  </xsl:function>

  <!-- A bookmap has an index only if it has an index list -->
  <xsl:function name="typ:has-index" as="xs:boolean">
    <xsl:param name="ctx" as="node()"/>
    <xsl:variable name="map" select="root($ctx)/descendant-or-self::*[1]" as="element()"/>
    <xsl:sequence select="exists($map/opentopic-index:index.groups/opentopic-index:index.group) and
                          (not(contains-token($map/@class, 'bookmap/bookmap')) or
                           exists(key('typ:index-list', 'indexlist', root($ctx))))"/>
  </xsl:function>

  <!-- Markers -->

  <!-- Write a marker for each term in the content that has a page number in the index -->
  <xsl:template name="typ:index-markers">
    <xsl:param name="content" as="node()*"/>
    <xsl:if test="exists($content) and typ:has-index($content[1])">
      <xsl:for-each select="$content/descendant-or-self::opentopic-index:index.entry
                              [empty(ancestor::opentopic-index:see-childs | ancestor::opentopic-index:see-also-childs)]
                              [empty(opentopic-index:index.entry | opentopic-index:see-childs)]
                              [not(@no-page = 'true')]">
        <typ:index-marker key="{opentopic-index:refID[last()]/@value}">
          <xsl:if test="@start-range = 'true' or @end-range = 'true'">
            <xsl:attribute name="range" select="if (@start-range = 'true') then 'start' else 'end'"/>
          </xsl:if>
        </typ:index-marker>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <xsl:template match="opentopic-index:index.entry">
    <xsl:call-template name="typ:index-markers">
      <xsl:with-param name="content" select="."/>
    </xsl:call-template>
  </xsl:template>

  <!-- Titles and link texts are repeated in the output, so their terms would get wrong page numbers -->
  <xsl:template match="*[contains-token(@class, 'topic/title') or
                         contains-token(@class, 'topic/link') or
                         (contains-token(@class, 'topic/xref') and processing-instruction('ditaot') = 'gentext')]
                        //opentopic-index:index.entry"
                priority="10"/>

  <xsl:template match="opentopic-index:*" priority="-0.5"/>

  <xsl:template match="opentopic-index:*" mode="text-only"/>

  <!-- Index -->

  <xsl:template match="ot-placeholder:indexlist">
    <xsl:call-template name="typ:index"/>
  </xsl:template>

  <xsl:template name="typ:index">
    <xsl:if test="typ:has-index(.)">
      <typ:index title="{typ:variable(., 'Index')}"
             see="{typ:variable(., 'Index See String')}"
             see-also="{typ:variable(., 'Index See Also String')}">
        <xsl:for-each select="root()/*/opentopic-index:index.groups/opentopic-index:index.group">
          <typ:group title="{opentopic-index:label}">
            <xsl:apply-templates select="opentopic-index:index.entry" mode="index"/>
          </typ:group>
        </xsl:for-each>
      </typ:index>
    </xsl:if>
  </xsl:template>

  <xsl:mode name="index"/>

  <xsl:template match="opentopic-index:index.entry" mode="index">
    <typ:entry ref="{generate-id()}">
      <xsl:for-each select="opentopic-index:refID">
        <typ:key value="{@value}"/>
      </xsl:for-each>
      <xsl:apply-templates select="opentopic-index:formatted-value" mode="index"/>
      <xsl:for-each select="opentopic-index:see-childs">
        <typ:see>
          <xsl:apply-templates select="opentopic-index:index.entry" mode="index-target"/>
        </typ:see>
      </xsl:for-each>
      <xsl:for-each select="opentopic-index:see-also-childs">
        <typ:see-also>
          <xsl:apply-templates select="opentopic-index:index.entry" mode="index-target"/>
        </typ:see-also>
      </xsl:for-each>
      <xsl:apply-templates select="opentopic-index:index.entry" mode="index"/>
    </typ:entry>
  </xsl:template>

  <xsl:template match="opentopic-index:formatted-value" mode="index">
    <typ:text>
      <xsl:apply-templates select="node()" mode="model"/>
    </typ:text>
  </xsl:template>

  <xsl:mode name="index-target"/>

  <xsl:template match="opentopic-index:index.entry" mode="index-target">
    <xsl:variable name="terms" as="element()+"
                  select="., .//opentopic-index:index.entry"/>
    <xsl:variable name="entry" as="element()?"
                  select="key('typ:index-entry', string-join($terms/@value, '&#x9;'))[1]"/>
    <typ:target>
      <xsl:if test="exists($entry)">
        <xsl:attribute name="ref" select="generate-id($entry)"/>
      </xsl:if>
      <xsl:apply-templates select="$terms/opentopic-index:formatted-value" mode="index"/>
    </typ:target>
  </xsl:template>

</xsl:stylesheet>
