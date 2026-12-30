<?xml version="1.0" encoding="utf-8"?>
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:opentopic="http://www.idiominc.com/opentopic"
                xmlns:ot-placeholder="http://suite-sol.com/namespaces/ot-placeholder"
                exclude-result-prefixes="xs typ ot-placeholder opentopic"
                version="3.0"
                default-mode="model">

  <xsl:import href="variables.xsl"/>
  <xsl:include href="table.xsl"/>
  <xsl:include href="index.xsl"/>
  <xsl:include href="domains.xsl"/>
  <xsl:include href="flagging.xsl"/>
  <xsl:include href="display.xsl"/>
  <xsl:include href="mathml-domain.xsl"/>

  <!-- Link roles to output, separated by spaces -->
  <xsl:param name="include.rellinks" select="'#default friend sample external other'" as="xs:string"/>

  <!-- Whether to output draft comments and required cleanup, yes or no -->
  <xsl:param name="args.draft" select="'no'" as="xs:string"/>

  <!-- Whether to generate titles for the sections of a task, YES or NO -->
  <xsl:param name="args.gen.task.lbl" select="'NO'" as="xs:string"/>

  <xsl:mode name="model"/>

  <xsl:key name="typ:element" match="*[contains(@class, ' topic/')]" use="@id"/>

  <xsl:key name="typ:link" match="*[contains(@class, ' topic/')][starts-with(@href, '#')]" use="typ:target-id(@href)"/>

  <!-- Get the ID that a reference to a topic or an element in the merged file points to -->
  <xsl:function name="typ:target-id" as="xs:string">
    <xsl:param name="href" as="xs:string"/>
    <xsl:sequence select="replace($href, '^#(.*/)?', '')"/>
  </xsl:function>

  <xsl:template match="/">
    <document>
      <xsl:apply-templates select="*"/>
    </document>
  </xsl:template>

  <!-- An element without a template keeps its content -->
  <xsl:template match="*" priority="-1">
    <xsl:apply-templates/>
  </xsl:template>

  <!-- Link targets -->

  <!-- Elements that have a model element with a label, or a parent that takes only specific elements -->
  <xsl:variable name="labelled-classes" as="xs:string*"
                select="' topic/topic ', ' topic/shortdesc ', ' topic/p ', ' task/cmd ', ' topic/lines ', ' topic/fig ', ' topic/figgroup ',
                        ' topic/table ', ' topic/tgroup ', ' topic/row ', ' topic/entry ',
                        ' topic/simpletable ', ' topic/sthead ', ' topic/strow ', ' topic/stentry ',
                        ' topic/pre ', ' topic/note ', ' topic/lq ', ' topic/li ', ' topic/sli ',
                        ' topic/dlentry ', ' topic/dlhead ', ' topic/image ', ' topic/fn '"/>

  <!-- Titles are repeated in the table of contents, and Typst stops at a link to a label that is repeated -->
  <xsl:template match="*[@id][exists(key('typ:link', @id))]
                        [not(ancestor-or-self::*[contains(@class, ' topic/title ')])]
                        [not(some $class in $labelled-classes satisfies contains(@class, $class))]
                        [not(typ:labels-equation(.))]
                        [not(contains(@class, ' topic/section ') or contains(@class, ' topic/example ')) or
                         not(*[contains(@class, ' topic/title ')] or @spectitle or exists(typ:task-label(.)))]"
                priority="100">
    <anchor label="{@id}"/>
    <xsl:next-match/>
  </xsl:template>

  <!-- Structure -->

  <xsl:template match="*[contains(@class, ' map/map ')]">
    <xsl:apply-templates select="*[contains(@class, ' topic/topic ')] | ot-placeholder:*"/>
    <xsl:if test="not(contains(@class, ' bookmap/bookmap '))">
      <xsl:call-template name="typ:index"/>
    </xsl:if>
  </xsl:template>

  <xsl:template match="ot-placeholder:toc">
    <outline target="heading"/>
  </xsl:template>

  <xsl:template match="ot-placeholder:figurelist">
    <outline target="image" title="{typ:variable(., 'Figure')}"/>
  </xsl:template>

  <xsl:template match="ot-placeholder:tablelist">
    <outline target="table" title="{typ:variable(., 'Table')}"/>
  </xsl:template>

  <xsl:template match="ot-placeholder:*" priority="-0.5">
    <xsl:call-template name="typ:warn">
      <xsl:with-param name="message" select="'Typst output does not support the bookmap list ''' || local-name() || '''.'"/>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/topic ')]">
    <xsl:apply-templates select="*[contains(@class, ' topic/title ')]"/>
    <xsl:call-template name="typ:index-markers">
      <xsl:with-param name="content" select="*[contains(@class, ' topic/title ')], *[contains(@class, ' topic/prolog ')]"/>
    </xsl:call-template>
    <xsl:variable name="content" as="node()*">
      <xsl:apply-templates select="*[contains(@class, ' topic/abstract ')]"/>
      <xsl:apply-templates select="*[contains(@class, ' topic/shortdesc ')]"/>
      <xsl:apply-templates select="*[contains(@class, ' topic/body ')]"/>
      <xsl:apply-templates select="*[contains(@class, ' topic/related-links ')]"/>
    </xsl:variable>
    <xsl:variable name="topic" select="." as="element()"/>
    <xsl:sequence select="fold-right(typ:flagged-topics(.), $content, function($flagged, $result) {
                            typ:wrap-flag($result, $flagged, $flagged is $topic, $flagged is $topic)
                          })"/>
    <xsl:call-template name="typ:topics"/>
  </xsl:template>

  <!-- Get the topics whose flags apply to a topic, because a flag includes nested topics -->
  <xsl:function name="typ:flagged-topics" as="element()*">
    <xsl:param name="topic" as="element()"/>
    <xsl:sequence select="$topic/ancestor-or-self::*[contains(@class, ' topic/topic ')][@typ:flag]"/>
  </xsl:function>

  <!-- Write child topics. In a glossary list, glossary entries are a definition list. -->
  <xsl:template name="typ:topics">
    <xsl:for-each-group select="*[contains(@class, ' topic/topic ')] | ot-placeholder:*"
                        group-adjacent="contains(@class, ' glossentry/glossentry ') and
                                        exists(ancestor::ot-placeholder:glossarylist)">
      <xsl:choose>
        <xsl:when test="current-grouping-key()">
          <terms>
            <xsl:for-each select="current-group()">
              <xsl:variable name="item" as="element()">
                <item>
                  <xsl:apply-templates select="@id"/>
                  <term>
                    <xsl:for-each select="*[contains(@class, ' glossentry/glossterm ')]">
                      <xsl:call-template name="typ:flagged-content"/>
                    </xsl:for-each>
                  </term>
                  <description>
                    <xsl:call-template name="typ:index-markers">
                      <xsl:with-param name="content"
                                      select="*[contains(@class, ' topic/title ') or contains(@class, ' topic/prolog ')]"/>
                    </xsl:call-template>
                    <xsl:for-each select="*[contains(@class, ' glossentry/glossdef ')]">
                      <xsl:call-template name="typ:flagged-content"/>
                    </xsl:for-each>
                  </description>
                </item>
              </xsl:variable>
              <xsl:sequence select="if (@typ:flag) then typ:add-flag($item, .) else $item"/>
            </xsl:for-each>
          </terms>
        </xsl:when>
        <xsl:otherwise>
          <xsl:apply-templates select="current-group()"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each-group>
  </xsl:template>

  <xsl:template match="ot-placeholder:glossarylist">
    <heading level="{typ:topic-level(.) + 1}">
      <xsl:value-of select="(typ:pdf-variable(., 'Glossary', ''), 'Glossary')[1]"/>
    </heading>
    <xsl:call-template name="typ:topics"/>
  </xsl:template>

  <xsl:function name="typ:topic-level" as="xs:integer">
    <xsl:param name="node" as="node()"/>
    <xsl:sequence select="count($node/(ancestor-or-self::*[contains(@class, ' topic/topic ')] |
                                       ancestor::ot-placeholder:glossarylist))"/>
  </xsl:function>

  <xsl:template match="*[contains(@class, ' topic/topic ')]/*[contains(@class, ' topic/title ')]">
    <xsl:variable name="content" as="node()*">
      <xsl:apply-templates/>
    </xsl:variable>
    <heading level="{typ:topic-level(.)}">
      <xsl:if test="exists(typ:chapter-label(..))">
        <xsl:attribute name="supplement" select="typ:chapter-label(..)"/>
      </xsl:if>
      <xsl:apply-templates select="../@id"/>
      <xsl:sequence select="fold-right(typ:flagged-topics(..), $content, function($flagged, $result) {
                              typ:wrap-flag($result, $flagged, false(), false())
                            })"/>
    </heading>
  </xsl:template>

  <xsl:key name="typ:chapter"
           match="opentopic:map//*[contains(@class, ' bookmap/chapter ') or contains(@class, ' bookmap/appendix ') or
                                   contains(@class, ' bookmap/part ')]"
           use="@id"/>

  <!-- Get the numbered label of a topic that is a chapter, an appendix, or a part of a bookmap, for example "Chapter 1" -->
  <xsl:function name="typ:chapter-label" as="xs:string?">
    <xsl:param name="topic" as="element()"/>
    <xsl:for-each select="$topic/@id/key('typ:chapter', ., root($topic))[1]">
      <xsl:variable name="number" as="xs:string">
        <xsl:choose>
          <xsl:when test="contains(@class, ' bookmap/chapter ')">
            <xsl:number level="any" count="*[contains(@class, ' bookmap/chapter ')]" format="1"/>
          </xsl:when>
          <xsl:when test="contains(@class, ' bookmap/appendix ')">
            <xsl:number level="any" count="*[contains(@class, ' bookmap/appendix ')]" format="A"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:number level="any" count="*[contains(@class, ' bookmap/part ')]" format="I"/>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="type" as="xs:string"
                    select="if (contains(@class, ' bookmap/chapter ')) then 'Chapter'
                            else if (contains(@class, ' bookmap/appendix ')) then 'Appendix'
                            else 'Part'"/>
      <xsl:sequence select="(typ:pdf-variable($topic, $type || ' with number', $number), $type || ' ' || $number)[1]"/>
    </xsl:for-each>
  </xsl:function>

  <!-- Get the ID of the generated title of an element in a task, or an empty sequence if it has none -->
  <xsl:function name="typ:task-label" as="xs:string?">
    <xsl:param name="element" as="element()"/>
    <xsl:variable name="class" select="$element/@class" as="xs:string"/>
    <xsl:if test="lower-case($args.gen.task.lbl) = 'yes'">
      <xsl:sequence select="if (contains($class, ' task/prereq ')) then 'task_prereq'
                            else if (contains($class, ' task/context ')) then 'task_context'
                            else if (contains($class, ' task/steps ')) then 'task_procedure'
                            else if (contains($class, ' task/steps-unordered ')) then 'task_procedure_unordered'
                            else if (contains($class, ' task/result ')) then 'task_results'
                            else if (contains($class, ' task/postreq ')) then 'task_postreq'
                            else if (contains($class, ' topic/example ') and
                                     $element/parent::*[contains(@class, ' task/taskbody ')]) then 'task_example'
                            else ()"/>
    </xsl:if>
  </xsl:function>

  <xsl:template match="*[contains(@class, ' task/steps ') or contains(@class, ' task/steps-unordered ')]
                        [exists(typ:task-label(.))][not(parent::*[contains(@class, ' task/step ')])]"
                priority="90">
    <heading level="{typ:topic-level(.) + 1}" outlined="false">
      <xsl:value-of select="typ:variable(., typ:task-label(.))"/>
    </heading>
    <xsl:next-match/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/section ') or contains(@class, ' topic/example ')]">
    <xsl:variable name="generated-title" as="xs:string?"
                  select="(@spectitle, typ:task-label(.) ! typ:variable(current(), .))[1]"/>
    <xsl:choose>
      <xsl:when test="*[contains(@class, ' topic/title ')] or $generated-title">
        <heading level="{typ:topic-level(.) + 1}" outlined="false">
          <xsl:apply-templates select="@id"/>
          <xsl:choose>
            <xsl:when test="*[contains(@class, ' topic/title ')]">
              <xsl:for-each select="*[contains(@class, ' topic/title ')]">
                <xsl:call-template name="typ:flagged-content"/>
              </xsl:for-each>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="$generated-title"/>
            </xsl:otherwise>
          </xsl:choose>
        </heading>
        <xsl:call-template name="typ:index-markers">
          <xsl:with-param name="content" select="*[contains(@class, ' topic/title ')]"/>
        </xsl:call-template>
        <xsl:apply-templates select="node() except *[contains(@class, ' topic/title ')]"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Related links -->

  <xsl:function name="typ:has-link-target" as="xs:boolean">
    <xsl:param name="link" as="element()"/>
    <xsl:sequence select="if (starts-with($link/@href, '#'))
                          then exists(key('typ:element', typ:target-id($link/@href), root($link)))
                          else $link/@scope = 'external'"/>
  </xsl:function>

  <xsl:template match="*[contains(@class, ' topic/related-links ')]">
    <xsl:variable name="links" as="element()*"
                  select="descendant::*[contains(@class, ' topic/link ')]
                                       [(@role, '#default')[1] = tokenize($include.rellinks)]
                                       [typ:has-link-target(.) or *[contains(@class, ' topic/linktext ')][normalize-space()]]"/>
    <xsl:variable name="lists" as="element()*"
                  select="descendant::*[contains(@class, ' topic/linklist ')]
                                       [*[contains(@class, ' topic/title ') or contains(@class, ' topic/desc ') or
                                          contains(@class, ' topic/linkinfo ')]]"/>
    <xsl:variable name="other-links" select="$links[empty(ancestor::* intersect $lists)]" as="element()*"/>
    <xsl:if test="exists($other-links)">
      <par>
        <strong>
          <xsl:value-of select="typ:variable(., 'Related information')"/>
        </strong>
      </par>
      <xsl:call-template name="typ:links">
        <xsl:with-param name="links" select="$other-links"/>
      </xsl:call-template>
    </xsl:if>
    <xsl:for-each select="$lists">
      <xsl:variable name="list" select="." as="element()"/>
      <xsl:call-template name="typ:group-title"/>
      <xsl:call-template name="typ:description"/>
      <xsl:call-template name="typ:links">
        <xsl:with-param name="links" select="$links[(ancestor::* intersect $lists)[last()] is $list]"/>
      </xsl:call-template>
      <xsl:for-each select="*[contains(@class, ' topic/linkinfo ')]">
        <par>
          <xsl:apply-templates/>
        </par>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="typ:links">
    <xsl:param name="links" as="element()*"/>
    <xsl:if test="exists($links)">
      <list>
        <xsl:for-each select="$links">
          <item>
            <par>
              <xsl:apply-templates select="."/>
            </par>
            <!-- Preprocessing adds the short description of the target -->
            <xsl:if test="not(processing-instruction('ditaot') = 'genshortdesc')">
              <xsl:call-template name="typ:description"/>
            </xsl:if>
          </item>
        </xsl:for-each>
      </list>
    </xsl:if>
  </xsl:template>

  <!-- Write the title of a group of links, syntax, or figure content, which is not a heading -->
  <xsl:template name="typ:group-title">
    <xsl:choose>
      <xsl:when test="*[contains(@class, ' topic/title ')]">
        <par>
          <xsl:apply-templates select="@id"/>
          <strong>
            <xsl:for-each select="*[contains(@class, ' topic/title ')]">
              <xsl:call-template name="typ:flagged-content"/>
            </xsl:for-each>
          </strong>
        </par>
      </xsl:when>
      <xsl:when test="@id and exists(key('typ:link', @id))">
        <anchor label="{@id}"/>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="typ:description">
    <xsl:for-each select="*[contains(@class, ' topic/desc ')][normalize-space()]">
      <par>
        <xsl:apply-templates/>
      </par>
    </xsl:for-each>
  </xsl:template>

  <!-- Not in output -->

  <xsl:template match="*[contains(@class, ' topic/alt ')] |
                       *[contains(@class, ' topic/desc ')] |
                       *[contains(@class, ' topic/draft-comment ')][not($args.draft = 'yes')] |
                       *[contains(@class, ' topic/required-cleanup ')][not($args.draft = 'yes')] |
                       *[contains(@class, ' topic/longdescref ')] |
                       *[contains(@class, ' topic/indexterm ')] |
                       *[contains(@class, ' topic/data ')] |
                       *[contains(@class, ' topic/data-about ')] |
                       *[contains(@class, ' topic/param ')] |
                       *[contains(@class, ' ut-d/area ')] |
                       *[tokenize(@class) = ('learning-d/lcArea', 'learning2-d/lcArea2')]"
                priority="20"/>

  <xsl:template match="*[contains(@class, ' topic/foreign ') or contains(@class, ' topic/unknown ')]" priority="20">
    <xsl:call-template name="typ:warn">
      <xsl:with-param name="message" select="'Typst output does not support the element ''' || name() || '''.'"/>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/draft-comment ')]">
    <note type="draft-comment"
          label-text="{string-join((typ:variable(., 'Draft comment'), @author, @disposition, @status), ', ')}">
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates/>
    </note>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/required-cleanup ')]">
    <strong>
      <xsl:value-of select="typ:variable(., 'Required cleanup') || @remap/(' (' || . || ')') || ':'"/>
    </strong>
    <xsl:text> </xsl:text>
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' svg-d/svg-container ')][*[contains(@class, ' svg-d/svgref ')]]" priority="25">
    <xsl:for-each select="*[contains(@class, ' svg-d/svgref ')]">
      <image src="{@href}"/>
    </xsl:for-each>
  </xsl:template>

  <!-- Block -->

  <xsl:template match="*[contains(@class, ' topic/p ')]/*[contains(@class, ' topic/shortdesc ')]" priority="10">
    <xsl:if test="@id and exists(key('typ:link', @id))">
      <anchor label="{@id}"/>
    </xsl:if>
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/figgroup ')]">
    <xsl:call-template name="typ:group-title"/>
    <xsl:apply-templates select="node() except *[contains(@class, ' topic/title ')]"/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/shortdesc ') or
                         contains(@class, ' topic/p ') or
                         contains(@class, ' task/cmd ')]">
    <xsl:variable name="content" as="node()*">
      <xsl:apply-templates/>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="exists($content[self::*[not(self::index-marker)] or normalize-space()])">
        <par>
          <xsl:apply-templates select="@id"/>
          <xsl:sequence select="$content"/>
        </par>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$content[self::index-marker]"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/lines ')]">
    <par>
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates/>
    </par>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/lines ')]//text()">
    <xsl:variable name="siblings" select="ancestor::*[contains(@class, ' topic/lines ')][1]//text()" as="text()+"/>
    <xsl:variable name="start" as="xs:string"
                  select="if (. is $siblings[1]) then replace(., '^\s*\n', '') else string(.)"/>
    <xsl:variable name="text" as="xs:string"
                  select="if (. is $siblings[last()]) then replace($start, '\s+$', '') else $start"/>
    <xsl:for-each select="tokenize($text, '\n')">
      <xsl:if test="position() ne 1">
        <linebreak/>
      </xsl:if>
      <xsl:value-of select="."/>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/fig ')]">
    <xsl:call-template name="typ:index-markers">
      <xsl:with-param name="content" select="*[contains(@class, ' topic/title ')]"/>
    </xsl:call-template>
    <figure kind="image">
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates select="*[contains(@class, ' topic/title ')]"/>
      <content>
        <xsl:apply-templates select="node() except *[contains(@class, ' topic/title ') or contains(@class, ' topic/desc ')]"/>
        <xsl:apply-templates select="*[contains(@class, ' topic/desc ')]"/>
      </content>
    </figure>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/fig ') or contains(@class, ' topic/table ')]/*[contains(@class, ' topic/title ')]">
    <caption>
      <xsl:apply-templates/>
    </caption>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/fig ')]/*[contains(@class, ' topic/desc ')]" priority="30">
    <par>
      <xsl:apply-templates/>
    </par>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/pre ')]">
    <xsl:call-template name="typ:index-markers">
      <xsl:with-param name="content" select="."/>
    </xsl:call-template>
    <raw block="true">
      <xsl:apply-templates select="@id"/>
      <xsl:variable name="language" select="tokenize(@outputclass)[starts-with(., 'language-')][1]" as="xs:string?"/>
      <xsl:if test="exists($language)">
        <xsl:attribute name="lang" select="substring-after($language, 'language-')"/>
      </xsl:if>
      <xsl:if test="tokenize(@outputclass) = 'show-line-numbers'">
        <xsl:attribute name="line-numbers" select="'true'"/>
      </xsl:if>
      <xsl:variable name="text" as="xs:string">
        <xsl:value-of>
          <xsl:apply-templates mode="text-only"/>
        </xsl:value-of>
      </xsl:variable>
      <xsl:value-of select="$text => replace('^\s*\n', '') => replace('\s+$', '')"/>
    </raw>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/note ')]">
    <xsl:variable name="type" select="(@type, 'note')[1]" as="xs:string"/>
    <note type="{$type}">
      <xsl:attribute name="label-text">
        <xsl:choose>
          <xsl:when test="$type = 'other' and @othertype">
            <xsl:value-of select="@othertype"/>
          </xsl:when>
          <xsl:when test="$type = 'other'">
            <xsl:value-of select="typ:variable(., 'Note')"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="typ:variable(., upper-case(substring($type, 1, 1)) || substring($type, 2))"/>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:attribute>
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates/>
    </note>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/lq ')]">
    <quote block="true">
      <xsl:apply-templates select="@id"/>
      <xsl:if test="@reftitle or @href">
        <attribution>
          <xsl:choose>
            <xsl:when test="not(@href and typ:has-link-target(.))">
              <xsl:value-of select="@reftitle"/>
            </xsl:when>
            <xsl:otherwise>
              <link>
                <xsl:call-template name="typ:link-target"/>
                <xsl:value-of select="@reftitle"/>
              </link>
            </xsl:otherwise>
          </xsl:choose>
        </attribution>
      </xsl:if>
      <xsl:apply-templates/>
    </quote>
  </xsl:template>

  <!-- List -->

  <!-- Lists without content, such as the safety conditions of a task that has none -->
  <xsl:template match="*[contains(@class, ' topic/ul ') or contains(@class, ' topic/ol ')]
                        [not(normalize-space()) and empty(descendant::*[@href or @value or @state])]"
                priority="95"/>

  <xsl:template match="*[contains(@class, ' topic/ul ') or contains(@class, ' topic/sl ')]">
    <list>
      <xsl:if test="contains(@class, ' topic/sl ')">
        <xsl:attribute name="marker" select="'none'"/>
      </xsl:if>
      <xsl:apply-templates select="*"/>
    </list>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/ol ')]">
    <enum>
      <xsl:apply-templates select="*"/>
    </enum>
  </xsl:template>

  <!-- A single step has no number -->
  <xsl:template match="*[contains(@class, ' task/steps ')][count(*) eq 1]
                        [not(parent::*[contains(@class, ' task/step ')])]"
                priority="15">
    <xsl:for-each select="*">
      <xsl:if test="@id and exists(key('typ:link', @id))">
        <anchor label="{@id}"/>
      </xsl:if>
      <xsl:call-template name="typ:flagged-content"/>
    </xsl:for-each>
  </xsl:template>

  <!-- Section titles between steps have no number, so they divide the list -->
  <xsl:template match="*[contains(@class, ' topic/ol ')][*[contains(@class, ' task/stepsection ')]]" priority="10">
    <xsl:for-each-group select="*" group-adjacent="contains(@class, ' task/stepsection ')">
      <xsl:choose>
        <xsl:when test="current-grouping-key()">
          <xsl:apply-templates select="current-group()/node()"/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="start" as="xs:integer"
                        select="count(preceding-sibling::*[not(contains(@class, ' task/stepsection '))]) + 1"/>
          <enum>
            <xsl:if test="$start gt 1">
              <xsl:attribute name="start" select="$start"/>
            </xsl:if>
            <xsl:apply-templates select="current-group()"/>
          </enum>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each-group>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/li ') or contains(@class, ' topic/sli ')]">
    <item>
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates/>
    </item>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' task/step ')][@importance = ('optional', 'required')]/*[contains(@class, ' task/cmd ')]"
                priority="10">
    <par>
      <xsl:apply-templates select="@id"/>
      <strong>
        <xsl:value-of select="typ:variable(., if (../@importance = 'optional') then 'Optional' else 'Required')"/>
        <xsl:text>:</xsl:text>
      </strong>
      <xsl:text> </xsl:text>
      <xsl:apply-templates/>
    </par>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/dl ')]">
    <terms>
      <xsl:apply-templates select="*"/>
    </terms>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/dlentry ') or contains(@class, ' topic/dlhead ')]">
    <item>
      <xsl:apply-templates select="@id"/>
      <term>
        <xsl:for-each select="*[contains(@class, ' topic/dt ') or contains(@class, ' topic/dthd ')]">
          <xsl:if test="position() ne 1">
            <xsl:text>, </xsl:text>
          </xsl:if>
          <xsl:if test="@id and exists(key('typ:link', @id))">
            <anchor label="{@id}"/>
          </xsl:if>
          <xsl:call-template name="typ:flagged-content"/>
        </xsl:for-each>
      </term>
      <description>
        <xsl:for-each select="*[contains(@class, ' topic/dd ')]">
          <xsl:if test="@id and exists(key('typ:link', @id))">
            <anchor label="{@id}"/>
          </xsl:if>
          <xsl:call-template name="typ:flagged-content"/>
        </xsl:for-each>
        <xsl:for-each select="*[contains(@class, ' topic/ddhd ')]">
          <par>
            <strong>
              <xsl:apply-templates/>
            </strong>
          </par>
        </xsl:for-each>
      </description>
    </item>
  </xsl:template>

  <!-- Image -->

  <xsl:variable name="image-formats" select="'png', 'jpg', 'jpeg', 'gif', 'svg', 'webp', 'pdf'" as="xs:string*"/>

  <xsl:template match="*[contains(@class, ' topic/image ')]">
    <xsl:variable name="alt" as="xs:string"
                  select="normalize-space((*[contains(@class, ' topic/alt ')], @alt)[1])"/>
    <xsl:variable name="supported" as="xs:boolean"
                  select="not(@scope = 'external') and lower-case(tokenize(@href, '\.')[last()]) = $image-formats"/>
    <xsl:variable name="block" as="xs:boolean"
                  select="@placement = 'break' or
                          (exists(parent::*[contains(@class, ' topic/p ')]/parent::*[contains(@class, ' topic/fig ')]) and
                           empty(../node() except (., ../text()[not(normalize-space())])))"/>
    <xsl:choose>
      <xsl:when test="$supported">
        <image src="{@href}">
          <xsl:if test="$block">
            <xsl:attribute name="block" select="'true'"/>
          </xsl:if>
          <xsl:if test="$alt">
            <xsl:attribute name="alt" select="$alt"/>
          </xsl:if>
          <xsl:if test="$block and @align = ('left', 'center', 'right')">
            <xsl:attribute name="align" select="@align"/>
          </xsl:if>
          <xsl:for-each select="@width, @height">
            <xsl:variable name="length" select="typ:length(.)" as="xs:string?"/>
            <xsl:if test="exists($length)">
              <xsl:attribute name="{name()}" select="$length"/>
            </xsl:if>
          </xsl:for-each>
          <xsl:if test="@scale castable as xs:double and empty((@width, @height))">
            <xsl:attribute name="scale" select="@scale"/>
          </xsl:if>
          <xsl:apply-templates select="@id"/>
        </image>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="typ:warn">
          <xsl:with-param name="message"
                          select="'Typst cannot read the image ''' || @href || ''', writing alternative text.'"/>
        </xsl:call-template>
        <xsl:choose>
          <xsl:when test="$block">
            <par>
              <xsl:value-of select="$alt"/>
            </par>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="$alt"/>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Paragraph that has only a block image -->
  <xsl:template match="*[contains(@class, ' topic/fig ')]/*[contains(@class, ' topic/p ')]
                        [count(*) eq 1 and *[contains(@class, ' topic/image ')] and not(text()[normalize-space()])]"
                priority="10">
    <xsl:apply-templates select="*"/>
  </xsl:template>

  <!-- Convert a DITA length to a Typst length. Returns an empty sequence if the length is not valid. -->
  <xsl:function name="typ:length" as="xs:string?">
    <xsl:param name="length" as="xs:string"/>
    <xsl:analyze-string select="normalize-space($length)" regex="^(\d*\.?\d+)\s*(px|in|cm|mm|pt|pc|em)?$">
      <xsl:matching-substring>
        <xsl:variable name="number" select="xs:decimal(regex-group(1))" as="xs:decimal"/>
        <xsl:sequence select="if (regex-group(2) = ('', 'px')) then ($number * 0.75) || 'pt'
                              else if (regex-group(2) = 'pc') then ($number * 12) || 'pt'
                              else $number || regex-group(2)"/>
      </xsl:matching-substring>
    </xsl:analyze-string>
  </xsl:function>

  <!-- Inline -->

  <!-- Add the target of a link, for an element that has a target in the output -->
  <xsl:template name="typ:link-target">
    <xsl:choose>
      <xsl:when test="starts-with(@href, '#')">
        <xsl:attribute name="label" select="typ:target-id(@href)"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:attribute name="dest" select="@href"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Link that a key adds to an element other than a cross-reference -->
  <xsl:template match="*[@href]
                        [contains(@class, ' topic/term ') or contains(@class, ' topic/keyword ') or
                         contains(@class, ' topic/ph ') or contains(@class, ' topic/cite ')]
                        [typ:has-link-target(.)]
                        [empty(ancestor::*[contains(@class, ' topic/title ') or contains(@class, ' topic/xref ') or
                                           contains(@class, ' topic/link ')])]"
                priority="60">
    <link>
      <xsl:call-template name="typ:link-target"/>
      <xsl:next-match/>
    </link>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/xref ') or contains(@class, ' topic/link ')]">
    <xsl:variable name="content" as="node()*">
      <xsl:choose>
        <xsl:when test="*[contains(@class, ' topic/linktext ')]">
          <xsl:apply-templates select="*[contains(@class, ' topic/linktext ')]/node()"/>
        </xsl:when>
        <xsl:when test="contains(@class, ' topic/link ')"/>
        <xsl:otherwise>
          <xsl:apply-templates/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="generated" as="xs:boolean"
                  select="processing-instruction('ditaot') = 'gentext' or not(normalize-space(string-join($content)))"/>
    <xsl:choose>
      <xsl:when test="starts-with(@href, '#')">
        <xsl:element name="{if ($generated and @type = ('fig', 'table', 'equation-figure')) then 'ref' else 'link'}">
          <xsl:attribute name="label" select="typ:target-id(@href)"/>
          <xsl:if test="($generated or contains(@class, ' topic/link ')) and
                        empty(ancestor::*[contains(@class, ' topic/title ')])">
            <xsl:attribute name="page" select="'true'"/>
          </xsl:if>
          <xsl:sequence select="$content"/>
        </xsl:element>
      </xsl:when>
      <xsl:when test="@href and (@scope = 'external' or matches(@href, '^\w[\w+.\-]*:'))">
        <link dest="{@href}">
          <xsl:if test="not(normalize-space(string-join($content)) = @href)">
            <xsl:sequence select="$content"/>
          </xsl:if>
        </link>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$content"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/fn ')]">
    <footnote>
      <xsl:copy-of select="@callout"/>
      <xsl:apply-templates/>
    </footnote>
  </xsl:template>

  <!-- Footnote that is shown only where a cross-reference uses it -->
  <xsl:template match="*[contains(@class, ' topic/fn ')][@id]" priority="10"/>

  <xsl:template match="*[contains(@class, ' topic/xref ')][@type = 'fn' or typ:is-syntax(., 'synnoteref')]" priority="50">
    <xsl:variable name="fn" as="element()?"
                  select="key('typ:element', typ:target-id(@href))[contains(@class, ' topic/fn ')][1]"/>
    <xsl:if test="exists($fn)">
      <footnote>
        <xsl:copy-of select="$fn/@callout"/>
        <xsl:apply-templates select="$fn/node()"/>
      </footnote>
    </xsl:if>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/tm ')]">
    <xsl:apply-templates/>
    <xsl:choose>
      <xsl:when test="@tmtype = 'tm'">™</xsl:when>
      <xsl:when test="@tmtype = 'reg'">®</xsl:when>
      <xsl:when test="@tmtype = 'service'">℠</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/q ')]">
    <quote>
      <xsl:apply-templates/>
    </quote>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/state ')]">
    <xsl:value-of select="name() || ': ' || @name || '=' || @value"/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' topic/boolean ')]">
    <xsl:value-of select="name() || ': ' || @state"/>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' pr-d/codeph ') or
                         contains(@class, ' pr-d/option ') or
                         contains(@class, ' pr-d/parmname ') or
                         contains(@class, ' pr-d/apiname ') or
                         contains(@class, ' sw-d/filepath ') or
                         contains(@class, ' sw-d/cmdname ') or
                         contains(@class, ' sw-d/msgnum ') or
                         contains(@class, ' sw-d/msgph ') or
                         contains(@class, ' sw-d/systemoutput ') or
                         contains(@class, ' sw-d/userinput ') or
                         contains(@class, ' markup-d/markupname ') or
                         contains(@class, ' hi-d/tt ')]"
                priority="5">
    <xsl:call-template name="typ:index-markers">
      <xsl:with-param name="content" select="."/>
    </xsl:call-template>
    <raw>
      <xsl:variable name="text" as="xs:string">
        <xsl:value-of>
          <xsl:apply-templates mode="text-only"/>
        </xsl:value-of>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="contains(@class, ' xml-d/xmlelement ')">
          <xsl:value-of select="'&lt;' || normalize-space($text) || '>'"/>
        </xsl:when>
        <xsl:when test="contains(@class, ' xml-d/xmlatt ')">
          <xsl:value-of select="'@' || normalize-space($text)"/>
        </xsl:when>
        <xsl:when test="contains(@class, ' xml-d/textentity ')">
          <xsl:value-of select="'&amp;' || normalize-space($text) || ';'"/>
        </xsl:when>
        <xsl:when test="contains(@class, ' xml-d/parameterentity ')">
          <xsl:value-of select="'%' || normalize-space($text) || ';'"/>
        </xsl:when>
        <xsl:when test="contains(@class, ' xml-d/numcharref ')">
          <xsl:value-of select="'&amp;#' || normalize-space($text) || ';'"/>
        </xsl:when>
        <xsl:when test="contains(@class, ' xml-d/xmlpi ')">
          <xsl:value-of select="'&lt;?' || normalize-space($text) || '?>'"/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="normalize-space($text)"/>
        </xsl:otherwise>
      </xsl:choose>
    </raw>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' hi-d/b ')]">
    <strong>
      <xsl:apply-templates/>
    </strong>
  </xsl:template>

  <!-- Names in a user interface look the same as in the user interface -->
  <xsl:template match="*[contains(@class, ' ui-d/uicontrol ') or contains(@class, ' ui-d/wintitle ')]">
    <strong hyphenate="false">
      <xsl:apply-templates/>
    </strong>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' ui-d/menucascade ')]">
    <xsl:for-each select="*">
      <xsl:if test="position() ne 1">
        <xsl:text> > </xsl:text>
      </xsl:if>
      <xsl:apply-templates select="."/>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' hi-d/i ') or
                         contains(@class, ' topic/term ') or
                         contains(@class, ' topic/cite ') or
                         contains(@class, ' sw-d/varname ')]">
    <emph>
      <xsl:apply-templates/>
    </emph>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' hi-d/u ') or contains(@class, ' ui-d/shortcut ')]">
    <underline>
      <xsl:apply-templates/>
    </underline>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' hi-d/line-through ')]">
    <strike>
      <xsl:apply-templates/>
    </strike>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' hi-d/overline ')]">
    <overline>
      <xsl:apply-templates/>
    </overline>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' hi-d/sub ')]">
    <sub>
      <xsl:apply-templates/>
    </sub>
  </xsl:template>

  <xsl:template match="*[contains(@class, ' hi-d/sup ')]">
    <super>
      <xsl:apply-templates/>
    </super>
  </xsl:template>

  <xsl:template match="text()" priority="-0.4">
    <xsl:value-of select="."/>
  </xsl:template>

  <xsl:template match="processing-instruction() | comment()"/>

  <xsl:template match="@id">
    <xsl:attribute name="label" select="."/>
  </xsl:template>

  <xsl:template match="@*" priority="-1"/>

  <xsl:mode name="text-only" on-no-match="text-only-copy"/>

  <xsl:template match="*[contains(@class, ' topic/indexterm ') or
                         contains(@class, ' topic/draft-comment ') or
                         contains(@class, ' topic/fn ') or
                         contains(@class, ' ditaot-d/ditaval-startprop ') or
                         contains(@class, ' ditaot-d/ditaval-endprop ')]"
                mode="text-only"/>

</xsl:stylesheet>
