<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:opentopic="http://www.idiominc.com/opentopic"
                exclude-result-prefixes="xs typ opentopic"
                version="3.0">

  <xsl:import href="topic2model.xsl"/>
  <xsl:import href="model2typ.xsl"/>
  <xsl:import href="utils.xsl"/>

  <xsl:output method="text"/>

  <xsl:template match="/">
    <xsl:apply-templates select="*" mode="preamble"/>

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
    <xsl:variable name="model" as="document-node()">
      <xsl:document>
        <xsl:apply-templates select="$flatten" mode="model"/>
      </xsl:document>
    </xsl:variable>
    <xsl:variable name="model-trimmed" as="document-node()">
      <xsl:document>
        <xsl:apply-templates select="$model/*" mode="whitespace"/>
      </xsl:document>
    </xsl:variable>
    <xsl:apply-templates select="$model-trimmed/*"/>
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

  <!-- Write the call to the document template -->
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

    <xsl:text>#import "template.typ": *&#xA;&#xA;</xsl:text>
    <xsl:variable name="on-page" select="tokenize((typ:pdf-variable(., 'On the page', '|'), ' on page |')[1], '\|')" as="xs:string+"/>
    <xsl:text>#let page-reference = page-reference.with(</xsl:text>
    <xsl:value-of select="'before: ' || typ:string($on-page[1]) || ', after: ' || typ:string(string($on-page[2]))"/>
    <xsl:text>)&#xA;&#xA;</xsl:text>
    <xsl:text>#show: document-template.with(&#xA;</xsl:text>
    <xsl:text>  template-theme: theme,&#xA;</xsl:text>
    <xsl:text>  title: [</xsl:text>
    <xsl:value-of select="typ:escape(normalize-space(typ:text($title)))"/>
    <xsl:text>],&#xA;</xsl:text>
    <xsl:if test="exists($subtitle)">
      <xsl:text>  subtitle: [</xsl:text>
      <xsl:value-of select="typ:escape(normalize-space(typ:text($subtitle)))"/>
      <xsl:text>],&#xA;</xsl:text>
    </xsl:if>
    <xsl:if test="exists($authors)">
      <xsl:text>  authors: (</xsl:text>
      <xsl:value-of select="$authors ! (typ:string(.) || ', ')" separator=""/>
      <xsl:text>),&#xA;</xsl:text>
    </xsl:if>
    <xsl:value-of select="'  lang: ' || typ:string(lower-case($language[1])) || ',&#xA;'"/>
    <xsl:if test="exists($region)">
      <xsl:value-of select="'  region: ' || typ:string(upper-case($region)) || ',&#xA;'"/>
    </xsl:if>
    <xsl:variable name="is-bookmap" select="contains-token(@class, 'bookmap/bookmap')" as="xs:boolean"/>
    <xsl:value-of select="'  bookmap: ' || $is-bookmap || ',&#xA;'"/>
    <xsl:text>)&#xA;&#xA;</xsl:text>
    <!-- A bookmap sets the position of the table of contents itself -->
    <xsl:if test="contains-token(@class, 'map/map') and not($is-bookmap)">
      <xsl:text>#table-of-contents()&#xA;&#xA;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- Text content without content that isn't output, such as index terms -->
  <xsl:function name="typ:text" as="xs:string">
    <xsl:param name="element" as="element()?"/>
    <xsl:value-of>
      <xsl:apply-templates select="$element/node()" mode="text-only"/>
    </xsl:value-of>
  </xsl:function>

</xsl:stylesheet>
