<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                exclude-result-prefixes="xs typ"
                version="3.0">

  <xsl:output method="text"/>

  <xsl:template match="/">
    <xsl:apply-templates select="*"/>
  </xsl:template>

  <xsl:template match="document">
    <xsl:apply-templates select="*">
      <xsl:with-param name="indent" select="0" as="xs:integer" tunnel="yes"/>
    </xsl:apply-templates>
  </xsl:template>

  <!-- Block -->

  <xsl:template match="heading">
    <xsl:for-each select="1 to @level">
      <xsl:text>=</xsl:text>
    </xsl:for-each>
    <xsl:text> </xsl:text>
    <xsl:apply-templates/>
    <xsl:if test="@label">
      <xsl:text> &lt;</xsl:text>
      <xsl:value-of select="@label"/>
      <xsl:text>&gt;</xsl:text>
    </xsl:if>
    <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>
  
  <xsl:template match="par">
    <xsl:param name="indent" as="xs:integer" tunnel="yes"/>
    <xsl:if test="$indent gt 0">
      <xsl:for-each select="0 to $indent">
        <xsl:text>  </xsl:text>
      </xsl:for-each>
    </xsl:if>

    <xsl:apply-templates/>
    <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>
  
  <xsl:template match="figure">
    <xsl:param name="indent" as="xs:integer" tunnel="yes"/>
    <xsl:if test="$indent gt 0">
      <xsl:for-each select="0 to $indent">
        <xsl:text>  </xsl:text>
      </xsl:for-each>
    </xsl:if>

    <xsl:text>#figure(</xsl:text>
    <xsl:apply-templates select="content/node()"/>
    <xsl:if test="caption">
      <xsl:text>, caption: [</xsl:text>
      <xsl:apply-templates select="caption/node()"/>
      <xsl:text>]</xsl:text>
    </xsl:if>
    <xsl:text>)</xsl:text>
    <xsl:if test="@label">
      <xsl:text> &lt;</xsl:text>
      <xsl:value-of select="@label"/>
      <xsl:text>&gt;</xsl:text>
    </xsl:if>
   <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="raw[@block = 'true']">
    <xsl:param name="indent" as="xs:integer" tunnel="yes"/>
    <xsl:if test="$indent gt 0">
      <xsl:for-each select="0 to $indent">
        <xsl:text>  </xsl:text>
      </xsl:for-each>
    </xsl:if>

    <xsl:text>```&#xA;</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>&#xA;```</xsl:text>
    <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>  

  <xsl:template match="enum | list | terms">
    <xsl:param name="indent" as="xs:integer" tunnel="yes"/>
    <xsl:if test="$indent gt 0">
      <xsl:for-each select="0 to $indent">
        <xsl:text>  </xsl:text>
      </xsl:for-each>
    </xsl:if>

    <xsl:apply-templates select="*"/>
    <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="list/item">
    <xsl:param name="indent" as="xs:integer" tunnel="yes"/>
    <xsl:text>- </xsl:text>
    <xsl:apply-templates>
      <xsl:with-param name="indent" select="$indent + 1" as="xs:integer" tunnel="yes"/>
    </xsl:apply-templates>
    <xsl:text>&#xA;</xsl:text>
  </xsl:template>
  
  <xsl:template match="enum/item">
    <xsl:param name="indent" as="xs:integer" tunnel="yes"/>
    <xsl:text>+ </xsl:text>
    <xsl:apply-templates>
      <xsl:with-param name="indent" select="$indent + 1" as="xs:integer" tunnel="yes"/>
    </xsl:apply-templates>
    <xsl:text>&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="terms/item">
    <xsl:param name="indent" as="xs:integer" tunnel="yes"/>
    <xsl:apply-templates select="*">
      <xsl:with-param name="indent" select="$indent + 1" as="xs:integer" tunnel="yes"/>
    </xsl:apply-templates>
    <xsl:text>&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="terms/item/term">
    <xsl:param name="indent" as="xs:integer" tunnel="yes"/>
    <xsl:text>/ </xsl:text>
    <xsl:apply-templates/>
    <xsl:text>: </xsl:text>
  </xsl:template>

  <xsl:template match="table">
    <xsl:param name="indent" as="xs:integer" tunnel="yes"/>
    <xsl:if test="$indent gt 0">
      <xsl:for-each select="0 to $indent">
        <xsl:text>  </xsl:text>
      </xsl:for-each>
    </xsl:if>

    <xsl:text>#table(</xsl:text>
    <xsl:text>columns: </xsl:text>
    <xsl:choose>
      <xsl:when test="@columns">
        <xsl:text>(</xsl:text>
        <xsl:for-each select="tokenize(@columns, '\s+')">
          <xsl:if test="position() ne 1">, </xsl:if>
          <xsl:value-of select="."/>
          <xsl:text>fr</xsl:text>
        </xsl:for-each>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="sum(for $cell in body/row[1]/cell
                                  return if ($cell/@colspan)
                                         then xs:integer($cell/@colspan)
                                         else 1)"/>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>,&#xA;</xsl:text>
    <xsl:apply-templates select="header">
      <xsl:with-param name="indent" select="0" as="xs:integer" tunnel="yes"/>
    </xsl:apply-templates>
    <xsl:apply-templates select="body">
      <xsl:with-param name="indent" select="0" as="xs:integer" tunnel="yes"/>
    </xsl:apply-templates>
    <xsl:text>)</xsl:text>
    <xsl:text>&#xA;&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="body">
    <xsl:apply-templates select="*"/>
  </xsl:template>

  <xsl:template match="header">
    <xsl:text>table.header(</xsl:text>
    <xsl:apply-templates select="*"/>
    <xsl:text>),</xsl:text>
    <xsl:text>&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="row">
    <xsl:apply-templates select="*"/>
    <xsl:text>&#xA;</xsl:text>
  </xsl:template>

  <xsl:template match="cell">
    <xsl:if test="@colspan | @rowspan">
      <xsl:text>table.cell(</xsl:text>
      <xsl:if test="@rowspan">rowspan: <xsl:value-of select="@rowspan"/>, </xsl:if>
      <xsl:if test="@colspan">colspan: <xsl:value-of select="@colspan"/>, </xsl:if>
      <xsl:text>)</xsl:text>
    </xsl:if>
    <xsl:text>[</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>]</xsl:text>
    <xsl:text>, </xsl:text>
  </xsl:template>

  <!-- Inline -->

  <xsl:template match="ref">
    <xsl:if test="preceding-sibling::node()">
      <xsl:text> </xsl:text>
    </xsl:if>
    <xsl:text>@</xsl:text>
    <xsl:value-of select="@label"/>
    <xsl:if test="following-sibling::node()">
      <xsl:text> </xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="link">
    <xsl:text>#link(</xsl:text>
    <xsl:choose>
      <xsl:when test="@dest">
        <xsl:text>"</xsl:text>
        <xsl:value-of select="@dest"/>
        <xsl:text>"</xsl:text>
      </xsl:when>
      <xsl:when test="@label">
        <xsl:text>&lt;</xsl:text>
        <xsl:value-of select="@label"/>
        <xsl:text>&gt;</xsl:text>
      </xsl:when>
    </xsl:choose>
    <xsl:text>)[</xsl:text>
    <xsl:choose>
      <xsl:when test="normalize-space()">
        <xsl:apply-templates/>
      </xsl:when>
      <xsl:when test="@dest">
        <xsl:value-of select="typ:escape(@dest)"/>
      </xsl:when>
    </xsl:choose>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template match="raw[@block = 'false' or empty(@block)]">
    <xsl:if test="preceding-sibling::node()">
      <xsl:text> </xsl:text>
    </xsl:if>
    <xsl:text>`</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>`</xsl:text>
    <xsl:if test="following-sibling::node()">
      <xsl:text> </xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="strong">
    <xsl:if test="preceding-sibling::node()">
      <xsl:text> </xsl:text>
    </xsl:if>
    <xsl:text>*</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>*</xsl:text>
    <xsl:if test="following-sibling::node()">
      <xsl:text> </xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="emph">
    <xsl:if test="preceding-sibling::node()">
      <xsl:text> </xsl:text>
    </xsl:if>
    <xsl:text>_</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>_</xsl:text>
    <xsl:if test="following-sibling::node()">
      <xsl:text> </xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="sub">
    <xsl:text>#sub[</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template match="super">
    <xsl:text>#super[</xsl:text>
    <xsl:apply-templates/>
    <xsl:text>]</xsl:text>
  </xsl:template>

  <xsl:template match="text()">
    <xsl:value-of select="typ:escape(.)"/>
  </xsl:template>

  <!-- Utils -->

  <xsl:function name="typ:escape" as="xs:string">
    <xsl:param name="text" as="xs:string"/>
    <xsl:sequence select="replace($text, '[`@#\[\]*_]', '\\$0')"/>
  </xsl:function>

</xsl:stylesheet>
