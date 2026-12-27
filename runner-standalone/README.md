# Standalone Jakarta EE 11 specification TCK runners

Jakarta EE 11 Web Profile certification requires, besides the Platform TCK
catalog in `runner-webprofile/`, a passing run of the independently published
TCK of each required component specification. This tree gathers those runners
so the whole certification effort lives in one repository.

Run a single TCK (default ports 8080/8443/8005/1527; one at a time):

```shell
runner-standalone/run-standalone-suite.sh concurrency
```

The Derby port is overridable everywhere through `-Dtck.derby.port`; the
`concurrency`, `data`, `servlet`, `pages`, `rest`, `websocket`,
`transactions`, `faces-old`, and `security-old` runners additionally accept
`-Dtomee.http.port`, `-Dtomee.https.port`, and `-Dtomee.shutdown.port`
(`transactions`, `faces-old`, and `security-old` also `-Dtck.harness.log.port`
for their JavaTest listeners), so they can run next to another harness
instance. The `mail` runner starts no TomEE; its embedded James takes
`-Dtck.smtp.port`, `-Dtck.imap.port`, and `-Dtck.control.port` (defaults
1025/1143/11300, selected free by the script like the others). The
`validation`, `cdi`, and `cdi-ee` runners parameterize only the HTTP and
shutdown ports (`-Dtomee.http.port`/`-Dtomee.shutdown.port`); their
arquillian.xml pins no `httpsPort`. The source-reactor runners security,
authentication, and faces still assume the fixed TomEE ports.
Overriding the ports matters beyond convenience: the Arquillian remote
adapter attaches to whatever server already answers on the configured http
port, so a leftover or foreign TomEE on 8080 silently absorbs the
deployments. `tck.derby.port` propagates into the staged `tomee.xml`
datasources, so a full side-by-side run overrides it together with the
TomEE ports.

The `rest` runner reserves port 8080 for the TCK instead of giving it to
TomEE. Its `SeBootstrapIT` tests boot their own embedded Jetty on the
SeBootstrap default port the spec mandates and cannot be pointed elsewhere,
so the runner selects TomEE's HTTP port around 8080 and leaves it free.

`TOMEE_CLASSIFIER` selects the distribution, default `plume`; it accepts
`plume`, `webprofile`, `microprofile`, and `plus`, and the script rejects
anything else. The three source-reactor runners (`security`, `authentication`,
`faces`) carry it into the `tomee-remote` profile they inject into the
downloaded TCK, so it reaches those suites too. The recorded result counts
below were taken on the distribution each row names; apache/tomee validates
the Security TCK against Plus.

`TOMEE_VERSION` selects the TomEE build to test, typically one
`environment/tomee/build-tomee.sh` produced from a tag or branch. Unset, the
pom's snapshot version applies.

The default Maven build compiles these modules but runs nothing; execution
requires `-Dtck.standalone=true` (the script passes it).

The JavaTest-harness suites (`transactions`, `security-old`, `faces-old`,
`mail`)
report through the JT Harness work/report directories instead of surefire.
After each run (red or green) `run-standalone-suite.sh` converts the harness
text report into JUnit XML under the module's `target/surefire-reports/` via
[javatest-report-to-junit.sh](javatest-report-to-junit.sh), embedding each
failed test's `.jtr` harness log in its `<failure>` element, so CI's junit
ingestion shows per-test results and failure logs alongside the archived
HTML report.

Every wired runner applies the reviewed known-gap exclusion list from
[exclusions/](exclusions/README.md) by default, so a default run is expected
green and a failure is a regression. Pass
`-Dtck.exclusions.file=.../exclusions/none.txt` (or `=none` for the
TestNG-based runners) to collect the full compatibility baseline instead.
The excluded gaps are triaged centrally in
[KNOWN_ISSUES.md](../KNOWN_ISSUES.md).

## Status per required Web Profile 11 specification

Dates refer to runs against the TomEE Plume snapshot on Java 21. The failure
counts are the recorded full-baseline results that the exclusion lists were
derived from; with the default exclusions applied these suites run green.

