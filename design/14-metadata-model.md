# 14 — One metadata model: harvest once, map by table, write by syntax

**Status:** decided 2026-10-05 as **D-26**, after a design review of [12](12-structured-data.md) before any code; amends 12 §6 and §9 and closes OQ-13. · **Question:** epic [#97](https://github.com/iStandUK/govuk-dita-plugin/issues/97) names Open Graph, Dublin Core, schema.org, DCAT, SKOS and ADMS. Must each be its own transform, or can the DITA content carry metadata generically? · **Feeds:** FR-D1–D4 in [02](02-requirements.md); issues #99–#103, #122, #123; the manual.

## 1. Answer in brief

Each scheme must not be its own transform. The plugin reads the DITA **once** into a neutral record per thing (publication, branch, page, term), using one small vocabulary. Each scheme is then a **mapping table** (data, not code), and output is written by three **writers**, one per syntax: HTML `meta`/`link`, JSON-LD and Turtle.

Code grows with DITA's constructs, which the standard fixes. Schemes are open-ended, and each one costs a table.

The DITA content carries metadata generically through `<data>`, DITA's own typed extension point. A property written as `<data name="dct:spatial" value="…"/>` reaches every scheme whose table knows the term, with no change to any stylesheet. A branch of a map declares itself a data asset the same way, which settles the open half of OQ-13.

## 2. What the review found

**The epic as written builds about ten emitters.** Open Graph, Dublin Core, four JSON-LD shapes, `Dataset`, DCAT in two syntaxes, SKOS in two syntaxes, and ADMS.

- Each restates the same rules: parameter, then bookmeta, then topicmeta, then prolog; dates only with `govuk.dates`; no persons by default; licence only where it is known.
- Three need their own checker.
- #122 asks CI to assert that `Dataset` and the DCAT record "agree field for field". That test exists only because two transforms would compute the same values separately.

**The plugin already harvests in six places.** Book and prolog metadata are read separately by the footer, the cover, the print cover, the books step, the dates line and the search tags. Every new reader repeats the precedence rules.

**The real content is sparse** (checked 2026-10-05):

- The NHS Data Dictionary source has 9,895 topics whose only prolog metadata is `keywords`. There is no `category`, `critdates`, `author`, `data` or `resourceid`. Design 12 §5b assumed its generator emits `category`; this source does not. Type and status are carried by `title/@outputclass` (`element retired`).
- Those keywords are the title split into words ("6", "-", "8", "week"). Published as tags, they would be noise on ten thousand pages.
- The Open Referral UK fixture's bookmeta carries an author and an owner, nothing else.
- Pages built today carry no Dublin Core tags: DITA-OT 4.4.1's HTML5 output does not emit the ones 12 §7 refers to.

A missing value is therefore the normal case, and a generator that can write standard metadata elements is worth more than a plugin that learns one corpus's conventions (Section 9).

## 3. The three layers

| Layer | What it is | Grows with |
|---|---|---|
| 1. Harvest | One module (`xsl/metadata.xsl`) reads the merged map, the topic and the parameters, and applies the precedence and the gates once. It yields `govuk:record` elements: a neutral description of each thing. | DITA constructs |
| 2. Mapping tables | One XML file per scheme (`resource/metadata/*.xml`): which record kinds it covers, the type each becomes, neutral property to scheme property, value format, required or not. | Schemes: a file each |
| 3. Writers | One per syntax: `meta`/`link` elements, JSON-LD, Turtle. A writer knows nothing about any scheme; it walks a table. | Nothing |

The same records serve the page's head (written by the topic transform) and the site-level files (`dcat.jsonld`, `vocab/*.ttl`, written by the map transform). They can later serve `llms.txt` (#118), and the footer, the covers and the dates line, whose own harvests can move over when there is a reason to touch them. Their output is tested byte for byte, so they are not rewritten now.

## 4. The record

A record has a **kind**, an **identifier** (the thing's URL, when `govuk.site.url` is set), **properties** and **relations** to other records.

| Kind | One per | Becomes, for example |
|---|---|---|
| `publication` | build | `WebSite`; `dcat:Catalog`, or the single asset it declares |
| `asset` | branch of the map that declares a type (Section 6) | `dcat:Dataset`, `dct:Standard`, `dcat:DataService`, `adms:Asset`, `Dataset` |
| `page` | topic page; cover and utility pages | `TechArticle`, `WebPage`; Open Graph and Dublin Core tags |
| `scheme` | `glossgroup`, `subjectScheme` map | `skos:ConceptScheme`, `DefinedTermSet` |
| `term` | `glossentry`, `subjectdef` | `skos:Concept`, `DefinedTerm` |
| `step` | task step | `HowToStep` |
| `file` | resource-only reference to a data file | `dcat:Distribution` |
| `agent` | organisation (a person only under `govuk.metadata.persons=yes`) | `Organization`, `foaf:Organization` |

**Properties use Dublin Core terms as the neutral vocabulary.** DCAT and ADMS are built on them, and schema.org, Open Graph and SKOS map onto them cleanly. The core set, with the standard DITA source of each (first found wins, in the order shown):

| Property | From the DITA |
|---|---|
| `dct:title` | topic `title`; map `title` / `mainbooktitle`; `navtitle`; `glossterm` |
| `dct:description` | `shortdesc` / `abstract`; `booktitlealt`; map `topicmeta/shortdesc`; `glossdef` |
| `dct:language` | `@xml:lang` |
| `dct:publisher`, `dct:creator` | parameter `govuk.organisation`; bookmeta `organization`, `publisherinformation`; `author` (persons gated) |
| `dct:rights`, `dct:license` | `bookrights`; the Open Government Licence for official branding; `govuk.licence.url` |
| `dct:issued`, `dct:modified` | `critdates` `created` / `revised` (dates gated) |
| `dct:identifier` | `resourceid`; `bookid`; else the URL |
| `dct:subject` | `category`; `keywords` (filtered, Section 5) |
| `dct:audience` | `audience` |
| `dct:type` | topic type (task, concept, reference, glossentry); a declared type (Section 6) |
| `dcat:version` | bookmeta `vrm`; `edition` |
| `adms:status` | `importance="obsolete"`; outputclass token `retired`; `data` for the other states, `draft`, `completed` and `deprecated` (D-32) |
| *any prefixed name* | `<data name="prefix:term" value="…"/>` in bookmeta, topicmeta or prolog (Section 6) |

**Relations** come from structure, not from properties: `isPartOf` (the page's ancestors in the map, and the publication), `previous`/`next` (reading order), `hasPart` (a scheme's terms, a task's steps, an asset's files), `broader`/`narrower` (nesting), `related` (related links, relationship tables).

## 5. Rules applied once, in the harvest

These were restated in every issue; they now live in one place, and every scheme inherits them.

- **Order of sources:** a parameter, then bookmeta, then the map's topicmeta (which DITA cascades down the branch), then the topic's prolog. A missing value is omitted, never invented.
- **Dates** enter a record only when `govuk.dates` is on (#61).
- **Persons** enter only under `govuk.metadata.persons=yes`; otherwise the creator is the organisation (D-24.2).
- **Licence** is a URL or nothing: the Open Government Licence for official branding, else `govuk.licence.url`.
- **URLs:** identifiers and every URL-valued property need `govuk.site.url`. Without it they are omitted and the rest is still written. Nothing points at another origin unless the publisher wrote that URL.
- **Keywords as tags:** a keyword that is only a word of the page's own title is dropped, and duplicates are removed. A tag that repeats the title is not a tag. (Found in the Dictionary source, Section 2.)
- **The print document** carries no records (it is `noindex`).
- **Determinism:** records, properties and relations are in document order; nothing comes from the clock.

## 6. Carried by the DITA: `data`, and declaring an asset

**Any property.** `<data name="prefix:term" value="…"/>`, or with the value as content, is read from bookmeta, from the topicmeta of a map or topicref, and from a topic's prolog. The name is a prefixed term. The prefixes the shipped tables declare are `dct`, `dcat`, `adms`, `skos`, `foaf`, `org`, `vcard`, `schema`, `og` and `rdf`.

```xml
<topicmeta>
  <data name="dct:spatial" value="http://statistics.data.gov.uk/id/statistical-geography/E92000001"/>
  <data name="dct:accrualPeriodicity" value="http://publications.europa.eu/resource/authority/frequency/ANNUAL"/>
</topicmeta>
```

- A property reaches each scheme whose table maps it. A name that is not a term of a declared vocabulary is reported once per build as a warning and left out, so a misspelt name is not silent. A correct term that no enabled table maps is left out quietly (Section 12).
- The table says whether a property's value is a URI, a date or text. Authors do not mark it.
- This is the convention the toolkit already follows for `othermeta`, which it copies to `<meta>` tags unchanged.

**Declaring a data asset (OQ-13, decision 4).** A branch declares itself with `rdf:type` in the topicmeta of the submap or of the topicref that heads the branch:

```xml
<topicref href="maternity/overview.dita">
  <topicmeta>
    <data name="rdf:type" value="dct:Standard"/>
    <data name="dct:conformsTo" value="https://example.org/model"/>
  </topicmeta>
  …
</topicref>
```

- The value is a prefixed class (`dcat:Dataset`, `dcat:DataService`, `dct:Standard`, `adms:Asset`, `skos:ConceptScheme`) or a full URI.
- The branch becomes an `asset` record. Its landing page is the branch's first page. Its title and description come from that topicref. Properties it does not state are inherited from the publication.
- A publication with several declared branches is a catalogue of them. With exactly one, it is that asset. With none, nothing catalogue-shaped is written.
- The type is the publisher's statement and is never inferred.

**Why `data` and not the alternatives.** It is the carrier every other property already uses, so the declaration needs no mechanism of its own. An `outputclass` token is untyped and collides with styling. A `subjectScheme` binding cannot carry identifiers or other properties, so it would need `data` beside it; it remains the right tool for controlled values later. A manifest map would be a second source of truth.

## 7. A mapping table

One file per scheme. The shipped ones: `opengraph`, `dublincore`, `links` (canonical, `prev`/`next`, `alternate`), `schemaorg`, `dcat`, `skos`, `adms`.

```xml
<scheme id="schemaorg" syntax="json-ld" context="https://schema.org">
  <kind record="page" type="TechArticle">
    <property term="dct:title"       as="headline"      required="yes"/>
    <property term="dct:description" as="description"/>
    <property term="dct:language"    as="inLanguage"    required="yes"/>
    <property term="dct:modified"    as="dateModified"  format="date"/>
    <property term="dct:publisher"   as="publisher"     nested="agent"/>
    <relation name="isPartOf"        as="isPartOf"      target="publication" required="yes"/>
  </kind>
  <kind record="page" when="dct:type = 'task'" type="HowTo" as="mainEntity">
    <relation name="hasPart" as="step" target="step"/>
  </kind>
</scheme>
```

- **Row order is output order**, which gives JSON-LD a fixed property order without relying on map ordering.
- **`format`** names one of a few converters: `date`, `uri`, `locale` (`en-GB` to `en_GB`), `text`. A new converter is the only reason a table change needs code.
- **A `prefix` marked `optional="yes"`** is declared only in a graph that uses it, so a table can take on a vocabulary without adding a line to every file written before it did.
- **`required`** drives one checker for every scheme, in the build (a warning naming the record and the term) and in CI. It replaces the separate structured-data and DCAT checkers in #100 and #102.
- **`Dataset` and DCAT agree by construction**: both tables read the same `asset` record.

**Parameters select tables; they do not change.** `govuk.metadata=basic` enables `links`, `opengraph` and `dublincore`; `full` adds `schemaorg`; `govuk.dcat=yes` adds `dcat` and `adms`, and writes the catalogue files (D-24.6 stands). The switch for the SKOS files is settled in #103.

**A publisher's own vocabulary and table** ([#191](https://github.com/iStandUK/govuk-dita-plugin/issues/191), built in 1.5.0): for a departmental profile, say, the Cross-Government Metadata Exchange Model, or a concept system whose relationships have names. Two parameters name files, as `args.css` names a stylesheet, and no stylesheet changes.

- **`govuk.metadata.vocabularies`** names a file in `vocabularies.xml`'s format. Its vocabularies are added to the shipped ones, so a `data` name under a publisher's prefix is a known term, and a misspelt one in a closed vocabulary is still `GOVK011W`. A prefix the plugin already knows gains the terms listed and keeps its namespace.
- **`govuk.metadata.tables`** names a file holding one `scheme`, or a `schemes` element holding several, in the shipped format. Each carries its own `levels` (`basic`, `full`, `dcat`, `skos`), which for a shipped table is in `schemes.xml`; left out, a table is on wherever its syntax is written. Publisher tables are read after the shipped ones, so they add properties and take none away, and their prefixes are optional (above), so a file that uses none of a publisher's terms is unchanged.
- **A file that holds no vocabulary, or no table, is a warning** (`GOVK023W`, `GOVK024W`) and the build goes on, as for a stylesheet asset folder that is not there (`GOVK013W`).
- **A relative path is the working directory's.** DITA-OT gives a `file` parameter to Ant as written, and Ant's own base is the toolkit.
- **What stays out:** multiplicities and other OWL restrictions. An ontology is its own file, listed as a distribution (section 14).
- **The tables are trusted input.** A `meta` table writes into every page's head. The files are the publisher's own, named on the publisher's own command line, like `args.css`; the manual says to take one only from a source the publisher trusts.

## 8. What stays specific

Structure cannot be reduced to a property table, so there is a harvester per DITA structure, shared by every scheme:

| Harvester | Reads | Serves |
|---|---|---|
| Hierarchy | the map's nesting and reading order | `BreadcrumbList`, `isPartOf`, `prev`/`next`, `skos:broader` |
| Steps | `task` steps (`cmd`, `info`) | `HowTo` |
| Terms | `glossentry`, `glossgroup`, `subjectScheme` | `DefinedTermSet`, SKOS |
| Files | resource-only references with a data `format` | `dcat:Distribution`, `Dataset.distribution` |
| Assets | branches declaring `rdf:type` | DCAT, ADMS, `Dataset` |

The writers hold the syntax rules once each: JSON string escaping and nesting; Turtle prefixes and literals; which `meta` attribute a scheme uses (`property` for Open Graph, `name` for Dublin Core).

## 9. What a generator should write

The full guide for the developer of a source system, with a worked example that CI builds, is [docs/SOURCE-SYSTEMS.md](../docs/SOURCE-SYSTEMS.md). In brief:

A corpus produced by a tool gains most from the tool writing standard elements. For a data dictionary, per topic:

- `prolog/metadata/category`: the kind of thing (Class, Attribute, Data Element, Data Set). It already drives search filters (D-18) and now also `dct:subject`.
- `<data name="adms:status" value="retired"/>`, or `importance="obsolete"`, for retired items. A token on the title's `outputclass` is styling, not metadata.
- `resourceid` for an identifier that is stable across releases.
- `keywords` only for real synonyms and alternative names; never the title's own words.
- `critdates` only where the dates are true.

And in the maps:

- on the root map: the organisation, the rights and licence, the version;
- on each branch that is an asset (a data set specification, a model, a code list): `rdf:type` and its properties, as in Section 6.

## 10. Effect on the issues

| Issue | Was | Becomes |
|---|---|---|
| #99 `basic` | Open Graph, Dublin Core and link tags, coded | The harvest (publication, page, agent; hierarchy), the `meta`/`link` writer, the checker, and the tables `links`, `opengraph`, `dublincore`. S becomes M. |
| #100 `full` | four JSON-LD builders, own checker | The JSON-LD writer and the `schemaorg` table for the cover, pages and breadcrumbs. M becomes S–M. |
| #101 topic types | two more builders | The steps and terms harvesters; rows in `schemaorg`. S. |
| #102 DCAT | a stylesheet writing two files, own checker | The assets and files harvesters, the Turtle writer, the `dcat` table. No longer blocked. S–M. |
| #103 SKOS | a stylesheet writing two files per scheme | The `skos` table over the terms harvester; `subjectScheme` reading. S. |
| #122 `Dataset` | a builder, and a CI assertion that it agrees with DCAT | Rows in `schemaorg` over the `asset` record. XS. No longer blocked. |
| #123 ADMS | typing coded | The `adms` table. XS–S. No longer blocked. |
| #104 docs | per scheme | Also documents `data`, declaring an asset, and Section 9's guidance. |

Order: #99, #100, #101, then #102 with #122, then #103 with #123.

## 11. Risks

- **A table language that grows into a programming language.** Kept to kinds, properties, relations, four formats and one `when` test on a property's value. Anything more is a harvester, in code, with a test.
- **Generic output that is valid but meaningless.** The `required` rows and the fixtures hold each scheme to what its consumers need (12 §4); the manual states what comes from where.
- **Publisher-supplied `data` reaching the page head.** Values are escaped by the writer for its syntax, URI-typed values must parse as absolute URIs, and nothing is fetched. The content policy (#77) is unchanged.
- **Up-front cost.** #99 is larger than it was. The whole epic is smaller, and scheme eight costs a table.

## 12. As built: the foundation (#99)

What building `basic` settled, where the sections above left it open or a real build showed otherwise:

- **Misspelt, not merely unused.** `resource/metadata/vocabularies.xml` declares each prefix, its namespace and, for a closed vocabulary (`dct`, `dcat`, `adms`, `skos`, `rdf`), every term. A `data` name outside them is the warning (`GOVK011W`, once per name per build). A correct term that no enabled table maps, such as `rdf:type` before #102, is left out quietly. Warning on those would have made the worked example in `fixtures/source-system` warn for writing exactly what the guide asks for. The namespaces serve the Turtle writer and JSON-LD contexts later.
- **A page's own facts first.** A page record takes its properties from the entries above it in the map (nearest first), then from its prolog. It takes the remaining properties from the publication record, except those that describe one thing only: title, description, alternative title, identifier, type, subject, dates, version, landing page and status. The publication record reads parameters, then bookmeta, then the root map's topicmeta.
- **A topic's own dates only.** DITA-OT replaces a topic's `critdates` with bookmeta's. When the `critdates` in a topic's prolog came from the map (their `xtrf` is not the topic's file), the plugin reads the topic's own from its source file. A page therefore never claims the book's dates, and one with no dates of its own has none. The dates line, the sitemap and the harvest all use the same function (#189).
- **The table language** has three row types: `property` (a term, or `@id` for the record's address, or `@type` for the kind's type), `relation` (to a related record's address, or with `term` to one of its properties) and `value` (a constant). A row can say `format` (`uri`, `date`, `locale`, `text`), `required`, `repeat` (else the first value only), and for `meta`, the `attribute` (`property` for Open Graph, `name` otherwise). A kind's `when` tests `@role` (`cover`, `topic`, `utility`) or a property. `schemes.xml` lists the tables in output order, with the levels that enable each.
- **Relations** built now: `isPartOf` (the publication, then the entries above, outermost first), `section` (the top-level entry, for `article:section`), `previous` and `next`.
- **Two additions to the tables of #99:** `DC.creator`, which makes `govuk.metadata.persons` visible, and `rel="license"`.
- **`govuk.metadata` takes `basic` or `no`** until `full` has a table (#100); a level that enables nothing is refused rather than accepted silently.
- **The checks.** The cover's transform harvests every page once, and groups any warning by name or by table row, so a 10,000-page publication gets one warning per problem, not one per page. `tools/check_metadata.py` reads the same tables to check a built site, so it names no scheme either. CI proves the point by adding a row to an installed table and finding the tag.

## 13. As built: the JSON-LD writer and `govuk.metadata=full` (#100)

What building the second writer settled:

- **One block a page, an `@graph` of objects.** Each kind of the `schemaorg` table that describes the page contributes one object, so a topic's block holds a `TechArticle` and a `BreadcrumbList`. A kind that states no property is not written, so a page with no address has no `BreadcrumbList`.
- **Two new row types for a JSON-LD table.** `nested="agent"` on a property writes the nested record as its own object, by the table's kind for that record (`Organization`, or `GovernmentOrganization` when the agent says `dct:type` is `government`, which official and NHS branding do). `node="yes"` on a relation writes a reference to another node by address, `{"@id": …}`. A `list` row writes the records a relation names, then the record itself, as numbered `ListItem`s; a record with no address or no title is left out, so the positions are contiguous.
- **The writer is generic.** It names no type. CI proves that by failing if a stylesheet names `TechArticle`, `BreadcrumbList`, `WebSite` or `schemaorg`.
- **Written by hand, not through a map.** XPath maps do not promise an order, and row order is output order. Strings are escaped by one function that also escapes `<`, `>`, `&` and the line separators, so a value can never close the script element.
- **The checker reads the same rows.** `tools/check_metadata.py` parses the block and checks, for each kind of the table, that its object exists, that its `required` rows are present, that addresses are absolute and under the site URL, and that a list's positions run from 1 and end at the page. A second check is that a page has at most one block and the print document none.
- **The levels.** `basic` and `full` both enable the three `meta`/`link` tables; `full` adds `schemaorg`. A `data` property reaches the block only through a row that maps it.

## 14. As built: assets, the graph writer and `govuk.dcat` (#102)

What building the catalogue settled, where the sections above left it open or a real build showed otherwise:

- **A submap cannot carry the declaration.** DITA-OT drops the `topicmeta` of a `mapref`, and of the submap file's root, when it resolves the reference; only the submap's entries remain. A declaration lives on a topicref, a `topichead` or a `topicgroup`, so a submap is declared by wrapping its `mapref` in a `topicgroup`. (Section 6 said "the submap or the topicref".)
- **The title and description fall back to the landing page's** when the entry has none, so a wrapper needs neither.
- **An asset's identifier is the address it states as `dct:identifier`, else its landing page's.** This is the rule #103 extends to terms.
- **A distribution is a resource-only reference inside the branch** whose file has a known data type, taken from its extension, else its `format`. DITA-OT copies such a file to the output at its path, which is the download address. A reference to a file above the map (`../`) is left out.
- **A table of syntax `rdf` is walked into subjects, then written twice.** The walker follows a table's rows for a record and for every record the rows nest or relate, and yields a list of subjects whose values are literals (with a datatype) or references. JSON-LD and Turtle are small serialisers over that list, so they cannot differ. An independent RDF library reads both and finds the same graph (68 triples for the fixture).
- **Tables merge.** Every `rdf` table gives a subject its values, so ADMS (#123) writes into the same files without a second writer. `schemes.xml` enables `dcat` by `levels="dcat"`, switched on by `govuk.dcat` and not by `govuk.metadata`.
- **The catalogue is the publication when there are several assets** (the `publication` record carries `assets="many"`), and the asset alone when there is one.
- **Three new rows:** `node="yes"` makes a value a reference by address, `datatype` types a literal, and `nested` and a relation add what they name to the graph.
- **Messages:** `GOVK017W` (a type the record cannot write), `GOVK018W` (nothing declared), `GOVK019W` (a required property empty). The message template reads its context node, so the findings are elements, not strings.
- **Not built:** SHACL validation against the Cross-Government Metadata Exchange Model's shapes. The mandatory set is checked from the table's `required` rows, in the build and in `tools/check_metadata.py`, and the parse and agreement of the two serialisations in `tools/check_rdf.py`. SHACL would add a dependency for a check the table already makes; revisit if a target catalogue publishes shapes beyond the mandatory set.
- **Text has no language tag.** DCAT harvesters prefer one; the record is written without, as the first delivery.

## 15. As built: steps, terms and the main entity (#101)

- **A page's main entity is a relation.** A page record gains `mainEntity`: a how-to for a task, a term for a glossary entry, the scheme of its terms for the generated glossary. The `schemaorg` table nests it with `<relation name="mainEntity" target="…" nested="yes"/>`, so `HowTo`, `DefinedTerm` and `DefinedTermSet` are rows of the table and no new writer.
- **Two small writer changes.** A relation row may now nest what it names (it could only reference it), and a `repeat="yes"` row is always an array, even of one, because consumers of `step` and `hasDefinedTerm` expect a list. `keywords` is therefore an array even for one keyword.
- **Steps.** A step's name is its `cmd`, its text its `info`, else the command. A task with no step has no how-to. Only `task` topics, by their own type; a specialisation is not.
- **Terms.** A term is a `glossentry`'s term and definition, with the acronym, abbreviation, short form and synonym as alternative names (`dct:alternative`). It has an address only when it has a page of its own, so the terms on the generated glossary page have none; #103 decides identifiers, for SKOS.
- **A ceiling of 500 terms.** The generated glossary already shows every term, so a block of them roughly doubles the page. Above 500 the set is left out whole, because a partial set would be wrong, and `GOVK020W` says so. The constant is in the stylesheet; make it a parameter if a publisher asks.
- **`HowTo` is written for its accuracy, not for results.** Google withdrew its how-to results in 2023; no search feature currently rewards it. The manual says so.
- **The title of the set is the page's**, so it follows the language of the build.

## 16. As built: `Dataset` from the asset record (#122)

- **Rows of the `schemaorg` table over the record `govuk.dcat` already reads.** A `kind record="asset" when="rdf:type = 'dcat:Dataset'"` gives `Dataset`, and a `file` kind gives `DataDownload`. No stylesheet change beyond attaching the asset to its landing page. The old "agree field for field" assertion is not needed, since the two read one record; CI still compares the two on a fixture, because that is the claim.
- **Where it is written.** The asset is a main entity of the page at the asset's landing path, alongside a how-to or term the same page may have. A page whose asset is not a dataset (a standard, a service) gets none, because the kind's `when` does not apply.
- **It does not need `govuk.dcat`.** `Dataset` belongs to `govuk.metadata=full`; the catalogue files belong to `govuk.dcat`. A publisher may want one without the other.
- **A file states its media type twice**, as the address DCAT wants (`dcat:mediaType`) and as the text schema.org wants (`schema:encodingFormat`).
- **An asset is part of the publication**: the record carries an `isPartOf` relation to it, which `Dataset.isPartOf` reads.
- **Not mapped:** `spatialCoverage`. The declared `dct:spatial` is an address in a gazetteer, and schema.org expects a place. Revisit if a publication needs it.

## 17. As built: ADMS, and a graph that does not need to know how it is connected (#123)

- **A table says more about a record in a second kind.** The ADMS table does not repeat what the DCAT table has said of an asset; it adds `dct:type`, `adms:status`, `dct:references` in one kind, and `dct:isPartOf` the catalogue in another. The walker applies every kind of a table that applies to a record, not the first, and merges the values.
- **The graph is every record reachable from the roots**, each described by every table that has a kind for it. The first version followed a table's own rows from record to record, so a table with no row from the catalogue to its members (the ADMS table) never reached them. A table now describes only the records it has kinds for, and needs no knowledge of how they connect.
- **Retired is neutral in the harvest and ADMS's in the table.** An asset is retired when its entry or its first topic says so (`importance="obsolete"`, or a `retired` token on the outputclass); the record states `retired`, and the table's `map="retired=…/Withdrawn"` turns it into the ADMS status. A status the map states itself wins. `Withdrawn` is the choice for a retired part of a dictionary; `Deprecated` would say it is still valid but superseded, which is not what retired means there.
- **`dct:isPartOf` only where there is a catalogue.** An asset says whether it is one of several (`members`), so a lone asset is part of nothing and no reference dangles.
- **`dct:type` is an address,** from the publisher's own list of kinds (a logical model, a data set specification, a code list), because ADMS expects a concept; the table does not accept free text there.
- **The shape of the NHS Data Model and Dictionary** is the fixture `dictionary.ditamap`: one catalogue, a logical model and specifications that conform to it, none a dataset, one retired.

## 18. As built: SKOS vocabularies and the addresses of terms (#103)

- **Its own switch, `govuk.skos`,** apart from `govuk.dcat`. A catalogue says what a publication holds; a vocabulary says what its words mean. A glossary site wants the second without declaring any asset, so the two are independent, and both need `govuk.site.url`.
- **Three sources, one file pair each:** the generated glossary (every entry), each `glossgroup` (its entries; an entry is in the glossary's file as well), and each `subjectScheme` map. A resource-only `mapref` takes a scheme map out of the merged map but leaves its file in the build's working folder, so the harvester finds scheme maps there, by their root element, and not in the map.
- **A term's address, in order:** an absolute address the source states (`resourceid appid`, or `dct:identifier`, the amendment found by checking the design against ContSys); its page's address; for a glossary entry with no page, an anchor on the glossary page; in a subject scheme, the key as a fragment of the vocabulary file. The page a stated address is described on is its `foaf:isPrimaryTopicOf`. Two terms stating one address are `GOVK021W`. **Amended in 1.5.0 (D-32, section 19):** the order is the same for every kind of term, so a `subjectdef` whose `@href` points at a page takes the page's address before its key, and takes a stated address from its own `topicmeta` or from the topic it points at.
- **Anchors on the glossary page.** The glossary had none, so a term had no address to point at. Every heading now has `gl-` and the entry's id, numbered if a second entry has the same id. The glossary page and the vocabulary read one list, so they cannot disagree, and a reader gains deep links.
- **Language.** SKOS labels carry the language of what they label (`lang="yes"` on a row, written as `@en-GB` in Turtle and `@language` in JSON-LD).
- **A term is a record in each file it is in,** with that file's scheme as its only `inScheme`, so no file holds a bare, unlabelled scheme.
- **`hasTopConcept` and `topConceptOf`** are written for the top of a subject scheme's hierarchy; a glossary is flat and has none.

- **Built since, in 1.5.0 (section 19):** concepts from `concept` topics typed `skos:Concept` in a scheme the map declares, with `skos:broader` and match links stated in `data` ([#263](https://github.com/iStandUK/govuk-dita-plugin/issues/263)). **Not built:** `org:Organization` records from registers, which the issue left out of scope.
- **The vocabulary checks** are `tools/check_metadata.py` (both files, required labels, references that name a concept in the file, a hierarchy that agrees from both ends) and `tools/check_rdf.py` (the files parse and are the same graph).


## 19. As built: what a vocabulary carries beyond its labels (1.5.0)

Found by publishing a draft Open Referral UK classification of 258 concepts in three subject schemes, and built as the issues it raised.

- **`data` reaches the vocabulary records** ([#293](https://github.com/iStandUK/govuk-dita-plugin/issues/293)). Section 4 says any prefixed `data` name is a property of the record it describes, but the vocabulary harvesters read `data` only for a stated address and a retired status. A term now carries the `data` of its `subjectdef`'s `topicmeta` or its glossary entry's `prolog`, and a scheme that of the scheme map's own `topicmeta` or the `glossgroup`'s `prolog`, after what the harvest reads from the structure, so a title or description the source states in the ordinary way still comes first. The table decides what is written, as for a page.
- **A misspelt name in a scheme map is reported.** The merged map holds a scheme map's `subjectdef` entries but not its own `topicmeta`, and the pages' check does not run under `govuk.metadata=no`, so the vocabulary check reports (`GOVK011W`) the names the pages' check has not.
- **The SKOS notes are rows** ([#296](https://github.com/iStandUK/govuk-dita-plugin/issues/296)). `vocabularies.xml` declared `skos:scopeNote`, `example`, `note`, `editorialNote`, `historyNote` and `changeNote`, so an author could write them without a warning, and no row wrote them. All six are now repeatable text in the concept's language. The issue asked for four; the other two were the same quiet loss.
- **Status is four words, not one** ([#297](https://github.com/iStandUK/govuk-dita-plugin/issues/297), D-32). `draft`, `completed` and `deprecated` join `retired`, mapped to the ADMS status vocabulary (`UnderDevelopment`, `Completed`, `Deprecated`, `Withdrawn`) in the `skos` and `adms` tables alike, for a concept, a scheme and a declared asset. They are stated in `data`; only `retired` is also read from `outputclass` and `importance`, and only that demotes a page in search (D-18).
- **A scheme's version and dates** are `dcat:version`, `dct:issued` and `dct:modified` rows of the scheme kind, read from `data` in the scheme map's `topicmeta`. A stated date is written whatever `govuk.dates` says: the gate is for dates the build would otherwise take from `critdates`, which batch tools stamp, and a `data` element is the publisher's own statement.
- **Optional prefixes.** Those rows need `dcat` and `xsd`. Declared outright they would add two lines to every vocabulary file a 1.4 build writes, so the table marks them `optional="yes"` and the vocabulary writer declares them only in a file that uses them (`govuk:md-rdf-prefixes-used`). CI asserts that a vocabulary with no version or date has the four prefixes it always had.
- **The publisher's own vocabulary and table** ([#191](https://github.com/iStandUK/govuk-dita-plugin/issues/191)) are built as section 7 now describes. Two things were found on the way. The tables of a writer are different documents, the publisher's a tree the stylesheet builds, so a path over them (`$schemes/prefix`) does not keep their order; the prefixes are now taken table by table. And the catalogue writer uses the same optional-prefix rule as the vocabulary writer, which changes nothing for the shipped tables, none of whose `dcat` prefixes is optional.
- **One concept, one address** ([#294](https://github.com/iStandUK/govuk-dita-plugin/issues/294), D-32). A `subjectdef` that points at a topic with `@href` is the concept that topic describes. Its address is, in order, the one its own `topicmeta` states, the one the topic states, the topic's page when the navigation reaches it, and its key. The page is linked as `foaf:isPrimaryTopicOf` only when it is not the address. This changes what a 1.4 build wrote for a `subjectdef` with an `@href`, and the manual says so beside the address rules.
- **Written once.** What the `subjectdef` does not say it takes from the topic: label from the title, definition from the short description, keywords from the prolog. A scheme map over topics then holds keys, `@href`s and nesting, and nothing that can drift. Before, a `subjectdef` with no `navtitle` was labelled with its key.
- **Keywords are what the publisher says they are** (`govuk.skos.keywords`, D-32). `alt`, the default, writes them as `dct:alternative`, which the table maps to `skos:altLabel`; `hidden` writes `skos:hiddenLabel`, a new row; `no` writes none. A keyword that repeats the label or another keyword is dropped, because SKOS has a concept's labels pairwise disjoint. The default follows the guide for source systems, where a keyword is a synonym, a former name or a plural.
- **Two sources, not two sightings.** `GOVK021W` counted terms that state one address. A `subjectdef` and the topic it points at now share one, as do two schemes that hold the same concept, so the check counts distinct sources (the topic, or the `subjectdef` when it has none).
- **Concepts that are topics, in a scheme the map declares** ([#263](https://github.com/iStandUK/govuk-dita-plugin/issues/263)). A topic is a concept when it says so (`rdf:type` `skos:Concept`, in its `prolog` or in the `topicmeta` of the entry that makes it a page), and its scheme is the nearest entry above it that says `rdf:type` `skos:ConceptScheme`, else the map when its `topicmeta` or `bookmeta` does. Nothing is inferred: the page that heads a scheme, and any page under it that says nothing, is not a concept, and a concept under no declared scheme is reported (`GOVK025W`) and published nowhere. The same declaration is an asset declaration under `govuk.dcat` (section 6), so a taxonomy is catalogued and its concepts published from one statement. The `dcat` table declared no `skos` prefix, so the type of such an asset was written as an address that is not one (`<skos:ConceptScheme>`); it now declares `skos`, `org`, `schema` and `og`, the other vocabularies a declared type may come from, each optional, so a record that names none of them is unchanged.
- **The hierarchy is stated, and written from both ends.** `skos:broader`, `skos:narrower` and `skos:related` are `data` whose value is the other concept's address. The harvest reads each concept once, with the relations it states, then writes each scheme with every relation said by both concepts, because SKOS has broader and narrower as inverses and related as symmetric, and the vocabulary checker requires a hierarchy to agree. A concept with nothing broader is a top concept, in a scheme that has a hierarchy at all; a scheme that states none is flat, as a glossary is. Two keys over the concepts make the inverse a lookup and not a scan, for a system of thousands. A broader or narrower value that names no concept of the scheme is `GOVK026W` and left out: within a file the checker wants every such reference to name a concept in it, and across schemes SKOS has `broadMatch`.
- **Related and the matches are also rows.** `skos:related`, `exactMatch`, `closeMatch`, `broadMatch`, `narrowMatch` and `relatedMatch` are properties of the term kind, written as stated, so they work for a `subjectdef` and a glossary entry too. A related concept outside the scheme is a reference and never a node: a relation row would have typed it a concept, with no label.
- **One set of rules, read by both transforms** (`metadata-terms.xsl`). The page's transform needs a concept's address and its scheme's file name for the page's head; the map transform needs them for the files. They are the same functions. Two things had to be learnt for that. A page's transform reads the merged map as a document of its own, so an entry cannot be compared by identity with one found another way, and each entry above a page is asked what it declares. And the merged map holds a scheme map's `subjectdef`s but not the scheme map's own element, so its name and address are read from the scheme map's file in the working folder, found by the same path its source has from the root map's (`@xtrf`).
- **A scheme's file name** is the declaring entry's first key, its `id`, its topic's file name or its title; for the map, its `id` or its file name. It has to be something both transforms can work out from the merged map alone. Two vocabularies with one name are `GOVK027W`: the first is written. That check covers every vocabulary, the glossary's groups and the subject schemes included, which were not checked for it before.
- **A page is about its concept** (D-32). With `govuk.skos=yes` the page record of a concept's page gains the concept as its `mainEntity`, the relation section 15 added for a glossary entry, for a concept topic and for the topic a `subjectdef` points at alike; the `schemaorg` table's `DefinedTerm` gains its address, its page (`url`) and its scheme (`inDefinedTermSet`). **The `@id` question:** when the source states an address, the `DefinedTerm` has it and the page has its own, two nodes. When it states none, the concept's address in the vocabulary is the page's, and giving the `DefinedTerm` that `@id` would make one node both a `TechArticle` and a `DefinedTerm`; so it is written without an `@id`, nested in the page that is about it, as a glossary entry's term always has been. A reader who needs the address has the vocabulary file, which the page links.
- **Related, from relationship tables and links** ([#295](https://github.com/iStandUK/govuk-dita-plugin/issues/295)). Section 4 has `related` come from related links and relationship tables; only a glossary entry's links were read. Now a row of a `reltable` relates each entry of a cell to each entry of every other, and a link an author writes from one term's topic to another's relates the two, for a subject scheme and for a declared scheme alike. An end of a pair is named as its source names it, by topic and by key, because preprocessing resolves a `keyref` to an `@href` only when the key has one; each scheme then looks its own terms up under both, in two maps, so a publication with thousands of concepts and thousands of pairs is not a scan of one against the other. `skos:related` is written by both terms, and a pair with an end outside the scheme writes nothing, so a table that also links concepts to ordinary pages is harmless. The links the build itself adds to a topic from the map's hierarchy are not read: they are told from an author's by `@mapclass`.
- **Finding the files** ([#298](https://github.com/iStandUK/govuk-dita-plugin/issues/298), D-32). #103 linked the glossary's files from the glossary page and from a glossary entry's page, and nothing linked a subject scheme's. Now the cover links every vocabulary's two files (`rel="alternate"`, with the scheme's title, since several links of one type differ only in their address), the page of each concept links its own (above), and `llms.txt` lists them under a `Vocabularies` heading before `Optional`, with a scheme's description. The cover and the index read one list, in the order the files are written. The sitemap is unchanged: it lists pages. `check_metadata.py` now requires the cover to link every vocabulary file a site has, and none it has not.
- **The PDF carries no vocabulary** ([#299](https://github.com/iStandUK/govuk-dita-plugin/issues/299), D-32). The issue proposed a spike to choose between attaching the files to the PDF, writing their address into its XMP, and saying that it has neither. The third was chosen without the spike, and the manual says so in the vocabularies section and in the PDF topic. Nothing changed in the plugin or in DesignSystemPDF.

## 20. As built: addresses without the extension (#212, D-33)

A page's address is made in one place. `govuk:md-ref-path` gives the page a topicref renders, relative to the site root and with the output extension; it stays that, because it is also how pages are matched to records and to data assets. `govuk:md-page-path` turns it into the path a page is *known by*, and `govuk:md-page-id` puts the site URL in front. With `govuk.site.extensionless=yes` the first drops the extension and gives the home page the empty path; with `no` it returns its argument.

- **Every page-valued address asks it:** the page record's own `@id` (so the canonical link, `og:url` and the JSON-LD's `@id` and `url`), the records of a page's neighbours and parents (so `rel="prev"`, `rel="next"` and the breadcrumb), the page of a glossary entry or a concept (so the SKOS and catalogue addresses that are a page's), the glossary scheme's address and the anchors beneath it, and, in `map2govuk-cover.xsl`, every `<loc>` of the sitemap and every address in `llms.txt`.
- **Files are not pages.** `govuk:md-id` still builds the address of a vocabulary, a distribution or an image, and keeps its extension. A page's `path` attribute, which records match on, is the file path in both modes.
- **The home page is the root,** which is the publication's own address. The cover's JSON-LD already took its `@id` and `url` from the publication, so nothing was written twice; the canonical link and `og:url` now equal them.
- **Nothing relative moves.** The links between pages, and the visible previous and next, still name the files.
- **Checked** by building the metadata fixture both ways. The default output is byte-identical to the build before the parameter, for the fixture and for the manual; the extensionless build has no address that ends in `.html` in a page, the sitemap, `llms.txt` or a vocabulary; and `check_metadata.py --extensionless` accepts it where the checker without the flag rejects it, and the other way round.
