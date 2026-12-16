<?xml version="1.0" encoding="UTF-8"?>
<!--
This file is part of the govuk-dita-plugin project.
Copyright 2026 iStandUK. Licensed under the Apache License, Version 2.0.

GOV.UK cover (home) page for the map (FR-N8, C-10) with the D-13 landing-page
layouts: the layout is chosen automatically from the map's shape, or forced
with govuk.homepage.layout. Also emits the site search page (FR-S2).
Parameters arrive via the govuk.cover Ant target, which re-runs the toolkit's
map transformation with the plugin's values.
-->
<xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
                xmlns:xs="http://www.w3.org/2001/XMLSchema"
                xmlns:govuk="https://github.com/iStandUK/govuk-dita-plugin"
                version="3.0"
                exclude-result-prefixes="xs govuk">

  <xsl:import href="plugin:org.dita.html5:xsl/map2html5-cover.xsl"/>
  <xsl:import href="furniture.xsl"/>
  <xsl:import href="utility-pages.xsl"/>
  <xsl:import href="metadata.xsl"/>

  <xsl:output method="html"
              include-content-type="no"
              doctype-system="about:legacy-compat"
              omit-xml-declaration="yes"/>

  <!-- sitemap.xml is plain XML: no doctype, its own declaration -->
  <!-- The vocabularies the publication holds, as SKOS files (#103) -->
  <xsl:include href="metadata-vocab.xsl"/>

  <xsl:output name="govuk-sitemap" method="xml" encoding="UTF-8" indent="yes" omit-xml-declaration="no"/>
  <!-- llms.txt is Markdown: plain text -->
  <xsl:output name="govuk-llms" method="text" encoding="UTF-8"/>

  <xsl:param name="GOVUK-HOMEPAGE-LAYOUT" select="'auto'"/>
  <xsl:param name="GOVUK-HOMEPAGE-DEPTH" select="'2'"/>

  <!-- Levels of the map shown on the landing page (D-13); children render
       when this is 2 or more, nesting one list per further level -->
  <xsl:variable name="govuk-homepage-depth" as="xs:integer"
                select="if ($GOVUK-HOMEPAGE-DEPTH castable as xs:integer)
                        then max((1, xs:integer($GOVUK-HOMEPAGE-DEPTH)))
                        else 2"/>
  <xsl:param name="GOVUK-SERVICE-NAME" select="''"/>
  <xsl:param name="GOVUK-SEARCH" select="'no'"/>
  <xsl:param name="GOVUK-BRANDING" select="'neutral'"/>
  <xsl:param name="GOVUK-SEARCH-RANKING" select="'default'"/>
  <xsl:param name="GOVUK-PHASE" select="''"/>
  <xsl:param name="GOVUK-FEEDBACK-URL" select="''"/>
  <xsl:param name="GOVUK-SERVICE-URL" select="''"/>
  <xsl:param name="GOVUK-FAVICON" select="''"/>
  <xsl:param name="GOVUK-TOUCH-ICON" select="''"/>
  <!-- A picture for the home page (#270), by its file name in govuk/; an empty
       text alternative marks it as decorative -->
  <xsl:param name="GOVUK-COVER-IMAGE" select="''"/>
  <xsl:param name="GOVUK-COVER-IMAGE-ALT" select="''"/>
  <xsl:param name="GOVUK-FOOTER-LINKS" select="''"/>
  <xsl:param name="GOVUK-FOOTER-LICENCE" select="''"/>
  <!-- The books the map holds (#178): govuk-books.xml from books.xsl, when
       there are any -->
  <xsl:param name="GOVUK-BOOKS" select="''"/>
  <xsl:param name="GOVUK-PRINT" select="'no'"/>
  <xsl:param name="GOVUK-PRINT-MAX-TOPICS" select="'500'"/>
  <!-- sitemap.xml (#60): yes when the Ant build resolved govuk.sitemap and a
       base URL is known -->
  <xsl:param name="GOVUK-SITEMAP" select="'no'"/>
  <!-- llms.txt (#118, D-30): yes when the Ant build resolved govuk.llms and a
       base URL is known -->
  <xsl:param name="GOVUK-LLMS" select="'no'"/>
  <xsl:param name="GOVUK-SITE-URL" select="''"/>

  <!-- govuk.site.url with one trailing slash, for the absolute addresses of
       sitemap.xml and llms.txt -->
  <xsl:variable name="govuk-site-base" as="xs:string"
                select="if (ends-with(normalize-space($GOVUK-SITE-URL), '/')) then normalize-space($GOVUK-SITE-URL)
                        else concat(normalize-space($GOVUK-SITE-URL), '/')"/>
  <xsl:param name="GOVUK-DATES" select="'no'"/>

  <!-- Whether print.html is produced for this publication (FR-P2): the same
       test the print transform applies, so links never point at a missing file -->
  <xsl:variable name="govuk-print-available" as="xs:string"
                select="govuk:print-available($GOVUK-PRINT, $govuk-norm-map[1], $GOVUK-PRINT-MAX-TOPICS)"/>

  <!-- Pagefind ranking options for the search page (#54): a preset name or a
       JSON object passed through. Command lines tend to strip double quotes, so
       bare keys and single quotes are tolerated before validation. An unusable
       value is reported (GOVK002E) and Pagefind's defaults apply; values that are
       plainly wrong are rejected earlier by the Ant build. -->
  <xsl:variable name="govuk-search-ranking-json" as="xs:string">
    <xsl:variable name="value" select="normalize-space($GOVUK-SEARCH-RANKING)"/>
    <xsl:choose>
      <xsl:when test="$value = ('', 'default')">
        <xsl:sequence select="''"/>
      </xsl:when>
      <xsl:when test="$value = 'reference'">
        <xsl:sequence select="'{ &quot;termFrequency&quot;: 0.0, &quot;pageLength&quot;: 0.0 }'"/>
      </xsl:when>
      <xsl:when test="starts-with($value, '{')">
        <xsl:variable name="normalised" as="xs:string"
                      select="replace(replace($value, '''', '&quot;'),
                                      '([\{,]\s*)([A-Za-z_][A-Za-z0-9_]*)\s*:', '$1&quot;$2&quot;:')"/>
        <xsl:try select="if (parse-json($normalised) instance of map(*)) then $normalised else error()">
          <xsl:catch>
            <xsl:call-template name="output-message">
              <xsl:with-param name="id" select="'GOVK002E'"/>
              <xsl:with-param name="msgparams">%1=<xsl:value-of select="$value"/></xsl:with-param>
            </xsl:call-template>
            <xsl:sequence select="''"/>
          </xsl:catch>
        </xsl:try>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="output-message">
          <xsl:with-param name="id" select="'GOVK002E'"/>
          <xsl:with-param name="msgparams">%1=<xsl:value-of select="$value"/></xsl:with-param>
        </xsl:call-template>
        <xsl:sequence select="''"/>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:variable>

  <xsl:variable name="govuk-cover-title" as="xs:string">
    <xsl:variable name="main" as="element()?"
                  select="(/*[contains(@class, ' map/map ')]//*[contains(@class, ' bookmap/mainbooktitle ')])[1]"/>
    <xsl:variable name="title" as="element()?"
                  select="/*[contains(@class, ' map/map ')]/*[contains(@class, ' topic/title ')]"/>
    <xsl:sequence select="normalize-space(string(($main, $title, /*[contains(@class, ' map/map ')]/@title)[1]))"/>
  </xsl:variable>

  <xsl:variable name="govuk-masthead-name" as="xs:string"
                select="if (normalize-space($GOVUK-SERVICE-NAME)) then normalize-space($GOVUK-SERVICE-NAME)
                        else $govuk-cover-title"/>

  <!-- Masthead home link: govuk.service.url if set, else the site home (FR-T3) -->
  <xsl:variable name="govuk-home-href" as="xs:string"
                select="if (normalize-space($GOVUK-SERVICE-URL)) then normalize-space($GOVUK-SERVICE-URL)
                        else concat('index', $OUTEXT)"/>

  <!-- Trial finding (#51): DITA-OT resolves no key inside a submap that was itself
       included with <mapref keyref>, and says nothing; the entry then renders as
       plain text with no children. Run once per build, over the merged map, and
       name each entry whose key never resolved — once per affected branch, since
       everything beneath an unresolved entry is unresolved for the same reason.
       Containers without a link are legitimate (topichead, topicgroup, chapters),
       so the check keys on an unresolved @keyref, never on the absence of @href
       alone. -->
  <xsl:template name="govuk-check-map">
    <xsl:for-each select="//*[contains(@class, ' map/topicref ')]
                          [normalize-space(@keyref)][not(normalize-space(@href))]
                          [not(@processing-role = 'resource-only')]
                          [not(contains(@class, ' mapgroup-d/keydef '))]
                          [not(contains(@class, ' mapgroup-d/topichead '))]
                          [not(contains(@class, ' mapgroup-d/topicgroup '))]
                          [not(ancestor::*[contains(@class, ' map/topicref ')]
                                          [normalize-space(@keyref)][not(normalize-space(@href))])]">
      <xsl:variable name="title" as="xs:string"
                    select="normalize-space(string((*[contains(@class, ' map/topicmeta ')]
                                                     /*[contains(@class, ' topic/navtitle ')],
                                                    @navtitle, @keyref)[1]))"/>
      <xsl:call-template name="output-message">
        <xsl:with-param name="id" select="'GOVK001W'"/>
        <xsl:with-param name="msgparams">%1=<xsl:value-of select="translate($title, ';', ',')"/>;%2=<xsl:value-of select="@keyref"/></xsl:with-param>
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- A root map below the top of the folder tree its topics are in (#239): the
       merged map then names topics as ../topics/x.dita. DITA-OT reports DOTJ036W
       for each and writes the topics relative to the tree's top, while the pages
       and assets this plugin writes at the output root link to each other
       relative to the map's folder, so stylesheets, scripts and links between
       pages do not resolve. Said once, with the remedy. -->
  <xsl:template name="govuk-check-root-map">
    <xsl:variable name="above" as="element()*"
                  select="//*[contains(@class, ' map/topicref ')]
                          [starts-with(normalize-space(@href), '../')]
                          [not(@scope = ('external', 'peer'))]
                          [not(@format) or @format = ('dita', 'markdown')]"/>
    <xsl:if test="exists($above)">
      <xsl:call-template name="output-message">
        <xsl:with-param name="id" select="'GOVK016W'"/>
        <xsl:with-param name="msgparams">%1=<xsl:value-of select="count($above)"/>;%2=<xsl:value-of select="translate(normalize-space($above[1]/@href), ';', ',')"/></xsl:with-param>
      </xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template name="chapter-setup">
    <xsl:call-template name="govuk-check-map"/>
    <xsl:call-template name="govuk-check-root-map"/>
    <xsl:call-template name="govuk-md-publisher-check"/>
    <xsl:call-template name="govuk-md-check">
      <xsl:with-param name="cover" select="$govuk-md-cover"/>
    </xsl:call-template>
    <html class="govuk-template">
      <xsl:call-template name="setTopicLanguage"/>
      <xsl:call-template name="chapterHead"/>
      <xsl:call-template name="chapterBody"/>
    </html>
    <xsl:call-template name="govuk-search-page"/>
    <xsl:call-template name="govuk-glossary-page"/>
    <xsl:call-template name="govuk-index-page"/>
    <xsl:call-template name="govuk-figurelist-page"/>
    <xsl:call-template name="govuk-tablelist-page"/>
    <xsl:call-template name="govuk-sitemap"/>
    <xsl:call-template name="govuk-llms"/>
    <xsl:call-template name="govuk-dcat"/>
    <xsl:call-template name="govuk-skos"/>
  </xsl:template>

  <!-- ===== sitemap.xml (#60) =====
       Every published page the navigation reaches — the cover, each navigable
       topic page once, and the generated glossary, index and list pages — as
       absolute URLs under govuk.site.url. The search page and the print
       document stay out (the print document also carries noindex). lastmod
       comes from a topic's critdates only when govuk.dates shows them, since a
       date is only as good as its source (#61). -->
  <xsl:template name="govuk-sitemap">
    <xsl:if test="$GOVUK-SITEMAP = 'yes' and normalize-space($GOVUK-SITE-URL) ne ''">
      <xsl:variable name="base" as="xs:string" select="$govuk-site-base"/>
      <xsl:result-document href="sitemap.xml" format="govuk-sitemap">
        <urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
          <url><loc><xsl:value-of select="concat($base, govuk:md-page-path(concat('index', $OUTEXT)))"/></loc></url>
          <xsl:for-each-group select="govuk:print-topicrefs($govuk-norm-map[1])"
                              group-by="govuk:print-page(govuk:print-file(.))">
            <url>
              <loc><xsl:value-of select="concat($base, govuk:md-page-path(current-grouping-key()))"/></loc>
              <xsl:if test="$GOVUK-DATES ne 'no'">
                <xsl:variable name="uri" select="resolve-uri(govuk:print-file(.), $govuk-map-base)"/>
                <xsl:if test="doc-available($uri)">
                  <xsl:variable name="modified" as="xs:string"
                                select="govuk:own-date((doc($uri)//*[contains(@class, ' topic/topic ')])[1], 'revised')"/>
                  <xsl:if test="substring($modified, 1, 10) castable as xs:date">
                    <lastmod><xsl:value-of select="substring($modified, 1, 10)"/></lastmod>
                  </xsl:if>
                </xsl:if>
              </xsl:if>
            </url>
          </xsl:for-each-group>
          <xsl:if test="exists($govuk-gloss)"><url><loc><xsl:value-of select="concat($base, govuk:md-page-path('glossary.html'))"/></loc></url></xsl:if>
          <xsl:if test="exists($govuk-ix)"><url><loc><xsl:value-of select="concat($base, govuk:md-page-path('index-page.html'))"/></loc></url></xsl:if>
          <xsl:if test="exists($govuk-figs)"><url><loc><xsl:value-of select="concat($base, govuk:md-page-path('figurelist.html'))"/></loc></url></xsl:if>
          <xsl:if test="exists($govuk-tables)"><url><loc><xsl:value-of select="concat($base, govuk:md-page-path('tablelist.html'))"/></loc></url></xsl:if>
        </urlset>
      </xsl:result-document>
    </xsl:if>
  </xsl:template>

  <!-- ===== llms.txt (#118, D-30) =====
       An index of the publication for language models and agents, in the
       llmstxt.org shape: the title as an H1, the publication's description as
       a quote, then a section per top-level entry of the map listing its
       pages as "- [title](absolute URL): description". Top-level pages with
       nothing beneath them share one Contents section. The pages are the
       sitemap's: each navigable topic page once, at its first place in
       reading order; not the search page or the print document. The
       glossary, index and list pages go in the convention's "Optional"
       section, which a reader short of room may skip. Titles and
       descriptions are the ones the home page shows. -->
  <xsl:template name="govuk-llms">
    <xsl:if test="$GOVUK-LLMS = 'yes' and normalize-space($GOVUK-SITE-URL) ne ''">
      <xsl:variable name="pages" as="element()*">
        <xsl:for-each-group select="govuk:print-topicrefs($govuk-norm-map[1])"
                            group-by="govuk:print-page(govuk:print-file(.))">
          <xsl:sequence select="current-group()[1]"/>
        </xsl:for-each-group>
      </xsl:variable>
      <xsl:variable name="contents" as="xs:string">
        <xsl:call-template name="govuk-llms-string">
          <xsl:with-param name="id" select="'govuk-dita.contents'"/>
        </xsl:call-template>
      </xsl:variable>
      <xsl:variable name="description" as="xs:string"
                    select="normalize-space(string($govuk-md-publication/govuk:p[@term = 'dct:description']/@value))"/>
      <xsl:result-document href="llms.txt" format="govuk-llms">
        <xsl:value-of select="concat('# ', $govuk-cover-title, '&#10;')"/>
        <xsl:if test="$description ne ''">
          <xsl:value-of select="concat('&#10;&gt; ', $description, '&#10;')"/>
        </xsl:if>
        <xsl:for-each-group select="$pages" group-by="govuk:llms-section(., $pages)">
          <xsl:variable name="head" as="element()?"
                        select="if (current-grouping-key() eq '') then ()
                                else (current-group()[1]/ancestor-or-self::*[generate-id() eq current-grouping-key()])[1]"/>
          <xsl:variable name="heading" as="xs:string">
            <xsl:choose>
              <xsl:when test="exists($head)">
                <xsl:variable name="title"><xsl:apply-templates select="$head" mode="get-navtitle"/></xsl:variable>
                <xsl:sequence select="normalize-space($title)"/>
              </xsl:when>
              <xsl:otherwise><xsl:sequence select="$contents"/></xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <xsl:value-of select="concat('&#10;## ', $heading, '&#10;&#10;')"/>
          <xsl:for-each select="current-group()">
            <xsl:variable name="title"><xsl:apply-templates select="." mode="get-navtitle"/></xsl:variable>
            <xsl:call-template name="govuk-llms-item">
              <xsl:with-param name="title" select="normalize-space($title)"/>
              <xsl:with-param name="page" select="govuk:md-page-path(govuk:print-page(govuk:print-file(.)))"/>
              <xsl:with-param name="description" select="dita-ot:govuk-desc(.)"
                              xmlns:dita-ot="http://dita-ot.sourceforge.net/ns/201007/dita-ot"/>
            </xsl:call-template>
          </xsl:for-each>
        </xsl:for-each-group>

        <!-- the vocabularies the site publishes (govuk.skos, #298): each file, by its scheme's
             title and its form, with the scheme's description on the first -->
        <xsl:if test="exists($govuk-md-skos-files)">
          <xsl:variable name="vocabularies" as="xs:string">
            <xsl:call-template name="govuk-llms-string">
              <xsl:with-param name="id" select="'govuk-dita.vocabularies'"/>
            </xsl:call-template>
          </xsl:variable>
          <xsl:value-of select="concat('&#10;## ', $vocabularies, '&#10;&#10;')"/>
          <xsl:for-each select="$govuk-md-skos-files">
            <xsl:call-template name="govuk-llms-item">
              <xsl:with-param name="title" select="concat(@title, ' (SKOS, ', @form, ')')"/>
              <xsl:with-param name="page" select="string(@href)"/>
              <xsl:with-param name="description" select="string(@description)"/>
            </xsl:call-template>
          </xsl:for-each>
        </xsl:if>
        <xsl:if test="exists(($govuk-gloss, $govuk-ix, $govuk-figs, $govuk-tables))">
          <xsl:value-of select="'&#10;## Optional&#10;&#10;'"/>
          <xsl:for-each select="('glossary', 'index-page', 'figurelist', 'tablelist')
                                [. eq 'glossary' and exists($govuk-gloss) or . eq 'index-page' and exists($govuk-ix)
                                 or . eq 'figurelist' and exists($govuk-figs) or . eq 'tablelist' and exists($govuk-tables)]">
            <xsl:variable name="page" select="."/>
            <xsl:call-template name="govuk-llms-item">
              <xsl:with-param name="title" as="xs:string">
                <xsl:call-template name="govuk-llms-string">
                  <xsl:with-param name="id"
                                  select="map{'glossary': 'govuk-dita.glossary', 'index-page': 'govuk-dita.index',
                                              'figurelist': 'govuk-dita.figures', 'tablelist': 'govuk-dita.tables'}($page)"/>
                </xsl:call-template>
              </xsl:with-param>
              <xsl:with-param name="page" select="govuk:md-page-path(concat($page, '.html'))"/>
              <xsl:with-param name="description" select="''"/>
            </xsl:call-template>
          </xsl:for-each>
        </xsl:if>
      </xsl:result-document>
    </xsl:if>
  </xsl:template>

  <!-- The section a page is listed in: the generated id of its top-level map
       entry, or '' for a top-level page with no page beneath it. Bookmap
       front and back matter and topic groups have no title of their own, so
       the entries inside them count as top level. -->
  <xsl:function name="govuk:llms-section" as="xs:string">
    <xsl:param name="ref" as="element()"/>
    <xsl:param name="pages" as="element()*"/>
    <xsl:variable name="head" as="element()"
                  select="($ref/ancestor-or-self::*[contains(@class, ' map/topicref ')]
                                                  [not(contains(@class, ' bookmap/frontmatter ')
                                                       or contains(@class, ' bookmap/backmatter ')
                                                       or contains(@class, ' mapgroup-d/topicgroup '))])[1]"/>
    <xsl:sequence select="if ($head is $ref and empty($pages[ancestor::* intersect $ref])) then ''
                          else generate-id($head)"/>
  </xsl:function>

  <!-- One list item: "- [title](URL): description", the title escaped for
       link text and the address absolute and safe inside the parentheses -->
  <xsl:template name="govuk-llms-item">
    <xsl:param name="title" as="xs:string"/>
    <xsl:param name="page" as="xs:string"/>
    <xsl:param name="description" as="xs:string"/>
    <xsl:variable name="url"
                  select="replace(replace(iri-to-uri(concat($govuk-site-base, $page)), '\(', '%28'), '\)', '%29')"/>
    <xsl:value-of select="concat('- [', replace($title, '([\\\[\]])', '\\$1'), '](', $url, ')',
                                 if (normalize-space($description) ne '') then concat(': ', normalize-space($description)) else '',
                                 '&#10;')"/>
  </xsl:template>

  <!-- A localised string; getVariable reads the language from a node, so the
       map stands in when the caller's context is a plain value -->
  <xsl:template name="govuk-llms-string" as="xs:string">
    <xsl:param name="id" as="xs:string"/>
    <xsl:variable name="text">
      <xsl:for-each select="$govuk-norm-map[1]">
        <xsl:call-template name="getVariable">
          <xsl:with-param name="id" select="$id"/>
        </xsl:call-template>
      </xsl:for-each>
    </xsl:variable>
    <xsl:sequence select="normalize-space($text)"/>
  </xsl:template>

  <xsl:template name="gen-user-head">
    <xsl:call-template name="govuk-csp-meta"/>
    <xsl:call-template name="govuk-embed-script"/>
    <meta name="viewport" content="width=device-width, initial-scale=1"/>
    <xsl:call-template name="govuk-md-head">
      <xsl:with-param name="record" select="$govuk-md-cover"/>
    </xsl:call-template>
    <xsl:call-template name="govuk-md-dcat-head"/>
    <xsl:call-template name="govuk-md-skos-cover-head"/>
    <xsl:apply-templates select="." mode="gen-user-head"/>
  </xsl:template>

  <!-- The cover's metadata record (design 14): the publication's title and
       description, the first page next -->
  <xsl:variable name="govuk-md-cover" as="element()">
    <xsl:call-template name="govuk-md-page">
      <xsl:with-param name="role" select="'cover'"/>
      <xsl:with-param name="path" select="concat('index', $OUTEXT)"/>
      <xsl:with-param name="title" select="$govuk-cover-title"/>
      <xsl:with-param name="description" select="string($govuk-md-publication/govuk:p[@term = 'dct:description']/@value)"/>
      <xsl:with-param name="next" select="govuk:md-reading(/)[1]"/>
    </xsl:call-template>
  </xsl:variable>

  <!-- A generated page's metadata record: its title, and the rest from the
       publication -->
  <xsl:template name="govuk-md-utility-head">
    <xsl:param name="file" as="xs:string"/>
    <xsl:param name="page-title" as="xs:string"/>
    <xsl:call-template name="govuk-md-head">
      <xsl:with-param name="record" as="element()">
        <xsl:call-template name="govuk-md-page">
          <xsl:with-param name="role" select="'utility'"/>
          <xsl:with-param name="path" select="$file"/>
          <xsl:with-param name="title" select="$page-title"/>
        </xsl:call-template>
      </xsl:with-param>
    </xsl:call-template>
    <xsl:if test="$file = 'glossary.html'">
      <xsl:call-template name="govuk-md-skos-head"/>
    </xsl:if>
  </xsl:template>

  <!-- Kept in step with template.xsl's generateCssLinks; the cover is at the site
       root so paths carry no $govuk-root prefix. NHS uses the Sass-recompiled base
       CSS (#47) and its own overlay; the neutral font overlay is for the
       non-identity brands only. -->
  <xsl:template name="generateCssLinks">
    <xsl:call-template name="govuk-favicon-link">
      <xsl:with-param name="favicon" select="$GOVUK-FAVICON"/>
      <xsl:with-param name="touch-icon" select="$GOVUK-TOUCH-ICON"/>
    </xsl:call-template>
    <link rel="stylesheet"
          href="{concat('govuk/', if ($GOVUK-BRANDING = 'nhs')
                                   then concat('govuk-frontend-', $govuk-frontend-version, '-nhs.min.css')
                                   else concat('govuk-frontend-', $govuk-frontend-version, '.min.css'))}"/>
    <link rel="stylesheet" href="govuk/plugin.css"/>
    <link rel="stylesheet" href="govuk/print.css" media="print"/>
    <xsl:if test="$GOVUK-BRANDING = ('neutral', 'istanduk')">
      <link rel="stylesheet" href="govuk/overlay-neutral.css"/>
    </xsl:if>
    <xsl:if test="$GOVUK-BRANDING = 'istanduk'">
      <link rel="stylesheet" href="govuk/overlay-istanduk.css"/>
    </xsl:if>
    <xsl:if test="$GOVUK-BRANDING = 'nhs'">
      <link rel="stylesheet" href="govuk/overlay-nhs.css"/>
    </xsl:if>
    <xsl:if test="$GOVUK-BRANDING = 'official'">
      <link rel="stylesheet" href="govuk/overlay-official.css"/>
    </xsl:if>
    <xsl:if test="string-length($CSS) gt 0">
      <link rel="stylesheet" href="{concat($CSSPATH, $CSS)}"/>
    </xsl:if>
  </xsl:template>

  <!-- ===== Entry helpers ===== -->

  <!-- Output href for a topicref, or empty -->
  <xsl:template match="*[contains(@class, ' map/topicref ')]" mode="govuk-href">
    <xsl:choose>
      <xsl:when test="normalize-space(@href) and not(@scope = 'external')
                      and (not(@format) or @format = ('dita', 'ditamap'))">
        <xsl:call-template name="replace-extension">
          <xsl:with-param name="filename" select="@href"/>
          <xsl:with-param name="extension" select="$OUTEXT"/>
        </xsl:call-template>
      </xsl:when>
      <xsl:when test="normalize-space(@href)">
        <xsl:value-of select="@href"/>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:function name="dita-ot:govuk-desc" as="xs:string"
                xmlns:dita-ot="http://dita-ot.sourceforge.net/ns/201007/dita-ot">
    <xsl:param name="ref" as="element()"/>
    <xsl:variable name="text" as="xs:string*">
      <xsl:apply-templates mode="govuk-desc-text"
                           select="($ref/*[contains(@class, ' map/topicmeta ')]/*[contains(@class, ' map/shortdesc ')])[1]/node()"/>
    </xsl:variable>
    <xsl:sequence select="normalize-space(string-join($text, ''))"/>
  </xsl:function>

  <!-- A description's words as a reader sees them on the topic's own page
       (#200). The map's copy of a short description is taken before DITA-OT
       fills in the text of empty cross-references, so that is done here, the
       same way: the target's title. Text a page never shows is left out. -->
  <xsl:template match="text()" mode="govuk-desc-text">
    <xsl:sequence select="string(.)"/>
  </xsl:template>

  <xsl:template match="*" mode="govuk-desc-text">
    <xsl:apply-templates mode="govuk-desc-text"/>
  </xsl:template>

  <xsl:template match="processing-instruction() | comment()
                       | *[contains(@class, ' topic/indexterm ') or contains(@class, ' topic/desc ')
                           or contains(@class, ' topic/draft-comment ') or contains(@class, ' topic/required-cleanup ')
                           or contains(@class, ' topic/data ')]"
                mode="govuk-desc-text"/>

  <xsl:template match="*[contains(@class, ' topic/xref ')]" mode="govuk-desc-text">
    <xsl:variable name="own" as="xs:string*">
      <xsl:apply-templates mode="govuk-desc-text"/>
    </xsl:variable>
    <xsl:sequence select="if (normalize-space(string-join($own, '')) ne '') then $own
                          else govuk:link-text(.)"/>
  </xsl:template>

  <!-- The text DITA-OT gives a cross-reference with none of its own: the
       target's title; failing that, the navigation title of the map entry
       for the same file; failing that, the file's name, so that no word is
       silently dropped. Links outside the publication show their address. -->
  <xsl:function name="govuk:link-text" as="xs:string">
    <xsl:param name="xref" as="element()"/>
    <xsl:variable name="href" select="normalize-space($xref/@href)"/>
    <xsl:variable name="file" select="substring-before(concat($href, '#'), '#')"/>
    <xsl:variable name="ids" select="tokenize(substring-after($href, '#'), '/')"/>
    <xsl:variable name="local" as="xs:boolean"
                  select="$file ne '' and not($xref/@scope = ('external', 'peer'))
                          and (not($xref/@format) or $xref/@format = 'dita')"/>
    <xsl:variable name="uri" select="if ($local) then string(resolve-uri($file, $govuk-map-base)) else ''"/>
    <xsl:variable name="topic" as="element()?"
                  select="if ($uri ne '' and doc-available($uri))
                          then (doc($uri)//*[contains(@class, ' topic/topic ')]
                                              [empty($ids[1]) or $ids[1] = '' or @id = $ids[1]])[1]
                          else ()"/>
    <xsl:variable name="target" as="element()?"
                  select="if (exists($ids[2])) then ($topic//*[@id = $ids[2]])[1] else $topic"/>
    <xsl:variable name="title" as="xs:string*">
      <xsl:apply-templates mode="govuk-desc-text"
                           select="($target/*[contains(@class, ' topic/title ')])[1]/node()"/>
    </xsl:variable>
    <xsl:variable name="entry" as="element()?"
                  select="if ($local)
                          then ($govuk-norm-map//*[contains(@class, ' map/topicref ')]
                                                  [substring-before(concat(@href, '#'), '#') = $file])[1]
                          else ()"/>
    <xsl:variable name="navtitle" as="xs:string*">
      <xsl:if test="exists($entry)">
        <xsl:apply-templates select="$entry" mode="get-navtitle"/>
      </xsl:if>
    </xsl:variable>
    <xsl:sequence select="(normalize-space(string-join($title, '')),
                           normalize-space(string-join($navtitle, '')),
                           if ($local) then replace(tokenize($file, '/')[last()], '\.[^.]*$', '') else $href)
                          [. ne ''][1]"/>
  </xsl:function>

  <!-- A linked (or plain) entry heading with optional description -->
  <xsl:template match="*[contains(@class, ' map/topicref ')]" mode="govuk-entry">
    <xsl:param name="heading-class" select="'govuk-heading-s'"/>
    <xsl:variable name="title"><xsl:apply-templates select="." mode="get-navtitle"/></xsl:variable>
    <xsl:variable name="href"><xsl:apply-templates select="." mode="govuk-href"/></xsl:variable>
    <xsl:variable name="desc" select="dita-ot:govuk-desc(.)"
                  xmlns:dita-ot="http://dita-ot.sourceforge.net/ns/201007/dita-ot"/>
    <h2 class="{$heading-class} app-entry__heading">
      <xsl:choose>
        <xsl:when test="string-length($href) gt 0">
          <a class="govuk-link" href="{$href}"><xsl:value-of select="$title"/></a>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="$title"/></xsl:otherwise>
      </xsl:choose>
    </h2>
    <xsl:if test="string-length($desc) gt 0">
      <p class="govuk-body app-entry__desc"><xsl:value-of select="$desc"/></p>
    </xsl:if>
  </xsl:template>

  <!-- A plain child-link list for a group, with hint-styled descriptions.
       $levels is how many list levels may still render (govuk.homepage.depth
       minus the entry-heading level); nesting recurses while it exceeds 1. -->
  <xsl:template name="govuk-child-list">
    <xsl:param name="children" as="element()*"/>
    <xsl:param name="levels" as="xs:integer" select="1"/>
    <xsl:if test="exists($children) and $levels ge 1">
      <ul class="govuk-list app-group-list">
        <xsl:for-each select="$children">
          <xsl:variable name="title"><xsl:apply-templates select="." mode="get-navtitle"/></xsl:variable>
          <xsl:variable name="href"><xsl:apply-templates select="." mode="govuk-href"/></xsl:variable>
          <xsl:variable name="desc" select="dita-ot:govuk-desc(.)"
                        xmlns:dita-ot="http://dita-ot.sourceforge.net/ns/201007/dita-ot"/>
          <li>
            <xsl:choose>
              <xsl:when test="string-length($href) gt 0">
                <a class="govuk-link" href="{$href}"><xsl:value-of select="$title"/></a>
              </xsl:when>
              <xsl:otherwise><xsl:value-of select="$title"/></xsl:otherwise>
            </xsl:choose>
            <xsl:if test="string-length($desc) gt 0">
              <div class="govuk-hint app-group-list__hint"><xsl:value-of select="$desc"/></div>
            </xsl:if>
            <xsl:if test="$levels gt 1">
              <xsl:call-template name="govuk-child-list">
                <xsl:with-param name="children"
                                select="*[contains(@class, ' map/topicref ')]
                                        [not(@processing-role = 'resource-only')][not(@toc = 'no')]"/>
                <xsl:with-param name="levels" select="$levels - 1"/>
              </xsl:call-template>
            </xsl:if>
          </li>
        </xsl:for-each>
      </ul>
    </xsl:if>
  </xsl:template>

  <!-- ===== Page body ===== -->

  <xsl:template match="*[contains(@class, ' map/map ')]" mode="chapterBody" priority="10">
    <xsl:variable name="map" select="$govuk-norm-map" as="element()*"/>
    <xsl:variable name="entries" as="element()*"
                  select="$map/*[contains(@class, ' map/topicref ')]
                          [not(@processing-role = 'resource-only')]
                          [not(@toc = 'no')]
                          [not(contains(@class, ' bookmap/frontmatter '))]
                          [not(contains(@class, ' bookmap/backmatter '))]"/>
    <xsl:variable name="chapter-count"
                  select="count($entries[contains(@class, ' bookmap/chapter ') or contains(@class, ' bookmap/part ') or contains(@class, ' bookmap/appendix ') or contains(@class, ' bookmap/appendices ')])"/>
    <!-- Container entries have no link of their own but hold child topicrefs
         (topichead/topicgroup, or a chapter/part). In annotated/grid layouts
         they would be dead-end headings, so their presence forces grouped. -->
    <xsl:variable name="container-count"
                  select="count($entries[not(normalize-space(@href))]
                                        [*[contains(@class, ' map/topicref ')]
                                         [not(@processing-role = 'resource-only')][not(@toc = 'no')]])"/>
    <xsl:variable name="layout" as="xs:string">
      <xsl:choose>
        <xsl:when test="$GOVUK-HOMEPAGE-LAYOUT ne 'auto'">
          <xsl:sequence select="$GOVUK-HOMEPAGE-LAYOUT"/>
        </xsl:when>
        <xsl:when test="count($entries) eq 1 and $container-count eq 0">start</xsl:when>
        <xsl:when test="$chapter-count ge 2 or $container-count ge 1">grouped</xsl:when>
        <xsl:when test="count($entries) le 8">annotated</xsl:when>
        <xsl:otherwise>grouped</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <body class="govuk-template__body">
      <script>
        <xsl:text>document.body.className += ' js-enabled' + ('noModule' in HTMLScriptElement.prototype ? ' govuk-frontend-supported' : '');</xsl:text>
      </script>
      <a href="#main-content" class="govuk-skip-link" data-module="govuk-skip-link">
        <xsl:call-template name="getVariable">
          <xsl:with-param name="id" select="'govuk-dita.skip-link'"/>
        </xsl:call-template>
      </a>
      <xsl:call-template name="govuk-masthead">
        <xsl:with-param name="name" select="$govuk-masthead-name"/>
        <xsl:with-param name="home-href" select="$govuk-home-href"/>
        <xsl:with-param name="search-enabled" select="$GOVUK-SEARCH"/>
            <xsl:with-param name="branding" select="$GOVUK-BRANDING"/>
      </xsl:call-template>
      <div class="govuk-width-container">
        <xsl:call-template name="govuk-phase-banner">
          <xsl:with-param name="phase" select="$GOVUK-PHASE"/>
          <xsl:with-param name="feedback" select="$GOVUK-FEEDBACK-URL"/>
        </xsl:call-template>
        <!-- app-cover tells the home page from every other, for a publisher's stylesheet (#270) -->
        <main class="govuk-main-wrapper app-cover" id="main-content">
          <div class="govuk-grid-row">
            <div class="govuk-grid-column-two-thirds">
              <h1 class="govuk-heading-xl">
                <xsl:value-of select="$govuk-cover-title"/>
              </h1>
              <xsl:for-each select="*[contains(@class, ' bookmap/booktitle ')]/*[contains(@class, ' bookmap/booktitlealt ')]">
                <p class="govuk-body-l"><xsl:apply-templates/></p>
              </xsl:for-each>
              <xsl:variable name="authors" as="xs:string*"
                            select="*[contains(@class, ' bookmap/bookmeta ')]//*[contains(@class, ' topic/author ')]/normalize-space()"/>
              <xsl:variable name="orgs" as="xs:string*"
                            select="*[contains(@class, ' bookmap/bookmeta ')]//*[contains(@class, ' bookmap/organization ')]/normalize-space()"/>
              <xsl:if test="exists(($authors, $orgs)[. ne ''])">
                <p class="govuk-body app-attribution">
                  <xsl:value-of select="string-join(distinct-values(($authors, $orgs)[. ne '']), ' · ')"/>
                </p>
              </xsl:if>
              <!-- The whole publication as one file for printing (FR-P2) -->
              <xsl:if test="$govuk-print-available = 'yes'">
                <p class="govuk-body app-print-link">
                  <a class="govuk-link" href="print.html">
                    <xsl:call-template name="getVariable">
                      <xsl:with-param name="id" select="'govuk-dita.print-version'"/>
                    </xsl:call-template>
                  </a>
                </p>
                <!-- ... and as a PDF, when the build makes one (#146) -->
                <xsl:if test="normalize-space($GOVUK-PDF-NAME)">
                  <xsl:comment>govuk-pdf</xsl:comment>
                  <p class="govuk-body app-print-link app-pdf-link">
                    <xsl:call-template name="govuk-pdf-link"/>
                  </p>
                  <xsl:comment>/govuk-pdf</xsl:comment>
                </xsl:if>
              </xsl:if>
              <!-- each book's, too: listed even when the whole is above the
                   topic limit and only the books are printed -->
              <xsl:call-template name="govuk-cover-books"/>
              <xsl:choose>
                <xsl:when test="$layout = 'start'">
                  <xsl:call-template name="govuk-layout-start">
                    <xsl:with-param name="entries" select="$entries"/>
                  </xsl:call-template>
                </xsl:when>
                <xsl:when test="$layout = 'annotated'">
                  <xsl:call-template name="govuk-contents-heading"/>
                  <xsl:apply-templates select="$entries" mode="govuk-entry"/>
                </xsl:when>
                <xsl:when test="$layout = 'grid'">
                  <xsl:call-template name="govuk-contents-heading"/>
                  <!-- A row per three tiles, as the Design System's grid
                       examples do: columns float, and only a row clears, so
                       one row of every tile let a short tile's gap take the
                       next row's first tile (#202) -->
                  <xsl:for-each-group select="$entries" group-adjacent="(position() - 1) idiv 3">
                    <div class="govuk-grid-row app-topic-grid">
                      <xsl:for-each select="current-group()">
                        <div class="govuk-grid-column-one-third">
                          <!-- Unstyled by default; themes may tint it (D-14) -->
                          <div class="app-tile">
                            <xsl:apply-templates select="." mode="govuk-entry"/>
                            <xsl:call-template name="govuk-child-list">
                              <xsl:with-param name="children"
                                              select="*[contains(@class, ' map/topicref ')]
                                                      [not(@processing-role = 'resource-only')][not(@toc = 'no')]"/>
                              <xsl:with-param name="levels" select="$govuk-homepage-depth - 1"/>
                            </xsl:call-template>
                          </div>
                        </div>
                      </xsl:for-each>
                    </div>
                  </xsl:for-each-group>
                </xsl:when>
                <xsl:when test="$layout = 'grouped'">
                  <xsl:call-template name="govuk-contents-heading"/>
                  <xsl:for-each select="$entries">
                    <xsl:apply-templates select="." mode="govuk-entry">
                      <xsl:with-param name="heading-class" select="'govuk-heading-m'"/>
                    </xsl:apply-templates>
                    <xsl:call-template name="govuk-child-list">
                      <xsl:with-param name="children"
                                      select="*[contains(@class, ' map/topicref ')]
                                              [not(@processing-role = 'resource-only')][not(@toc = 'no')]"/>
                      <xsl:with-param name="levels" select="$govuk-homepage-depth - 1"/>
                    </xsl:call-template>
                  </xsl:for-each>
                </xsl:when>
                <xsl:when test="$layout = 'accordion'">
                  <xsl:call-template name="govuk-contents-heading"/>
                  <div class="govuk-accordion" data-module="govuk-accordion" id="app-contents-accordion">
                    <!-- the text govuk-frontend's script writes (show, hide), in the
                         publication's language, by the attributes it reads them from -->
                    <xsl:attribute name="data-i18n.hide-all-sections">
                      <xsl:for-each select="$govuk-norm-map[1]">
                        <xsl:call-template name="getVariable">
                          <xsl:with-param name="id" select="'govuk-dita.accordion.hide-all-sections'"/>
                        </xsl:call-template>
                      </xsl:for-each>
                    </xsl:attribute>
                    <xsl:attribute name="data-i18n.hide-section">
                      <xsl:for-each select="$govuk-norm-map[1]">
                        <xsl:call-template name="getVariable">
                          <xsl:with-param name="id" select="'govuk-dita.accordion.hide-section'"/>
                        </xsl:call-template>
                      </xsl:for-each>
                    </xsl:attribute>
                    <xsl:attribute name="data-i18n.hide-section-aria-label">
                      <xsl:for-each select="$govuk-norm-map[1]">
                        <xsl:call-template name="getVariable">
                          <xsl:with-param name="id" select="'govuk-dita.accordion.hide-section-aria-label'"/>
                        </xsl:call-template>
                      </xsl:for-each>
                    </xsl:attribute>
                    <xsl:attribute name="data-i18n.show-all-sections">
                      <xsl:for-each select="$govuk-norm-map[1]">
                        <xsl:call-template name="getVariable">
                          <xsl:with-param name="id" select="'govuk-dita.accordion.show-all-sections'"/>
                        </xsl:call-template>
                      </xsl:for-each>
                    </xsl:attribute>
                    <xsl:attribute name="data-i18n.show-section">
                      <xsl:for-each select="$govuk-norm-map[1]">
                        <xsl:call-template name="getVariable">
                          <xsl:with-param name="id" select="'govuk-dita.accordion.show-section'"/>
                        </xsl:call-template>
                      </xsl:for-each>
                    </xsl:attribute>
                    <xsl:attribute name="data-i18n.show-section-aria-label">
                      <xsl:for-each select="$govuk-norm-map[1]">
                        <xsl:call-template name="getVariable">
                          <xsl:with-param name="id" select="'govuk-dita.accordion.show-section-aria-label'"/>
                        </xsl:call-template>
                      </xsl:for-each>
                    </xsl:attribute>
                    <xsl:for-each select="$entries">
                      <xsl:variable name="pos" select="position()"/>
                      <div class="govuk-accordion__section">
                        <div class="govuk-accordion__section-header">
                          <h2 class="govuk-accordion__section-heading">
                            <span class="govuk-accordion__section-button" id="app-accordion-heading-{$pos}">
                              <xsl:apply-templates select="." mode="get-navtitle"/>
                            </span>
                          </h2>
                        </div>
                        <div id="app-accordion-content-{$pos}" class="govuk-accordion__section-content">
                          <xsl:variable name="children" as="element()*"
                                        select="*[contains(@class, ' map/topicref ')]
                                                [not(@processing-role = 'resource-only')][not(@toc = 'no')]"/>
                          <xsl:choose>
                            <xsl:when test="exists($children)">
                              <xsl:call-template name="govuk-child-list">
                                <xsl:with-param name="children" select="$children"/>
                                <xsl:with-param name="levels" select="$govuk-homepage-depth - 1"/>
                              </xsl:call-template>
                            </xsl:when>
                            <xsl:otherwise>
                              <xsl:call-template name="govuk-child-list">
                                <xsl:with-param name="children" select="."/>
                              </xsl:call-template>
                            </xsl:otherwise>
                          </xsl:choose>
                        </div>
                      </div>
                    </xsl:for-each>
                  </div>
                </xsl:when>
                <xsl:otherwise>
                  <!-- 'list': the original plain contents tree -->
                  <xsl:call-template name="govuk-contents-heading"/>
                  <div class="app-contents">
                    <xsl:apply-templates select="$map" mode="toc"/>
                  </div>
                </xsl:otherwise>
              </xsl:choose>
            </div>
            <xsl:if test="normalize-space($GOVUK-COVER-IMAGE)">
              <div class="govuk-grid-column-one-third app-cover-image">
                <img class="app-cover-image__img"
                     src="govuk/{encode-for-uri(normalize-space($GOVUK-COVER-IMAGE))}"
                     alt="{normalize-space($GOVUK-COVER-IMAGE-ALT)}"/>
              </div>
            </xsl:if>
          </div>
        </main>
      </div>
      <xsl:call-template name="govuk-site-footer">
        <xsl:with-param name="name" select="$govuk-masthead-name"/>
        <xsl:with-param name="glossary" select="if (exists($govuk-gloss)) then 'yes' else 'no'"/>
        <xsl:with-param name="index" select="if (exists($govuk-ix)) then 'yes' else 'no'"/>
        <xsl:with-param name="figurelist" select="if ($govuk-wants-figurelist) then 'yes' else 'no'"/>
        <xsl:with-param name="tablelist" select="if ($govuk-wants-tablelist) then 'yes' else 'no'"/>
        <xsl:with-param name="branding" select="$GOVUK-BRANDING"/>
        <xsl:with-param name="footer-links" select="$GOVUK-FOOTER-LINKS"/>
        <xsl:with-param name="footer-licence" select="$GOVUK-FOOTER-LICENCE"/>
        <xsl:with-param name="print" select="$govuk-print-available"/>
      </xsl:call-template>
      <script type="module" src="govuk/init.js"></script>
    </body>
  </xsl:template>

  <xsl:template name="govuk-contents-heading">
    <h2 class="govuk-heading-m">
      <xsl:call-template name="getVariable">
        <xsl:with-param name="id" select="'govuk-dita.contents'"/>
      </xsl:call-template>
    </h2>
  </xsl:template>

  <!-- Single-entry publication: hero + Start button + the entry's contents -->
  <xsl:template name="govuk-layout-start">
    <xsl:param name="entries" as="element()*"/>
    <xsl:variable name="entry" select="$entries[1]"/>
    <xsl:variable name="target" as="element()?"
                  select="($entry/descendant-or-self::*[contains(@class, ' map/topicref ')]
                          [normalize-space(@href)]
                          [not(@processing-role = 'resource-only')])[1]"/>
    <xsl:variable name="href"><xsl:apply-templates select="$target" mode="govuk-href"/></xsl:variable>
    <xsl:if test="string-length($href) gt 0">
      <a href="{$href}" role="button" draggable="false"
         class="govuk-button govuk-button--start" data-module="govuk-button">
        <xsl:call-template name="getVariable">
          <xsl:with-param name="id" select="'govuk-dita.start-now'"/>
        </xsl:call-template>
        <svg class="govuk-button__start-icon" xmlns="http://www.w3.org/2000/svg"
             width="17.5" height="19" viewBox="0 0 33 40" aria-hidden="true" focusable="false">
          <path fill="currentColor" d="M0 0h13l20 20-20 20H0l20-20z"/>
        </svg>
      </a>
    </xsl:if>
    <xsl:variable name="children" as="element()*"
                  select="$entry/*[contains(@class, ' map/topicref ')]
                          [not(@processing-role = 'resource-only')][not(@toc = 'no')]"/>
    <xsl:if test="exists($children)">
      <xsl:call-template name="govuk-contents-heading"/>
      <xsl:call-template name="govuk-child-list">
        <xsl:with-param name="children" select="$children"/>
        <xsl:with-param name="levels" select="$govuk-homepage-depth - 1"/>
      </xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- ===== Search page (FR-S2) ===== -->

  <!-- Only emit the search page when search is actually enabled (Pagefind
       present); otherwise nothing links to it and its pagefind/* assets would
       be dead. -->
  <xsl:template name="govuk-search-page">
    <xsl:if test="$GOVUK-SEARCH = 'yes'">
    <xsl:variable name="search-label">
      <xsl:call-template name="getVariable">
        <xsl:with-param name="id" select="'govuk-dita.search'"/>
      </xsl:call-template>
    </xsl:variable>
    <xsl:result-document href="search.html">
      <html class="govuk-template" lang="{$DEFAULTLANG}">
        <xsl:copy-of select="$govuk-map-dir"/>
        <head>
          <meta charset="UTF-8"/>
          <xsl:call-template name="govuk-csp-meta"/>
          <xsl:call-template name="govuk-embed-script"/>
          <meta name="viewport" content="width=device-width, initial-scale=1"/>
          <title><xsl:value-of select="concat($search-label, ' — ', $govuk-cover-title)"/></title>
          <xsl:call-template name="govuk-md-utility-head">
            <xsl:with-param name="file" select="'search.html'"/>
            <xsl:with-param name="page-title" select="string($search-label)"/>
          </xsl:call-template>
          <xsl:call-template name="generateCssLinks"/>
          <link rel="stylesheet" href="pagefind/pagefind-ui.css"/>
        </head>
        <body class="govuk-template__body">
          <a href="#main-content" class="govuk-skip-link" data-module="govuk-skip-link">
            <xsl:call-template name="getVariable">
              <xsl:with-param name="id" select="'govuk-dita.skip-link'"/>
            </xsl:call-template>
          </a>
          <xsl:call-template name="govuk-masthead">
            <xsl:with-param name="name" select="$govuk-masthead-name"/>
            <xsl:with-param name="home-href" select="$govuk-home-href"/>
            <xsl:with-param name="search-enabled" select="'no'"/>
            <xsl:with-param name="branding" select="$GOVUK-BRANDING"/>
          </xsl:call-template>
          <div class="govuk-width-container">
            <xsl:call-template name="govuk-phase-banner">
              <xsl:with-param name="phase" select="$GOVUK-PHASE"/>
              <xsl:with-param name="feedback" select="$GOVUK-FEEDBACK-URL"/>
            </xsl:call-template>
            <main class="govuk-main-wrapper" id="main-content">
              <div class="govuk-grid-row">
                <div class="govuk-grid-column-two-thirds">
                  <h1 class="govuk-heading-xl"><xsl:value-of select="$search-label"/></h1>
                  <!-- Ranking options and fallback text travel as data attributes
                       (serializer-escaped); govuk/search.js reads them, so the page
                       has no variable inline script (#79) -->
                  <div id="app-search" class="app-search">
                    <xsl:attribute name="data-unavailable">
                      <xsl:call-template name="getVariable">
                        <xsl:with-param name="id" select="'govuk-dita.search-unavailable'"/>
                      </xsl:call-template>
                    </xsl:attribute>
                    <xsl:if test="$govuk-search-ranking-json != ''">
                      <xsl:attribute name="data-ranking" select="$govuk-search-ranking-json"/>
                    </xsl:if>
                  </div>
                </div>
              </div>
            </main>
          </div>
          <xsl:call-template name="govuk-site-footer">
            <xsl:with-param name="name" select="$govuk-masthead-name"/>
            <xsl:with-param name="glossary" select="if (exists($govuk-gloss)) then 'yes' else 'no'"/>
            <xsl:with-param name="index" select="if (exists($govuk-ix)) then 'yes' else 'no'"/>
            <xsl:with-param name="figurelist" select="if ($govuk-wants-figurelist) then 'yes' else 'no'"/>
            <xsl:with-param name="tablelist" select="if ($govuk-wants-tablelist) then 'yes' else 'no'"/>
            <xsl:with-param name="branding" select="$GOVUK-BRANDING"/>
            <xsl:with-param name="footer-links" select="$GOVUK-FOOTER-LINKS"/>
            <xsl:with-param name="footer-licence" select="$GOVUK-FOOTER-LICENCE"/>
            <xsl:with-param name="print" select="$govuk-print-available"/>
          </xsl:call-template>
          <script src="pagefind/pagefind-ui.js"></script>
          <script src="govuk/search.js"></script>
        </body>
      </html>
    </xsl:result-document>
    </xsl:if>
  </xsl:template>

  <!-- The books the map holds (#178), each with its print version and, when
       the build makes PDFs, its PDF: the PDF link carries a token for its
       size between markers, which govuk.books.finish fills in or removes -->
  <xsl:template name="govuk-cover-books">
    <xsl:variable name="books" as="element()*"
                  select="if (normalize-space($GOVUK-BOOKS) and doc-available($GOVUK-BOOKS))
                          then doc($GOVUK-BOOKS)//govuk:book[normalize-space(@print)] else ()"/>
    <xsl:if test="exists($books)">
      <h2 class="govuk-heading-m">
        <xsl:call-template name="getVariable">
          <xsl:with-param name="id" select="'govuk-dita.books'"/>
        </xsl:call-template>
      </h2>
      <ul class="govuk-list app-books">
        <xsl:for-each select="$books">
          <xsl:variable name="title" select="string(@title)"/>
          <li>
            <a class="govuk-link" href="{@print}">
              <xsl:value-of select="$title"/>
              <xsl:text> </xsl:text>
              <xsl:call-template name="getVariable">
                <xsl:with-param name="id" select="'govuk-dita.book-print-suffix'"/>
              </xsl:call-template>
            </a>
            <xsl:if test="normalize-space(@pdf)">
              <xsl:comment select="concat('govuk-pdf-', @id)"/>
              <br/>
              <a class="govuk-link" type="application/pdf" href="{encode-for-uri(@pdf)}">
                <xsl:value-of select="$title"/>
                <xsl:text> </xsl:text>
                <xsl:call-template name="getVariable">
                  <xsl:with-param name="id" select="'govuk-dita.book-pdf-prefix'"/>
                </xsl:call-template>
                <xsl:value-of select="concat('@GOVUK_PDF_SIZE_', @id, '@')"/>
                <xsl:call-template name="getVariable">
                  <xsl:with-param name="id" select="'govuk-dita.pdf-version-suffix'"/>
                </xsl:call-template>
              </a>
              <xsl:comment select="concat('/govuk-pdf-', @id)"/>
            </xsl:if>
          </li>
        </xsl:for-each>
      </ul>
    </xsl:if>
  </xsl:template>

</xsl:stylesheet>
