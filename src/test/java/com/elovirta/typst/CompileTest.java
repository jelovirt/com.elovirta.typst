package com.elovirta.typst;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotEquals;
import static org.junit.jupiter.api.Assumptions.assumeTrue;

import java.io.File;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.stream.Stream;
import javax.xml.transform.stream.StreamSource;
import net.sf.saxon.s9api.Processor;
import net.sf.saxon.s9api.SaxonApiException;
import org.junit.jupiter.api.io.TempDir;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.MethodSource;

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
    assertCompiles(fixture, withSetting("brief-contents-depth", "none", "1"));
  }

  @ParameterizedTest
  @MethodSource("fixtures")
  void compilesWithLimitedContents(Path fixture) throws Exception {
    assertCompiles(fixture, withSetting("contents-depth", "12", "1"));
  }

  private static String withSetting(String name, String from, String to) throws IOException {
    var template = Files.readString(TEMPLATE);
    var changed = template.replace("#let %s = %s\n".formatted(name, from), "#let %s = %s\n".formatted(name, to));
    assertNotEquals(template, changed, "setting not found in template");
    return changed;
  }

  private void assertCompiles(Path fixture, String template) throws Exception {
    assumeTrue(isTypstInstalled(), "typst is not on PATH");
    var typ = temp.resolve("document.typ");
    convert(fixture, typ);
    Files.writeString(temp.resolve("template.typ"), template);
    Files.copy(Path.of("test/dita/images/box.svg"), temp.resolve("box.svg"));

    var log = temp.resolve("typst.log").toFile();
    var exit = new ProcessBuilder("typst", "compile", typ.toString(), temp.resolve("document.pdf").toString())
      .redirectErrorStream(true)
      .redirectOutput(log)
      .start()
      .waitFor();

    assertEquals(0, exit, () -> read(log) + "\n" + read(typ.toFile()));
  }

  private static void convert(Path merged, Path typ) throws SaxonApiException {
    var processor = new Processor(false);
    var stylesheet = Stylesheets.newCompiler(processor).compile(new File("xsl/topic2typ.xsl"));
    var source = processor.newDocumentBuilder().build(new StreamSource(merged.toFile()));
    var transformer = stylesheet.load30();
    transformer.setGlobalContextItem(source);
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