| Specification | TCK source | Runner | Status |
|---|---|---|---|
| Annotations 3.0 | EFTL zip (installed as `jakartatck:jakarta-annotations-tck:3.0.0`) | `annotations` | **Passes** (signature test) ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24) |
| Dependency Injection 2.0 | EFTL zip (installed as `jakarta.inject:jakarta.inject-tck:2.0.2`) | `di` | **Passes 50/50** on OpenWebBeans via the CDI SE API ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24) |
| CDI 4.1 (core) + Interceptors 2.2 (non-EJB half) | `jakarta.enterprise:cdi-tck-core-impl:4.1.0` | `cdi` | **1,228 tests, 0 failures with the 79 reviewed exclusions; mandatory CDI API signature test (`cdi-api-jdk17.sig`) passes** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). The exclusions cluster in the CDI 4.1 build-compatible-extensions feature (build-compatible extensions plus the Method Invokers the TCK registers through them) — OpenWebBeans 4.1 ships no `BuildServices` provider — to triage upstream. The runner carries the apache/tomee `tck/cdi-tomee` OpenWebBeans overlay (`strictDynamicValidation`, spec-default `defaultBeanDiscoveryMode=ANNOTATED`, TomEE-aware `Beans` porting SPI) shipped through the porting jar in `org.jboss.cdi.tck.libraryDirectory` |
| CDI 4.1 (EE integration) + Interceptors 2.2 (EJB half) | `jakarta.tck:cdi-tck-ee-impl:11.0.3` | `cdi-ee` | **1,633 tests, 0 failures with 104 reviewed exclusions** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24); 103 since 2026-12-27 (needs the 4 GB server heap configured in its arquillian.xml). Same OpenWebBeans 4.1 build-compatible-extensions gap as the core suite plus EE-integration issues; carries the same OpenWebBeans overlay and porting SPI |
| Concurrency 3.1 | `jakarta.enterprise:jakarta.enterprise.concurrent-tck:3.1.1` | `concurrency` | **Passes 197 tests, 0 failures, 0 errors, 14 skipped (the TCK's own skips), signature test included, no exclusions** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). The runner sets `openejb.environment.default=true` (declares the `java:comp/Default*` resource-env-refs the TCK injects via `@Resource(lookup=…)`; without it they silently inject `null`), adds a `beans.xml` per WAR so OWB activates the TCK's `@Priority` `AsynchronousInterceptor` (both mirroring apache/tomee `tck/concurrency-standalone`), and stages the Derby engine jar for the tx tests' embedded `@DataSourceDefinition` |
| Data 1.0 | `jakarta.data:jakarta.data-tck:1.0.2` | `data` | **Passes: 99/99**, signature test included, no exclusions ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24; the 36 `EntityTests` methods excluded before pass since TOMEE-4738). Runs the 1.0.2 certification service release (1.0.1 plus the full `EntityTests` deployment, jakartaee/data#979); since 1.0.1 it gates keyword-support assertions on `jakarta.tck.database.type=RELATIONAL` (set on the container JVM via `catalina_opts`) and rewrites the enum-sort entity. The runner's archive processor completes the TCK deployments the way a Jakarta Data runtime is expected to (adds the missing sibling classes, a `persistence.xml` on `java:comp/DefaultDataSource`, and a `beans.xml` with `bean-discovery-mode="all"` so `@Repository` interfaces are scanned and materialized — mirroring apache/tomee `tck/data-standalone`); `java:comp/DefaultDataSource` is defined explicitly on embedded Derby in the module's `tomee.xml` so the persistence unit runs there rather than auto-linking to the network-Derby datasources. |
| RESTful Web Services 4.0 | EFTL zip (installed as `jakarta.ws.rs:jakarta-restful-ws-tck:4.0.1`) | `rest` | **2,802 tests, 0 failures, 128 skipped with one reviewed exclusion** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24) (the skips are the TCK's own `@Disabled` tests) against TomEE's CXF, with the CXF client driving the client half of every test; the signature test passes. The runner sets `openejb.jaxrs.fail-on-constrainedto=false` in the server JVM (spec-required tolerance of bundled `@ConstrainedTo(CLIENT)` providers; TomEE's strict default rejects the deployment) and pins the CXF client to the `HttpURLConnection` conduit via `org.apache.cxf.transport.http.forceURLConnection=true` (the async conduit's no-entity handling — upstream CXF-9039 — otherwise fails the `getLength()`/`hasEntity()` assertions). The one exclusion of that run is gone: a `PUT` to a path no resource matches answers 404 instead of 405 since TOMEE-4659 (apache/tomee#3256) |
| Servlet 6.1 | EFTL zip (installed as `jakarta.tck:servlet-tck-runtime:6.1.1`) | `servlet` | **Passes: 1,716 tests, 0 failures, 8 skipped, no exclusions** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). The harness is complete: slf4j-simple resolves at the TCK-derived version, the TCK's bundled client certificate is trusted and mapped (both client-cert tests pass, including the https-targeted deployment via a metadata observer reporting the TLS port), cross-context dispatch is enabled and the STRICT_SERVLET_COMPLIANCE subset (`alwaysAccessSession`, `contextGetResourceRequiresSlash`, `useRelativeRedirects`, session activity checks) applied through a `conf/context.xml` overlay, request trailers allowed on the HTTP connector, and the global `conf/web.xml` overlay drops TomEE's UTF-8 encoding pins and adds the `ja`->`Shift_Jis` locale mapping the spec tests expect. |
| Pages 4.0 | EFTL zip (installed as `jakarta.tck:jakarta-pages-tck:4.0.0`) | `pages` | **Passes 682/682 (0 failures, 0 errors, signature test included, no exclusions)** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). Needs the Central `jakarta.tck:common`/`signaturetest` support line at 11.1.1 with sigtest 2.6 (the TCK pom's own pins depend on the unpublished JavaTest harness), and the overlay removes TomEE's global UTF-8 default encodings from conf/web.xml because the TCK asserts the spec default ISO-8859-1. Its TomEE/Derby ports are overridable (`tomee.http.port`, `tomee.https.port`, `tomee.shutdown.port`, `tck.derby.port`) to run beside another harness instance |
| Validation 3.1 | EFTL zip (installed as `jakarta.validation:validation-tck-tests:3.1.1`) | `validation` | **Passes: 1,050 tests, 0 failures, no exclusions, signature test included** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24) against the `jakarta.validation` packages the Plume distribution ships. Needs AssertJ 3.7.0 pinned (the published TCK jar is compiled against its covariant signatures) |
| WebSocket 2.2 | EFTL zip (installed as `jakarta.tck:websocket-tck-spec-tests:2.2.0`) | `websocket` | **Passes 737/737, no exclusions** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24) against Tomcat's WebSocket implementation, driven through the `tomcat-websocket` client container; the signature test passes. The negative-deployment classes run and pass: an invalid server endpoint aborts the whole webapp deployment as the spec requires, and the runner's Arquillian extension (`NegativeDeploymentToleranceObserver`) tolerates the deployment failure so each client probe still runs. The same extension registers the TCK's no-op extensions with the client container (`TckExtensions`), as Tomcat's own TCK runner does |
| Security 4.0 | Source reactor zip 4.0.1 | `security` (Maven module) | **26 app modules plus the signature test: 133 tests, 0 failures, no exclusions** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). The runner downloads and patches the reactor, injects a tomee-remote profile (including the `trustStore.path`/`trustStore.password` properties the OpenID modules' keytool steps read), and drives every module through the Maven invoker. The signature test passes against `org.apache.tomee:jakartaee-api`, the artifact whose `-tomcat` repackaging the distribution ships. The runner drives the reactor's modern Arquillian app modules plus the signature test; the reactor's legacy JavaTest `old-tck` module is run by the separate `security-old` runner (row below). |
| Security 4.0 (legacy old-tck) | Source reactor zip 4.0.1 (old-tck built from bundled sources) | `security-old` (Maven module) | **Passes 83/83 (0 failures, 0 errors, no exclusions)** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). The legacy JavaTest half exercises ~65 `com.sun.ts.tests.securityapi` Client classes across the idstore (in-war, database, LDAP), ham (HTTP authentication mechanism) and securitycontext trees. It deploys through the TCK's own `tomcat` handler (WAR copy into `webapps/`) against a TomEE instance the runner provisions and starts itself, alongside a Derby network server (the `DatabaseIdentityStore` tree looks up `jdbc/securityAPIDB`, seeded by the harness' `init.derby`) and an embedded UnboundID LDAP server (started in-process by the harness on `ldap://localhost:11389`). The first run builds the old-tck bundle from source (cached in `target/`). Single test dir: `-Dtck.test=com/sun/ts/tests/securityapi/...` |
| Authentication 3.1 | Source reactor zip 3.1.2 | `authentication` (Maven module) | **10 Web Profile modules plus the signature test: 105 tests, 0 failures with one reviewed exclusion** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). The spi module registers the TCK's test `AuthConfigProvider` under Tomcat's JASPIC app-context naming (`Catalina/localhost /spitests_servlet_web`), so `ServletProfileSPITest` runs against Tomcat's `AuthConfigFactory` and passes 56 of its 57 assertions; the runner patches the GlassFish-style app-context-ids in `spi/common/ProviderConfiguration.xml` and pins the matching `logical.hostname.servlet` (jakartaee/authentication#220). The single exclusion, `ServletProfileSPITest#CheckMsgInfoKey`, is a TCK challenge (jakartaee/authentication#219) that hard-codes a Jakarta Authorization (JACC) requirement the Web Profile does not mandate; jakartaee/authentication#253 proposes to restore the `servlet.is.jsr115.compatible` switch of the old TCK, and with it set to `false` all 57 tests pass on Plume. The signature test passes against `org.apache.tomcat:tomcat-jaspic-api` (the distribution's `lib/jaspic-api.jar`), with `tomcat-catalina` on the module classpath because Tomcat's `AuthConfigFactory` hard-references its default factory implementation. EJB/JACC/SOAP modules are outside the Web Profile scope |
| Faces 4.1 | Source reactor zip 4.1.2 | `faces` (Maven module) | **Runs: modern Arquillian modules (faces22/23/40/41) plus the Chrome/Selenium `old-tck-selenium` modules (ajax, commandLink, protectedViews) — 298 tests, 0 failures, 0 errors, 17 skipped** on Plume's Mojarra, with `exclusions/faces.txt` applied ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). Three methods of `Spec1260IT` are excluded since, and `Issue2162IT` is re-enabled, like the five CDI implicit-object classes (OWB-1475), which makes 301 tests; all six pass in main-tck-pipeline #37. The 5 excluded classes are three accepted TCK challenges (`Spec1760IT`, nonstandard *https* `xsi` namespace in `faces-config.xml`, jakartaee/faces#2303; `Spec1260IT`, wrong prefix-mapped URLs, jakartaee/faces#2306; `MethodValidationIT`, Hibernate Validator's exception message, jakartaee/faces#2302) and a Mojarra bug in `<f:validateWholeBean>`/cross-field validation (2 classes, eclipse-ee4j/mojarra#6251). The runner injects its tomee-remote profile into the failsafe execution (where the TCK runs every IT), pinning the `plume` classifier and staging ShrinkWrap API 1.2.6 via `tomee.additionalLibs` so the faces40/41 and old-tck-selenium WARs' bundled `util` deployment scans cleanly. It also overlays the distribution's `conf/web.xml` with the `COOKIE` session tracking mode, because `ExtensionlessMappingIT` expects links without `;jsessionid` (Faces 5.0 sets the same in the test application, jakartaee/faces#1989). `old-tck-selenium` runs its Chrome `BaseITNG` variant under `test.selenium=true` (the HtmlUnit variant is skipped) and needs no exclusions. The `faces-signaturetest` module runs in the same invoker pass and passes against the Mojarra artifact TomEE bundles (`faces.impl.version` in the runner pom tracks `lib/jakarta.faces-*.jar`) |
| Faces 4.1 (legacy old-tck) | Source reactor zip 4.1.2 (old-tck built from bundled sources) | `faces-old` (Maven module) | **Passes 5,391/5,391 (standalone mode, no exclusions)** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). The JavaTest half deploys through the TCK's own `tomcat` handler (WAR copy into `webapps/`) against a TomEE instance the runner provisions and starts itself; the first run builds the old-tck bundle from source (cached in `target/`). Ports overridable via `tomee.http.port`, `tomee.https.port`, `tomee.shutdown.port`, and `tck.harness.log.port`. Single test dir: `-Dtck.test=com/sun/ts/tests/jsf/...`; exclusions in `exclusions/faces-old.txt` (JavaTest jtx lines, appended to `ts.jtx`) |
| JSON Processing 2.1 | `jakarta.json:jakarta.json-tck-*:2.1.1` (Maven Central; byte-identical to the EFTL zip pinned in `environment/versions.env`) | `jsonp` | **Passes 197/197** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24) against Apache Johnzon 2.1.0, the JSON-P provider bundled in the TomEE Plume snapshot: 179 functional + signature tests and 18 pluggability tests. The signature test checks the `jakarta.json` packages of the distribution's `jakartaee-api` jar |
| JSON Binding 3.0 | `jakarta.json.bind:jakarta.json.bind-tck:3.0.4` (Maven Central; byte-identical to the EFTL zip pinned in `environment/versions.env`) | `jsonb` | **Passes: 295 tests, 0 failures, 6 skipped, no exclusions** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24) against the Apache Johnzon TomEE bundles, with OpenWebBeans as the CDI SE container (the runner boots it because the TCK's own private `@BeforeAll` bootstrap is ignored by JUnit). The runner sets `johnzon.use-bigdecimal-stringadapter=false`/`johnzon.use-biginteger-stringadapter=false` (Johnzon's TCK-compat switches, same as apache/tomee `tck/jsonb-standalone`) so BigDecimal/BigInteger serialize as JSON numbers per spec §3.4.1, and passes `-Djava.locale.providers=COMPAT` so the JVM's pre-CLDR-34 locale data matches the TCK's French number-format expectations (U+00A0 grouping separator). The two failures of TCK 3.0.0 were TCK bugs, resolved by the accepted challenges jsonb-api#344 and #347 in 3.0.3 (TOMEE-4768); results for 3.0.4 pending the next CI run |
| Debugging Support 2.0 | EFTL zip (installed as `jakartatck:jakarta-debugging-tck:2.0.0`) | `debugging` | **Passes** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). The runner compiles the TCK's `testclient.war` JSPs offline with the Jasper compiler bundled in the TomEE distribution (SMAP generation and dumping enabled, no server needed) and the TCK's `VerifySMAP` validates the embedded `SourceDebugExtension` of both generated classes plus both dumped `.smap` files. The Platform catalog's Pages debugging classes also pass |
| Enterprise Beans 4.0 Lite | Covered by the Platform TCK catalog (`runner-webprofile`, `ejb30`/`ejb32`) | — | See `runner-webprofile/KNOWN_FAILURES.md` |
| Standard Tag Library 3.0 | Covered by the Platform TCK catalog (`tags-tck`) | — | **Passes 541/541** in the `tags` partition ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24) |
| Expression Language 6.0 | EFTL zip (installed as `jakarta.tck:jakarta-expression-language-tck:6.0.1`, the jar's own embedded coordinates) | `el` | **Passes 361/361 (no exclusions)** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24) against Tomcat's Jasper EL, the implementation every TomEE distribution bundles, in the local JVM: 360 functional tests plus the signature test. The runner supplies the vendor VariableMapper the TCK's `VarMapperELContext` instantiates through the `variable.mapper` porting property (`org.apache.el.lang.VariableMapperImpl`) in [el/pom.xml](el/pom.xml) |
| Transactions 2.0 | EFTL zip 2.0.1 (JavaTest harness, prebuilt servlet/jsp vehicle WARs) | `transactions` (Maven module) | **Passes 49/49, no exclusions, all three signature-test vehicles included** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). The runner provisions TomEE, predeploys the vehicle WARs (the TCK's `none` deployment handler), and drives JavaTest in the web vehicles; the no-container `standalone` vehicle (RI-local JTA stack) stays out except for the signature test. Not a Web Profile certification input; the Platform catalog covers the wider jta tree |
| Persistence 3.2 | EFTL zip 3.2.1 (installed as `jakarta.tck:persistence-tck-*`) | `persistence` | **Passes: 2,134 tests, 0 failures, 3 skipped, signature test included, no exclusions** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24) in the TCK's standalone (SE) vehicle against the EclipseLink build bundled in TomEE Plume (with `-Dtomee.classifier=webprofile`, `plus` or `microprofile` against the bundled OpenJPA, configured like OpenJPA's own TCK runner), on the harness Derby with the TCK schema and stored procedures (`-Dtck.derby.port` overridable). Not a Web Profile certification input; the Platform catalog covers the EE integration half |
| Mail 2.1 (not a Web Profile requirement) | EFTL zip 2.1.2 (JavaTest harness; same tests as 2.1.1, newer JavaTest that runs without a SecurityManager) | `mail` (Maven module, JDK 21+) | **Passes 321/321 (0 failures, 0 errors, signature test included, no exclusions)** ([main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/), Plume, 2026-12-24). Tests the Apache Geronimo Mail jars every distribution bundles in `lib/` (`geronimo-mail_2.1_spec` as API, `geronimo-mail_2.1_provider` as implementation, and the Apache Geronimo Activation API and implementation in `jakartaee-api-*.jar`), staged from the distribution zip so exactly the bundled bytes run; no TomEE starts. The setup is the one Apache Geronimo Mail certifies with (`geronimo-mail_2.1_tck`): an embedded in-memory Apache James 3.9.0 (SMTP + IMAP, user `user01@james.local`; `JamesTckServer` taken over unchanged), mailbox `test1` filled by the TCK's own `fpopulate` through the client under test, one test JVM at a time, timeout factor 0.1, and Geronimo's (empty) exclusion list. James 3.9 occasionally writes the fragments of a FETCH literal response out of order, failing one fetch test per run with `Unknown server response: )` (4 of 7 local full runs, a different test each time); like Geronimo's CI, which retries its run once, the runner reruns the failed tests alone on a fresh James and rewrites the report from the work directory, so a test passes only when its rerun passed (`-Dtck.retry=false` disables it; the first attempt stays in `target/mail-attempt1`). James 3.9 is built for Java 21, so the module joins the reactor on JDK 21+ only. Ports overridable via `tck.smtp.port`, `tck.imap.port`, `tck.control.port`. Single test dir: `-Dtck.test=javasoft/sqe/tests/jakarta/mail/...` |

