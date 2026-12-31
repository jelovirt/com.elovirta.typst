<?xml version="1.0" encoding="UTF-8" ?>
<xsl:stylesheet version="3.0"
                xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:ot-placeholder="http://suite-sol.com/namespaces/ot-placeholder"
                xmlns:dita-ot="http://dita-ot.sourceforge.net/ns/201007/dita-ot"
                xmlns:svg="http://www.w3.org/2000/svg"
                xmlns:typ="com.elovirta.typst"
                xmlns:x="org.elovirta.typst"
                exclude-result-prefixes="xs dita-ot svg typ x">

  <xsl:import href="plugin:org.dita.base:xsl/common/dita-utilities.xsl"/>
  <xsl:import href="plugin:org.dita.base:xsl/common/output-message.xsl"/>
  <xsl:import href="utils.xsl"/>

  <xsl:variable name="separator" select="'_Connect_42_'"/>

  <xsl:variable name="originalMap" as="element()"
                select="/dita-merge/*[contains-token(@class, 'map/map')][1]"/>

  <!-- TopicMergeModule sets no parameters and no base URI, but the map in the temporary directory has its location -->
  <xsl:variable name="temp-directory" select="/dita-merge/processing-instruction('workdir-uri')[1]"/>

  <xsl:output indent="no"/>

  <xsl:key name="topic" match="dita-merge/*[contains-token(@class, 'topic/topic')]|dita-merge/dita/*" use="concat('#', @id)"/>
  <xsl:key name="topicref" match="//*[contains-token(@class, 'map/topicref')]" use="generate-id()"/>

  <xsl:template match="/">
    <xsl:choose>
      <xsl:when test="/dita-merge/dita">
        <xsl:variable name="updatedMap" as="document-node()">
          <xsl:document>
            <xsl:apply-templates select="/dita-merge" mode="resolve-root-dita">
              <xsl:with-param name="ditaDocs" as="element()">
                <root>
                  <xsl:sequence select="/dita-merge/dita"/>
                </root>
              </xsl:with-param>
            </xsl:apply-templates>
          </xsl:document>
        </xsl:variable>
        <xsl:apply-templates select="$updatedMap/*"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="/*"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="dita-merge">
    <!-- A topic that the map uses twice is copied twice, but each file can be written only once -->
    <xsl:apply-templates select=".//*[contains-token(@class, 'topic/foreign')]/svg:svg" mode="extract-svg"/>
    <xsl:variable name="map" select="(*[contains-token(@class, 'map/map')])[1]" as="element()?"/>
    <xsl:for-each select="$map">
      <xsl:copy>
        <xsl:copy-of select="@*"/>
        <xsl:apply-templates select="." mode="build-tree"/>
      </xsl:copy>
    </xsl:for-each>
  </xsl:template>

  <!-- The index plug-in would add the text to the index term, except for the elements that it supports -->
  <xsl:template match="*[contains-token(@class, 'topic/index-base')]
                        [not(tokenize(@class) = ('indexing-d/index-see', 'indexing-d/index-see-also', 'indexing-d/index-sort-as'))]"/>

  <!-- Embedded SVG -->

  <xsl:function name="typ:svg-name" as="xs:string">
    <xsl:param name="svg" as="element(svg:svg)"/>
    <xsl:sequence select="generate-id($svg) || '.svg'"/>
  </xsl:function>

  <xsl:template match="*[contains-token(@class, 'topic/foreign')][svg:svg]">
    <xsl:param name="newid"/>
    <xsl:variable name="container" select="." as="element()"/>
    <xsl:variable name="block" select="x:block-content(..) and empty(../text()[normalize-space()])" as="xs:boolean"/>
    <xsl:for-each select="svg:svg">
      <image class="- topic/image " href="{typ:svg-name(.)}" placement="{if ($block) then 'break' else 'inline'}">
        <xsl:copy-of select="$container/(@xtrf, @xtrc)"/>
        <xsl:if test="position() eq 1">
          <xsl:apply-templates select="$container/@id">
            <xsl:with-param name="newid" select="$newid"/>
          </xsl:apply-templates>
        </xsl:if>
      </image>
    </xsl:for-each>
    <xsl:variable name="other" as="node()*"
                  select="node() except (svg:svg | comment() | text()[not(normalize-space())] |
                                         *[contains-token(@class, 'topic/data') or contains-token(@class, 'topic/data-about')])"/>
    <xsl:if test="exists($other)">
      <xsl:copy>
        <xsl:apply-templates select="@* except @id | $other">
          <xsl:with-param name="newid" select="$newid"/>
        </xsl:apply-templates>
      </xsl:copy>
    </xsl:if>
  </xsl:template>

  <xsl:mode name="extract-svg"/>

  <xsl:template match="svg:svg" mode="extract-svg">
    <!-- build.xml sets typst.root.dir to the typst directory, and the compiler can't read files outside it -->
    <xsl:result-document href="{resolve-uri('typst/' || typ:svg-name(.), $temp-directory)}" method="xml" indent="no">
      <xsl:apply-templates select="." mode="standalone-svg"/>
    </xsl:result-document>
  </xsl:template>

  <xsl:mode name="standalone-svg" on-no-match="shallow-copy"/>

  <xsl:template match="*" mode="standalone-svg">
    <xsl:copy copy-namespaces="no">
      <xsl:apply-templates select="@* | node()" mode="#current"/>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="@xtrf | @xtrc" mode="standalone-svg"/>

  <!-- TopicMergeModule changes a reference such as href="#id" into a reference to the topic file -->
  <xsl:template match="@href[contains(., '#')][not(contains(., ':'))]" mode="standalone-svg">
    <xsl:variable name="fragment" select="substring-after(., '#')" as="xs:string"/>
    <xsl:attribute name="href" select="if (ancestor::svg:svg//@id = $fragment) then '#' || $fragment else ."/>
  </xsl:template>

  <xsl:mode name="resolve-root-dita"/>

  <xsl:template match="*[contains-token(@class, 'map/topicref')][@first_topic_id]" mode="resolve-root-dita">
    <xsl:param name="ditaDocs" as="element()+"/>
    <xsl:variable name="topicId" select="substring-after(@first_topic_id, '#')"/>
    <xsl:choose>
      <xsl:when test="$ditaDocs/*[@id=$topicId]">
        <xsl:variable name="topicref" select="." as="element()"/>
        <xsl:for-each select="$ditaDocs/*[@id=$topicId]/*[contains-token(@class, 'topic/topic')]">
          <xsl:variable name="updateTopicTarget" select="concat('#',@id)" as="xs:string"/>
          <xsl:variable name="lastTopic" select="position() eq last()" as="xs:boolean"/>
          <xsl:for-each select="$topicref">
            <xsl:copy>
              <xsl:copy-of select="@* except (@href, @first_topic_id)"/>
              <xsl:attribute name="first_topic_id" select="$updateTopicTarget"/>
              <xsl:attribute name="href" select="$updateTopicTarget"/>
              <xsl:choose>
                <xsl:when test="$lastTopic">
                  <xsl:apply-templates select="* | comment() | processing-instruction()" mode="#current">
                    <xsl:with-param name="ditaDocs" select="$ditaDocs" as="element()+"/>
                  </xsl:apply-templates>
                </xsl:when>
                <xsl:otherwise>
                  <xsl:sequence select="*[contains-token(@class, 'map/topicmeta')]"/>
                </xsl:otherwise>
              </xsl:choose>
            </xsl:copy>
          </xsl:for-each>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:copy>
          <xsl:apply-templates select="@*|node()" mode="#current">
            <xsl:with-param name="ditaDocs" select="$ditaDocs" as="element()+"/>
          </xsl:apply-templates>
        </xsl:copy>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="@href[starts-with(., '#')]" mode="resolve-root-dita">
    <xsl:param name="ditaDocs" as="element()+"/>
    <xsl:variable name="topicId" select="substring-after(., '#')"/>
    <xsl:choose>
      <xsl:when test="$ditaDocs/*[@id=$topicId]">
        <xsl:attribute name="href" select="concat('#',$ditaDocs/*[@id=$topicId]/*[1]/@id)"/>
      </xsl:when>
      <xsl:otherwise>
        <xsl:sequence select="."/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="dita/*[contains-token(@class, 'topic/topic')]" mode="resolve-root-dita">
    <xsl:param name="ditaDocs" as="element()+"/>
    <xsl:copy>
      <xsl:apply-templates select="parent::dita/@*,@*|node()" mode="#current">
        <xsl:with-param name="ditaDocs" select="$ditaDocs" as="element()+"/>
      </xsl:apply-templates>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="@*|node()" mode="resolve-root-dita">
    <xsl:param name="ditaDocs" as="element()+"/>
    <xsl:copy>
      <xsl:apply-templates select="@*|node()" mode="#current">
        <xsl:with-param name="ditaDocs" select="$ditaDocs" as="element()+"/>
      </xsl:apply-templates>
    </xsl:copy>
  </xsl:template>

  <xsl:mode name="build-tree"/>

  <xsl:template match="dita-merge/*[contains-token(@class, 'map/map')]" mode="build-tree">
    <opentopic:map xmlns:opentopic="http://www.idiominc.com/opentopic">
      <xsl:apply-templates/>
    </opentopic:map>
    <xsl:apply-templates mode="#current"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'map/topicref')]" mode="build-tree">
    <xsl:choose>
      <xsl:when test="not(normalize-space(@first_topic_id) = '')">
        <xsl:apply-templates select="key('topic',@first_topic_id)">
          <xsl:with-param name="parentId" select="generate-id()"/>
        </xsl:apply-templates>
        <xsl:if test="@first_topic_id != @href">
          <xsl:apply-templates select="key('topic',@href)">
            <xsl:with-param name="parentId" select="generate-id()"/>
          </xsl:apply-templates>
        </xsl:if>
      </xsl:when>
      <xsl:when test="not(normalize-space(@href) = '')">
        <xsl:apply-templates select="key('topic',@href)">
          <xsl:with-param name="parentId" select="generate-id()"/>
        </xsl:apply-templates>
      </xsl:when>
      <xsl:when test="contains-token(@class, 'bookmap/part') or
                      normalize-space(@navtitle) != '' or
                      *[contains-token(@class, 'map/topicmeta')]/*[contains-token(@class, 'topic/navtitle')]">
        <xsl:variable name="isNotTopicRef" as="xs:boolean">
          <xsl:call-template name="isNotTopicRef"/>
        </xsl:variable>
        <xsl:if test="not($isNotTopicRef)">
          <topic id="{generate-id()}" class="+ topic/topic pdf2-d/placeholder ">
            <title class="- topic/title ">
              <xsl:choose>
                <xsl:when test="*[contains-token(@class, 'map/topicmeta')]/*[contains-token(@class, 'topic/navtitle')]">
                  <xsl:copy-of
                    select="*[contains-token(@class, 'map/topicmeta')]/*[contains-token(@class, 'topic/navtitle')]/node()"/>
                </xsl:when>
                <xsl:when test="@navtitle">
                  <xsl:value-of select="@navtitle"/>
                </xsl:when>
              </xsl:choose>
            </title>
            <!--body class=" topic/body "/-->
            <xsl:apply-templates mode="#current"/>
          </topic>
        </xsl:if>
      </xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates mode="#current"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="*[@print = 'no']" priority="5" mode="build-tree"/>

  <xsl:template match="*[contains-token(@class, 'bookmap/backmatter')] |
                       *[contains-token(@class, 'bookmap/booklists')] |
                       *[contains-token(@class, 'bookmap/frontmatter')]" priority="2" mode="build-tree">
    <xsl:apply-templates mode="#current"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'bookmap/toc')][not(@href)]" priority="2" mode="build-tree">
    <ot-placeholder:toc id="{generate-id()}">
      <xsl:apply-templates mode="#current"/>
    </ot-placeholder:toc>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'bookmap/indexlist')][not(@href)]" priority="2" mode="build-tree">
    <ot-placeholder:indexlist id="{generate-id()}">
      <xsl:apply-templates mode="#current"/>
    </ot-placeholder:indexlist>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'bookmap/glossarylist')][not(@href)]" priority="2" mode="build-tree">
    <ot-placeholder:glossarylist id="{generate-id()}">
      <xsl:apply-templates mode="#current"/>
    </ot-placeholder:glossarylist>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'bookmap/tablelist')][not(@href)]" priority="2" mode="build-tree">
    <ot-placeholder:tablelist id="{generate-id()}">
      <xsl:apply-templates mode="#current"/>
    </ot-placeholder:tablelist>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'bookmap/figurelist')][not(@href)]" priority="2" mode="build-tree">
    <ot-placeholder:figurelist id="{generate-id()}">
      <xsl:apply-templates mode="#current"/>
    </ot-placeholder:figurelist>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'map/topicref') and @print='no']" priority="6"/>
  <xsl:template match="*[contains-token(@class, 'topic/topic')]">
    <xsl:param name="parentId"/>
    <xsl:variable name="idcount">
      <!--for-each is used to change context.  There's only one entry with a key of $parentId-->
      <xsl:for-each select="key('topicref',$parentId)">
        <xsl:value-of
          select="count(preceding::*[@href = current()/@href][empty(ancestor::*[contains-token(@class, 'map/reltable')])]) + count(ancestor::*[@href = current()/@href])"/>
      </xsl:for-each>
    </xsl:variable>
    <xsl:copy>
      <xsl:apply-templates select="@* except @id"/>
      <xsl:variable name="new_id">
        <xsl:choose>
          <xsl:when test="number($idcount) &gt; 0">
            <xsl:value-of select="concat(@id, '_ssol',$idcount)"/>
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="@id"/>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:attribute name="id" select="$new_id"/>
      <xsl:apply-templates>
        <xsl:with-param name="newid" select="$new_id"/>
      </xsl:apply-templates>
      <xsl:apply-templates select="key('topicref',$parentId)/*" mode="build-tree"/>
    </xsl:copy>
  </xsl:template>

  <!-- Linkless topicref or topichead -->
  <xsl:template match="*[contains-token(@class, 'map/topicref')][empty(@href)]" priority="5">
    <xsl:param name="newid"/>
    <xsl:copy>
      <xsl:attribute name="id" select="generate-id()"/>
      <xsl:apply-templates select="@*">
        <xsl:with-param name="newid" select="$newid"/>
      </xsl:apply-templates>
      <xsl:apply-templates select="*|text()|processing-instruction()">
        <xsl:with-param name="newid" select="$newid"/>
      </xsl:apply-templates>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'map/topicref')]/@id" priority="5"/>

  <xsl:template match="@href">
    <xsl:param name="newid"/>

    <xsl:variable name="topic-id" select="dita-ot:get-topic-id(.)" as="xs:string?"/>
    <xsl:variable name="element-id" select="dita-ot:get-element-id(.)" as="xs:string?"/>

    <xsl:attribute name="href">
      <xsl:choose>
        <xsl:when test="empty($element-id) or not(starts-with(., '#unique'))">
          <xsl:value-of select="."/>
        </xsl:when>
        <xsl:when test="ancestor::*[contains-token(@class, 'topic/topic')][1]/@id = $topic-id">
          <xsl:value-of select="concat('#', $newid, '/', $newid, $separator, $element-id)"/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat('#',$topic-id, '/',$topic-id,$separator,$element-id)"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:attribute>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'map/topicref')]/@href">
    <xsl:copy-of select="."/>
    <xsl:attribute name="id">
      <xsl:variable name="fragmentId" select="substring-after(., '#')"/>
      <xsl:variable name="idcount"
                    select="count(../preceding::*[@href = current()][empty(ancestor::*[contains-token(@class, 'map/reltable')])]) + count(../ancestor::*[@href = current()])"/>
      <xsl:choose>
        <xsl:when test="$idcount &gt; 0">
          <xsl:value-of select="concat($fragmentId, '_ssol',$idcount)"/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="$fragmentId"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:attribute>
  </xsl:template>


  <xsl:template match="*" mode="build-tree" priority="-1">
    <xsl:apply-templates mode="#current"/>
  </xsl:template>

  <xsl:template match="text()" mode="build-tree" priority="-1"/>

  <xsl:template match="*" priority="-1">
    <xsl:param name="newid"/>
    <xsl:copy>
      <xsl:apply-templates select="@*">
        <xsl:with-param name="newid" select="$newid"/>
      </xsl:apply-templates>
      <xsl:apply-templates select="*|text()|processing-instruction()">
        <xsl:with-param name="newid" select="$newid"/>
      </xsl:apply-templates>
    </xsl:copy>
  </xsl:template>

  <xsl:template match="@*" priority="-1">
    <xsl:copy-of select="."/>
  </xsl:template>

  <xsl:template match="processing-instruction()" priority="-1">
    <xsl:copy-of select="."/>
  </xsl:template>

  <xsl:key name="duplicate-id"
           match="*[not(contains-token(@class, 'topic/topic'))]/@id"
           use="concat(ancestor::*[contains-token(@class, 'topic/topic')][1]/@id, '|', .)"/>

  <xsl:template match="*[namespace-uri() = '']/@id[empty(parent::*[contains-token(@class, 'topic/topic')])]">
    <xsl:param name="newid"/>
    <xsl:attribute name="id">
      <xsl:value-of select="concat($newid, $separator, .)"/>
      <xsl:variable name="current-id" select="concat(ancestor::*[contains-token(@class, 'topic/topic')][1]/@id, '|', .)"/>
      <xsl:if test="not(generate-id(.) = generate-id(key('duplicate-id', $current-id)[1]))">
        <xsl:value-of select="concat('_', generate-id())"/>
      </xsl:if>
    </xsl:attribute>
  </xsl:template>

  <xsl:template name="isNotTopicRef" as="xs:boolean">
    <xsl:param name="class" select="@class"/>
    <xsl:sequence select="contains-token($class, 'bookmap/abbrevlist')
                       or contains-token($class, 'bookmap/amendments')
                       or contains-token($class, 'bookmap/bookabstract')
                       or contains-token($class, 'bookmap/booklist')
                       or contains-token($class, 'bookmap/colophon')
                       or contains-token($class, 'bookmap/dedication')
                       or contains-token($class, 'bookmap/tablelist')
                       or contains-token($class, 'bookmap/trademarklist')
                       or contains-token($class, 'bookmap/figurelist')"/>
  </xsl:template>

  <xsl:template match="*[contains-token(@class, 'map/reltable')]" mode="build-tree"/>

</xsl:stylesheet>
