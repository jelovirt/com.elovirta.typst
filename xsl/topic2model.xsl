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
    <typ:document>
      <xsl:apply-templates select="*"/>
    </typ:document>
  </xsl:template>

  <!-- An element without a template keeps its content -->
  <xsl:template match="*" priority="-1">
    <xsl:apply-templates/>
  </xsl:template>

  <!-- Link targets -->

  <!-- Elements that have a model element with a label, or a parent that takes only specific elements -->
  <xsl:variable name="labelled-classes" as="xs:string*"
                select="'topic/topic', 'topic/shortdesc', 'topic/p', 'task/cmd', 'topic/lines', 'topic/fig', 'topic/figgroup',
                        'topic/table', 'topic/tgroup', 'topic/row', 'topic/entry',
                        'topic/simpletable', 'topic/sthead', 'topic/strow', 'topic/stentry',
                        'topic/pre', 'topic/note', 'topic/lq', 'topic/li', 'topic/sli',
                        'topic/dlentry', 'topic/dlhead', 'topic/image', 'topic/fn'"/>

  <!-- Titles are repeated in the table of contents, and Typst stops at a link to a label that is repeated -->
  <xsl:template match="*[@id][exists(key('typ:link', @id))]
                        [not(ancestor-or-self::*[contains-token(@class, 'topic/title')])]
                        [not(some $class in $labelled-classes satisfies contains-token(@class, $class))]
                        [not(contains-token(@class, 'equation-d/equation-block') and exists(typ:equations(.)))]
                        [not(contains-token(@class, 'topic/section') or contains-token(@class, 'topic/example')) or
                         not(*[contains-token(@class, 'topic/title')] or @spectitle or exists(typ:section-label(.)))]"
                priority="100">
    <typ:anchor label="{@id}"/>
    <xsl:next-match/>
  </xsl:template>

  <!-- Structure -->

  <xsl:template match="*[contains-token(@class, 'map/map')]">
    <xsl:apply-templates select="*[contains-token(@class, 'topic/topic')] | ot-placeholder:*"/>
    <xsl:if test="not(contains-token(@class, 'bookmap/bookmap'))">
      <xsl:call-template name="typ:index"/>
    </xsl:if>
  </xsl:template>

  <xsl:template match="ot-placeholder:toc">
    <typ:outline target="heading"/>
  </xsl:template>

  <xsl:template match="ot-placeholder:figurelist">
    <typ:outline target="image" title="{(typ:pdf-variable(., 'List of Figures', ''), typ:variable(., 'Figure'))[1]}"/>
  </xsl:template>

  <xsl:template match="ot-placeholder:tablelist">
    <typ:outline target="table" title="{(typ:pdf-variable(., 'List of Tables', ''), typ:variable(., 'Table'))[1]}"/>
  </xsl:template>

  <xsl:template match="ot-placeholder:*" priority="-0.5">
    <xsl:call-template name="typ:warn">
      <xsl:with-param name="message" select="'Typst output does not support the bookmap list ''' || local-name() || '''.'"/>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/topic')]">
    <xsl:apply-templates select="*[contains-token(@class, 'topic/title')]"/>
    <xsl:call-template name="typ:index-markers">
      <xsl:with-param name="content" select="*[contains-token(@class, 'topic/title')], *[contains-token(@class, 'topic/prolog')]"/>
    </xsl:call-template>
    <xsl:variable name="content" as="node()*">
      <xsl:apply-templates select="*[contains-token(@class, 'topic/abstract')]"/>
      <xsl:apply-templates select="*[contains-token(@class, 'topic/shortdesc')]"/>
      <xsl:apply-templates select="*[contains-token(@class, 'topic/body')]"/>
      <xsl:apply-templates select="*[contains-token(@class, 'topic/related-links')]"/>
    </xsl:variable>
    <xsl:variable name="topic" select="." as="element()"/>
    <xsl:variable name="flagged-content" as="node()*"
                  select="fold-right(typ:flagged-topics(.), $content, function($flagged, $result) {
                            typ:wrap-flag($result, $flagged, $flagged is $topic, $flagged is $topic)
                          })"/>
    <xsl:variable name="chapter" select="typ:chapter-label(.)[name() = 'kind']" as="attribute()?"/>
    <xsl:choose>
      <xsl:when test="exists($chapter)">
        <typ:introduction>
          <xsl:sequence select="$chapter, $flagged-content"/>
        </typ:introduction>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$flagged-content"/>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="typ:topics"/>
  </xsl:template>

  <!-- Get the topics whose flags apply to a topic, because a flag includes nested topics -->
  <xsl:function name="typ:flagged-topics" as="element()*">
    <xsl:param name="topic" as="element()"/>
    <xsl:sequence select="$topic/ancestor-or-self::*[contains-token(@class, 'topic/topic')][@typ:flag]"/>
  </xsl:function>

  <!-- Write child topics. In a glossary list, glossary entries are a definition list. -->
  <xsl:template name="typ:topics">
    <xsl:for-each-group select="*[contains-token(@class, 'topic/topic')] | ot-placeholder:*"
                        group-adjacent="contains-token(@class, 'glossentry/glossentry') and
                                        exists(ancestor::ot-placeholder:glossarylist)">
      <xsl:choose>
        <xsl:when test="current-grouping-key()">
          <typ:terms>
            <xsl:for-each select="current-group()">
              <xsl:variable name="item" as="element()">
                <typ:item>
                  <xsl:apply-templates select="@id"/>
                  <typ:term>
                    <xsl:for-each select="*[contains-token(@class, 'glossentry/glossterm')]">
                      <xsl:call-template name="typ:flagged-content"/>
                    </xsl:for-each>
                  </typ:term>
                  <typ:description>
                    <xsl:call-template name="typ:index-markers">
                      <xsl:with-param name="content"
                                      select="*[contains-token(@class, 'topic/title') or contains-token(@class, 'topic/prolog')]"/>
                    </xsl:call-template>
                    <xsl:for-each select="*[contains-token(@class, 'glossentry/glossdef')]">
                      <xsl:call-template name="typ:flagged-content"/>
                    </xsl:for-each>
                  </typ:description>
                </typ:item>
              </xsl:variable>
              <xsl:sequence select="if (@typ:flag) then typ:add-flag($item, .) else $item"/>
            </xsl:for-each>
          </typ:terms>
        </xsl:when>
        <xsl:otherwise>
          <xsl:apply-templates select="current-group()"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each-group>
  </xsl:template>

  <xsl:template match="ot-placeholder:glossarylist">
    <typ:heading level="{typ:topic-level(.) + 1}">
      <xsl:value-of select="(typ:pdf-variable(., 'Glossary', ''), 'Glossary')[1]"/>
    </typ:heading>
    <xsl:call-template name="typ:topics"/>
  </xsl:template>

  <xsl:function name="typ:topic-level" as="xs:integer">
    <xsl:param name="node" as="node()"/>
    <xsl:sequence select="count($node/(ancestor-or-self::*[contains-token(@class, 'topic/topic')] |
                                       ancestor::ot-placeholder:glossarylist))"/>
  </xsl:function>

  <xsl:template match="*[contains-token(@class, 'topic/topic')]/*[contains-token(@class, 'topic/title')]">
    <xsl:variable name="content" as="node()*">
      <xsl:apply-templates/>
    </xsl:variable>
    <typ:heading level="{typ:topic-level(.)}">
      <xsl:sequence select="typ:chapter-label(..)"/>
      <xsl:apply-templates select="../@id"/>
      <xsl:sequence select="fold-right(typ:flagged-topics(..), $content, function($flagged, $result) {
                              typ:wrap-flag($result, $flagged, false(), false())
                            })"/>
    </typ:heading>
  </xsl:template>

  <xsl:key name="typ:chapter"
           match="opentopic:map//*[contains-token(@class, 'bookmap/chapter') or contains-token(@class, 'bookmap/appendix') or
                                   contains-token(@class, 'bookmap/part')]"
           use="@id"/>

  <!--
    Get the kind, the number, and the label of a topic that is a chapter, an appendix, or a part of a bookmap, for
    example "chapter", "1", and "Chapter 1"
  -->
  <xsl:function name="typ:chapter-label" as="attribute()*">
    <xsl:param name="topic" as="element()"/>
    <xsl:for-each select="$topic/@id/key('typ:chapter', ., root($topic))[1]">
      <xsl:variable name="number" as="xs:string">
        <xsl:choose>
          <xsl:when test="contains-token(@class, 'bookmap/chapter')">
            <xsl:number level="any" count="*[contains-token(@class, 'bookmap/chapter')]" format="1"/>
          </xsl:when>
          <xsl:when test="contains-token(@class, 'bookmap/appendix')">
            <xsl:number level="any" count="*[contains-token(@class, 'bookmap/appendix')]" format="A"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:number level="any" count="*[contains-token(@class, 'bookmap/part')]" format="I"/>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="type" as="xs:string"
                    select="if (contains-token(@class, 'bookmap/chapter')) then 'Chapter'
                            else if (contains-token(@class, 'bookmap/appendix')) then 'Appendix'
                            else 'Part'"/>
      <xsl:attribute name="kind" select="lower-case($type)"/>
      <xsl:attribute name="number" select="$number"/>
      <xsl:attribute name="supplement"
                     select="(typ:pdf-variable($topic, $type || ' with number', $number), $type || ' ' || $number)[1]"/>
    </xsl:for-each>
  </xsl:function>

  <!-- Get the ID of the generated title of an element in a task, or an empty sequence if it has none -->
  <xsl:function name="typ:task-label" as="xs:string?">
    <xsl:param name="element" as="element()"/>
    <xsl:variable name="class" select="$element/@class" as="xs:string"/>
    <xsl:if test="lower-case($args.gen.task.lbl) = 'yes'">
      <xsl:sequence select="if (contains-token($class, 'task/prereq')) then 'task_prereq'
                            else if (contains-token($class, 'task/context')) then 'task_context'
                            else if (contains-token($class, 'task/steps')) then 'task_procedure'
                            else if (contains-token($class, 'task/steps-unordered')) then 'task_procedure_unordered'
                            else if (contains-token($class, 'task/result')) then 'task_results'
                            else if (contains-token($class, 'task/postreq')) then 'task_postreq'
                            else if (contains-token($class, 'topic/example') and
                                     $element/parent::*[contains-token(@class, 'task/taskbody')]) then 'task_example'
                            else ()"/>
    </xsl:if>
  </xsl:function>

  <!-- Get the generated title of a section in a task or a troubleshooting topic, or an empty sequence if it has none -->
  <xsl:function name="typ:section-label" as="xs:string?">
    <xsl:param name="element" as="element()"/>
    <xsl:variable name="class" select="$element/@class" as="xs:string"/>
    <xsl:sequence select="(typ:task-label($element) ! typ:variable($element, .),
                           ('condition', 'cause', 'remedy')[contains-token($class, 'troubleshooting/' || .)]
                             ! typ:own-variable($element, .))[1]"/>
  </xsl:function>

  <xsl:template match="*[contains-token(@class, 'troubleshooting/responsibleParty')]" priority="20">
    <xsl:variable name="label" select="typ:own-variable(., 'responsibleParty')" as="xs:string?"/>
    <typ:par>
      <xsl:apply-templates select="@id"/>
      <xsl:if test="exists($label)">
        <typ:strong>
          <xsl:value-of select="$label"/>
        </typ:strong>
        <xsl:text> </xsl:text>
      </xsl:if>
      <xsl:apply-templates/>
    </typ:par>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'task/steps') or contains-token(@class, 'task/steps-unordered')]
                        [exists(typ:task-label(.))][not(parent::*[contains-token(@class, 'task/step')])]"
                priority="90">
    <typ:heading level="{typ:topic-level(.) + 1}" outlined="false" role="section">
      <xsl:value-of select="typ:variable(., typ:task-label(.))"/>
    </typ:heading>
    <xsl:next-match/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/section') or contains-token(@class, 'topic/example')]">
    <xsl:variable name="generated-title" as="xs:string?"
                  select="(@spectitle, typ:section-label(.))[1]"/>
    <xsl:choose>
      <xsl:when test="*[contains-token(@class, 'topic/title')] or $generated-title">
        <typ:heading level="{typ:topic-level(.) + 1}" outlined="false" role="{typ:role(.)}">
          <xsl:apply-templates select="@id"/>
          <xsl:choose>
            <xsl:when test="*[contains-token(@class, 'topic/title')]">
              <xsl:for-each select="*[contains-token(@class, 'topic/title')]">
                <xsl:call-template name="typ:flagged-content"/>
              </xsl:for-each>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="$generated-title"/>
            </xsl:otherwise>
          </xsl:choose>
        </typ:heading>
        <xsl:call-template name="typ:index-markers">
          <xsl:with-param name="content" select="*[contains-token(@class, 'topic/title')]"/>
        </xsl:call-template>
        <xsl:apply-templates select="node() except *[contains-token(@class, 'topic/title')]"/>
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

  <xsl:template match="*[contains-token(@class, 'topic/related-links')]">
    <xsl:variable name="links" as="element()*"
                  select="descendant::*[contains-token(@class, 'topic/link')]
                                       [(@role, '#default')[1] = tokenize($include.rellinks)]
                                       [typ:has-link-target(.) or *[contains-token(@class, 'topic/linktext')][normalize-space()]]"/>
    <xsl:variable name="lists" as="element()*"
                  select="descendant::*[contains-token(@class, 'topic/linklist')]
                                       [*[contains-token(@class, 'topic/title') or contains-token(@class, 'topic/desc') or
                                          contains-token(@class, 'topic/linkinfo')]]"/>
    <xsl:variable name="other-links" select="$links[empty(ancestor::* intersect $lists)]" as="element()*"/>
    <xsl:if test="exists($other-links)">
      <typ:par>
        <typ:strong>
          <xsl:value-of select="typ:variable(., 'Related information')"/>
        </typ:strong>
      </typ:par>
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
      <xsl:for-each select="*[contains-token(@class, 'topic/linkinfo')]">
        <typ:par>
          <xsl:apply-templates/>
        </typ:par>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="typ:links">
    <xsl:param name="links" as="element()*"/>
    <xsl:if test="exists($links)">
      <typ:list>
        <xsl:for-each select="$links">
          <typ:item>
            <typ:par>
              <xsl:apply-templates select="."/>
            </typ:par>
            <!-- Preprocessing adds the short description of the target -->
            <xsl:if test="not(processing-instruction('ditaot') = 'genshortdesc')">
              <xsl:call-template name="typ:description"/>
            </xsl:if>
          </typ:item>
        </xsl:for-each>
      </typ:list>
    </xsl:if>
  </xsl:template>

  <!-- Write the title of a group of links, syntax, or figure content, which is not a heading -->
  <xsl:template name="typ:group-title">
    <xsl:choose>
      <xsl:when test="*[contains-token(@class, 'topic/title')]">
        <typ:par>
          <xsl:apply-templates select="@id"/>
          <typ:strong>
            <xsl:for-each select="*[contains-token(@class, 'topic/title')]">
              <xsl:call-template name="typ:flagged-content"/>
            </xsl:for-each>
          </typ:strong>
        </typ:par>
      </xsl:when>
      <xsl:when test="@id and exists(key('typ:link', @id))">
        <typ:anchor label="{@id}"/>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="typ:description">
    <xsl:for-each select="*[contains-token(@class, 'topic/desc')][normalize-space()]">
      <typ:par>
        <xsl:apply-templates/>
      </typ:par>
    </xsl:for-each>
  </xsl:template>

  <!-- Not in output -->

  <xsl:template match="*[contains-token(@class, 'topic/alt')] |
                       *[contains-token(@class, 'topic/desc')] |
                       *[contains-token(@class, 'topic/draft-comment')][not($args.draft = 'yes')] |
                       *[contains-token(@class, 'topic/required-cleanup')][not($args.draft = 'yes')] |
                       *[contains-token(@class, 'topic/longdescref')] |
                       *[contains-token(@class, 'topic/indexterm')] |
                       *[contains-token(@class, 'topic/indextermref')] |
                       *[contains-token(@class, 'topic/data')] |
                       *[contains-token(@class, 'topic/data-about')] |
                       *[contains-token(@class, 'topic/param')] |
                       *[contains-token(@class, 'ut-d/area')] |
                       *[tokenize(@class) = ('learning-d/lcArea', 'learning2-d/lcArea2')]"
                priority="20"/>

  <xsl:template match="*[contains-token(@class, 'topic/foreign') or contains-token(@class, 'topic/unknown')]" priority="20">
    <xsl:call-template name="typ:warn">
      <xsl:with-param name="message" select="'Typst output does not support the element ''' || name() || '''.'"/>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/draft-comment')]">
    <typ:note type="draft-comment"
          label-text="{string-join((typ:variable(., 'Draft comment'), @author, @disposition, @status), ', ')}">
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates/>
    </typ:note>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/required-cleanup')]">
    <typ:strong>
      <xsl:value-of select="typ:variable(., 'Required cleanup') || @remap/(' (' || . || ')') || ':'"/>
    </typ:strong>
    <xsl:text> </xsl:text>
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'svg-d/svg-container')][*[contains-token(@class, 'svg-d/svgref')]]" priority="25">
    <xsl:for-each select="*[contains-token(@class, 'svg-d/svgref')]">
      <typ:image src="{@href}"/>
    </xsl:for-each>
  </xsl:template>

  <!-- Block -->

  <xsl:template match="*[contains-token(@class, 'topic/p')]/*[contains-token(@class, 'topic/shortdesc')]" priority="10">
    <xsl:if test="@id and exists(key('typ:link', @id))">
      <typ:anchor label="{@id}"/>
    </xsl:if>
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/figgroup')]">
    <xsl:call-template name="typ:group-title"/>
    <xsl:apply-templates select="node() except *[contains-token(@class, 'topic/title')]"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/shortdesc') or
                         contains-token(@class, 'topic/p') or
                         contains-token(@class, 'task/cmd')]">
    <xsl:variable name="content" as="node()*">
      <xsl:apply-templates/>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="exists($content[self::*[not(self::typ:index-marker)] or normalize-space()])">
        <typ:par>
          <xsl:if test="contains-token(@class, 'topic/shortdesc')">
            <xsl:attribute name="role" select="'shortdesc'"/>
          </xsl:if>
          <xsl:apply-templates select="@id"/>
          <xsl:sequence select="$content"/>
        </typ:par>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$content[self::typ:index-marker]"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/lines')]">
    <typ:par>
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates/>
    </typ:par>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/lines')]//text()">
    <xsl:variable name="siblings" select="ancestor::*[contains-token(@class, 'topic/lines')][1]//text()" as="text()+"/>
    <xsl:variable name="start" as="xs:string"
                  select="if (. is $siblings[1]) then replace(., '^\s*\n', '') else string(.)"/>
    <xsl:variable name="text" as="xs:string"
                  select="if (. is $siblings[last()]) then replace($start, '\s+$', '') else $start"/>
    <xsl:for-each select="tokenize($text, '\n')">
      <xsl:if test="position() ne 1">
        <typ:linebreak/>
      </xsl:if>
      <xsl:value-of select="."/>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/fig')]">
    <xsl:call-template name="typ:index-markers">
      <xsl:with-param name="content" select="*[contains-token(@class, 'topic/title')]"/>
    </xsl:call-template>
    <typ:figure kind="image">
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates select="*[contains-token(@class, 'topic/title')]"/>
      <typ:content>
        <xsl:apply-templates select="node() except *[contains-token(@class, 'topic/title') or contains-token(@class, 'topic/desc')]"/>
        <xsl:apply-templates select="*[contains-token(@class, 'topic/desc')]"/>
      </typ:content>
    </typ:figure>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/fig') or contains-token(@class, 'topic/table')]/*[contains-token(@class, 'topic/title')]">
    <typ:caption>
      <xsl:apply-templates/>
    </typ:caption>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/fig')]/*[contains-token(@class, 'topic/desc')]" priority="30">
    <typ:par>
      <xsl:apply-templates/>
    </typ:par>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/pre')]">
    <xsl:call-template name="typ:index-markers">
      <xsl:with-param name="content" select="."/>
    </xsl:call-template>
    <typ:raw block="true" role="{typ:role(.)}">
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
    </typ:raw>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/note')]" name="typ:note">
    <xsl:param name="content" as="node()*">
      <xsl:apply-templates/>
    </xsl:param>
    <xsl:variable name="type" select="(@type, 'note')[1]" as="xs:string"/>
    <typ:note type="{$type}">
      <xsl:if test="contains-token(@class, 'hazard-d/hazardstatement')">
        <xsl:attribute name="role" select="'hazardstatement'"/>
      </xsl:if>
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
      <xsl:sequence select="$content"/>
    </typ:note>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/lq')]">
    <typ:quote block="true">
      <xsl:apply-templates select="@id"/>
      <xsl:variable name="title" select="@reftitle" as="attribute()?"/>
      <xsl:variable name="source" as="element()?"
                    select="(self::*[@href], descendant::*[contains-token(@class, 'topic/longquoteref')][@href])
                              [typ:has-link-target(.)][1]"/>
      <xsl:if test="exists(($title, $source))">
        <typ:attribution>
          <xsl:choose>
            <xsl:when test="exists($source)">
              <typ:link>
                <xsl:for-each select="$source">
                  <xsl:call-template name="typ:link-target"/>
                </xsl:for-each>
                <xsl:value-of select="$title"/>
              </typ:link>
            </xsl:when>
            <xsl:otherwise>
              <xsl:value-of select="$title"/>
            </xsl:otherwise>
          </xsl:choose>
        </typ:attribution>
      </xsl:if>
      <xsl:apply-templates/>
    </typ:quote>
  </xsl:template>

  <!-- List -->

  <!-- Lists without content, such as the safety conditions of a task that has none -->
  <xsl:template match="*[contains-token(@class, 'topic/ul') or contains-token(@class, 'topic/ol')]
                        [not(normalize-space()) and empty(descendant::*[@href or @value or @state])]"
                priority="95"/>

  <xsl:template match="*[contains-token(@class, 'topic/ul') or contains-token(@class, 'topic/sl')]">
    <typ:list>
      <xsl:if test="contains-token(@class, 'topic/sl')">
        <xsl:attribute name="marker" select="'none'"/>
      </xsl:if>
      <xsl:apply-templates select="*"/>
    </typ:list>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/ol')]">
    <typ:enum>
      <xsl:apply-templates select="*"/>
    </typ:enum>
  </xsl:template>

  <!-- A single step has no number -->
  <xsl:template match="*[contains-token(@class, 'task/steps')][count(*) eq 1]
                        [not(parent::*[contains-token(@class, 'task/step')])]"
                priority="15">
    <xsl:for-each select="*">
      <xsl:if test="@id and exists(key('typ:link', @id))">
        <typ:anchor label="{@id}"/>
      </xsl:if>
      <xsl:call-template name="typ:flagged-content"/>
    </xsl:for-each>
  </xsl:template>

  <!-- Section titles between steps have no number, so they divide the list -->
  <xsl:template match="*[contains-token(@class, 'topic/ol')][*[contains-token(@class, 'task/stepsection')]]" priority="10">
    <xsl:for-each-group select="*" group-adjacent="contains-token(@class, 'task/stepsection')">
      <xsl:choose>
        <xsl:when test="current-grouping-key()">
          <xsl:apply-templates select="current-group()/node()"/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="start" as="xs:integer"
                        select="count(preceding-sibling::*[not(contains-token(@class, 'task/stepsection'))]) + 1"/>
          <typ:enum>
            <xsl:if test="$start gt 1">
              <xsl:attribute name="start" select="$start"/>
            </xsl:if>
            <xsl:apply-templates select="current-group()"/>
          </typ:enum>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each-group>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/li') or contains-token(@class, 'topic/sli')]">
    <typ:item>
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates/>
    </typ:item>
  </xsl:template>

  <xsl:template match="*[tokenize(@class) = ('task/step', 'task/substep')][@importance = ('optional', 'required')]/*[contains-token(@class, 'task/cmd')]"
                priority="10">
    <typ:par>
      <xsl:apply-templates select="@id"/>
      <typ:strong>
        <xsl:value-of select="typ:variable(., if (../@importance = 'optional') then 'Optional' else 'Required')"/>
        <xsl:text>:</xsl:text>
      </typ:strong>
      <xsl:text> </xsl:text>
      <xsl:apply-templates/>
    </typ:par>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/dl')]">
    <typ:terms role="{typ:role(.)}">
      <xsl:apply-templates select="*"/>
    </typ:terms>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/dlentry') or contains-token(@class, 'topic/dlhead')]">
    <typ:item>
      <xsl:apply-templates select="@id"/>
      <typ:term>
        <xsl:for-each select="*[contains-token(@class, 'topic/dt') or contains-token(@class, 'topic/dthd')]">
          <xsl:if test="position() ne 1">
            <xsl:text>, </xsl:text>
          </xsl:if>
          <xsl:if test="@id and exists(key('typ:link', @id))">
            <typ:anchor label="{@id}"/>
          </xsl:if>
          <xsl:call-template name="typ:flagged-content"/>
        </xsl:for-each>
      </typ:term>
      <typ:description>
        <xsl:for-each select="*[contains-token(@class, 'topic/dd')]">
          <xsl:if test="@id and exists(key('typ:link', @id))">
            <typ:anchor label="{@id}"/>
          </xsl:if>
          <xsl:call-template name="typ:flagged-content"/>
        </xsl:for-each>
        <xsl:for-each select="*[contains-token(@class, 'topic/ddhd')]">
          <typ:par>
            <typ:strong>
              <xsl:apply-templates/>
            </typ:strong>
          </typ:par>
        </xsl:for-each>
      </typ:description>
    </typ:item>
  </xsl:template>

  <!-- Image -->

  <xsl:variable name="image-formats" select="'png', 'jpg', 'jpeg', 'gif', 'svg', 'webp', 'pdf'" as="xs:string*"/>

  <xsl:template match="*[contains-token(@class, 'topic/image')]">
    <xsl:variable name="alt" as="xs:string"
                  select="normalize-space((*[contains-token(@class, 'topic/alt')], @alt)[1])"/>
    <xsl:variable name="supported" as="xs:boolean"
                  select="not(@scope = 'external') and lower-case(tokenize(@href, '\.')[last()]) = $image-formats"/>
    <xsl:variable name="block" as="xs:boolean"
                  select="@placement = 'break' or
                          (exists(parent::*[contains-token(@class, 'topic/p')]/parent::*[contains-token(@class, 'topic/fig')]) and
                           empty(../node() except (., ../text()[not(normalize-space())])))"/>
    <xsl:choose>
      <xsl:when test="$supported">
        <typ:image src="{@href}">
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
        </typ:image>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="typ:warn">
          <xsl:with-param name="message"
                          select="'Typst cannot read the image ''' || @href || ''', writing alternative text.'"/>
        </xsl:call-template>
        <xsl:choose>
          <xsl:when test="$block">
            <typ:par>
              <xsl:value-of select="$alt"/>
            </typ:par>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="$alt"/>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Paragraph that has only a block image -->
  <xsl:template match="*[contains-token(@class, 'topic/fig')]/*[contains-token(@class, 'topic/p')]
                        [count(*) eq 1 and *[contains-token(@class, 'topic/image')] and not(text()[normalize-space()])]"
                priority="10">
    <xsl:apply-templates select="*"/>
  </xsl:template>

  <!-- PDF output can't play media, so it has the description, with a link if the media is on the web -->
  <xsl:template match="*[contains-token(@class, 'topic/object')]">
    <xsl:variable name="description" as="node()*">
      <xsl:apply-templates select="*[contains-token(@class, 'topic/desc')]/node()"/>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="matches(@data, '^https?:')">
        <typ:link dest="{@data}">
          <xsl:sequence select="$description"/>
        </typ:link>
      </xsl:when>
      <xsl:when test="normalize-space(string-join($description))">
        <xsl:sequence select="$description"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="typ:warn">
          <xsl:with-param name="message" select="'The object ''' || @data || ''' has no description, leaving it out.'"/>
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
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

  <!-- Get the name of the most specialized element of DITA that an element is based on, for the style in the template -->
  <xsl:function name="typ:role" as="xs:string">
    <xsl:param name="element" as="element()"/>
    <xsl:sequence select="tokenize($element/@class)[substring-before(., '/') = ('topic', 'hi-d', 'pr-d', 'sw-d', 'ui-d', 'markup-d',
                                                                                'xml-d', 'syntaxdiagram-d')][last()]
                          ! substring-after(., '/')"/>
  </xsl:function>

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
                        [contains-token(@class, 'topic/term') or contains-token(@class, 'topic/keyword') or
                         contains-token(@class, 'topic/ph') or contains-token(@class, 'topic/cite')]
                        [typ:has-link-target(.)]
                        [empty(ancestor::*[contains-token(@class, 'topic/title') or contains-token(@class, 'topic/xref') or
                                           contains-token(@class, 'topic/link')])]"
                priority="60">
    <typ:link>
      <xsl:call-template name="typ:link-target"/>
      <xsl:next-match/>
    </typ:link>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/xref') or contains-token(@class, 'topic/link')]">
    <xsl:variable name="content" as="node()*">
      <xsl:choose>
        <xsl:when test="*[contains-token(@class, 'topic/linktext')]">
          <xsl:apply-templates select="*[contains-token(@class, 'topic/linktext')]/node()"/>
        </xsl:when>
        <xsl:when test="contains-token(@class, 'topic/link')"/>
        <xsl:otherwise>
          <xsl:apply-templates/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="generated" as="xs:boolean"
                  select="processing-instruction('ditaot') = 'gentext' or not(normalize-space(string-join($content)))"/>
    <xsl:choose>
      <xsl:when test="starts-with(@href, '#')">
        <xsl:element name="{if ($generated and @type = ('fig', 'table', 'equation-figure')) then 'typ:ref' else 'typ:link'}">
          <xsl:attribute name="label" select="typ:target-id(@href)"/>
          <xsl:if test="($generated or contains-token(@class, 'topic/link')) and
                        empty(ancestor::*[contains-token(@class, 'topic/title')])">
            <xsl:attribute name="page" select="'true'"/>
          </xsl:if>
          <xsl:sequence select="$content"/>
        </xsl:element>
      </xsl:when>
      <xsl:when test="@href and (@scope = 'external' or matches(@href, '^\w[\w+.\-]*:'))">
        <typ:link dest="{@href}">
          <xsl:if test="not(normalize-space(string-join($content)) = @href)">
            <xsl:sequence select="$content"/>
          </xsl:if>
        </typ:link>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$content"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/fn')]">
    <typ:footnote>
      <xsl:copy-of select="@callout"/>
      <xsl:apply-templates/>
    </typ:footnote>
  </xsl:template>

  <!-- Footnote that is shown only where a cross-reference uses it -->
  <xsl:template match="*[contains-token(@class, 'topic/fn')][@id]" priority="10"/>

  <xsl:template match="*[contains-token(@class, 'topic/xref')]
                        [@type = 'fn' or tokenize(@class) = ('pr-d/synnoteref', 'syntaxdiagram-d/synnoteref')]"
                priority="50">
    <xsl:variable name="fn" as="element()?"
                  select="key('typ:element', typ:target-id(@href))[contains-token(@class, 'topic/fn')][1]"/>
    <xsl:if test="exists($fn)">
      <typ:footnote>
        <xsl:copy-of select="$fn/@callout"/>
        <xsl:apply-templates select="$fn/node()"/>
      </typ:footnote>
    </xsl:if>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/tm')]">
    <xsl:apply-templates/>
    <xsl:choose>
      <xsl:when test="@tmtype = 'tm'">™</xsl:when>
      <xsl:when test="@tmtype = 'reg'">®</xsl:when>
      <xsl:when test="@tmtype = 'service'">℠</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/q')]">
    <typ:quote>
      <xsl:apply-templates/>
    </typ:quote>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/state')]">
    <xsl:value-of select="name() || ': ' || @name || '=' || @value"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/boolean')]">
    <xsl:value-of select="name() || ': ' || @state"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'pr-d/codeph') or
                         contains-token(@class, 'pr-d/option') or
                         contains-token(@class, 'pr-d/parmname') or
                         contains-token(@class, 'pr-d/apiname') or
                         contains-token(@class, 'sw-d/filepath') or
                         contains-token(@class, 'sw-d/cmdname') or
                         contains-token(@class, 'sw-d/msgnum') or
                         contains-token(@class, 'sw-d/msgph') or
                         contains-token(@class, 'sw-d/systemoutput') or
                         contains-token(@class, 'sw-d/userinput') or
                         contains-token(@class, 'markup-d/markupname') or
                         contains-token(@class, 'hi-d/tt')]"
                priority="5">
    <xsl:call-template name="typ:index-markers">
      <xsl:with-param name="content" select="."/>
    </xsl:call-template>
    <typ:raw role="{typ:role(.)}">
      <xsl:variable name="text" as="xs:string">
        <xsl:value-of>
          <xsl:apply-templates mode="text-only"/>
        </xsl:value-of>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="contains-token(@class, 'xml-d/xmlelement')">
          <xsl:value-of select="'&lt;' || normalize-space($text) || '>'"/>
        </xsl:when>
        <xsl:when test="contains-token(@class, 'xml-d/xmlatt')">
          <xsl:value-of select="'@' || normalize-space($text)"/>
        </xsl:when>
        <xsl:when test="contains-token(@class, 'xml-d/textentity')">
          <xsl:value-of select="'&amp;' || normalize-space($text) || ';'"/>
        </xsl:when>
        <xsl:when test="contains-token(@class, 'xml-d/parameterentity')">
          <xsl:value-of select="'%' || normalize-space($text) || ';'"/>
        </xsl:when>
        <xsl:when test="contains-token(@class, 'xml-d/numcharref')">
          <xsl:value-of select="'&amp;#' || normalize-space($text) || ';'"/>
        </xsl:when>
        <xsl:when test="contains-token(@class, 'xml-d/xmlpi')">
          <xsl:value-of select="'&lt;?' || normalize-space($text) || '?>'"/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="normalize-space($text)"/>
        </xsl:otherwise>
      </xsl:choose>
    </typ:raw>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hi-d/b')]">
    <typ:strong>
      <xsl:apply-templates/>
    </typ:strong>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'ui-d/uicontrol') or contains-token(@class, 'ui-d/wintitle')]">
    <typ:strong role="{typ:role(.)}">
      <xsl:apply-templates/>
    </typ:strong>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'ui-d/menucascade')]">
    <xsl:for-each select="*">
      <xsl:if test="position() ne 1">
        <typ:menu-separator/>
      </xsl:if>
      <xsl:apply-templates select="."/>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hi-d/i')]">
    <typ:emph>
      <xsl:apply-templates/>
    </typ:emph>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/term') or
                         contains-token(@class, 'topic/cite') or
                         contains-token(@class, 'sw-d/varname')]">
    <typ:emph role="{typ:role(.)}">
      <xsl:apply-templates/>
    </typ:emph>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hi-d/u') or contains-token(@class, 'ui-d/shortcut')]">
    <typ:underline role="{typ:role(.)}">
      <xsl:apply-templates/>
    </typ:underline>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hi-d/line-through')]">
    <typ:strike role="{typ:role(.)}">
      <xsl:apply-templates/>
    </typ:strike>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hi-d/overline')]">
    <typ:overline role="{typ:role(.)}">
      <xsl:apply-templates/>
    </typ:overline>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hi-d/sub')]">
    <typ:sub>
      <xsl:apply-templates/>
    </typ:sub>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hi-d/sup')]">
    <typ:super>
      <xsl:apply-templates/>
    </typ:super>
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

  <xsl:template match="*[contains-token(@class, 'topic/indexterm') or
                         contains-token(@class, 'topic/draft-comment') or
                         contains-token(@class, 'topic/fn') or
                         contains-token(@class, 'ditaot-d/ditaval-startprop') or
                         contains-token(@class, 'ditaot-d/ditaval-endprop')]"
                mode="text-only"/>

</xsl:stylesheet>
