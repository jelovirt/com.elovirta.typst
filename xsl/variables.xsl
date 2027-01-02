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
    <xsl:sequence select="typ:variable($ctx, $id, ())"/>
  </xsl:function>

  <!--
    Get a generated text with parameters. The names of the elements in $params are the names of the parameters.
    The text is empty if DITA-OT has only a comment in place of a translation.
  -->
  <xsl:function name="typ:variable" as="xs:string">
    <xsl:param name="ctx" as="node()"/>
    <xsl:param name="id" as="xs:string"/>
    <xsl:param name="params" as="element()*"/>
    <xsl:variable name="value" as="node()*">
      <xsl:for-each select="$ctx">
        <xsl:call-template name="getVariable">
          <xsl:with-param name="id" select="$id"/>
          <xsl:with-param name="params" select="$params"/>
        </xsl:call-template>
      </xsl:for-each>
    </xsl:variable>
    <xsl:sequence select="string-join($value[not(self::comment())])"/>
  </xsl:function>

  <xsl:template name="typ:warn">
    <xsl:param name="message" as="xs:string"/>
    <xsl:message>
      <xsl:processing-instruction name="level">WARN</xsl:processing-instruction>
      <xsl:value-of select="$message"/>
    </xsl:message>
  </xsl:template>

</xsl:stylesheet>
