<?xml version="1.0" encoding="utf-8"?>
<!--
  Completes the syntax tree of Typst (see ast.xsl) in ways that need the whole document: texts and targets of links,
  labels that are used, and functions without content.
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:ast="com.elovirta.typst.ast"
                xmlns:code="com.elovirta.typst.code"
                xmlns:type="com.elovirta.typst.type"
                xmlns:model="com.elovirta.typst.model"
                xmlns:text="com.elovirta.typst.text"
                xmlns:introspection="com.elovirta.typst.introspection"
                xmlns:math="com.elovirta.typst.math"
                xmlns:tpl="com.elovirta.typst.template"
                exclude-result-prefixes="#all"
                expand-text="yes"
                version="3.0">

  <xsl:mode name="complete" on-no-match="shallow-copy"/>

  <xsl:key name="ast:target" match="*[@label]" use="@label"/>
  <xsl:key name="ast:reference" match="(model:link | model:ref)/code:argument/type:label" use="."/>

  <!-- Labels -->

  <!-- A label must be unique in Typst. Other elements than headings and figures have a label only if a link uses it. -->
  <xsl:template match="@label" mode="complete">
    <xsl:if test="key('ast:target', .)[1] is .. and
                  (../(self::model:heading | self::tpl:section-title | self::model:figure) or exists(key('ast:reference', .)))">
      <xsl:copy/>
    </xsl:if>
  </xsl:template>

  <!-- The index finds its markers by their shared label -->
  <xsl:template match="introspection:metadata[@label = 'dita-index']" mode="complete" priority="1">
    <xsl:copy-of select="."/>
  </xsl:template>

  <!-- Link target without a label has no purpose -->
  <xsl:template match="introspection:metadata" mode="complete">
    <xsl:variable name="label" as="attribute()?">
      <xsl:apply-templates select="@label" mode="#current"/>
    </xsl:variable>
    <xsl:if test="exists($label)">
      <xsl:copy-of select="."/>
    </xsl:if>
  </xsl:template>

  <!-- Links -->

  <!-- Typst stops at a link to a label that doesn't exist -->
  <xsl:template match="model:link[code:argument/type:label]" mode="complete">
    <xsl:message>
      <xsl:processing-instruction name="level">WARN</xsl:processing-instruction>
      <xsl:text>Link target '{code:argument}' is not in the output, writing link text without a link.</xsl:text>
    </xsl:message>
    <xsl:apply-templates select="ast:body(.)" mode="#current"/>
  </xsl:template>

  <xsl:template match="model:link[code:argument/type:label/key('ast:target', .)]" mode="complete" priority="1">
    <xsl:variable name="target" select="key('ast:target', code:argument)[1]" as="element()"/>
    <xsl:choose>
      <xsl:when test="normalize-space(ast:text(ast:body(.)))">
        <xsl:copy>
          <xsl:apply-templates mode="#current"/>
        </xsl:copy>
      </xsl:when>
      <!-- Typst writes the number of an equation in a reference -->
      <xsl:when test="$target/self::math:equation/code:argument/@name = 'numbering'">
        <model:ref>
          <xsl:copy-of select="code:argument"/>
        </model:ref>
      </xsl:when>
      <xsl:otherwise>
        <xsl:copy>
          <xsl:copy-of select="code:argument"/>
          <xsl:call-template name="ast:target-text">
            <xsl:with-param name="target" select="$target"/>
          </xsl:call-template>
        </xsl:copy>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Write the title of a link target, or its label if it has no title -->
  <xsl:template name="ast:target-text">
    <xsl:param name="target" as="element()"/>
    <xsl:variable name="title" as="node()*"
                  select="if ($target/(self::model:heading | self::tpl:section-title)) then ast:body($target)
                          else $target/code:argument[@name = ('caption', 'term')]/type:content/node()"/>
    <xsl:choose>
      <xsl:when test="$title/descendant-or-self::math:equation">
        <xsl:copy-of select="$title[not(self::model:footnote)]"/>
      </xsl:when>
      <xsl:otherwise>{(ast:text($title)[.], $target/@label)[1]}</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!--
    The content of a reference is the text for targets that have no number, because Typst stops at a reference to them
  -->
  <xsl:template match="model:ref" mode="complete">
    <xsl:variable name="target" select="key('ast:target', code:argument)[1]" as="element()?"/>
    <xsl:choose>
      <xsl:when test="$target/self::model:figure/code:argument/@name = 'caption'">
        <xsl:copy>
          <xsl:copy-of select="code:argument"/>
        </xsl:copy>
      </xsl:when>
      <xsl:when test="exists($target)">
        <model:link>
          <xsl:copy-of select="code:argument"/>
          <xsl:apply-templates select="ast:body(.)" mode="#current"/>
        </model:link>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="ast:body(.)" mode="#current"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="tpl:page-reference[empty(key('ast:target', code:argument))]" mode="complete"/>

  <!-- Content -->

  <!-- Inline elements without content have no purpose, and two markers without content are not valid markup -->
  <xsl:template match="model:strong | model:emph | model:quote[not(ast:is-block(.))] | text:raw | text:sub | text:super |
                       text:underline | text:strike | text:overline | tpl:inline-element"
                mode="complete">
    <xsl:variable name="body" as="node()*">
      <xsl:apply-templates select="ast:body(.)" mode="#current"/>
    </xsl:variable>
    <xsl:if test="exists($body)">
      <xsl:copy>
        <xsl:apply-templates select="@*, code:argument" mode="#current"/>
        <xsl:sequence select="$body"/>
      </xsl:copy>
    </xsl:if>
  </xsl:template>

  <!-- The body is a required argument of these functions -->
  <xsl:template match="(model:heading | model:figure | model:footnote | model:quote[ast:is-block(.)] | tpl:section-title | tpl:block-element |
                        tpl:note | tpl:hazard-statement | tpl:chapter-introduction | tpl:display | tpl:flag |
                        tpl:header-cell)
                         [empty(ast:body(.))]"
                mode="complete" priority="1">
    <xsl:copy>
      <xsl:apply-templates select="@*, code:argument" mode="#current"/>
      <code:argument>
        <type:content/>
      </code:argument>
    </xsl:copy>
  </xsl:template>

  <!-- Content can start a page in landscape orientation only if it isn't inside other content -->
  <xsl:template match="tpl:display/code:argument[@name = 'landscape']/type:str
                         [ancestor::tpl:display[1]/ancestor::*[
                            self::model:list.item or self::model:enum.item or self::model:terms.item or self::model:table.cell or
                            self::model:figure or self::model:quote or self::tpl:note or self::tpl:hazard-statement or
                            self::tpl:flag or self::tpl:display]]"
                mode="complete">
    <type:str>rotate</type:str>
  </xsl:template>

</xsl:stylesheet>
