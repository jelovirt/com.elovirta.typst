<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:x="org.elovirta.typst"
                xmlns:typ="com.elovirta.typst"
                xmlns:m="http://www.w3.org/1998/Math/MathML"
                exclude-result-prefixes="x xs typ m"
                version="3.0">

  <xsl:mode name="whitespace" on-no-match="shallow-copy"/>

  <xsl:template match="raw | m:math" mode="whitespace">
    <xsl:copy-of select="."/>
  </xsl:template>

  <xsl:template match="text()" mode="whitespace">
    <xsl:if test="preceding-sibling::node() and matches(., '^\s')">
      <xsl:text> </xsl:text>
    </xsl:if>
    <xsl:value-of select="normalize-space(.)"/>
    <xsl:if test="following-sibling::node() and matches(., '\s$')">
      <xsl:text> </xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:variable name="x:block-content-classes" as="xs:string*"
                select="
      (
      ' topic/body ',
      ' topic/bodydiv ',
      ' topic/abstract ',
      ' topic/note ',
      ' topic/fig ',
      ' topic/fn ',
      ' topic/figgroup ',
      ' topic/li ',
      ' topic/sli ',
      (:' topic/dt ',:)
      ' topic/dd ',
      ' topic/itemgroup ',
      ' topic/draft-comment ',
      ' topic/section ',
      ' topic/sectiondiv ',
      ' topic/div ',
      ' topic/lq ',
      ' topic/entry ',
      ' topic/stentry ',
      ' topic/example ')"/>

  <!-- Test if element can contain only block content -->
  <xsl:function name="x:block-content" as="xs:boolean">
    <xsl:param name="element" as="node()"/>
    <xsl:variable name="class" select="string($element/@class)" as="xs:string"/>
    <xsl:sequence
      select="
        some $c in $x:block-content-classes
          satisfies contains($class, $c)"
    />
  </xsl:function>

  <xsl:variable name="x:is-block-classes" as="xs:string*"
                select="' topic/body ',
                        ' topic/bodydiv ',
                        ' topic/draft-comment ',
                        ' topic/shortdesc ',
                        ' topic/abstract ',
                        ' topic/title ',
                        ' task/info ',
                        ' topic/p ',
                        ' topic/pre ',
                        ' topic/note ',
                        ' topic/fig ',
                        ' topic/figgroup ',
                        ' pr-d/fragment ',
                        ' pr-d/fragref ',
                        (:' pr-d/groupchoice ',:)
                        (:' pr-d/groupcomp ',:)
                        (:' pr-d/groupseq ',:)
                        ' pr-d/synblk ',
                        ' pr-d/synnote ',
                        ' pr-d/synnoteref ',
                        ' topic/dl ',
                        ' topic/sl ',
                        ' topic/ol ',
                        ' topic/ul ',
                        ' topic/li ',
                        ' topic/sli ',
                        ' topic/lines ',
                        ' topic/itemgroup ',
                        ' topic/section ',
                        ' topic/sectiondiv ',
                        ' topic/div ',
                        ' topic/lq ',
                        ' topic/table ',
                        ' topic/entry ',
                        ' topic/simpletable ',
                        ' topic/stentry ',
                        ' topic/example ',
                        ' task/cmd '"/>

  <!-- Test is element is block -->
  <xsl:function name="x:is-block" as="xs:boolean">
    <xsl:param name="element" as="node()"/>
    <xsl:variable name="class" select="string($element/@class)" as="xs:string"/>
    <xsl:sequence
      select="
        some $c in $x:is-block-classes
          satisfies (contains($class, $c) and not(x:is-inline-shortdesc($element))) or
          (contains($class, ' topic/image ') and $element/@placement = 'break') or
          (contains($class, ' topic/desc ') and exists($element/parent::*[contains(@class, ' topic/fig ')]))"
    />
  </xsl:function>

  <!-- Test if element is a short description inside the text of an abstract -->
  <xsl:function name="x:is-inline-shortdesc" as="xs:boolean">
    <xsl:param name="element" as="node()"/>
    <xsl:sequence select="contains(string($element/@class), ' topic/shortdesc ') and
                          exists($element/parent::*[contains(@class, ' topic/abstract ')]/text()[normalize-space()])"/>
  </xsl:function>

  <xsl:mode name="flatten"/>

  <!-- Syntax diagrams and image maps have a fixed structure without paragraphs -->
  <xsl:template match="*[tokenize(@class) = ('pr-d/syntaxdiagram', 'syntaxdiagram-d/syntaxdiagram', 'ut-d/imagemap')]"
                mode="flatten" priority="200">
    <xsl:copy-of select="."/>
  </xsl:template>

  <xsl:template match="/">
    <xsl:apply-templates mode="flatten"/>
  </xsl:template>

  <xsl:template match="@* | node()" mode="flatten" priority="-1000">
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" mode="flatten"/>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' task/step ') or contains(@class, ' task/substep ')]"
                mode="flatten" priority="100">
    <xsl:copy>
      <xsl:apply-templates select="@* | *" mode="flatten"/>
    </xsl:copy>
  </xsl:template>

  <!-- Keep the ID of a paragraph that is divided or removed, because it can be a link target -->
  <xsl:template name="flatten.id">
    <xsl:if test="@id">
      <ph class="- topic/ph ">
        <xsl:copy-of select="@id"/>
      </ph>
    </xsl:if>
  </xsl:template>

  <!-- A flag applies to the whole paragraph, also when the paragraph is divided or removed -->
  <xsl:template match="*[contains(@class, ' topic/p ')][@typ:flag][descendant::*[x:is-block(.) or x:block-content(.)]]"
                mode="flatten" priority="110">
    <xsl:variable name="paragraph" as="element()">
      <xsl:copy>
        <xsl:copy-of select="@* except @typ:*, node()"/>
      </xsl:copy>
    </xsl:variable>
    <div class="- topic/div ">
      <xsl:copy-of select="@typ:*"/>
      <xsl:apply-templates select="$paragraph" mode="flatten"/>
    </div>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/p ')]" mode="flatten" name="flatten.p"
                priority="100">
    <xsl:choose>
      <xsl:when test="empty(node())"/>
      <xsl:when test="count(*) eq 1 and
                      (*[contains(@class, ' topic/note ') or x:block-content(.)]) and
                      empty(text()[normalize-space(.)])">
        <xsl:call-template name="flatten.id"/>
        <xsl:apply-templates mode="flatten"/>
      </xsl:when>
      <xsl:when test="descendant::*[x:is-block(.)]">
        <xsl:call-template name="flatten.id"/>
        <xsl:variable name="current" select="." as="element()"/>
        <xsl:for-each-group select="node()" group-adjacent="x:is-block(.)">
          <xsl:choose>
            <xsl:when test="current-grouping-key()">
              <xsl:apply-templates select="current-group()" mode="flatten"/>
            </xsl:when>
            <xsl:when test="count(current-group()) eq 1 and
                            current-group()/self::text() and
                            not(normalize-space(current-group()))"/>
            <xsl:otherwise>
              <xsl:for-each select="$current">
                <xsl:copy>
                  <xsl:apply-templates select="@* except @id | current-group()" mode="flatten"/>
                </xsl:copy>
              </xsl:for-each>
              <!--p class="- topic/p ">
                <xsl:apply-templates select="$current/@* except $current/@id | current-group()" mode="flatten"/>
              </p-->
            </xsl:otherwise>
          </xsl:choose>
        </xsl:for-each-group>
      </xsl:when>
      <xsl:otherwise>
        <xsl:copy>
          <xsl:apply-templates select="@* | node()" mode="flatten"/>
        </xsl:copy>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' task/cmd ')]" mode="flatten" priority="100">
    <xsl:call-template name="flatten.p"/>
  </xsl:template>

  <!-- wrapper elements -->
  <xsl:template match="*[x:block-content(.)]" mode="flatten" priority="10">
    <xsl:copy>
      <xsl:apply-templates select="@*" mode="flatten"/>
      <xsl:for-each-group select="node()" group-adjacent="x:is-block(.)">
        <xsl:choose>
          <xsl:when test="current-grouping-key()">
            <xsl:apply-templates select="current-group()" mode="flatten"/>
          </xsl:when>
          <xsl:when test="count(current-group()) eq 1 and
                          current-group()/self::text() and
                          not(normalize-space(current-group()))"/>
          <xsl:otherwise>
            <p class="- topic/p ">
              <xsl:apply-templates select="current-group()" mode="flatten"/>
            </p>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each-group>
    </xsl:copy>
  </xsl:template>

</xsl:stylesheet>
