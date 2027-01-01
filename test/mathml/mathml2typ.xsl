<?xml version="1.0" encoding="utf-8"?>
<!-- Converts MathML to Typst, to test the syntax tree and the Typst source together -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:math="com.elovirta.typst.math"
                xmlns:mml="com.elovirta.typst.mathml"
                exclude-result-prefixes="#all"
                version="3.0">

  <xsl:import href="../../xsl/ast.xsl"/>
  <xsl:import href="../../xsl/mathml/mathml2ast.xsl"/>
  <xsl:import href="../../xsl/ast2typ.xsl"/>

  <xsl:function name="mml:to-typst" as="xs:string">
    <xsl:param name="math" as="element()"/>
    <xsl:variable name="content" as="element()">
      <math:sequence>
        <xsl:sequence select="mml:to-ast($math)"/>
      </math:sequence>
    </xsl:variable>
    <xsl:value-of>
      <xsl:apply-templates select="$content" mode="math"/>
    </xsl:value-of>
  </xsl:function>

</xsl:stylesheet>
