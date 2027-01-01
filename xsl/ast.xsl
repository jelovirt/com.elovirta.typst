<?xml version="1.0" encoding="utf-8"?>
<!--
  The XML syntax tree (AST) of Typst: description, and functions for stylesheets that create or read it. Import this
  stylesheet once, next to the stylesheets that use it.

  Names of elements are the names in the Typst reference, https://typst.app/docs/reference/. Each kind of node has a
  namespace:

  - model, text, layout, visualize, introspection, math: Functions of the library with the same name in the reference,
    such as model:heading and text:raw.
  - tpl: Functions that resources/base.typ or the template defines, such as tpl:note.
  - code: Code. Elements are import, let, show, variable, field, method, function, parameter, and argument.
  - type: Values. Elements are str, int, bool, length, ratio, angle, fraction, none, auto, label, array, dictionary,
    pair, and content.
  - op: Operators, whose children are the operands. See the ast:operators variable in ast2typ.xsl.

  The code:argument children of a function are its arguments, with @name if the argument has a name. They are before
  other children. Other children are the body of the function, where text is text. These elements are arguments too:
  model:table.header, model:table.cell, and model:list.item.

  In math, each child of a function is an argument, and math:sequence groups nodes to one argument. Math also has these
  elements for syntax: symbol, number, variable, delimited, primes, row, align-point, and linebreak.

  Attributes that apply to more than one element:

  - @label: Label of the element.
  - @break: In arguments and collections, the item starts on a new line.
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:ast="com.elovirta.typst.ast"
                xmlns:code="com.elovirta.typst.code"
                xmlns:type="com.elovirta.typst.type"
                xmlns:model="com.elovirta.typst.model"
                xmlns:layout="com.elovirta.typst.layout"
                xmlns:tpl="com.elovirta.typst.template"
                exclude-result-prefixes="#all"
                expand-text="yes"
                version="3.0">

  <!-- Get the content of a function, without its arguments -->
  <xsl:function name="ast:body" as="node()*">
    <xsl:param name="element" as="element()"/>
    <xsl:sequence select="$element/node()[not(self::code:argument or self::model:table.header or
                                              self::model:table.cell or self::model:list.item)]"/>
  </xsl:function>

  <!-- Get the text of a node, without the values of arguments -->
  <xsl:function name="ast:text" as="xs:string">
    <xsl:param name="nodes" as="node()*"/>
    <xsl:variable name="text" as="xs:string*">
      <xsl:apply-templates select="$nodes" mode="ast:text"/>
    </xsl:variable>
    <xsl:sequence select="string-join($text)"/>
  </xsl:function>

  <xsl:mode name="ast:text" on-no-match="shallow-skip"/>

  <xsl:template match="text()" mode="ast:text" as="xs:string">
    <xsl:sequence select="string()"/>
  </xsl:template>

  <xsl:template match="code:argument" mode="ast:text"/>

  <!-- Test if a node is a block, which has a blank line around it in markup -->
  <xsl:function name="ast:is-block" as="xs:boolean">
    <xsl:param name="node" as="node()"/>
    <xsl:sequence select="exists($node[self::code:import or self::code:let or self::code:show or
                                       self::model:par or self::model:heading or self::model:figure or self::model:list or
                                       self::model:enum or self::model:terms or
                                       self::layout:align or self::layout:scale or
                                       self::tpl:block-element or self::tpl:chapter-introduction or self::tpl:code-block or
                                       self::tpl:display or self::tpl:dita-image or self::tpl:dita-table or
                                       self::tpl:hazard-statement or self::tpl:index-list or self::tpl:list-of-figures or
                                       self::tpl:list-of-tables or self::tpl:note or self::tpl:section-title or
                                       self::tpl:table-of-contents or
                                       code:argument[@name = 'block']/type:bool = 'true'])"/>
  </xsl:function>

</xsl:stylesheet>
