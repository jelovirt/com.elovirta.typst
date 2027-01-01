<?xml version="1.0" encoding="utf-8"?>
<!-- Convert the output of the org.dita.index plug-in: entries in the content, and sorted groups at the end of the file -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:ot-placeholder="http://suite-sol.com/namespaces/ot-placeholder"
                xmlns:opentopic-index="http://www.idiominc.com/opentopic/index"
                xmlns:code="com.elovirta.typst.code"
                xmlns:type="com.elovirta.typst.type"
                xmlns:introspection="com.elovirta.typst.introspection"
                xmlns:tpl="com.elovirta.typst.template"
                exclude-result-prefixes="#all"
                expand-text="yes"
                version="3.0"
                default-mode="ast">

  <xsl:mode name="ast"/>

  <xsl:key name="typ:index-list" match="ot-placeholder:indexlist" use="'indexlist'"/>

  <!-- Entries in the index by the path of terms, for see and see also references -->
  <xsl:key name="typ:index-entry"
           match="opentopic-index:index.groups//opentopic-index:index.entry
                  [empty(ancestor::opentopic-index:see-childs | ancestor::opentopic-index:see-also-childs)]"
           use="typ:index-path(.)"/>

  <!-- See and see also references in the index by the path of terms that they refer to -->
  <xsl:key name="typ:index-see"
           match="opentopic-index:index.groups//*[self::opentopic-index:see-childs or self::opentopic-index:see-also-childs]
                    /opentopic-index:index.entry"
           use="typ:see-path(.)"/>

  <xsl:function name="typ:see-path" as="xs:string">
    <xsl:param name="entry" as="element()"/>
    <xsl:sequence select="string-join($entry/descendant-or-self::opentopic-index:index.entry/@value, '&#x9;')"/>
  </xsl:function>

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

  <xsl:function name="typ:is-index-marker" as="xs:boolean">
    <xsl:param name="node" as="node()"/>
    <xsl:sequence select="$node/self::introspection:metadata/@label = 'dita-index'"/>
  </xsl:function>

  <!-- Write an invisible marker for each term in the content that has a page number in the index -->
  <xsl:template name="typ:index-markers">
    <xsl:param name="content" as="node()*"/>
    <xsl:if test="exists($content) and typ:has-index($content[1])">
      <xsl:for-each select="$content/descendant-or-self::opentopic-index:index.entry
                              [empty(ancestor::opentopic-index:see-childs | ancestor::opentopic-index:see-also-childs)]
                              [empty(opentopic-index:index.entry | opentopic-index:see-childs)]
                              [not(@no-page = 'true')]">
        <introspection:metadata label="dita-index">
          <code:argument>
            <type:dictionary>
              <type:pair key="key">
                <type:str>{opentopic-index:refID[last()]/@value}</type:str>
              </type:pair>
              <xsl:if test="@start-range = 'true' or @end-range = 'true'">
                <type:pair key="range">
                  <type:str>{if (@start-range = 'true') then 'start' else 'end'}</type:str>
                </type:pair>
              </xsl:if>
            </type:dictionary>
          </code:argument>
        </introspection:metadata>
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
      <tpl:index-list>
        <code:argument name="title">
          <type:content>{typ:variable(., 'Index')}</type:content>
        </code:argument>
        <code:argument name="see">
          <type:str>{typ:variable(., 'Index See String')}</type:str>
        </code:argument>
        <code:argument name="see-also">
          <type:str>{typ:variable(., 'Index See Also String')}</type:str>
        </code:argument>
        <code:argument>
          <type:array>
            <xsl:apply-templates select="root()/*/opentopic-index:index.groups/opentopic-index:index.group" mode="index"/>
          </type:array>
        </code:argument>
      </tpl:index-list>
    </xsl:if>
  </xsl:template>

  <!-- The index is an array of groups, which have arrays of entries -->
  <xsl:mode name="index"/>

  <xsl:template match="opentopic-index:index.group" mode="index">
    <type:dictionary break="true">
      <type:pair key="label">
        <type:content>{opentopic-index:label}</type:content>
      </type:pair>
      <type:pair key="entries">
        <type:array>
          <xsl:apply-templates select="opentopic-index:index.entry" mode="index"/>
        </type:array>
      </type:pair>
    </type:dictionary>
  </xsl:template>

  <xsl:template match="opentopic-index:index.entry" mode="index">
    <type:dictionary break="true">
      <type:pair key="body">
        <type:content>
          <xsl:apply-templates select="opentopic-index:formatted-value" mode="index"/>
        </type:content>
      </type:pair>
      <type:pair key="keys">
        <type:array>
          <xsl:for-each select="opentopic-index:refID">
            <type:str>{@value}</type:str>
          </xsl:for-each>
        </type:array>
      </type:pair>
      <xsl:if test="exists(key('typ:index-see', typ:index-path(.))) and key('typ:index-entry', typ:index-path(.))[1] is .">
        <type:pair key="id">
          <type:str>{generate-id()}</type:str>
        </type:pair>
      </xsl:if>
      <xsl:apply-templates select="opentopic-index:see-childs, opentopic-index:see-also-childs" mode="index"/>
      <xsl:if test="opentopic-index:index.entry">
        <type:pair key="entries">
          <type:array>
            <xsl:apply-templates select="opentopic-index:index.entry" mode="index"/>
          </type:array>
        </type:pair>
      </xsl:if>
    </type:dictionary>
  </xsl:template>

  <xsl:template match="opentopic-index:formatted-value" mode="index">
    <xsl:apply-templates select="node()" mode="ast"/>
  </xsl:template>

  <xsl:template match="opentopic-index:see-childs" mode="index">
    <type:pair key="see">
      <type:array>
        <xsl:apply-templates select="opentopic-index:index.entry" mode="index-target"/>
      </type:array>
    </type:pair>
  </xsl:template>

  <xsl:template match="opentopic-index:see-also-childs" mode="index">
    <type:pair key="see-also">
      <type:array>
        <xsl:apply-templates select="opentopic-index:index.entry" mode="index-target"/>
      </type:array>
    </type:pair>
  </xsl:template>

  <!-- Entry that a reference points to. If it isn't in the index, its ID is none. -->
  <xsl:mode name="index-target"/>

  <xsl:template match="opentopic-index:index.entry" mode="index-target">
    <xsl:variable name="entry" select="key('typ:index-entry', typ:see-path(.))[1]" as="element()?"/>
    <type:dictionary>
      <type:pair key="body">
        <type:content>
          <xsl:for-each select="descendant-or-self::opentopic-index:index.entry/opentopic-index:formatted-value">
            <xsl:if test="position() ne 1">
              <xsl:text>, </xsl:text>
            </xsl:if>
            <xsl:apply-templates select="." mode="index"/>
          </xsl:for-each>
        </type:content>
      </type:pair>
      <type:pair key="id">
        <xsl:choose>
          <xsl:when test="exists($entry)">
            <type:str>{generate-id($entry)}</type:str>
          </xsl:when>
          <xsl:otherwise>
            <type:none/>
          </xsl:otherwise>
        </xsl:choose>
      </type:pair>
    </type:dictionary>
  </xsl:template>

</xsl:stylesheet>
