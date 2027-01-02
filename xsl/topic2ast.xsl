<?xml version="1.0" encoding="utf-8"?>
<!-- Converts DITA to the syntax tree of Typst, see ast.xsl -->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:typ="com.elovirta.typst"
                xmlns:opentopic="http://www.idiominc.com/opentopic"
                xmlns:ot-placeholder="http://suite-sol.com/namespaces/ot-placeholder"
                xmlns:ast="com.elovirta.typst.ast"
                xmlns:code="com.elovirta.typst.code"
                xmlns:type="com.elovirta.typst.type"
                xmlns:op="com.elovirta.typst.operator"
                xmlns:model="com.elovirta.typst.model"
                xmlns:text="com.elovirta.typst.text"
                xmlns:layout="com.elovirta.typst.layout"
                xmlns:introspection="com.elovirta.typst.introspection"
                xmlns:tpl="com.elovirta.typst.template"
                exclude-result-prefixes="#all"
                expand-text="yes"
                version="3.0"
                default-mode="ast">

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

  <xsl:mode name="ast"/>

  <xsl:key name="typ:element" match="*[contains(@class, ' topic/')]" use="@id"/>

  <xsl:key name="typ:link" match="*[contains(@class, ' topic/')][starts-with(@href, '#')]" use="typ:target-id(@href)"/>

  <!-- Get the ID that a reference to a topic or an element in the merged file points to -->
  <xsl:function name="typ:target-id" as="xs:string">
    <xsl:param name="href" as="xs:string"/>
    <xsl:sequence select="replace($href, '^#(.*/)?', '')"/>
  </xsl:function>

  <!-- An element without a template keeps its content -->
  <xsl:template match="*" priority="-1">
    <xsl:apply-templates/>
  </xsl:template>

  <!-- Link targets -->

  <!-- Elements that have a Typst element with a label, or a parent that takes only specific elements -->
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
    <xsl:call-template name="typ:anchor"/>
    <xsl:next-match/>
  </xsl:template>

  <!-- Write an invisible link target -->
  <xsl:template name="typ:anchor">
    <introspection:metadata label="{@id}">
      <code:argument>
        <type:none/>
      </code:argument>
    </introspection:metadata>
  </xsl:template>

  <!-- Structure -->

  <xsl:template match="*[contains-token(@class, 'map/map')]">
    <xsl:apply-templates select="*[contains-token(@class, 'topic/topic')] | ot-placeholder:*"/>
    <xsl:if test="not(contains-token(@class, 'bookmap/bookmap'))">
      <xsl:call-template name="typ:index"/>
    </xsl:if>
  </xsl:template>

  <xsl:template match="ot-placeholder:toc">
    <tpl:table-of-contents/>
  </xsl:template>

  <xsl:template match="ot-placeholder:figurelist">
    <tpl:list-of-figures>
      <code:argument name="title">
        <type:content>{typ:variable(., 'List of Figures')}</type:content>
      </code:argument>
    </tpl:list-of-figures>
  </xsl:template>

  <xsl:template match="ot-placeholder:tablelist">
    <tpl:list-of-tables>
      <code:argument name="title">
        <type:content>{typ:variable(., 'List of Tables')}</type:content>
      </code:argument>
    </tpl:list-of-tables>
  </xsl:template>

  <xsl:template match="ot-placeholder:*" priority="-0.5">
    <xsl:call-template name="typ:warn">
      <xsl:with-param name="message" select="'Typst output does not support the bookmap list ''' || local-name() || '''.'"/>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/topic')]">
    <xsl:if test="typ:starts-main-matter(.)">
      <code:show>
        <code:variable name="main-matter"/>
      </code:show>
    </xsl:if>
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
    <xsl:variable name="chapter" select="typ:chapter(.)" as="element()?"/>
    <xsl:choose>
      <xsl:when test="exists($chapter)">
        <tpl:chapter-introduction>
          <code:argument name="kind">
            <type:str>{typ:chapter-kind($chapter)}</type:str>
          </code:argument>
          <xsl:sequence select="$flagged-content"/>
        </tpl:chapter-introduction>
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
          <model:terms>
            <xsl:for-each select="current-group()">
              <xsl:variable name="item" as="element()">
                <model:terms.item>
                  <xsl:apply-templates select="@id"/>
                  <code:argument name="term">
                    <type:content>
                      <xsl:for-each select="*[contains-token(@class, 'glossentry/glossterm')]">
                        <xsl:call-template name="typ:flagged-content"/>
                      </xsl:for-each>
                    </type:content>
                  </code:argument>
                  <xsl:call-template name="typ:index-markers">
                    <xsl:with-param name="content"
                                    select="*[contains-token(@class, 'topic/title') or contains-token(@class, 'topic/prolog')]"/>
                  </xsl:call-template>
                  <xsl:for-each select="*[contains-token(@class, 'glossentry/glossdef')]">
                    <xsl:call-template name="typ:flagged-content"/>
                  </xsl:for-each>
                </model:terms.item>
              </xsl:variable>
              <xsl:sequence select="if (@typ:flag) then typ:add-flag($item, .) else $item"/>
            </xsl:for-each>
          </model:terms>
        </xsl:when>
        <xsl:otherwise>
          <xsl:apply-templates select="current-group()"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each-group>
  </xsl:template>

  <xsl:template match="ot-placeholder:glossarylist">
    <model:heading>
      <code:argument name="level">
        <type:int>{typ:topic-level(.) + 1}</type:int>
      </code:argument>
      <xsl:text>{typ:variable(., 'Glossary')}</xsl:text>
    </model:heading>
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
    <model:heading>
      <xsl:apply-templates select="../@id"/>
      <code:argument name="level">
        <type:int>{typ:topic-level(.)}</type:int>
      </code:argument>
      <xsl:apply-templates select="typ:chapter(..)" mode="chapter-label"/>
      <xsl:sequence select="fold-right(typ:flagged-topics(..), $content, function($flagged, $result) {
                              typ:wrap-flag($result, $flagged, false(), false())
                            })"/>
    </model:heading>
  </xsl:template>

  <xsl:key name="typ:chapter"
           match="opentopic:map//*[contains-token(@class, 'bookmap/chapter') or contains-token(@class, 'bookmap/appendix') or
                                   contains-token(@class, 'bookmap/part')]"
           use="@id"/>

  <!-- Get the reference in the bookmap that makes a topic a chapter, an appendix, or a part -->
  <xsl:function name="typ:chapter" as="element()?">
    <xsl:param name="topic" as="element()"/>
    <xsl:sequence select="$topic/@id/key('typ:chapter', ., root($topic))[1]"/>
  </xsl:function>

  <xsl:function name="typ:chapter-kind" as="xs:string">
    <xsl:param name="chapter" as="element()"/>
    <xsl:sequence select="('chapter', 'appendix', 'part')[contains-token($chapter/@class, 'bookmap/' || .)][1]"/>
  </xsl:function>

  <!-- Test if a topic is the first part or chapter of a bookmap -->
  <xsl:function name="typ:starts-main-matter" as="xs:boolean">
    <xsl:param name="topic" as="element()"/>
    <xsl:sequence select="typ:chapter($topic) ! typ:chapter-kind(.) = ('part', 'chapter') and
                          root($topic)/descendant::*[contains-token(@class, 'topic/topic')]
                                                    [typ:chapter(.) ! typ:chapter-kind(.) = ('part', 'chapter')][1] is $topic"/>
  </xsl:function>

  <!-- Write the label of a chapter, an appendix, or a part, for example "Chapter 1" -->
  <xsl:mode name="chapter-label"/>

  <xsl:template match="*[contains-token(@class, 'bookmap/chapter')]" mode="chapter-label">
    <xsl:call-template name="typ:chapter-label">
      <xsl:with-param name="type" select="'Chapter'"/>
      <xsl:with-param name="number">
        <xsl:number level="any" count="*[contains-token(@class, 'bookmap/chapter')]" format="1"/>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'bookmap/appendix')]" mode="chapter-label">
    <xsl:call-template name="typ:chapter-label">
      <xsl:with-param name="type" select="'Appendix'"/>
      <xsl:with-param name="number">
        <xsl:number level="any" count="*[contains-token(@class, 'bookmap/appendix')]" format="A"/>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'bookmap/part')]" mode="chapter-label">
    <xsl:call-template name="typ:chapter-label">
      <xsl:with-param name="type" select="'Part'"/>
      <xsl:with-param name="number">
        <xsl:number level="any" count="*[contains-token(@class, 'bookmap/part')]" format="I"/>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template name="typ:chapter-label">
    <xsl:param name="type" as="xs:string"/>
    <xsl:param name="number" as="xs:string"/>
    <xsl:variable name="label-number" as="element()">
      <number>{$number}</number>
    </xsl:variable>
    <code:argument name="supplement">
      <tpl:chapter-label>
        <code:argument>
          <type:str>{typ:chapter-kind(.)}</type:str>
        </code:argument>
        <code:argument>
          <type:str>{$number}</type:str>
        </code:argument>
        <code:argument>
          <type:content>{typ:variable(., $type || ' with number', $label-number)}</type:content>
        </code:argument>
        <code:argument name="prefix">
          <type:str>{typ:variable(., 'Table of Contents ' || $type, $label-number)}</type:str>
        </code:argument>
      </tpl:chapter-label>
    </code:argument>
  </xsl:template>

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
                             ! typ:variable($element, 'troubleshooting_' || .))[1]"/>
  </xsl:function>

  <xsl:template match="*[contains-token(@class, 'troubleshooting/responsibleParty')]" priority="20">
    <model:par>
      <xsl:apply-templates select="@id"/>
      <model:strong>
        <xsl:value-of select="typ:variable(., 'troubleshooting_responsibleParty')"/>
      </model:strong>
      <xsl:text> </xsl:text>
      <xsl:apply-templates/>
    </model:par>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'task/steps') or contains-token(@class, 'task/steps-unordered')]
                        [exists(typ:task-label(.))][not(parent::*[contains-token(@class, 'task/step')])]"
                priority="90">
    <tpl:section-title>
      <code:argument>
        <type:str>section</type:str>
      </code:argument>
      <code:argument name="level">
        <type:int>{typ:topic-level(.) + 1}</type:int>
      </code:argument>
      <xsl:text>{typ:variable(., typ:task-label(.))}</xsl:text>
    </tpl:section-title>
    <xsl:next-match/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/section') or contains-token(@class, 'topic/example')]">
    <xsl:variable name="generated-title" as="xs:string?"
                  select="(@spectitle, typ:section-label(.))[1]"/>
    <xsl:choose>
      <xsl:when test="*[contains-token(@class, 'topic/title')] or $generated-title">
        <tpl:section-title>
          <xsl:apply-templates select="@id"/>
          <code:argument>
            <type:str>{typ:role(.)}</type:str>
          </code:argument>
          <code:argument name="level">
            <type:int>{typ:topic-level(.) + 1}</type:int>
          </code:argument>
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
        </tpl:section-title>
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
      <model:par>
        <model:strong>
          <xsl:value-of select="typ:variable(., 'Related information')"/>
        </model:strong>
      </model:par>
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
        <model:par>
          <xsl:apply-templates/>
        </model:par>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="typ:links">
    <xsl:param name="links" as="element()*"/>
    <xsl:if test="exists($links)">
      <model:list>
        <xsl:for-each select="$links">
          <model:list.item>
            <model:par>
              <xsl:apply-templates select="."/>
            </model:par>
            <!-- Preprocessing adds the short description of the target -->
            <xsl:if test="not(processing-instruction('ditaot') = 'genshortdesc')">
              <xsl:call-template name="typ:description"/>
            </xsl:if>
          </model:list.item>
        </xsl:for-each>
      </model:list>
    </xsl:if>
  </xsl:template>

  <!-- Write the title of a group of links, syntax, or figure content, which is not a heading -->
  <xsl:template name="typ:group-title">
    <xsl:choose>
      <xsl:when test="*[contains-token(@class, 'topic/title')]">
        <model:par>
          <xsl:apply-templates select="@id"/>
          <model:strong>
            <xsl:for-each select="*[contains-token(@class, 'topic/title')]">
              <xsl:call-template name="typ:flagged-content"/>
            </xsl:for-each>
          </model:strong>
        </model:par>
      </xsl:when>
      <xsl:when test="@id and exists(key('typ:link', @id))">
        <xsl:call-template name="typ:anchor"/>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="typ:description">
    <xsl:for-each select="*[contains-token(@class, 'topic/desc')][normalize-space()]">
      <model:par>
        <xsl:apply-templates/>
      </model:par>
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
    <tpl:note>
      <xsl:apply-templates select="@id"/>
      <code:argument name="type">
        <type:str>draft-comment</type:str>
      </code:argument>
      <code:argument name="label">
        <type:content>{string-join((typ:variable(., 'Draft comment'), @author, @disposition, @status), ', ')}</type:content>
      </code:argument>
      <xsl:apply-templates/>
    </tpl:note>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/required-cleanup')]">
    <model:strong>
      <xsl:value-of select="typ:variable(., 'Required cleanup') || @remap/(' (' || . || ')') || typ:variable(., 'ColonSymbol')"/>
    </model:strong>
    <xsl:text> </xsl:text>
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'svg-d/svg-container')][*[contains-token(@class, 'svg-d/svgref')]]" priority="25">
    <xsl:for-each select="*[contains-token(@class, 'svg-d/svgref')]">
      <tpl:inline-image>
        <code:argument>
          <tpl:dita-image>
            <code:argument>
              <type:str>{@href}</type:str>
            </code:argument>
          </tpl:dita-image>
        </code:argument>
      </tpl:inline-image>
    </xsl:for-each>
  </xsl:template>

  <!-- Block -->

  <xsl:template match="*[contains-token(@class, 'topic/p')]/*[contains-token(@class, 'topic/shortdesc')]" priority="10">
    <xsl:if test="@id and exists(key('typ:link', @id))">
      <xsl:call-template name="typ:anchor"/>
    </xsl:if>
    <xsl:apply-templates/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/figgroup')]">
    <xsl:call-template name="typ:group-title"/>
    <xsl:apply-templates select="node() except *[contains-token(@class, 'topic/title')]"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/p') or contains-token(@class, 'task/cmd')]" name="typ:par">
    <xsl:variable name="content" as="node()*">
      <xsl:apply-templates/>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="exists($content[self::*[not(typ:is-index-marker(.))] or self::text()[normalize-space()]])">
        <model:par>
          <xsl:apply-templates select="@id"/>
          <xsl:sequence select="$content"/>
        </model:par>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$content[typ:is-index-marker(.)]"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/shortdesc')]">
    <xsl:variable name="content" as="element()*">
      <xsl:call-template name="typ:par"/>
    </xsl:variable>
    <xsl:sequence select="if ($content/self::model:par) then typ:block-element('shortdesc', $content) else $content"/>
  </xsl:template>

  <!-- Mark blocks with the name of the DITA element, so that the template can set their style -->
  <xsl:function name="typ:block-element" as="element()">
    <xsl:param name="name" as="xs:string"/>
    <xsl:param name="content" as="node()*"/>
    <tpl:block-element>
      <code:argument>
        <type:str>{$name}</type:str>
      </code:argument>
      <xsl:sequence select="$content"/>
    </tpl:block-element>
  </xsl:function>

  <xsl:template match="*[contains-token(@class, 'topic/lines')]">
    <model:par>
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates/>
    </model:par>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/lines')]//text()">
    <xsl:variable name="siblings" select="ancestor::*[contains-token(@class, 'topic/lines')][1]//text()" as="text()+"/>
    <xsl:variable name="start" as="xs:string"
                  select="if (. is $siblings[1]) then replace(., '^\s*\n', '') else string(.)"/>
    <xsl:variable name="text" as="xs:string"
                  select="if (. is $siblings[last()]) then replace($start, '\s+$', '') else $start"/>
    <xsl:for-each select="tokenize($text, '\n')">
      <xsl:if test="position() ne 1">
        <text:linebreak/>
      </xsl:if>
      <xsl:value-of select="."/>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/fig')]">
    <xsl:call-template name="typ:index-markers">
      <xsl:with-param name="content" select="*[contains-token(@class, 'topic/title')]"/>
    </xsl:call-template>
    <xsl:call-template name="typ:figure">
      <xsl:with-param name="kind" select="'image'"/>
      <xsl:with-param name="body" as="node()*">
        <xsl:apply-templates select="node() except *[contains-token(@class, 'topic/title') or contains-token(@class, 'topic/desc')]"/>
        <xsl:apply-templates select="*[contains-token(@class, 'topic/desc')]"/>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- Write a figure or a table with a caption. A figure without a title has no number. -->
  <xsl:template name="typ:figure">
    <xsl:param name="kind" as="xs:string"/>
    <xsl:param name="body" as="node()*"/>
    <xsl:variable name="title" select="*[contains-token(@class, 'topic/title')]" as="element()*"/>
    <model:figure>
      <xsl:apply-templates select="@id"/>
      <code:argument name="kind">
        <code:variable name="{$kind}"/>
      </code:argument>
      <xsl:choose>
        <xsl:when test="exists($title)">
          <code:argument name="caption">
            <type:content>
              <xsl:for-each select="$title">
                <xsl:call-template name="typ:flagged-content"/>
              </xsl:for-each>
            </type:content>
          </code:argument>
        </xsl:when>
        <xsl:otherwise>
          <code:argument name="numbering">
            <type:none/>
          </code:argument>
          <code:argument name="outlined">
            <type:bool>false</type:bool>
          </code:argument>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:sequence select="$body"/>
    </model:figure>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/fig')]/*[contains-token(@class, 'topic/desc')]" priority="30">
    <model:par>
      <xsl:apply-templates/>
    </model:par>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/pre')]">
    <xsl:call-template name="typ:index-markers">
      <xsl:with-param name="content" select="."/>
    </xsl:call-template>
    <xsl:variable name="language" select="tokenize(@outputclass)[starts-with(., 'language-')][1]" as="xs:string?"/>
    <xsl:variable name="text" as="xs:string">
      <xsl:value-of>
        <xsl:apply-templates mode="text-only"/>
      </xsl:value-of>
    </xsl:variable>
    <tpl:code-block>
      <xsl:apply-templates select="@id"/>
      <code:argument>
        <type:str>{typ:role(.)}</type:str>
      </code:argument>
      <code:argument>
        <type:str>{$text => replace('^\s*\n', '') => replace('\s+$', '')}</type:str>
      </code:argument>
      <xsl:if test="tokenize(@outputclass) = 'show-line-numbers'">
        <code:argument name="line-numbers">
          <type:bool>true</type:bool>
        </code:argument>
      </xsl:if>
      <xsl:if test="exists($language)">
        <code:argument name="lang">
          <type:str>{substring-after($language, 'language-')}</type:str>
        </code:argument>
      </xsl:if>
    </tpl:code-block>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/note')]">
    <tpl:note>
      <xsl:call-template name="typ:note-arguments"/>
      <xsl:apply-templates/>
    </tpl:note>
  </xsl:template>

  <!-- Write the label, and the arguments for the type and the title of a note -->
  <xsl:template name="typ:note-arguments">
    <xsl:variable name="type" select="(@type, 'note')[1]" as="xs:string"/>
    <xsl:apply-templates select="@id"/>
    <code:argument name="type">
      <type:str>{$type}</type:str>
    </code:argument>
    <code:argument name="label">
      <type:content>
        <xsl:choose>
          <xsl:when test="$type = 'other' and @othertype">{@othertype}</xsl:when>
          <xsl:when test="$type = 'other'">{typ:variable(., 'Note')}</xsl:when>
          <xsl:otherwise>{typ:variable(., upper-case(substring($type, 1, 1)) || substring($type, 2))}</xsl:otherwise>
        </xsl:choose>
      </type:content>
    </code:argument>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/lq')]">
    <model:quote>
      <xsl:apply-templates select="@id"/>
      <code:argument name="block">
        <type:bool>true</type:bool>
      </code:argument>
      <xsl:variable name="title" select="@reftitle" as="attribute()?"/>
      <xsl:variable name="source" as="element()?"
                    select="(self::*[@href], descendant::*[contains-token(@class, 'topic/longquoteref')][@href])
                              [typ:has-link-target(.)][1]"/>
      <xsl:if test="exists(($title, $source))">
        <code:argument name="attribution">
          <type:content>
            <xsl:choose>
              <xsl:when test="exists($source)">
                <model:link>
                  <xsl:for-each select="$source">
                    <xsl:call-template name="typ:link-target"/>
                  </xsl:for-each>
                  <xsl:value-of select="$title"/>
                </model:link>
              </xsl:when>
              <xsl:otherwise>{$title}</xsl:otherwise>
            </xsl:choose>
          </type:content>
        </code:argument>
      </xsl:if>
      <xsl:apply-templates/>
    </model:quote>
  </xsl:template>

  <!-- List -->

  <!-- Lists without content, such as the safety conditions of a task that has none -->
  <xsl:template match="*[contains-token(@class, 'topic/ul') or contains-token(@class, 'topic/ol')]
                        [not(normalize-space()) and empty(descendant::*[@href or @value or @state])]"
                priority="95"/>

  <xsl:template match="*[contains-token(@class, 'topic/ul')]">
    <model:list>
      <xsl:apply-templates select="*"/>
    </model:list>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/sl')]">
    <model:list>
      <code:argument name="marker">
        <type:none/>
      </code:argument>
      <code:argument name="body-indent">
        <type:length>0pt</type:length>
      </code:argument>
      <xsl:apply-templates select="*"/>
    </model:list>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/ol')]">
    <model:enum>
      <xsl:apply-templates select="*"/>
    </model:enum>
  </xsl:template>

  <!-- A single step has no number -->
  <xsl:template match="*[contains-token(@class, 'task/steps')][count(*) eq 1]
                        [not(parent::*[contains-token(@class, 'task/step')])]"
                priority="15">
    <xsl:for-each select="*">
      <xsl:if test="@id and exists(key('typ:link', @id))">
        <xsl:call-template name="typ:anchor"/>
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
          <model:enum>
            <xsl:apply-templates select="current-group()"/>
          </model:enum>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each-group>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/li') or contains-token(@class, 'topic/sli')]">
    <model:list.item>
      <xsl:apply-templates select="@id"/>
      <xsl:apply-templates/>
    </model:list.item>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/ol')]/*[contains-token(@class, 'topic/li')]" priority="1">
    <model:enum.item>
      <xsl:apply-templates select="@id"/>
      <xsl:if test="preceding-sibling::*[1][contains-token(@class, 'task/stepsection')]">
        <xsl:call-template name="typ:step-number"/>
      </xsl:if>
      <xsl:apply-templates/>
    </model:enum.item>
  </xsl:template>

  <!-- Continue the numbers of steps after a section title. The first step needs no number. -->
  <xsl:template name="typ:step-number">
    <xsl:variable name="steps" select="preceding-sibling::*[not(contains-token(@class, 'task/stepsection'))]" as="element()*"/>
    <xsl:if test="exists($steps)">
      <code:argument>
        <type:int>{count($steps) + 1}</type:int>
      </code:argument>
    </xsl:if>
  </xsl:template>

  <xsl:template match="*[tokenize(@class) = ('task/step', 'task/substep')][@importance = ('optional', 'required')]/*[contains-token(@class, 'task/cmd')]"
                priority="10">
    <model:par>
      <xsl:apply-templates select="@id"/>
      <model:strong>
        <xsl:value-of select="typ:variable(., if (../@importance = 'optional') then 'Optional' else 'Required')"/>
        <xsl:text>:</xsl:text>
      </model:strong>
      <xsl:text> </xsl:text>
      <xsl:apply-templates/>
    </model:par>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/dl')]">
    <xsl:variable name="terms" as="element()">
      <model:terms>
        <xsl:apply-templates select="*"/>
      </model:terms>
    </xsl:variable>
    <xsl:sequence select="typ:block-element(typ:role(.), $terms)"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/dlentry') or contains-token(@class, 'topic/dlhead')]">
    <model:terms.item>
      <xsl:apply-templates select="@id"/>
      <code:argument name="term">
        <type:content>
          <xsl:for-each select="*[contains-token(@class, 'topic/dt') or contains-token(@class, 'topic/dthd')]">
            <xsl:if test="position() ne 1">
              <xsl:text>, </xsl:text>
            </xsl:if>
            <xsl:if test="@id and exists(key('typ:link', @id))">
              <xsl:call-template name="typ:anchor"/>
            </xsl:if>
            <xsl:call-template name="typ:flagged-content"/>
          </xsl:for-each>
        </type:content>
      </code:argument>
      <xsl:for-each select="*[contains-token(@class, 'topic/dd')]">
        <xsl:if test="@id and exists(key('typ:link', @id))">
          <xsl:call-template name="typ:anchor"/>
        </xsl:if>
        <xsl:call-template name="typ:flagged-content"/>
      </xsl:for-each>
      <xsl:for-each select="*[contains-token(@class, 'topic/ddhd')]">
        <model:par>
          <model:strong>
            <xsl:apply-templates/>
          </model:strong>
        </model:par>
      </xsl:for-each>
    </model:terms.item>
  </xsl:template>

  <!-- Image -->

  <xsl:variable name="image-formats" select="'png', 'jpg', 'jpeg', 'gif', 'svg', 'webp', 'pdf'" as="xs:string*"/>

  <xsl:template match="*[contains-token(@class, 'topic/image')]">
    <!-- Whether the image is a block, and its alignment, which elements that contain the image can change -->
    <xsl:param name="image-is-block" as="xs:boolean" tunnel="yes"
               select="@placement = 'break' or
                       (exists(parent::*[contains-token(@class, 'topic/p')]/parent::*[contains-token(@class, 'topic/fig')]) and
                        empty(../node() except (., ../text()[not(normalize-space())])))"/>
    <xsl:param name="image-align" as="xs:string?" tunnel="yes" select="@align[. = ('left', 'center', 'right')]"/>
    <xsl:variable name="alt" as="xs:string"
                  select="normalize-space((*[contains-token(@class, 'topic/alt')], @alt)[1])"/>
    <xsl:variable name="supported" as="xs:boolean"
                  select="not(@scope = 'external') and lower-case(tokenize(@href, '\.')[last()]) = $image-formats"/>
    <xsl:choose>
      <xsl:when test="$supported">
        <xsl:variable name="image" as="element()">
          <xsl:call-template name="typ:scaled-image">
            <xsl:with-param name="alt" select="$alt"/>
          </xsl:call-template>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="not($image-is-block)">
            <tpl:inline-image>
              <xsl:apply-templates select="@id"/>
              <xsl:if test="$image/self::layout:scale or $image/code:argument/@name = ('width', 'height')">
                <code:argument name="sized">
                  <type:bool>true</type:bool>
                </code:argument>
              </xsl:if>
              <code:argument>
                <xsl:sequence select="$image"/>
              </code:argument>
            </tpl:inline-image>
          </xsl:when>
          <xsl:when test="exists($image-align)">
            <layout:align>
              <xsl:apply-templates select="@id"/>
              <code:argument>
                <code:variable name="{$image-align}"/>
              </code:argument>
              <code:argument>
                <xsl:sequence select="$image"/>
              </code:argument>
            </layout:align>
          </xsl:when>
          <xsl:otherwise>
            <xsl:variable name="label" as="attribute()?">
              <xsl:apply-templates select="@id"/>
            </xsl:variable>
            <xsl:for-each select="$image">
              <xsl:copy>
                <xsl:sequence select="$label, node()"/>
              </xsl:copy>
            </xsl:for-each>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="typ:warn">
          <xsl:with-param name="message"
                          select="'Typst cannot read the image ''' || @href || ''', writing alternative text.'"/>
        </xsl:call-template>
        <xsl:choose>
          <xsl:when test="$image-is-block">
            <model:par>
              <xsl:value-of select="$alt"/>
            </model:par>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="$alt"/>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Write an image in its size. The scale applies only to an image that has no width or height. -->
  <xsl:template name="typ:scaled-image">
    <xsl:param name="alt" as="xs:string"/>
    <xsl:variable name="image" as="element()">
      <tpl:dita-image>
        <code:argument>
          <type:str>{@href}</type:str>
        </code:argument>
        <xsl:for-each select="@width, @height">
          <xsl:variable name="length" select="typ:length(.)" as="element(type:length)?"/>
          <xsl:if test="exists($length)">
            <code:argument name="{name()}">
              <xsl:sequence select="$length"/>
            </code:argument>
          </xsl:if>
        </xsl:for-each>
        <xsl:if test="exists(@width ! typ:length(.)) and exists(@height ! typ:length(.))">
          <code:argument name="fit">
            <type:str>stretch</type:str>
          </code:argument>
        </xsl:if>
        <xsl:if test="$alt">
          <code:argument name="alt">
            <type:str>{$alt}</type:str>
          </code:argument>
        </xsl:if>
      </tpl:dita-image>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="@scale castable as xs:double and empty((@width, @height))">
        <layout:scale>
          <code:argument>
            <type:ratio>{@scale}%</type:ratio>
          </code:argument>
          <code:argument name="reflow">
            <type:bool>true</type:bool>
          </code:argument>
          <code:argument>
            <xsl:sequence select="$image"/>
          </code:argument>
        </layout:scale>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$image"/>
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
        <model:link>
          <code:argument>
            <type:str>{@data}</type:str>
          </code:argument>
          <xsl:sequence select="$description"/>
        </model:link>
      </xsl:when>
      <xsl:when test="normalize-space(ast:text($description))">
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
  <xsl:function name="typ:length" as="element(type:length)?">
    <xsl:param name="length" as="xs:string"/>
    <xsl:analyze-string select="normalize-space($length)" regex="^(\d*\.?\d+)\s*(px|in|cm|mm|pt|pc|em)?$">
      <xsl:matching-substring>
        <xsl:variable name="number" select="xs:decimal(regex-group(1))" as="xs:decimal"/>
        <type:length>
          <xsl:value-of select="if (regex-group(2) = ('', 'px')) then ($number * 0.75) || 'pt'
                                else if (regex-group(2) = 'pc') then ($number * 12) || 'pt'
                                else $number || regex-group(2)"/>
        </type:length>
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

  <!-- Mark inline content with the name of the DITA element, so that the template can set its style -->
  <xsl:template name="typ:inline-element">
    <xsl:param name="name" select="typ:role(.)" as="xs:string"/>
    <xsl:param name="content" as="node()*">
      <xsl:apply-templates/>
    </xsl:param>
    <tpl:inline-element>
      <code:argument>
        <type:str>{$name}</type:str>
      </code:argument>
      <xsl:sequence select="$content"/>
    </tpl:inline-element>
  </xsl:template>

  <!-- Add the target of a link, for an element that has a target in the output -->
  <xsl:template name="typ:link-target">
    <code:argument>
      <xsl:choose>
        <xsl:when test="starts-with(@href, '#')">
          <type:label>{typ:target-id(@href)}</type:label>
        </xsl:when>
        <xsl:otherwise>
          <type:str>{@href}</type:str>
        </xsl:otherwise>
      </xsl:choose>
    </code:argument>
  </xsl:template>

  <!-- Link that a key adds to an element other than a cross-reference -->
  <xsl:template match="*[@href]
                        [contains-token(@class, 'topic/term') or contains-token(@class, 'topic/keyword') or
                         contains-token(@class, 'topic/ph') or contains-token(@class, 'topic/cite')]
                        [typ:has-link-target(.)]
                        [empty(ancestor::*[contains-token(@class, 'topic/title') or contains-token(@class, 'topic/xref') or
                                           contains-token(@class, 'topic/link')])]"
                priority="60">
    <model:link>
      <xsl:call-template name="typ:link-target"/>
      <xsl:next-match/>
    </model:link>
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
                  select="processing-instruction('ditaot') = 'gentext' or not(normalize-space(ast:text($content)))"/>
    <xsl:choose>
      <xsl:when test="starts-with(@href, '#')">
        <xsl:element name="{if ($generated and @type = ('fig', 'table', 'equation-figure')) then 'model:ref' else 'model:link'}">
          <xsl:call-template name="typ:link-target"/>
          <xsl:sequence select="$content"/>
        </xsl:element>
        <xsl:if test="($generated or contains-token(@class, 'topic/link')) and
                      empty(ancestor::*[contains-token(@class, 'topic/title')])">
          <tpl:page-reference>
            <xsl:call-template name="typ:link-target"/>
          </tpl:page-reference>
        </xsl:if>
      </xsl:when>
      <xsl:when test="@href and (@scope = 'external' or matches(@href, '^\w[\w+.\-]*:'))">
        <model:link>
          <xsl:call-template name="typ:link-target"/>
          <xsl:if test="not(normalize-space(ast:text($content)) = @href)">
            <xsl:sequence select="$content"/>
          </xsl:if>
        </model:link>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="$content"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'topic/fn')]" name="typ:footnote">
    <model:footnote>
      <xsl:if test="@callout">
        <code:argument name="numbering">
          <code:function>
            <code:parameter name="_"/>
            <type:content>{@callout}</type:content>
          </code:function>
        </code:argument>
      </xsl:if>
      <xsl:apply-templates/>
    </model:footnote>
    <!-- A footnote with a callout doesn't use a number -->
    <xsl:if test="@callout">
      <xsl:call-template name="typ:restore-counter">
        <xsl:with-param name="element" as="element()">
          <code:variable name="footnote"/>
        </xsl:with-param>
      </xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- Subtract the number of the previous element from its counter -->
  <xsl:template name="typ:restore-counter">
    <xsl:param name="element" as="element()"/>
    <code:method name="update">
      <introspection:counter>
        <code:argument>
          <xsl:sequence select="$element"/>
        </code:argument>
      </introspection:counter>
      <code:argument>
        <code:function>
          <code:parameter name="n"/>
          <op:subtract>
            <code:variable name="n"/>
            <type:int>1</type:int>
          </op:subtract>
        </code:function>
      </code:argument>
    </code:method>
  </xsl:template>

  <!-- Footnote that is shown only where a cross-reference uses it -->
  <xsl:template match="*[contains-token(@class, 'topic/fn')][@id]" priority="10"/>

  <xsl:template match="*[contains-token(@class, 'topic/xref')]
                        [@type = 'fn' or tokenize(@class) = ('pr-d/synnoteref', 'syntaxdiagram-d/synnoteref')]"
                priority="50">
    <xsl:variable name="fn" as="element()?"
                  select="key('typ:element', typ:target-id(@href))[contains-token(@class, 'topic/fn')][1]"/>
    <xsl:for-each select="$fn">
      <xsl:call-template name="typ:footnote"/>
    </xsl:for-each>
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
    <model:quote>
      <xsl:apply-templates/>
    </model:quote>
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
    <xsl:variable name="text" as="xs:string">
      <xsl:value-of>
        <xsl:apply-templates mode="text-only"/>
      </xsl:value-of>
    </xsl:variable>
    <xsl:call-template name="typ:inline-element">
      <xsl:with-param name="content" as="element()">
        <text:raw>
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
        </text:raw>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hi-d/b')]">
    <model:strong>
      <xsl:apply-templates/>
    </model:strong>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'ui-d/uicontrol') or contains-token(@class, 'ui-d/wintitle') or
                         contains-token(@class, 'topic/term') or
                         contains-token(@class, 'topic/cite') or
                         contains-token(@class, 'sw-d/varname') or
                         contains-token(@class, 'hi-d/u') or contains-token(@class, 'ui-d/shortcut') or
                         contains-token(@class, 'hi-d/line-through') or
                         contains-token(@class, 'hi-d/overline')]">
    <xsl:call-template name="typ:inline-element"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'ui-d/menucascade')]">
    <xsl:for-each select="*">
      <xsl:if test="position() ne 1">
        <tpl:menu-separator/>
      </xsl:if>
      <xsl:apply-templates select="."/>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hi-d/i')]">
    <model:emph>
      <xsl:apply-templates/>
    </model:emph>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hi-d/sub')]">
    <text:sub>
      <xsl:apply-templates/>
    </text:sub>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'hi-d/sup')]">
    <text:super>
      <xsl:apply-templates/>
    </text:super>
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
