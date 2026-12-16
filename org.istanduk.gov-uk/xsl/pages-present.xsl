<?xml version="1.0" encoding="UTF-8"?>
<!--
This file is part of the govuk-dita-plugin project.
Copyright 2026 iStandUK. Licensed under the Apache License, Version 2.0.

Which of the lists this build writes a page for: the glossary, the index and
the lists of figures and tables (#301). Run over the preprocessed map before
the topics are rendered, so that a topic page's footer links only the pages
that will be there. It imports the cover transformation and asks the same
variables that decide whether each page is written, so the two cannot differ.
The output is an Ant property file.
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                version="3.0"
                exclude-result-prefixes="xs">

  <xsl:import href="map2govuk-cover.xsl"/>

  <xsl:output method="text" encoding="UTF-8"/>

  <xsl:template match="/">
    <xsl:for-each select="('glossary', exists($govuk-gloss)),
                          ('index', exists($govuk-ix)),
                          ('figurelist', exists($govuk-figs)),
                          ('tablelist', exists($govuk-tables))">
      <xsl:choose>
        <xsl:when test=". instance of xs:string">
          <xsl:value-of select="concat('govuk.', ., '.present=')"/>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="if (.) then 'yes&#10;' else 'no&#10;'"/>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

</xsl:stylesheet>
