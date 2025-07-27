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

  <xsl:include href="table.xsl"/>

  <xsl:mode name="model"/>

  <xsl:strip-space elements="topic concept task reference body conbody taskbody refbody ul ol topic table tgroup row dl dlentry"/>

  <xsl:template match="/">
    <xsl:apply-templates select="*"/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' map/map ')]">
    <document>
      <xsl:apply-templates select="*[contains(@class, ' topic/topic ')]"/>
    </document>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/topic ')]">
    <xsl:apply-templates select="*[contains(@class, ' topic/title ')]"/>
    <xsl:apply-templates select="*[contains(@class, ' topic/abstract ')]"/>
    <xsl:apply-templates select="*[contains(@class, ' topic/shortdesc ')]"/>
    <xsl:apply-templates select="*[contains(@class, ' topic/body ')]"/>
    <xsl:apply-templates select="*[contains(@class, ' topic/topic ')]"/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/topic ')]/*[contains(@class, ' topic/title ')]">
    <heading level="{count(ancestor::*[contains(@class, ' topic/topic ')])}">
      <xsl:apply-templates/>
      <xsl:if test="../@id">
        <xsl:text> </xsl:text>
        <label>
          <xsl:value-of select="../@id"/>
        </label>
      </xsl:if>
    </heading>
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' topic/alt ')]"/>
  
  <xsl:template match="*[contains(@class, ' topic/draft-comment ')]"/>

  <xsl:template match="*[contains(@class, ' topic/shortdesc ')]">
    <par>
      <xsl:apply-templates/>
    </par>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/abstract ')]//*[contains(@class, ' topic/shortdesc ')]" priority="10">
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/abstract ')]">
    <par>
      <xsl:apply-templates/>
    </par>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/body ')]">
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/p ')]">
    <par>
      <xsl:apply-templates/>
    </par>
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' topic/fig ')]">
    <figure>
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates select="*[contains(@class, ' topic/title ')]"/>
      <content>
        <xsl:apply-templates select="node() except *[contains(@class, ' topic/title ')]"/>
      </content>
    </figure>
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' topic/fig ')]/*[contains(@class, ' topic/title ')]">
    <caption>
      <xsl:apply-templates/>
    </caption>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/pre ')]">
    <raw block="true">
      <xsl:apply-templates mode="text-only"/>
    </raw>
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' topic/note ')]">
    <par>
      <strong>Note:</strong>
      <xsl:text> </xsl:text>
      <xsl:apply-templates/>
    </par>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/ul ')]">
    <list>
      <xsl:apply-templates/>
    </list>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/ol ')]">
    <enum>
      <xsl:apply-templates/>
    </enum>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/li ')]">
    <item>
      <xsl:apply-templates/>
    </item>
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' topic/dl ')]">
    <terms>
      <xsl:apply-templates/>
    </terms>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/dlentry ')]">
    <item>
      <xsl:apply-templates/>  
    </item>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/dt ')]">
    <term>
      <xsl:apply-templates/>
    </term>
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' topic/dd ')]">
    <description>
      <xsl:apply-templates/>
    </description>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/desc ')]">
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/xref ')]">
    <link label="{substring(@href, 2)}">
      <xsl:apply-templates/>
    </link>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/xref ')][empty(node())]" priority="10">
    <ref label="{substring(@href, 2)}"/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/xref ')][@scope = 'external']" priority="20">
    <link dest="{@href}">
      <xsl:apply-templates/>
    </link>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/tm ')]">
    <xsl:apply-templates/>
    <xsl:choose>
      <xsl:when test="@tmtype = 'tm'">™</xsl:when>
      <xsl:when test="@tmtype = 'reg'">®</xsl:when>
      <xsl:when test="@tmtype = 'service'">℠</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' pr-d/codeph ')]">
    <raw>
      <xsl:apply-templates mode="text-only"/>
    </raw>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' sw-d/filepath ')]">
    <xsl:text>#text(font: "Cascadia Mono")[</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/keyword ')]">
    <xsl:apply-templates/>
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' hi-d/b ')]">
    <strong>
      <xsl:apply-templates/>
    </strong>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' hi-d/i ')]">
    <emph>
      <xsl:apply-templates/>
    </emph>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' hi-d/sub ')]">
    <sub>
      <xsl:apply-templates/>
    </sub>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' hi-d/sup ')]">
    <super>
      <xsl:apply-templates/>
    </super>
  </xsl:template>

  <xsl:template match="text()">
    <xsl:value-of select="."/>
  </xsl:template>
  
  <xsl:template match="@id">
    <xsl:attribute name="label" select="."/>
  </xsl:template>
  
  <xsl:template match="@*"/>

  <xsl:mode name="text-only" on-no-match="text-only-copy"/>

<!--
  <xsl:template match="*" mode="text-only">
    <xsl:apply-templates mode="#current"/>
  </xsl:template>
  
  <xsl:template match="text()" mode="text-only">
    <xsl:value-of select="."/>
  </xsl:template>
  -->
</xsl:stylesheet>
