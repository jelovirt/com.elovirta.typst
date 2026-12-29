<?xml version="1.0" encoding="utf-8"?>
<!-- Replaces the stylesheet in DITA-OT, so that tests can run without DITA-OT -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:dita-ot="http://dita-ot.sourceforge.net/ns/201007/dita-ot"
                version="3.0">
  <!-- Keys with the same name are combined, so the stub needs the keys of the original -->
  <xsl:key name="id" match="*[@id]" use="@id"/>

  <xsl:function name="dita-ot:get-topic-id" as="xs:string?">
    <xsl:param name="href"/>
    <xsl:sequence select="tokenize(substring-after($href, '#'), '/')[1]"/>
  </xsl:function>

  <xsl:function name="dita-ot:get-element-id" as="xs:string?">
    <xsl:param name="href"/>
    <xsl:sequence select="tokenize(substring-after($href, '#'), '/')[2]"/>
  </xsl:function>

  <xsl:template name="getVariable">
    <xsl:param name="id"/>
    <xsl:value-of select="$id"/>
  </xsl:template>
</xsl:stylesheet>
