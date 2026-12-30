<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                exclude-result-prefixes="xs typ"
                version="3.0">

  <xsl:import href="plugin:org.dita.base:xsl/common/dita-utilities.xsl"/>
  <xsl:import href="plugin:org.dita.base:xsl/common/output-message.xsl"/>

  <!-- Get a generated text in the language of the context node -->
  <xsl:function name="typ:variable" as="xs:string">
    <xsl:param name="ctx" as="node()"/>
    <xsl:param name="id" as="xs:string"/>
    <xsl:variable name="value" as="node()*">
      <xsl:for-each select="$ctx">
        <xsl:call-template name="getVariable">
          <xsl:with-param name="id" select="$id"/>
        </xsl:call-template>
      </xsl:for-each>
    </xsl:variable>
    <xsl:sequence select="string-join($value)"/>
  </xsl:function>

  <!--
    Get a generated text that only the pdf2 plug-in has, with a value in place of its parameter.
    Returns an empty sequence if there is no text for the language.
  -->
  <xsl:function name="typ:pdf-variable" as="xs:string?">
    <xsl:param name="ctx" as="node()"/>
    <xsl:param name="id" as="xs:string"/>
    <xsl:param name="value" as="xs:string"/>
    <xsl:variable name="language" as="xs:string"
                  select="lower-case(replace(($ctx/ancestor-or-self::*/@xml:lang)[last()], '-', '_'))"/>
    <xsl:variable name="files" as="xs:string*"
                  select="(replace($language, '_.*$', '') || upper-case(replace($language, '^[a-z]+', '')),
                           replace($language, '_.*$', ''))
                          ! ('plugin:org.dita.pdf2:cfg/common/vars/' || . || '.xml')"/>
    <xsl:variable name="variable" as="element()?"
                  select="($files[doc-available(.)] ! doc(.)//*:variable[@id = $id])[1]"/>
    <xsl:sequence select="$variable ! string-join(node() ! (if (self::*:param) then $value else string(.)))"/>
  </xsl:function>

  <!-- Get a generated text that DITA-OT does not have. Returns an empty sequence if there is no text for the language. -->
  <xsl:function name="typ:own-variable" as="xs:string?">
    <xsl:param name="ctx" as="node()"/>
    <xsl:param name="id" as="xs:string"/>
    <xsl:variable name="language" select="(($ctx/ancestor-or-self::*/@xml:lang)[last()], 'en')[1]" as="xs:string"/>
    <xsl:sequence select="doc('strings.xml')/strings/language[@xml:lang = lower-case(tokenize($language, '[\-_]')[1])]
                          /str[@name = $id]/string()"/>
  </xsl:function>

  <xsl:template name="typ:warn">
    <xsl:param name="message" as="xs:string"/>
    <xsl:message>
      <xsl:processing-instruction name="level">WARN</xsl:processing-instruction>
      <xsl:value-of select="$message"/>
    </xsl:message>
  </xsl:template>

</xsl:stylesheet>
