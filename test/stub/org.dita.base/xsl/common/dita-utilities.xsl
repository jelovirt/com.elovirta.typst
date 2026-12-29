<?xml version="1.0" encoding="utf-8"?>
<!-- Replaces the stylesheet in DITA-OT, so that tests can run without DITA-OT -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" version="3.0">
  <!-- Keys with the same name are combined, so the stub needs the keys of the original -->
  <xsl:key name="id" match="*[@id]" use="@id"/>

  <xsl:template name="getVariable">
    <xsl:param name="id"/>
    <xsl:value-of select="$id"/>
  </xsl:template>
</xsl:stylesheet>
