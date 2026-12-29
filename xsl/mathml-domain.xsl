<?xml version="1.0" encoding="utf-8"?>
<!--
  Converts the DITA equation and MathML domains to the math element of the model, which contains Typst math markup.
  The conversion of MathML itself is in mathml/mathml2typ.xsl.
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:m="http://www.w3.org/1998/Math/MathML"
                xmlns:mml="com.elovirta.typst.mathml"
                exclude-result-prefixes="xs typ m mml"
                version="3.0"
                default-mode="model">

  <xsl:import href="mathml/mathml2typ.xsl"/>

  <xsl:mode name="model"/>

  <!-- Location of the merged file, to which mathmlref references are relative -->
  <xsl:param name="typ:input-uri" select="string(base-uri(/))" as="xs:string"/>

  <!-- Get the closest equation element, which decides whether an equation is a block. A caption is not a part of it. -->
  <xsl:function name="typ:equation" as="element()?">
    <xsl:param name="node" as="node()"/>
    <xsl:sequence select="$node/ancestor::*[contains(@class, ' equation-d/equation-inline ') or
                                            contains(@class, ' equation-d/equation-block ') or
                                            contains(@class, ' equation-d/equation-figure ') or
                                            contains(@class, ' topic/title ')][1]
                                           [not(contains(@class, ' topic/title '))]"/>
  </xsl:function>

  <!-- Get the MathML of an equation block or figure, without that of nested equations -->
  <xsl:function name="typ:equations" as="element()*">
    <xsl:param name="container" as="element()"/>
    <xsl:sequence select="$container/descendant::*[self::m:math or contains(@class, ' mathml-d/mathmlref ')]
                                                  [typ:equation(.) is $container]"/>
  </xsl:function>

  <!-- Get the equation that an equation number belongs to: the one before it, or else the first one -->
  <xsl:function name="typ:numbered-equation" as="element()?">
    <xsl:param name="number" as="element()"/>
    <xsl:variable name="container" select="typ:equation($number)[not(contains(@class, ' equation-d/equation-inline '))]"
                  as="element()?"/>
    <xsl:variable name="equations" select="$container ! typ:equations(.)" as="element()*"/>
    <xsl:sequence select="($equations[. &lt;&lt; $number][last()], $equations[1])[1]"/>
  </xsl:function>

  <!-- Test if the ID of an element is written to its equation, so that links can show the equation number -->
  <xsl:function name="typ:labels-equation" as="xs:boolean">
    <xsl:param name="element" as="element()"/>
    <xsl:sequence select="contains($element/@class, ' equation-d/equation-block ') and
                          exists(typ:equations($element))"/>
  </xsl:function>

  <xsl:template match="*[contains(@class, ' topic/foreign ')][m:math or *[contains(@class, ' mathml-d/mathmlref ')]
                                                             or *[contains(@class, ' mathml-d/mathml ')]]"
                priority="30">
    <xsl:apply-templates select="*"/>
  </xsl:template>

  <xsl:template match="m:math">
    <xsl:call-template name="typ:math">
      <xsl:with-param name="math" select="."/>
    </xsl:call-template>
  </xsl:template>

  <!-- MathML in a separate file, which has the equation as its root or in the element that the fragment names -->
  <xsl:template match="*[contains(@class, ' mathml-d/mathmlref ')]" priority="60">
    <xsl:variable name="path" select="tokenize(@href, '#')[1]" as="xs:string?"/>
    <xsl:variable name="fragment" select="substring-after(@href, '#')" as="xs:string"/>
    <xsl:variable name="uri" as="xs:string?"
                  select="if ($path and $typ:input-uri) then string(resolve-uri($path, $typ:input-uri)) else ()"/>
    <xsl:variable name="document" as="document-node()?"
                  select="if (exists($uri) and doc-available($uri)) then doc($uri) else ()"/>
    <xsl:variable name="math" as="element(m:math)?"
                  select="if ($fragment)
                          then ($document//*[@id = $fragment]/descendant-or-self::m:math)[1]
                          else ($document//m:math)[1]"/>
    <xsl:choose>
      <xsl:when test="exists($math)">
        <xsl:call-template name="typ:math">
          <xsl:with-param name="math" select="$math"/>
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="typ:warn">
          <xsl:with-param name="message" select="'Cannot read MathML from ''' || @href || ''', leaving out equation.'"/>
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Write the model of an equation. The context element is the MathML, or the reference to it. -->
  <xsl:template name="typ:math">
    <xsl:param name="math" as="element(m:math)"/>
    <xsl:variable name="equation" select="typ:equation(.)" as="element()?"/>
    <xsl:variable name="numbers" as="element()*"
                  select="$equation/descendant::*[contains(@class, ' equation-d/equation-number ')]
                                                 [typ:numbered-equation(.) is current()]"/>
    <xsl:variable name="unsupported" select="mml:unsupported-elements($math)" as="xs:string*"/>
    <xsl:if test="exists($unsupported)">
      <xsl:call-template name="typ:warn">
        <xsl:with-param name="message"
                        select="'Typst output does not support the MathML elements ' ||
                                string-join($unsupported ! ('''' || . || ''''), ', ') || ', writing their content.'"/>
      </xsl:call-template>
    </xsl:if>
    <math block="{(($math/@display = 'block' or $math/@mode = 'display') and
                   empty(ancestor::*[contains(@class, ' topic/title ')])) or
                  exists($equation[not(contains(@class, ' equation-d/equation-inline '))])}">
      <xsl:if test="exists($equation) and typ:labels-equation($equation) and typ:equations($equation)[1] is .
                    and $equation/@id and exists(key('typ:link', $equation/@id))">
        <xsl:apply-templates select="$equation/@id"/>
      </xsl:if>
      <source>
        <xsl:value-of select="mml:to-typst($math)"/>
      </source>
      <xsl:for-each select="$numbers[1]">
        <number>
          <xsl:if test="normalize-space()">
            <xsl:apply-templates/>
          </xsl:if>
        </number>
      </xsl:for-each>
    </math>
  </xsl:template>

  <!-- A number without MathML, such as next to an image of an equation -->
  <xsl:template match="*[contains(@class, ' equation-d/equation-number ')]" priority="40">
    <xsl:if test="empty(typ:numbered-equation(.)) and normalize-space()">
      <xsl:text>(</xsl:text>
      <xsl:apply-templates/>
      <xsl:text>)</xsl:text>
    </xsl:if>
  </xsl:template>

</xsl:stylesheet>