## Layout conventions

- `exclusions/<id>.txt` holds the reviewed known-gap exclusions applied by
  default through each runner's `tck.exclusions.file` property. JUnit-based
  runners use surefire's `excludesFile`; the TestNG-based runners (cdi,
  cdi-ee, validation) register the `ExclusionsAnnotationTransformer` from
  `tck-common` because suite-XML runs ignore `excludesFile`; the
  source-reactor runners pass the file into every inner TCK module as
  `-Dsurefire.excludesFile`/`-Dfailsafe.excludesFile` through the invoker.
- `<id>-install` modules download an EFTL distribution zip (SHA-256 pinned)
  and install its artifacts into the local repository; run them once before
  the matching runner (`run-standalone-suite.sh` chains them). Their whole
  download/install pipeline lives inside the `standalone-tck` profile
  because the install-file goal has no skip parameter and would otherwise
  break the default reactor.
  TCKs whose Maven Central artifacts are byte-identical to the EFTL zip
  (jsonp, jsonb) skip the install module and resolve Central coordinates
  directly; the zip checksums stay recorded in `environment/versions.env`.
- Container-based runners inherit the TomEE overlay, Derby, and certificate
  lifecycle from the shared parent; `src/tomee-conf/` files replace
  same-named files from `environment/tomee/conf`.
- Runners that need no server (annotations, di, el, jsonp, jsonb, debugging)
  set `tck.standalone.container.skip=true` and run in the local JVM; the
  provider-level suites (jsonp, jsonb) test the exact Johnzon version the
  TomEE distribution bundles, el drives Tomcat's Jasper EL directly, and
  debugging drives the distribution's own Jasper compiler offline.
- TestNG-based TCKs (cdi, cdi-ee, validation) force the surefire TestNG
  provider; JUnit-based ones use the JUnit Platform or JUnit 4 provider.
