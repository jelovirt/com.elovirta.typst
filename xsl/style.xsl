<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                version="3.0"
                default-mode="style">

  <xsl:mode name="style"/>

  <xsl:template match="*">
    <xsl:text>
#set par(justify: true)
#set text(
  font: "Libertinus Serif",
  size: 11pt,
)
#show link: underline
</xsl:text>
  </xsl:template>

</xsl:stylesheet>
