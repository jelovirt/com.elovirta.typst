<?xml version="1.0" encoding="utf-8"?>
<!--
  Converts the DITA equation and MathML domains to the syntax tree of Typst.
  The conversion of MathML itself is in mathml/content2presentation.xsl and mathml/mathml2ast.xsl.
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:m="http://www.w3.org/1998/Math/MathML"
                xmlns:mml="com.elovirta.typst.mathml"
                xmlns:code="com.elovirta.typst.code"
                xmlns:type="com.elovirta.typst.type"
                xmlns:math="com.elovirta.typst.math"
                exclude-result-prefixes="#all"
                expand-text="yes"
                version="3.0"
                default-mode="ast">

  <xsl:import href="mathml/content2presentation.xsl"/>
  <xsl:import href="mathml/mathml2ast.xsl"/>

  <xsl:mode name="ast"/>

  <!-- Get the closest equation element, which decides whether an equation is a block. A caption is not a part of it. -->
  <xsl:function name="typ:equation" as="element()?">
    <xsl:param name="node" as="node()"/>
    <xsl:sequence select="$node/ancestor::*[contains-token(@class, 'equation-d/equation-inline') or
                                            contains-token(@class, 'equation-d/equation-block') or
                                            contains-token(@class, 'equation-d/equation-figure') or
                                            contains-token(@class, 'topic/title')][1]
                                           [not(contains-token(@class, 'topic/title'))]"/>
  </xsl:function>

  <!-- Get the MathML of an equation block or figure, without that of nested equations -->
  <xsl:function name="typ:equations" as="element(m:math)*">
    <xsl:param name="container" as="element()"/>
    <xsl:sequence select="$container/descendant::m:math[typ:equation(.) is $container]"/>
  </xsl:function>

  <!-- Get the equation that an equation number belongs to: the one before it, or else the first one -->
  <xsl:function name="typ:numbered-equation" as="element(m:math)?">
    <xsl:param name="number" as="element()"/>
    <xsl:variable name="container" select="typ:equation($number)[not(contains-token(@class, 'equation-d/equation-inline'))]"
                  as="element()?"/>
    <xsl:variable name="equations" select="$container ! typ:equations(.)" as="element(m:math)*"/>
    <xsl:sequence select="($equations[. &lt;&lt; $number][last()], $equations[1])[1]"/>
  </xsl:function>

  <xsl:template match="*[contains-token(@class, 'topic/foreign')][m:math or *[contains-token(@class, 'mathml-d/mathml')]]"
                priority="30">
    <xsl:apply-templates select="*"/>
  </xsl:template>

  <xsl:template match="m:math">
    <xsl:variable name="equation" select="typ:equation(.)" as="element()?"/>
    <xsl:variable name="numbers" as="element()*"
                  select="$equation/descendant::*[contains-token(@class, 'equation-d/equation-number')]
                                                 [typ:numbered-equation(.) is current()]"/>
    <xsl:variable name="presentation" select="mml:to-presentation(.)" as="element(m:math)"/>
    <xsl:variable name="unsupported" select="mml:unsupported-elements($presentation)" as="xs:string*"/>
    <xsl:if test="exists($unsupported)">
      <xsl:call-template name="typ:warn">
        <xsl:with-param name="message"
                        select="'Typst output does not support the MathML elements ' ||
                                string-join($unsupported ! ('''' || . || ''''), ', ') || ', writing their content.'"/>
      </xsl:call-template>
    </xsl:if>
    <xsl:variable name="number" select="$numbers[1]" as="element()?"/>
    <math:equation>
      <xsl:if test="$equation[contains-token(@class, 'equation-d/equation-block')]/typ:equations(.)[1] is . and
                    exists(key('typ:link', $equation/@id))">
        <xsl:apply-templates select="$equation/@id"/>
      </xsl:if>
      <xsl:if test="(@display = 'block' or @mode = 'display') and empty(ancestor::*[contains-token(@class, 'topic/title')]) or
                    exists($equation[not(contains-token(@class, 'equation-d/equation-inline'))])">
        <code:argument name="block">
          <type:bool>true</type:bool>
        </code:argument>
      </xsl:if>
      <xsl:if test="exists($number)">
        <code:argument name="numbering">
          <xsl:choose>
            <xsl:when test="normalize-space($number)">
              <code:function>
                <code:parameter name="_"/>
                <type:content>
                  <xsl:text>(</xsl:text>
                  <xsl:apply-templates select="$number/node()"/>
                  <xsl:text>)</xsl:text>
                </type:content>
              </code:function>
            </xsl:when>
            <xsl:otherwise>
              <type:str>(1)</type:str>
            </xsl:otherwise>
          </xsl:choose>
        </code:argument>
      </xsl:if>
      <xsl:sequence select="mml:to-ast($presentation)"/>
    </math:equation>
    <!-- An equation with its own number doesn't use a generated one -->
    <xsl:if test="normalize-space($number)">
      <xsl:call-template name="typ:restore-counter">
        <xsl:with-param name="element" as="element()">
          <code:field name="equation">
            <code:variable name="math"/>
          </code:field>
        </xsl:with-param>
      </xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- A number without MathML, such as next to an image of an equation -->
  <xsl:template match="*[contains-token(@class, 'equation-d/equation-number')]" priority="40">
    <xsl:if test="empty(typ:numbered-equation(.)) and normalize-space()">
      <xsl:text>(</xsl:text>
      <xsl:apply-templates/>
      <xsl:text>)</xsl:text>
    </xsl:if>
  </xsl:template>

</xsl:stylesheet>
