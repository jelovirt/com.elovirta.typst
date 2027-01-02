<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:opentopic="http://www.idiominc.com/opentopic"
                xmlns:code="com.elovirta.typst.code"
                xmlns:type="com.elovirta.typst.type"
                xmlns:model="com.elovirta.typst.model"
                xmlns:tpl="com.elovirta.typst.template"
                exclude-result-prefixes="#all"
                expand-text="yes"
                version="3.0">

  <xsl:import href="ast.xsl"/>
  <xsl:import href="topic2ast.xsl"/>
  <xsl:import href="complete.xsl"/>
  <xsl:import href="ast2typ.xsl"/>
  <xsl:import href="utils.xsl"/>

  <xsl:output method="text"/>

  <xsl:template match="/">
    <xsl:variable name="flags" as="document-node()">
      <xsl:document>
        <xsl:apply-templates select="*" mode="flags"/>
      </xsl:document>
    </xsl:variable>
    <xsl:variable name="flatten" as="document-node()">
      <xsl:document>
        <xsl:apply-templates select="$flags/*" mode="flatten"/>
      </xsl:document>
    </xsl:variable>
    <xsl:variable name="ast" as="document-node()">
      <xsl:document>
        <model:document>
          <xsl:apply-templates select="*" mode="preamble"/>
          <xsl:apply-templates select="$flatten/*" mode="ast"/>
        </model:document>
      </xsl:document>
    </xsl:variable>
    <xsl:variable name="trimmed" as="document-node()">
      <xsl:document>
        <xsl:apply-templates select="$ast/*" mode="whitespace"/>
      </xsl:document>
    </xsl:variable>
    <xsl:variable name="completed" as="document-node()">
      <xsl:document>
        <xsl:apply-templates select="$trimmed/*" mode="complete"/>
      </xsl:document>
    </xsl:variable>
    <xsl:apply-templates select="$completed/*" mode="markup"/>
  </xsl:template>

  <!-- Get the names of the persons, or if there are none, of the organizations. Contact details are not a part of the name. -->
  <xsl:function name="typ:author-names" as="xs:string*">
    <xsl:param name="author" as="element()"/>
    <xsl:variable name="persons" select="$author//*[contains-token(@class, 'xnal-d/personname')]" as="element()*"/>
    <xsl:variable name="organizations" select="$author//*[contains-token(@class, 'xnal-d/organizationname')]" as="element()*"/>
    <xsl:variable name="names" as="xs:string*"
                  select="if (exists($persons)) then
                            $persons ! string-join(* except *[contains-token(@class, 'xnal-d/otherinfo')], ' ')
                          else if (exists($organizations)) then
                            $organizations ! string()
                          else
                            string($author)"/>
    <xsl:sequence select="$names ! normalize-space()[.]"/>
  </xsl:function>

  <!-- Write the statements that use the document template -->
  <xsl:mode name="preamble"/>

  <xsl:template match="*" mode="preamble">
    <xsl:variable name="map" select="(opentopic:map, .)[1]" as="element()"/>
    <xsl:variable name="booktitle" select="$map/*[contains-token(@class, 'bookmap/booktitle')]" as="element()?"/>
    <xsl:variable name="title" as="element()?"
                  select="($booktitle/*[contains-token(@class, 'bookmap/mainbooktitle')],
                           $map/*[contains-token(@class, 'topic/title')],
                           descendant::*[contains-token(@class, 'topic/topic')][1]/*[contains-token(@class, 'topic/title')])[1]"/>
    <xsl:variable name="subtitle" select="$booktitle/*[contains-token(@class, 'bookmap/booktitlealt')][1]" as="element()?"/>
    <xsl:variable name="authors" as="xs:string*"
                  select="distinct-values($map/*[contains-token(@class, 'map/topicmeta')]
                                          /*[contains-token(@class, 'topic/author')]/typ:author-names(.))"/>
    <xsl:variable name="language" select="tokenize((@xml:lang, 'en')[1], '[\-_]')" as="xs:string+"/>
    <xsl:variable name="region" select="$language[position() gt 1][matches(., '^[A-Za-z]{2}$')][1]" as="xs:string?"/>

    <xsl:variable name="is-bookmap" select="contains-token(@class, 'bookmap/bookmap')" as="xs:boolean"/>
    <xsl:variable name="page-number" as="element()">
      <pagenum>|</pagenum>
    </xsl:variable>
    <xsl:variable name="on-page" select="tokenize(typ:variable(., 'On the page', $page-number), '\|')" as="xs:string+"/>

    <code:import source="template.typ"/>
    <code:let name="page-reference">
      <code:method name="with">
        <code:variable name="page-reference"/>
        <code:argument name="before">
          <type:str>{$on-page[1]}</type:str>
        </code:argument>
        <code:argument name="after">
          <type:str>{$on-page[2]}</type:str>
        </code:argument>
      </code:method>
    </code:let>
    <code:show>
      <code:method name="with">
        <code:variable name="document-template"/>
        <code:argument name="template-theme" break="true">
          <code:variable name="theme"/>
        </code:argument>
        <code:argument name="title" break="true">
          <type:content>{normalize-space(typ:text($title))}</type:content>
        </code:argument>
        <xsl:if test="exists($subtitle)">
          <code:argument name="subtitle" break="true">
            <type:content>{normalize-space(typ:text($subtitle))}</type:content>
          </code:argument>
        </xsl:if>
        <xsl:if test="exists($authors)">
          <code:argument name="authors" break="true">
            <type:array>
              <xsl:for-each select="$authors">
                <type:str>{.}</type:str>
              </xsl:for-each>
            </type:array>
          </code:argument>
        </xsl:if>
        <code:argument name="lang" break="true">
          <type:str>{lower-case($language[1])}</type:str>
        </code:argument>
        <xsl:if test="exists($region)">
          <code:argument name="region" break="true">
            <type:str>{upper-case($region)}</type:str>
          </code:argument>
        </xsl:if>
        <code:argument name="bookmap" break="true">
          <type:bool>{$is-bookmap}</type:bool>
        </code:argument>
        <code:argument name="texts" break="true">
          <type:dictionary>
            <xsl:sequence select="typ:text-pair(., 'contents', 'Table of Contents'),
                                  typ:text-pair(., 'brief-contents', 'brief_toc'),
                                  typ:text-pair(., 'chapter-topics', 'Mini Toc'),
                                  typ:caption-pair(., 'figure', 'Figure'),
                                  typ:caption-pair(., 'table', 'Table')"/>
            <type:pair key="menu-separator" break="true">
              <type:str>{typ:variable(., '#menucascade-separator')}</type:str>
            </type:pair>
            <type:pair key="note-separator" break="true">
              <type:str>{typ:variable(., '#note-separator')}</type:str>
            </type:pair>
          </type:dictionary>
        </code:argument>
      </code:method>
    </code:show>
    <!-- A bookmap sets the position of the table of contents itself -->
    <xsl:if test="contains-token(@class, 'map/map') and not($is-bookmap)">
      <tpl:table-of-contents/>
    </xsl:if>
  </xsl:template>

  <!-- Get a generated text for the template, or an empty sequence if the text is empty in the language -->
  <xsl:function name="typ:text-pair" as="element(type:pair)?">
    <xsl:param name="ctx" as="element()"/>
    <xsl:param name="key" as="xs:string"/>
    <xsl:param name="id" as="xs:string"/>
    <xsl:variable name="text" select="normalize-space(typ:variable($ctx, $id))" as="xs:string"/>
    <xsl:if test="$text">
      <type:pair key="{$key}" break="true">
        <type:content>{$text}</type:content>
      </type:pair>
    </xsl:if>
  </xsl:function>

  <!--
    Get the parts of a caption, such as "Figure 1: Title": the text before the number, the text between the number and the
    title, and the text after the number when there is no title, such as the period in "1. Figure".
  -->
  <xsl:function name="typ:caption-pair" as="element(type:pair)">
    <xsl:param name="ctx" as="element()"/>
    <xsl:param name="key" as="xs:string"/>
    <xsl:param name="type" as="xs:string"/>
    <xsl:variable name="params" as="element()*">
      <number>|</number>
      <title>|</title>
    </xsl:variable>
    <xsl:variable name="caption" select="tokenize(typ:variable($ctx, $type || '.title', $params), '\|')" as="xs:string*"/>
    <xsl:variable name="reference" select="tokenize(typ:variable($ctx, $type || ' Number', $params), '\|')" as="xs:string*"/>
    <type:pair key="{$key}" break="true">
      <type:dictionary>
        <type:pair key="supplement">
          <type:str>{normalize-space($reference[1])}</type:str>
        </type:pair>
        <type:pair key="separator">
          <type:str>{$caption[2]}</type:str>
        </type:pair>
        <type:pair key="suffix">
          <type:str>{$reference[2]}</type:str>
        </type:pair>
      </type:dictionary>
    </type:pair>
  </xsl:function>

  <!-- Text content without content that isn't output, such as index terms -->
  <xsl:function name="typ:text" as="xs:string">
    <xsl:param name="element" as="element()?"/>
    <xsl:value-of>
      <xsl:apply-templates select="$element/node()" mode="text-only"/>
    </xsl:value-of>
  </xsl:function>

</xsl:stylesheet>
