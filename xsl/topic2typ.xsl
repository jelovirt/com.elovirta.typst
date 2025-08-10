<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                version="3.0">

  <xsl:import href="topic2model.xsl"/>
  <xsl:import href="model2typ.xsl"/>
  <xsl:import href="utils.xsl"/>
  <xsl:import href="page.xsl"/>
  <xsl:import href="style.xsl"/>

  <xsl:output method="text"/>

  <xsl:template match="/">
    <xsl:apply-templates select="*" mode="page"/>
    <xsl:apply-templates select="*" mode="style"/>

    <xsl:variable name="flatten" as="document-node()">
      <xsl:document>
        <xsl:apply-templates select="*" mode="flatten"/>
      </xsl:document>
    </xsl:variable>
    <xsl:result-document href="/Users/jarno.elovirta/Downloads/tmp/flatten.xml" method="xml">
      <xsl:sequence select="$flatten"/>
    </xsl:result-document>
    <xsl:variable name="model" as="document-node()">
      <xsl:document>
        <xsl:apply-templates select="$flatten/*" mode="model"/>
      </xsl:document>
    </xsl:variable>
    <xsl:variable name="model-trimmed" as="document-node()">
      <xsl:document>
        <xsl:apply-templates select="$model/*" mode="whitespace"/>
      </xsl:document>
    </xsl:variable>
    <xsl:result-document href="/Users/jarno.elovirta/Downloads/tmp/model.xml" method="xml">
      <xsl:sequence select="$model-trimmed"/>
    </xsl:result-document>
    <xsl:apply-templates select="$model-trimmed/*"/>
  </xsl:template>

  <!--
  <xsl:template match="text()">
    <xsl:if test="preceding-sibling::node() and matches(., '^\s')">
      <xsl:text> </xsl:text>
    </xsl:if>
    <xsl:value-of select="replace(normalize-space(.), '[`@#\[\]*_]', '\\$0')"/>
    <xsl:if test="following-sibling::node() and matches(., '\s$')">
      <xsl:text> </xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:mode name="text-only"/>
  
  <xsl:template match="*" mode="text-only">
    <xsl:apply-templates mode="#current"/>
  </xsl:template>
  
  <xsl:template match="text()" mode="text-only">
    <xsl:value-of select="replace(., '[`@]', '\\$0')"/>
  </xsl:template>
  -->
  
</xsl:stylesheet>
