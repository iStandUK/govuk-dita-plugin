/*
 * This file is part of DesignSystemPDF, in the govuk-dita-plugin project.
 * Copyright 2026 iStandUK. Licensed under the Apache License, Version 2.0.
 */
package org.istanduk.designsystempdf;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.io.PrintStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;

import org.apache.pdfbox.Loader;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.rendering.PDFRenderer;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

/**
 * The Design System hides a notice's label from the eye with a box one pixel
 * square that clips its contents. Open HTML to PDF 1.2.0 stopped clipping it,
 * because it keeps a nowrap line whole across elements, and the label was drawn
 * over the notice; pdf.css leaves it out.
 *
 * The test is of what a reader sees, not of the PDF's text, because the older
 * engine wrote the label into the page and clipped it to nothing, so its text is
 * there to be extracted either way. A page with the label must look exactly like
 * the same page without it. The rules below are the Design System's own, word for
 * word, and that includes the pseudo-element rule, whose content is a no-break
 * space, not a space: with an ordinary space, or none, the older engine does not
 * clip the label either and the test would not tell the engines apart.
 */
class VisuallyHiddenTest {

  static {
    // pages are drawn to compare them; no window is wanted on a desktop machine either
    System.setProperty("java.awt.headless", "true");
  }

  private static final String DESIGN_SYSTEM = ""
      + ".govuk-visually-hidden { position: absolute !important; width: 1px !important; height: 1px !important;"
      + "  margin: 0 !important; padding: 0 !important; overflow: hidden !important; clip: rect(0 0 0 0) !important;"
      + "  -webkit-clip-path: inset(50%) !important; clip-path: inset(50%) !important; border: 0 !important;"
      + "  white-space: nowrap !important; -webkit-user-select: none; -ms-user-select: none; user-select: none }"
      + ".govuk-visually-hidden:after, .govuk-visually-hidden:before { content: \"\u00a0\" }"
      + ".govuk-warning-text { font-family: sans-serif; font-weight: 700; font-size: 12pt; line-height: 1.15;"
      + "  position: relative; margin-bottom: 20px; padding: 10px 0 }"
      + ".govuk-warning-text__icon { box-sizing: border-box; display: inline-block; position: absolute; left: 0;"
      + "  min-width: 35px; min-height: 35px; margin-top: -7px; border: 3px solid #0b0c0c; border-radius: 50%;"
      + "  color: #fff; background: #0b0c0c; font-size: 30px; line-height: 29px; text-align: center }"
      + ".govuk-warning-text__text { display: block; padding-left: 45px }"
      + "p { font-family: sans-serif; font-size: 12pt; line-height: 1.15; margin: 0 0 15px }";

  private static final String WORDS = "The first words of a notice that runs on to a second line, so that a label"
      + " beside it has something to overlap, and a third.";

  @TempDir
  Path dir;

  /**
   * A notice as the plugin writes it (blocks.xsl): the icon, then a strong block that opens with the hidden
   * label, if there is one, and runs straight on into the notice's own words.
   */
  private static String notice(String label) {
    String hidden = label == null ? "" : "<span class=\"govuk-visually-hidden\">" + label + "</span>";
    return "<div class=\"note govuk-warning-text\"><span class=\"govuk-warning-text__icon\" aria-hidden=\"true\">!</span>"
        + "<strong class=\"govuk-warning-text__text\">" + hidden + WORDS + "</strong></div>";
  }

  /** The first page of a document made of these notices, as the engine draws it. */
  private BufferedImage page(String name, String... labels) throws IOException {
    StringBuilder body = new StringBuilder("<p>A paragraph before.</p>");
    for (String label : labels) {
      body.append(notice(label));
    }
    body.append("<p>A paragraph after.</p>");
    Path doc = dir.resolve(name + ".html");
    Files.writeString(doc, "<html xmlns=\"http://www.w3.org/1999/xhtml\" lang=\"en\"><head><title>Hidden</title>"
        + "<meta name=\"description\" content=\"Hidden\"/><style>" + DESIGN_SYSTEM + "</style></head><body>"
        + body + "</body></html>");
    Path pdf = dir.resolve(name + ".pdf");
    ByteArrayOutputStream err = new ByteArrayOutputStream();
    assertEquals(Main.OK, Main.run(new String[] {"--in", doc.toString(), "--out", pdf.toString()},
        new PrintStream(new ByteArrayOutputStream(), true, StandardCharsets.UTF_8),
        new PrintStream(err, true, StandardCharsets.UTF_8)));
    assertEquals("", err.toString(StandardCharsets.UTF_8));
    try (PDDocument rendered = Loader.loadPDF(pdf.toFile())) {
      return new PDFRenderer(rendered).renderImageWithDPI(0, 96);
    }
  }

  /** How many pixels differ visibly between two renderings. */
  private static int differing(BufferedImage a, BufferedImage b) {
    assertEquals(a.getWidth(), b.getWidth());
    assertEquals(a.getHeight(), b.getHeight());
    int n = 0;
    for (int y = 0; y < a.getHeight(); y++) {
      for (int x = 0; x < a.getWidth(); x++) {
        int p = a.getRGB(x, y);
        int q = b.getRGB(x, y);
        int d = Math.abs((p >> 16 & 0xff) - (q >> 16 & 0xff)) + Math.abs((p >> 8 & 0xff) - (q >> 8 & 0xff))
            + Math.abs((p & 0xff) - (q & 0xff));
        if (d > 60) {
          n++;
        }
      }
    }
    return n;
  }

  @Test
  void aNoticesHiddenLabelAddsNothingToThePage() throws IOException {
    int shown = differing(page("with", "Zebrafish"), page("without", (String) null));
    assertEquals(0, shown, "the hidden label changes " + shown + " pixels of the page");
  }

  @Test
  void everyNoticeInADocumentLosesItsLabel() throws IOException {
    int shown = differing(page("with-three", "Zebrafish", "Walrus", "Axolotl"),
        page("without-three", null, null, null));
    assertEquals(0, shown, "the hidden labels change " + shown + " pixels of the page");
  }
}
