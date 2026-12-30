package com.elovirta.typst;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import java.io.File;
import java.io.IOException;
import java.io.StringReader;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.stream.Collectors;
import java.util.stream.Stream;
import javax.xml.transform.stream.StreamSource;
import net.sf.saxon.s9api.Processor;
import net.sf.saxon.s9api.QName;
import net.sf.saxon.s9api.SaxonApiException;
import net.sf.saxon.s9api.XdmAtomicValue;
import net.sf.saxon.s9api.streams.Predicates;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.Arguments;
import org.junit.jupiter.params.provider.MethodSource;
import org.junit.jupiter.params.provider.ValueSource;

/** Checks that the Typst compiler accepts the output, which a comparison of strings can't tell. */
class CompileTest {

  private static final Path TEMPLATE = Path.of("resources/template.typ");

  @TempDir
  private Path temp;

  static Stream<Path> fixtures() throws IOException {
    try (var paths = Files.list(Path.of("test/fixtures"))) {
      return paths.filter(path -> path.toString().endsWith(".xml")).sorted().toList().stream();
    }
  }

  @ParameterizedTest
  @MethodSource("fixtures")
  void compiles(Path fixture) throws Exception {
    assertCompiles(fixture, Files.readString(TEMPLATE));
  }

  @ParameterizedTest
  @MethodSource("fixtures")
  void compilesWithBriefContents(Path fixture) throws Exception {
    assertCompiles(fixture, withSettings("(brief-contents-depth: 1)"));
  }

  @ParameterizedTest
  @MethodSource("fixtures")
  void compilesWithLimitedContents(Path fixture) throws Exception {
    assertCompiles(fixture, withSettings("(contents-depth: 1)"));
  }

  @ParameterizedTest
  @MethodSource("fixtures")
  void compilesWithDraftsAndTaskTitles(Path fixture) throws Exception {
    assertCompiles(fixture, Files.readString(TEMPLATE), Map.of("args.draft", "yes", "args.gen.task.lbl", "YES"));
    if (fixture.endsWith("elements.xml")) {
      var typ = Files.readString(temp.resolve("document.typ"));
      for (var text : List.of("DRAFTCOMMENT", "CLEANUP", "[task\\_prereq]", "[task\\_procedure]")) {
        assertTrue(typ.contains(text), text);
      }
    }
  }

  @ParameterizedTest
  @MethodSource("fixtures")
  void compilesWithoutCodeLineBreaks(Path fixture) throws Exception {
    assertCompiles(fixture, withSettings("(code-line-breaks: false)"));
  }

  /** Changes nearly all settings, because a setting that has its default value can hide an error. */
  @ParameterizedTest
  @MethodSource("fixtures")
  void compilesWithTheme(Path fixture) throws Exception {
    assertCompiles(fixture, withTheme("(:)"));
  }

  @ParameterizedTest
  @MethodSource("fixtures")
  void compilesWithThemeVariants(Path fixture) throws Exception {
    assertCompiles(
      fixture,
      withTheme(
        """
        (mirror-margins: false, page-landscape: true, page-columns: 2, definition-list-layout: "table")"""
      )
    );
  }

  @ParameterizedTest
  @MethodSource("fixtures")
  void compilesWithExtraRules(Path fixture) throws Exception {
    var rules =
      """
      #let base-document-template = document-template
      #let document-template(..args, body) = base-document-template(..args, {
        set table(fill: (_, y) => if y == 0 { luma(230) })
        body
      })
      """;
    assertCompiles(fixture, Files.readString(TEMPLATE) + rules);
  }

  static Stream<Arguments> examples() throws IOException {
    try (var paths = Files.list(Path.of("docs/examples"))) {
      var examples = paths.filter(path -> path.toString().endsWith(".typ")).sorted().toList();
      var fixtures = fixtures().toList();
      return examples.stream().flatMap(example -> fixtures.stream().map(fixture -> Arguments.of(example, fixture)));
    }
  }

  @ParameterizedTest
  @MethodSource("examples")
  void compilesWithExample(Path example, Path fixture) throws Exception {
    assertCompiles(fixture, Files.readString(example));
  }

  @ParameterizedTest
  @ValueSource(booleans = { true, false })
  void numbersTitles(boolean isBookmap) throws Exception {
    assumeTrue(isTypstInstalled(), "typst is not on PATH");
    var typ = temp.resolve("title-content.typ");
    Files.copy(Path.of("src/test/resources/title-content.typ"), typ);
    writeTemplate(temp, Files.readString(TEMPLATE));
    assertTypstCompiles(typ, "--input", "bookmap=" + isBookmap);
  }

  @Test
  void reportsUnknownSetting() throws Exception {
    assumeTrue(isTypstInstalled(), "typst is not on PATH");
    writeTemplate(temp, withSettings("(page-sise: (paper: \"a5\"))"));
    assertNotEquals(0, compile(temp.resolve("template.typ")));
    assertTrue(read(temp.resolve("typst.log").toFile()).contains("unknown setting: page-sise"));
  }

  @ParameterizedTest
  @ValueSource(strings = { "block: false", "block: true" })
  void marksBrokenCodeLines(String block) throws Exception {
    assumeTrue(isTypstInstalled(), "typst is not on PATH");
    assertTrue(usesArrow(block, "directory/".repeat(20)));
    assertFalse(usesArrow(block, "--a-b"));
  }

