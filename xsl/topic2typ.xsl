<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:opentopic-i18n="http://www.idiominc.com/opentopic/i18n"
                xmlns:opentopic-index="http://www.idiominc.com/opentopic/index"
                xmlns:opentopic="http://www.idiominc.com/opentopic"
                xmlns:opentopic-func="http://www.idiominc.com/opentopic/exsl/function"
                xmlns:ditaarch="http://dita.oasis-open.org/architecture/2005/"
                exclude-result-prefixes="opentopic-index opentopic opentopic-i18n opentopic-func"
                version="3.0">

  <xsl:output method="text"/>

  <xsl:strip-space elements="topic concept task reference body conbody taskbody refbody ul ol topic table tgroup row dl dlentry"/>

  <xsl:template match="/">
    <xsl:text>
#set page(
  paper: "us-letter",
  header: align(right)[
    A fluid dynamic model for
    glacier flow
  ],
  numbering: "1",
)
#set par(justify: true)
#set text(
  font: "Libertinus Serif",
  size: 11pt,
)
#show link: underline
    </xsl:text>
    <xsl:apply-templates select="*"/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' map/map ')]">
    <xsl:apply-templates select="*[contains(@class, ' topic/topic ')]"/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/topic ')]">
    <xsl:apply-templates select="*[contains(@class, ' topic/title ')]"/>
    <xsl:apply-templates select="*[contains(@class, ' topic/shortdesc ')]"/>
    <xsl:apply-templates select="*[contains(@class, ' topic/body ')]"/>
    <xsl:apply-templates select="*[contains(@class, ' topic/topic ')]"/>
    <xsl:text>&#xA;&#xA;</xsl:text>
<!--    <xsl:text>#pagebreak()&#xA;</xsl:text>-->
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/title ')]">
    <xsl:for-each select="ancestor::*[contains(@class, ' topic/topic ')]">
      <xsl:text>=</xsl:text>
    </xsl:for-each>
    <xsl:text> </xsl:text>
    <xsl:apply-templates/>
    <xsl:if test="../@id">
      <xsl:text> &lt;</xsl:text>
      <xsl:value-of select="../@id"/>
      <xsl:text>&gt;</xsl:text>
    </xsl:if>
    <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' topic/alt ')]"/>
  
  <xsl:template match="*[contains(@class, ' topic/draft-comment ')]"/>

  <xsl:template match="*[contains(@class, ' topic/shortdesc ')]">
    <xsl:apply-templates/>
    <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/body ')]">
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/p ')]">
    <xsl:apply-templates/>
    <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/pre ')]">
    <xsl:text>```&#xA;</xsl:text>
    <xsl:apply-templates mode="text-only"/>
    <xsl:text>&#xA;```</xsl:text>
    <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>  
  
  <xsl:template match="*[contains(@class, ' topic/note ')]">
    <xsl:text>*Note:* </xsl:text>
    <xsl:apply-templates/>
    <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/ul ')] | *[contains(@class, ' topic/ol ')]">
    <xsl:apply-templates/>
    <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/ul ')]/*[contains(@class, ' topic/li ')]">
    <xsl:text>- </xsl:text>
    <xsl:apply-templates/>
    <xsl:text>&#xA;</xsl:text>
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' topic/ol ')]/*[contains(@class, ' topic/li ')]">
    <xsl:text>+ </xsl:text>
    <xsl:apply-templates/>
    <xsl:text>&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/dt ')]">
    <xsl:text>/ </xsl:text>
    <xsl:apply-templates/>
    <xsl:text>: </xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/dlentry ')]">
    <xsl:apply-templates/>
    <xsl:text>&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/desc ')]">
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/xref ')]">
    <xsl:text>#link("&lt;</xsl:text>
    <xsl:value-of select="substring(@href, 2)"/>
    <xsl:text>&gt;")[</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/xref ')][empty(node())]" priority="10">
    <xsl:text>@</xsl:text>
    <xsl:value-of select="substring(@href, 2)"/>
  </xsl:template>


  <xsl:template match="*[contains(@class, ' topic/xref ')][@scope = 'external']" priority="20">
    <xsl:text>#link("</xsl:text>
    <xsl:value-of select="@href"/>
    <xsl:text>")[</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>]</xsl:text>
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
    <xsl:text>`</xsl:text>
    <xsl:apply-templates mode="text-only"/>
    <xsl:text>`</xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' sw-d/filepath ')]">
    <xsl:text>#text(font: "Cascadia Mono")[</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/keyword ')]">
<!--    <xsl:text>*</xsl:text>-->
    <xsl:apply-templates/>
<!--    <xsl:text>*</xsl:text>-->
  </xsl:template>
  
  <xsl:template match="*[contains(@class, ' hi-d/b ')]">
    <xsl:text> *</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>* </xsl:text>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' hi-d/i ')]">
    <xsl:text> _</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>_ </xsl:text>
  </xsl:template>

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
  
</xsl:stylesheet>
