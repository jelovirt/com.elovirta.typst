<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                exclude-result-prefixes="xs typ"
                version="3.0"
                default-mode="model">

  <xsl:mode name="model"/>

  <!-- Abbreviated form -->

  <xsl:key name="typ:abbreviated-form"
           match="*[contains-token(@class, 'abbrev-d/abbreviated-form')][not(ancestor::*[contains-token(@class, 'topic/title')])]"
           use="@href"/>

  <!-- The first use in the text has the full form, and titles and other uses have the acronym -->
  <xsl:template match="*[contains-token(@class, 'abbrev-d/abbreviated-form')]" priority="40">
    <xsl:variable name="entry" as="element()?"
                  select="key('typ:element', typ:target-id(string(@href)))[contains-token(@class, 'glossentry/glossentry')][1]"/>
    <xsl:variable name="body" select="$entry/*[contains-token(@class, 'glossentry/glossBody')]" as="element()?"/>
    <xsl:variable name="term" select="$entry/*[contains-token(@class, 'glossentry/glossterm')]" as="element()?"/>
    <xsl:variable name="first" select="key('typ:abbreviated-form', @href)[1] is ." as="xs:boolean?"/>
    <xsl:variable name="form" as="element()?"
                  select="if ($first)
                          then ($body/*[contains-token(@class, 'glossentry/glossSurfaceForm')], $term)[1]
                          else ($body/*[contains-token(@class, 'glossentry/glossAlt')]
                                     /*[contains-token(@class, 'glossentry/glossAcronym') or
                                        contains-token(@class, 'glossentry/glossAbbreviation')], $term)[1]"/>
    <typ:emph role="term">
      <xsl:choose>
        <xsl:when test="exists($form)">
          <xsl:apply-templates select="$form/node()"/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:apply-templates/>
        </xsl:otherwise>
      </xsl:choose>
    </typ:emph>
  </xsl:template>

  <!-- Hazard statement -->

  <xsl:template match="*[contains-token(@class, 'hazard-d/hazardstatement')]" priority="40">
    <xsl:variable name="symbols" as="element()*"
                  select="descendant::*[contains-token(@class, 'hazard-d/hazardsymbol')]"/>
    <xsl:call-template name="typ:note">
      <xsl:with-param name="content" as="node()*">
        <xsl:if test="exists($symbols)">
          <typ:symbol>
            <xsl:for-each select="$symbols">
              <xsl:variable name="image" as="node()*">
                <xsl:apply-templates select="."/>
              </xsl:variable>
              <xsl:apply-templates select="$image" mode="hazard-symbol"/>
            </xsl:for-each>
          </typ:symbol>
        </xsl:if>
        <xsl:apply-templates select="*[contains-token(@class, 'hazard-d/messagepanel')]"/>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:mode name="hazard-symbol" on-no-match="shallow-copy"/>

  <xsl:template match="typ:image" mode="hazard-symbol">
    <xsl:copy>
      <xsl:attribute name="block" select="'true'"/>
      <xsl:copy-of select="@* except @align"/>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hazard-d/messagepanel')]" priority="40">
    <xsl:for-each select="*">
      <xsl:variable name="content" as="node()*">
        <xsl:call-template name="typ:flagged-content"/>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="count($content[self::*]) eq 1 and $content[self::typ:par]">
          <typ:par role="{tokenize(@class)[starts-with(., 'hazard-d/')][1] => substring-after('/')}">
            <xsl:sequence select="$content/(@*, node())"/>
          </typ:par>
        </xsl:when>
        <xsl:otherwise>
          <xsl:sequence select="$content"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- Image map -->

  <xsl:template match="*[contains-token(@class, 'ut-d/imagemap')]" priority="40">
    <xsl:variable name="image" as="element()?">
      <xsl:apply-templates select="*[contains-token(@class, 'topic/image')]"/>
    </xsl:variable>
    <xsl:variable name="label" as="attribute()?">
      <xsl:apply-templates select="@id"/>
    </xsl:variable>
    <xsl:for-each select="$image">
      <xsl:copy>
        <xsl:copy-of select="@*"/>
        <xsl:attribute name="block" select="'true'"/>
        <xsl:copy-of select="$label"/>
      </xsl:copy>
    </xsl:for-each>
    <xsl:variable name="links" as="element()*"
                  select="*[contains-token(@class, 'ut-d/area')]/*[contains-token(@class, 'topic/xref')]"/>
    <xsl:if test="exists($links)">
      <typ:enum>
        <xsl:for-each select="$links">
          <typ:item>
            <typ:par>
              <xsl:apply-templates select="."/>
            </typ:par>
          </typ:item>
        </xsl:for-each>
      </typ:enum>
    </xsl:if>
  </xsl:template>

  <!-- Syntax diagram -->

  <xsl:template match="*[tokenize(@class) = ('pr-d/syntaxdiagram', 'syntaxdiagram-d/syntaxdiagram',
                                             'pr-d/synblk', 'syntaxdiagram-d/synblk',
                                             'pr-d/fragment', 'syntaxdiagram-d/fragment')]" priority="40">
    <xsl:call-template name="typ:group-title"/>
    <xsl:for-each-group select="* except *[contains-token(@class, 'topic/title') or contains-token(@class, 'topic/desc') or
                                           contains-token(@class, 'topic/fn') and @id]"
                        group-adjacent="tokenize(@class) = ('pr-d/synblk', 'syntaxdiagram-d/synblk',
                                                            'pr-d/fragment', 'syntaxdiagram-d/fragment')">
      <xsl:choose>
        <xsl:when test="current-grouping-key()">
          <xsl:apply-templates select="current-group()"/>
        </xsl:when>
        <xsl:otherwise>
          <typ:par>
            <xsl:for-each select="current-group()">
              <xsl:if test="position() ne 1 and not(tokenize(@class) = ('pr-d/synnote', 'syntaxdiagram-d/synnote'))">
                <xsl:text> </xsl:text>
              </xsl:if>
              <xsl:apply-templates select="."/>
            </xsl:for-each>
          </typ:par>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each-group>
  </xsl:template>

  <!-- Braces enclose a choice, and brackets enclose optional syntax -->
  <xsl:template match="*[tokenize(@class) = ('pr-d/groupseq', 'syntaxdiagram-d/groupseq',
                                             'pr-d/groupcomp', 'syntaxdiagram-d/groupcomp',
                                             'pr-d/groupchoice', 'syntaxdiagram-d/groupchoice')]" priority="40">
    <xsl:variable name="is-choice" as="xs:boolean"
                  select="tokenize(@class) = ('pr-d/groupchoice', 'syntaxdiagram-d/groupchoice')"/>
    <xsl:variable name="is-sequence" as="xs:boolean"
                  select="tokenize(@class) = ('pr-d/groupseq', 'syntaxdiagram-d/groupseq')"/>
    <xsl:variable name="repeat" as="element()?"
                  select="*[tokenize(@class) = ('pr-d/repsep', 'syntaxdiagram-d/repsep')]"/>
    <xsl:call-template name="typ:optional-syntax">
      <xsl:with-param name="content">
        <xsl:if test="$is-choice">
          <xsl:text>{</xsl:text>
        </xsl:if>
        <xsl:for-each select="* except (*[contains-token(@class, 'topic/title')], $repeat)">
          <xsl:if test="position() ne 1 and not(tokenize(@class) = ('pr-d/synnote', 'syntaxdiagram-d/synnote'))">
            <xsl:value-of select="if ($is-choice) then ' | ' else if ($is-sequence) then ' ' else ''"/>
          </xsl:if>
          <xsl:apply-templates select="."/>
        </xsl:for-each>
        <xsl:if test="$is-choice">
          <xsl:text>}</xsl:text>
        </xsl:if>
        <xsl:if test="exists($repeat)">
          <xsl:text> </xsl:text>
          <xsl:apply-templates select="$repeat"/>
          <xsl:text>…</xsl:text>
        </xsl:if>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[tokenize(@class) = ('pr-d/kwd', 'syntaxdiagram-d/kwd', 'pr-d/oper', 'syntaxdiagram-d/oper',
                                             'pr-d/delim', 'syntaxdiagram-d/delim', 'pr-d/sep', 'syntaxdiagram-d/sep',
                                             'pr-d/repsep', 'syntaxdiagram-d/repsep')]" priority="40">
    <xsl:variable name="role" select="typ:role(.)" as="xs:string"/>
    <xsl:call-template name="typ:optional-syntax">
      <xsl:with-param name="content">
        <typ:raw role="{$role}">
          <xsl:value-of select="normalize-space()"/>
        </typ:raw>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[tokenize(@class) = ('pr-d/var', 'syntaxdiagram-d/var')]" priority="40">
    <xsl:call-template name="typ:optional-syntax">
      <xsl:with-param name="content">
        <typ:emph role="var">
          <xsl:apply-templates/>
        </typ:emph>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[tokenize(@class) = ('pr-d/synph', 'syntaxdiagram-d/synph')]/text()[normalize-space()]"
                priority="40">
    <typ:raw role="synph">
      <xsl:value-of select="replace(., '\s+', ' ')"/>
    </typ:raw>
  </xsl:template>

  <!-- Write syntax in brackets if it is optional, and underline a default value -->
  <xsl:template name="typ:optional-syntax">
    <xsl:param name="content" as="node()*"/>
    <xsl:choose>
      <xsl:when test="@importance = 'optional'">
        <xsl:text>[</xsl:text>
        <xsl:sequence select="$content"/>
        <xsl:text>]</xsl:text>
      </xsl:when>
      <xsl:when test="@importance = 'default'">
        <typ:underline>
          <xsl:sequence select="$content"/>
        </typ:underline>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$content"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[tokenize(@class) = ('pr-d/fragref', 'syntaxdiagram-d/fragref')]" priority="40">
    <xsl:variable name="target" select="key('typ:element', typ:target-id(string(@href)))[1]" as="element()?"/>
    <xsl:text>&lt;</xsl:text>
    <xsl:choose>
      <xsl:when test="empty($target)">
        <xsl:apply-templates/>
      </xsl:when>
      <xsl:otherwise>
        <typ:link label="{$target/@id}">
          <xsl:choose>
            <xsl:when test="normalize-space()">
              <xsl:apply-templates/>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="normalize-space($target/*[contains-token(@class, 'topic/title')])"/>
            </xsl:otherwise>
          </xsl:choose>
        </typ:link>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>></xsl:text>
  </xsl:template>

</xsl:stylesheet>
