package com.elovirta.typst;

import java.nio.file.Path;
import javax.xml.transform.stream.StreamSource;
import net.sf.saxon.s9api.Processor;
import net.sf.saxon.s9api.XsltCompiler;

final class Stylesheets {

  private static final String PLUGIN_SCHEME = "plugin:";

  private Stylesheets() {}

  /** Creates a compiler that reads stylesheets of other DITA-OT plugins from {@code test/stub}. */
  static XsltCompiler newCompiler(Processor processor) {
    var compiler = processor.newXsltCompiler();
    compiler.setURIResolver((href, base) -> {
      if (!href.startsWith(PLUGIN_SCHEME)) {
        return null;
      }
      var path = href.substring(PLUGIN_SCHEME.length()).replaceFirst(":", "/");
      return new StreamSource(Path.of("test/stub", path).toFile());
    });
    return compiler;
  }
}
