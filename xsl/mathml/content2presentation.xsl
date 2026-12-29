<?xml version="1.0" encoding="utf-8"?>
<!--
  Converts content MathML to presentation MathML with ctop/ctop.xsl, which is an unmodified copy of a third-party file.
  See NOTICE. Put changes in this stylesheet instead of the copy.

  Call mml:to-presentation with an m:math element. Presentation MathML is returned as is.
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:m="http://www.w3.org/1998/Math/MathML"
                xmlns:mml="com.elovirta.typst.mathml"
                exclude-result-prefixes="xs m mml"
                version="3.0">

  <xsl:import href="ctop/ctop.xsl"/>

  <xsl:mode name="mml:prepare" on-no-match="shallow-copy"/>

  <!-- Elements that only content MathML has, and that every content MathML expression contains at least one of -->
  <xsl:variable name="mml:content-elements" as="xs:string+"
                select="'apply', 'bind', 'reln', 'ci', 'cn', 'csymbol', 'cs', 'cbytes', 'cerror', 'share', 'declare',
                        'lambda', 'interval', 'set', 'list', 'vector', 'matrix', 'piecewise', 'integers', 'reals',
                        'rationals', 'naturalnumbers', 'complexes', 'primes', 'exponentiale', 'imaginaryi',
                        'notanumber', 'true', 'false', 'emptyset', 'pi', 'eulergamma', 'infinity', 'ident'"/>

  <xsl:variable name="mml:presentation-encodings" as="xs:string+"
                select="'MathML-Presentation', 'application/mathml-presentation+xml'"/>

  <xsl:function name="mml:to-presentation" as="element(m:math)">
    <xsl:param name="math" as="element(m:math)"/>
    <xsl:choose>
      <xsl:when test="$math//m:*[local-name() = $mml:content-elements]
                                [not(ancestor::m:annotation-xml or ancestor::m:annotation)]">
        <xsl:variable name="prepared" as="element(m:math)">
          <xsl:apply-templates select="$math" mode="mml:prepare"/>
        </xsl:variable>
        <xsl:apply-templates select="$prepared" mode="c2p"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$math"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:function>

  <!-- MathML 1 name of apply for relations. ctop.xsl supports it only for some relations. -->
  <xsl:template match="m:reln" mode="mml:prepare">
    <m:apply>
      <xsl:apply-templates select="@* | node()" mode="#current"/>
    </m:apply>
  </xsl:template>

  <!-- ctop.xsl recognizes only one of the encodings -->
  <xsl:template match="m:semantics[m:annotation-xml/@encoding = $mml:presentation-encodings]" mode="mml:prepare">
    <m:mrow>
      <xsl:apply-templates select="m:annotation-xml[@encoding = $mml:presentation-encodings][1]/node()" mode="#current"/>
    </m:mrow>
  </xsl:template>

  <!-- Replace a reference with the expression that it refers to, unless the expression contains the reference -->
  <xsl:template match="m:share" mode="mml:prepare">
    <xsl:param name="open" as="element()*" tunnel="yes"/>
    <xsl:variable name="id" select="substring-after(@href, '#')" as="xs:string"/>
    <xsl:variable name="target" select="(ancestor::m:math[1]//m:*[@id = $id])[1]" as="element()?"/>
    <xsl:choose>
      <xsl:when test="exists($target) and empty($target intersect ($open, ancestor::*))">
        <xsl:apply-templates select="$target" mode="#current">
          <xsl:with-param name="open" select="$open, $target" tunnel="yes"/>
        </xsl:apply-templates>
      </xsl:when>
      <xsl:otherwise>
        <xsl:next-match/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

</xsl:stylesheet>
