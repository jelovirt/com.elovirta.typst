package com.elovirta.typst;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.fail;
import static org.junit.jupiter.api.Assumptions.abort;
import static org.junit.jupiter.api.DynamicContainer.dynamicContainer;
import static org.junit.jupiter.api.DynamicTest.dynamicTest;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.stream.Stream;
import java.util.stream.StreamSupport;
import javax.xml.transform.stream.StreamSource;
import net.sf.saxon.s9api.*;
import org.junit.jupiter.api.DynamicNode;
import org.junit.jupiter.api.DynamicTest;
import org.junit.jupiter.api.TestFactory;

/** Runs every {@code .xspec} file under {@code test} and reports each XSpec expectation as a JUnit test. */
class XSpecTest {

  private static final String XSPEC_NS = "http://www.jenitennison.com/xslt/xspec";
  private static final Path COMPILER = Path.of(
    System.getProperty("xspec.dir"),
    "io/xspec/xspec/impl/src/compiler/compile-xslt-tests.xsl"
  );

  private final Processor processor = new Processor(false);

  @TestFactory
  Stream<DynamicNode> xspec() throws IOException, SaxonApiException {
    var compiler = processor.newXsltCompiler().compile(COMPILER.toFile());
    List<Path> files;
    try (var paths = Files.walk(Path.of("test").toAbsolutePath())) {
      files = paths.filter(path -> path.toString().endsWith(".xspec")).sorted().toList();
    }
    return files.stream().map(file -> dynamicContainer(file.getFileName().toString(), run(compiler, file)));
  }

  private Stream<DynamicTest> run(XsltExecutable compiler, Path xspec) {
    try {
      var compiled = new XdmDestination();
      var source = processor.newDocumentBuilder().build(new StreamSource(xspec.toFile()));
      var compile = compiler.load30();
      compile.setGlobalContextItem(source);
      compile.applyTemplates(source, compiled);

      var report = new XdmDestination();
      Stylesheets
        .newCompiler(processor)
        .compile(compiled.getXdmNode().asSource())
        .load30()
        .callTemplate(new QName(XSPEC_NS, "main"), report);

      var tests = xpath("//x:test", report.getXdmNode());
      if (tests.size() == 0) {
        fail(xspec + " has no tests");
      }
      return StreamSupport.stream(tests.spliterator(), false).map(this::toTest);
    } catch (SaxonApiException e) {
      return Stream.of(
        dynamicTest(
          "compile",
          () -> {
            throw e;
          }
        )
      );
    }
  }

  private DynamicTest toTest(XdmItem test) {
    var label = string("string-join((ancestor::x:scenario/x:label, x:label), ' / ')", test);
    return dynamicTest(
      label,
      () -> {
        if (!string("@pending", test).isEmpty()) {
          abort("Pending: " + string("@pending", test));
        }
        if (!"true".equals(string("@successful", test))) {
          assertEquals(
            string("if (x:expect/@select) then x:expect/@select else serialize(x:expect/node())", test),
            string("serialize((x:result, ../x:result)[1]/node())", test)
          );
          fail("Expectation failed: " + string("serialize(.)", test));
        }
      }
    );
  }

  private String string(String expression, XdmItem context) {
    var value = xpath(expression, context);
    return value.size() == 0 ? "" : value.itemAt(0).getStringValue();
  }

  private XdmValue xpath(String expression, XdmItem context) {
    try {
      var compiler = processor.newXPathCompiler();
      compiler.declareNamespace("x", XSPEC_NS);
      return compiler.evaluate(expression, context);
    } catch (SaxonApiException e) {
      throw new IllegalStateException(e);
    }
  }
}