  private boolean usesArrow(String block, String code) throws Exception {
    var typ = temp.resolve("document.typ");
    writeTemplate(temp, Files.readString(TEMPLATE));
    Files.writeString(
      typ,
      """
      #import "template.typ": *
      #show: document-template.with(toc: false)
      #raw("%s", %s)
      """.formatted(code, block)
    );
    assertTypstCompiles(typ, "--pdf-standard", "1.4");
    return Files.readString(temp.resolve("document.pdf"), StandardCharsets.ISO_8859_1).contains("LineBreakArrow");
  }

  /** Runs topicmerge the way DITA-OT does: without a base URI, and with the directory in a processing instruction. */
  @Test
  void extractsEmbeddedSvg() throws Exception {
    var root = Files.createDirectory(temp.resolve("typst"));
    var processor = new Processor(false);
    var input = Files
      .readString(Path.of("test/fixtures/merge/svg.xml"))
      .replace("@temp@", temp.toUri().toString());
    var merged = temp.resolve("merged.xml");
    var topicmerge = Stylesheets.newCompiler(processor).compile(new File("xsl/topicmerge.xsl")).load();
    topicmerge.setSource(new StreamSource(new StringReader(input)));
    topicmerge.setDestination(processor.newSerializer(merged.toFile()));
    topicmerge.transform();

    List<Path> images;
    try (var paths = Files.list(root)) {
      images = paths.toList();
    }
    assertEquals(3, images.size(), () -> read(merged.toFile()));
    for (var image : images) {
      var svg = processor
        .newDocumentBuilder()
        .build(image.toFile())
        .children(Predicates.isElement())
        .iterator()
        .next();
      assertEquals(new QName("http://www.w3.org/2000/svg", "svg"), svg.getNodeName());
      var content = Files.readString(image);
      assertFalse(content.contains("xtrf") || content.contains("ditaarch") || content.contains("topic.dita#"), content);
      assertTrue(read(merged.toFile()).contains(image.getFileName().toString()), image.toString());
    }
    assumeTrue(isTypstInstalled(), "typst is not on PATH");
    var typ = root.resolve("document.typ");
    convert(merged, typ, Map.of());
    writeTemplate(root, Files.readString(TEMPLATE));
    assertTypstCompiles(typ);
  }

  /** Gets the default template with a dictionary of settings, as a Typst expression. */
  private static String withSettings(String settings) throws IOException {
    var template = Files.readString(TEMPLATE);
    var changed = template.replace("configure((:))", "configure(%s)".formatted(settings));
    assertNotEquals(template, changed, "call of configure not found in template");
    return changed;
  }

  private static String withTheme(String variant) throws IOException {
    return "#import \"theme-settings.typ\": settings\n" + withSettings("settings + " + variant);
  }

  private static void writeTemplate(Path directory, String template) throws IOException {
    Files.writeString(directory.resolve("template.typ"), template);
    for (var file : List.of(Path.of("resources/base.typ"), Path.of("src/test/resources/theme-settings.typ"))) {
      Files.copy(file, directory.resolve(file.getFileName()), StandardCopyOption.REPLACE_EXISTING);
    }
  }

  private void assertCompiles(Path fixture, String template) throws Exception {
    assertCompiles(fixture, template, Map.of());
  }

  private void assertCompiles(Path fixture, String template, Map<String, String> parameters) throws Exception {
    assumeTrue(isTypstInstalled(), "typst is not on PATH");
    var typ = temp.resolve("document.typ");
    convert(fixture, typ, parameters);
    writeTemplate(temp, template);
    Files.copy(Path.of("test/dita/images/box.svg"), temp.resolve("box.svg"));
    assertTypstCompiles(typ);
  }

  private void assertTypstCompiles(Path typ, String... options) throws Exception {
    var exit = compile(typ, options);
    assertEquals(0, exit, () -> read(temp.resolve("typst.log").toFile()) + "\n" + read(typ.toFile()));
  }

  /** Returns the exit code of Typst, and writes its messages to {@code typst.log}. */
  private int compile(Path typ, String... options) throws Exception {
    var command = new ArrayList<>(List.of("typst", "compile", "--font-path", "resources/fonts"));
    command.addAll(List.of(options));
    command.addAll(List.of(typ.toString(), temp.resolve("document.pdf").toString()));
    return new ProcessBuilder(command)
      .redirectErrorStream(true)
      .redirectOutput(temp.resolve("typst.log").toFile())
      .start()
      .waitFor();
  }

  private static void convert(Path merged, Path typ, Map<String, String> parameters) throws SaxonApiException {
    var processor = new Processor(false);
    var stylesheet = Stylesheets.newCompiler(processor).compile(new File("xsl/topic2typ.xsl"));
    var source = processor.newDocumentBuilder().build(new StreamSource(merged.toFile()));
    var transformer = stylesheet.load30();
    transformer.setGlobalContextItem(source);
    transformer.setStylesheetParameters(
      parameters
        .entrySet()
        .stream()
        .collect(Collectors.toMap(entry -> new QName(entry.getKey()), entry -> new XdmAtomicValue(entry.getValue())))
    );
    transformer.applyTemplates(source, transformer.newSerializer(typ.toFile()));
  }

  private static boolean isTypstInstalled() throws InterruptedException {
    try {
      return new ProcessBuilder("typst", "--version").start().waitFor() == 0;
    } catch (IOException e) {
      return false;
    }
  }

  private static String read(File file) {
    try {
      return Files.readString(file.toPath());
    } catch (IOException e) {
      return e.toString();
    }
  }
}
