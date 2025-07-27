<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:opentopic-i18n="http://www.idiominc.com/opentopic/i18n"
                xmlns:opentopic-index="http://www.idiominc.com/opentopic/index"
                xmlns:opentopic="http://www.idiominc.com/opentopic"
                xmlns:opentopic-func="http://www.idiominc.com/opentopic/exsl/function"
                xmlns:ditaarch="http://dita.oasis-open.org/architecture/2005/"
                exclude-result-prefixes="opentopic-index opentopic opentopic-i18n opentopic-func"
                version="3.0"
                default-mode="model">

  <xsl:mode name="model"/>

  <xsl:template match="*[contains(@class, ' topic/simpletable ')]">
    <table>
      <xsl:choose>
        <xsl:when test="@relcolwidth">
          <xsl:attribute name="columns" select="normalize-space(translate(@relcolwidth, '*', ''))"/>
        </xsl:when>
      </xsl:choose>
      <xsl:apply-templates select="*[contains(@class, ' topic/sthead ')]"/>
      <body>
        <xsl:apply-templates select="*[contains(@class, ' topic/strow ')]"/>
      </body>
    </table>
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' topic/sthead ')]">
    <header>
      <row>
        <xsl:apply-templates select="*[contains(@class, ' topic/stentry ')]"/>
      </row>
    </header>
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' topic/strow ')]">
    <row>
      <xsl:apply-templates select="*[contains(@class, ' topic/stentry ')]"/>
    </row>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/stentry ')]">
    <cell>
      <xsl:if test="@rowspan">
        <xsl:attribute name="rowspan" select="@rowspan"/>
      </xsl:if>
      
      <xsl:apply-templates/>
    </cell>
  </xsl:template>
  

</xsl:stylesheet>
