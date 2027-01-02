package com.elovirta.typst;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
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
  void compilesWithDraftsAndTaskTitles(Path fixture) throws Exception {
    assertCompiles(fixture, Files.readString(TEMPLATE), Map.of("args.draft", "yes", "args.gen.task.lbl", "YES"));
    if (fixture.endsWith("elements.xml")) {
      var typ = Files.readString(temp.resolve("document.typ"));
      for (var text : List.of("DRAFTCOMMENT", "CLEANUP", "[task\\_prereq]", "[task\\_procedure]")) {
        assertTrue(typ.contains(text), text);
      }
    }
  }

  /** Changes nearly everything that a template can change, because a default can hide an error. */
  @ParameterizedTest
  @MethodSource("fixtures")
  void compilesWithTheme(Path fixture) throws Exception {
    assertCompiles(fixture, Files.readString(Path.of("src/test/resources/theme.typ")));
  }

  @ParameterizedTest
  @MethodSource("fixtures")
  void compilesWithOtherOptions(Path fixture) throws Exception {
    var options =
      """
      #let theme(body) = {
        set page(columns: 2, flipped: true, margin: auto)
        body
      }
      #let document-template = document-template.with(theme: theme, code-line-breaks: false)
      #let index-list = index-list.with(columns: 1)
      """;
    assertCompiles(fixture, Files.readString(TEMPLATE) + options);
  }

  /** The theme is the function with that name in the template, unless the template sets the parameter. */
  @ParameterizedTest
  @ValueSource(strings = { "theme-by-name.typ", "theme-parameter.typ" })
  void usesThemeOfTemplate(String template) throws Exception {
    assertCompiles(Path.of("test/fixtures/basic.xml"), Files.readString(Path.of("src/test/resources", template)));
    assertTypstCompiles(temp.resolve("document.typ"), "--pdf-standard", "1.4");

    var pdf = Files.readString(temp.resolve("document.pdf"), StandardCharsets.ISO_8859_1);
    assertTrue(pdf.contains("/MediaBox[0 0 612 792]"));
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
  void numbersHeadingsAndFigures(boolean isBookmap) throws Exception {
    assumeTrue(isTypstInstalled(), "typst is not on PATH");
    var typ = temp.resolve("numbers.typ");
    Files.copy(Path.of("src/test/resources/numbers.typ"), typ);
    writeTemplate(temp, Files.readString(TEMPLATE));
    assertTypstCompiles(typ, "--input", "bookmap=" + isBookmap);
  }

  @ParameterizedTest
  @ValueSource(booleans = { true, false })
  void usesTranslatedTitles(boolean isTranslated) throws Exception {
    assumeTrue(isTypstInstalled(), "typst is not on PATH");
    var typ = temp.resolve("texts.typ");
    Files.copy(Path.of("src/test/resources/texts.typ"), typ);
    writeTemplate(temp, Files.readString(TEMPLATE));
    assertTypstCompiles(typ, "--input", "translated=" + isTranslated);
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
      #show: document-template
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

  private static void writeTemplate(Path directory, String template) throws IOException {
    Files.writeString(directory.resolve("template.typ"), template);
    Files.copy(Path.of("resources/base.typ"), directory.resolve("base.typ"), StandardCopyOption.REPLACE_EXISTING);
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
    var log = temp.resolve("typst.log").toFile();
    var command = new ArrayList<>(List.of("typst", "compile", "--font-path", "resources/fonts"));
    command.addAll(List.of(options));
    command.addAll(List.of(typ.toString(), temp.resolve("document.pdf").toString()));
    var exit = new ProcessBuilder(command)
      .redirectErrorStream(true)
      .redirectOutput(log)
      .start()
      .waitFor();

    assertEquals(0, exit, () -> read(log) + "\n" + read(typ.toFile()));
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
