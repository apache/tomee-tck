# Known issues

Central triage list for everything in this harness that is currently broken
and needs attention. Snapshot date: **2026-07-18**, TomEE 11.0.0-SNAPSHOT
(Plume unless noted), Java 21. Every failing test named here is excluded from
the default runs by a reviewed exclusion list, so the suites and CI stay
green and a red run is a regression — the exclusions do **not** turn any
result into a compatibility pass.

Detail lives next to each runner:

- Platform Web Profile catalog: [runner-webprofile/KNOWN_FAILURES.md](runner-webprofile/KNOWN_FAILURES.md)
  and [runner-webprofile/exclusions/](runner-webprofile/exclusions/)
- Standalone specification TCKs: [runner-standalone/exclusions/](runner-standalone/exclusions/README.md)
  with per-suite lists, and the status table in
  [runner-standalone/README.md](runner-standalone/README.md)

## Suite scoreboard (2026-07-18 baseline)

| Suite | Baseline result | Excluded | Root cause |
|---|---|---|---|
| Platform catalog (Plume) | CI runs it without exclusions; #22 (2026-12-17): 10,073 / 10,113 tests pass (99.6%) | reviewed lists per partition, for local runs | see [KNOWN_FAILURES.md](runner-webprofile/KNOWN_FAILURES.md) |
| annotations | passes | — | — |
| di | 50/50 pass | — | — |
| concurrency | 197 tests, 0 F + 0 E (14 TCK skips), signature passes | — | — |
| data | 99/99 pass (incl. signature test; 2026-12-04, TOMEE-4738) | — | — |
| servlet | 1,706 tests, 12 E | 2 classes (12 methods) | TomEE aborts context startup on a missing referenced servlet/filter class |
| pages | 682/682 pass | — | — (needs the runner's spec-default encoding overlay) |
| rest | 2,803 tests, 2 F + 1 E | 3 tests | Feature/DynamicFeature `META-INF/services` discovery (TOMEE-4321/CXF-9005) + 405-vs-404 matching |
| validation | 1,049 tests, 0 F (incl. signature test) | — | — |
| cdi (core) | 1,388 run, 81 F (incl. signature test) | 54 methods + 27 deploy-failing classes | OpenWebBeans 4.1 build-compatible-extensions gap |
| cdi-ee | 1,829 run, 106 F | 79 methods + 27 deploy-failing classes | OpenWebBeans 4.1 build-compatible-extensions gap + EE integration |
| el | 361/361 pass (incl. signature test) | — | — |
| persistence | 2,135/2,135 pass (incl. signature test) | — | — (standalone/SE vehicle on Plume's EclipseLink) |
| transactions | 49 tests, 40 pass, 9 F (all 3 signature vehicles pass) | 22 test ids (3 client files, whole) | Cross-request UserTransaction state leaks across pooled servlet requests |
| jsonp | 197/197 pass (incl. pluggability + signature) | — | — |
| jsonb | 295 tests, 1 F + 1 E | 2 tests | 2 Johnzon 2.1.0 gaps |
| debugging | passes (4 SMAPs validated) | — | — |
| security | 132 tests, 5 F + 2 E; signature test passes | 7 tests | TomEE Jakarta Security |
| security-old (JavaTest) | 83 tests, 82 pass, 1 F | 1 test | TomEE `SecurityContext.hasAccessToWebResource()` returns false for an authorized caller |
| authentication | 106 tests, 1 F; signature test passes | 1 method (spi `CheckMsgInfoKey`) | TCK challenge #219 (hard-codes a JACC requirement) |
| websocket | 737 tests, 3 E | 3 methods | Client container advertises permessage-deflate in the negotiated extension lists |
| faces (modern modules + old-tck-selenium) | 298 tests, 0 F + 0 E, 17 skipped (with exclusions applied) | 10 classes | 1 TomEE faces-config gap + Mojarra/TomEE CDI-injection, whole-bean/method validation, and one Chrome ajax quirk |
| faces-old (JavaTest) | 5,391 tests, all pass (recorded run: 5 F from a foreign server answering :8080 mid-run; pass on re-run) | — | — (standalone mode, no exclusions) |
| faces-signaturetest | passes against Plume's Mojarra (org.glassfish:jakarta.faces 4.1.9) | — | — |
| mail (JavaTest) | 321/321 pass incl. signature test (Plus, JDK 21, 2026-11-30; bundled Geronimo Mail 1.1.1) | — | — (no exclusions; failed tests are rerun once for the Apache James 3.9 FETCH write race, see the runner row in runner-standalone/README.md) |

## TomEE product gaps

Fixes belong in Apache TomEE (or Tomcat); each removes exclusion entries.

1. **Jakarta Data query generation (openejb-jakarta-data)** — fixed by
   TOMEE-4738; the 36 `standalone.entity.EntityTests` exclusions are removed
   and the suite passes 99/99 (2026-12-04). Previously the queries the
   provider generated failed for cursored pagination, `@Query` JDQL
   translation, derived queries and `ignoreCase`, find-first and
   static-metamodel methods, and `Sort`/`Order`/`PageRequest` precedence.
2. **Servlet 6.1 deployment strictness** — fixed by TOMEE-4642, with the
   Servlet TCK moved to the 6.1.1 service release; both classes are
   re-enabled, pending a re-run. Previously: TomEE aborted the whole context
   startup when a war references a servlet or filter class it does not
   package: the pluggability `RegistrationTests` deployment declares filter
   `AddFilterString` and the spec `DefaultMappingTests` deployment declares
   servlet `TestServlet1` without bundling either class, so both contexts
   fail to start and every method in each class errors on the missing
   deployment URL. 2 class entries (12 methods) in
   [servlet.txt](runner-standalone/exclusions/servlet.txt).
3. **RESTful Web Services 4.0** — a request to a path only matching the
   superclass `@Path` answers 405 where the spec requires 404. (REST 3.1
   `META-INF/services` discovery of `Feature`/`DynamicFeature` is fixed by
   TOMEE-4643; its two tests are re-enabled, pending a re-run.) 1 entry in
   [rest.txt](runner-standalone/exclusions/rest.txt). The runner sets
   `openejb.jaxrs.fail-on-constrainedto=false` in the server JVM — TomEE's
   strict default rejects deployments bundling a
   `@ConstrainedTo(RuntimeType.CLIENT)` provider where the spec requires
   ignoring it — and pins the CXF client to the `HttpURLConnection` conduit
   (`org.apache.cxf.transport.http.forceURLConnection=true`); the async
   conduit's no-entity handling, tracked upstream as
   [CXF-9039](https://issues.apache.org/jira/browse/CXF-9039), otherwise
   fails the `getLength()`/`hasEntity()` assertions.
4. **Faces (Mojarra on TomEE)** — five distinct integration behaviors, all in
   [faces.txt](runner-standalone/exclusions/faces.txt):
   - *faces-config parsing (product gap):* TomEE's `faces-config.xml`
     unmarshaller (`ReadDescriptors.readFacesConfig`) rejects the unexpected
     `{https://www.w3.org/2001/XMLSchema-instance}schemaLocation` attribute the
     Faces 4.1 descriptors declare on the nonstandard *https* XSI namespace, so
     the deployment fails to unmarshall. Only descriptors with child content
     hit the strict path: `faces41/headAndBodyRenderer/Spec1760IT` (its
     `faces-config.xml` carries a `<faces-config-extension>`) is the single
     class affected — the sibling `uiRepeat/Spec1263IT` and
     `uuidConverter/Spec1819IT` modules carry the same https namespace on an
     empty `<faces-config>` and deploy and pass. A TomEE fix and/or TCK
     challenge candidate.
   - *Faces CDI implicit-object injection:* `@Inject` with a Faces qualifier
     (`@RequestCookieMap`/`@SessionMap`/`@ViewMap`) yields a `Map` that renders
     non-empty where the TCK asserts the page contains `{}` — Mojarra's
     implicit-object CDI producers do not resolve to the empty map under
     OpenWebBeans (`Issue3729IT`/`Issue3730IT`/`Issue3731IT`,
     `Spec1582RequestCookieMap2IT`/`Spec1582ViewMap2IT`).
   - *Whole-bean / cross-field validation:* `<f:validateWholeBean>` does not
     emit the expected "Password fields must match" message
     (`multiFieldValidation/Spec1IT`, `validateWholeBean/Issue4083IT`).
   - *CDI method-level validation:* a `@FooConstraint` method constraint does
     not surface its violation message on the rendered page under TomEE's
     BVal/OpenWebBeans method-validation integration (`MethodValidationIT`).
   - *Mojarra ajax re-init under Chrome:* the ajax response re-executes an
     inline "Init called" script a different number of times than expected; the
     TCK source itself notes this appears under Chrome and passes under HtmlUnit
     (`Issue2162IT`).
5. **Jakarta Security** — both OpenID default modules fail token
   validation. (The BASIC mechanism answering 401 for valid credentials in
   the decorated/custom-handler variants is fixed by TOMEE-4648; those tests
   are re-enabled, pending a re-run.)
   [security.txt](runner-standalone/exclusions/security.txt). The `security`
   runner drives the reactor's modern Arquillian app modules plus the signature
   test; the reactor's `old-tck` module (legacy JavaTest suite,
   `com.sun.ts.tests.securityapi`) is run by the separate `security-old` runner.
6. **Persistence integration** — fixed by TOMEE-4661: TomEE registers the
   Jakarta Persistence 3.2 CDI qualifier beans (`EntityManagerFactory`/
   `EntityManager` etc. from `persistence.xml`); `ServletEMLookupTest` passes
   in #22 and is re-enabled. (Undeploy calling `close()` on an already-closed `EntityManagerFactory`
   is fixed by TOMEE-4650; the `entityManagerFactoryCloseExceptions`
   vehicles are re-enabled, pending a re-run.)
7. **Jakarta Tags TLD registration** — fixed by TOMEE-4651 (TomEE registers
   the `jakarta.tags.*` URIs); the 50 Tags classes and the EJB Lite JSP
   vehicles are re-enabled, pending a re-run. The 57 JSTL SQL tests that
   failed in #17 because the harness did not create the `jstl_tab*` tables
   are re-enabled; the Tags partition now creates them. The two XML systemId
   tests (TOMEE-4753) only needed the JAXP access options the GlassFish tags
   runner sets; the Tags partition now passes them to the server JVM.
8. **Transactions — cross-request `UserTransaction` state leakage across
   pooled servlet requests.** Fixed by TOMEE-4652 (the leftover transaction
   is rolled back at the end of the request); the standalone exclusions and
   the platform `usertransaction` classes are re-enabled, pending a re-run. A `UserTransaction` a servlet/jsp request leaves
   in a non-clean state poisons the next request served on the same pooled
   Tomcat exec thread; the victim sees an `IllegalStateException` that is not
   thrown (or an unexpected exception). It is a leaker/victim pair — the same
   test passes in one vehicle and fails in the other, and the failing set
   depends on which request lands on which thread. The standalone Transactions
   2.0 TCK web vehicles show it directly (49 tests, 40 pass, 9 fail at the full
   baseline; all three signature vehicles pass): the chronologically first
   failures land in the `rollback` area, before any `setTransactionTimeout`
   call. Run in isolation on a fresh server the `rollback` area passes 10/10
   and `settransactiontimeout` 4/4; `setrollbackonly` passes 7/8, its last
   request still a victim of its own prior request. There is no
   commit-after-timeout gap — `settransactiontimeout001` sleeps 30s before
   `commit()` and, when it reaches that path in isolation, `commit()` throws as
   required. Because excluding only the baseline-failing ids just shifts the
   victims to other tests in the same areas, the three affected areas are
   excluded whole (order-stable, green default run) — 22 entries in
   [transactions.txt](runner-standalone/exclusions/transactions.txt). The
   Platform CDI `@Transactional` tests pass in all vehicles in #22: the
   servlet, JSP and filtered-servlet vehicles since TOMEE-4652, the JSF
   vehicle since TOMEE-4740.
9. **Enterprise Beans** — the bean/container-managed transaction classes
   (`tx/**`) all pass in #22: `postConstructTransaction` of the bean-managed
   singleton only failed because the TCK entities were not woven
   (EclipseLink-7197), fixed by TOMEE-4653. The timer-callback and
   leaked-deployment-id parts are fixed as well (timer schedule/tx vehicles
   pass; TOMEE-4655 releases the ids of a failed deployment). The five
   singleton Faces vehicle classes that failed to deploy because OpenWebBeans
   refused to proxy final interceptor methods pass with OWB-1474
   (TOMEE-4750) and are re-enabled. (`java:comp` being
   mutable is fixed by TOMEE-4654 behind `openejb.forceReadOnlyAppNamingContext`,
   which the Platform run now sets; the `naming/context` vehicles are
   re-enabled. Their `close` tests also need `jndiExceptionOnFailedWrite="false"`
   in the Platform run's `conf/context.xml` until TomEE ships a Tomcat release
   with [tomcat#1290](https://github.com/apache/tomcat/pull/1290).)
10. **webprofile ZIP signature leak** — the combined `jakartaee-api` jar
    exposes Jakarta Batch and Messaging packages although `javaee.level=web`
    does not declare them. The signature check ignores these packages for
    webprofile and microprofile (TOMEE-4739); plume and plus declare both
    (`javaee.level=web jms batch`) and pass. MyFaces 4.1.4's
    `UIComponent.getRenderer` signature still fails the webprofile run; fixed
    upstream by [MYFACES-4788](https://issues.apache.org/jira/browse/MYFACES-4788) / [myfaces#1161](https://github.com/apache/myfaces/pull/1161) for MyFaces 4.1.5.
11. **WebSocket 2.2 extension advertising (Tomcat)** — the server-side
    configurator reports the extensions the client requested and negotiated.
    TomEE's client-side WebSocket container (Tomcat's `tomcat-websocket`)
    always advertises its built-in `permessage-deflate` extension in the
    opening handshake, so it appears in the requested and negotiated lists
    the configurator observes while the test expects only the extensions it
    declared (3 methods in one class). The failure reproduces when the class
    runs on its own, so it is a Tomcat/TomEE client-container behavior to
    triage upstream. The negative-deployment classes (an invalid server
    endpoint aborts the whole webapp deployment, as the spec requires) run
    and pass: the runner's Arquillian extension tolerates the deployment
    failure so each client probe still runs.
    [websocket.txt](runner-standalone/exclusions/websocket.txt).

## Upstream provider gaps

Need triage/fixes in the upstream projects TomEE ships.

1. **Apache OpenWebBeans 4.1 build-compatible extensions** — OpenWebBeans
   4.1 ships no `jakarta.enterprise.inject.build.compatible.spi.BuildServices`
   provider, so CDI 4.1 build-compatible extensions do not run. The CDI 4.1
   Method Invokers API itself works through portable extensions; the TCK's
   invoker tests fail only because they register their invokers through a
   build-compatible extension, which hits the same missing `BuildServices`
   gap. Deployments that only register a build-compatible extension fail
   configuration (the whole-class exclusion entries); tests that also assert
   runtime behavior fail their single method. Assorted
   observer/specialization/interceptor edge cases round out the lists. Drives
   the [cdi.txt](runner-standalone/exclusions/cdi.txt) and most of the
   [cdi-ee.txt](runner-standalone/exclusions/cdi-ee.txt) lists. The runner
   ships the apache/tomee `tck/cdi-tomee` OpenWebBeans overlay
   (`strictDynamicValidation`, the spec-default
   `defaultBeanDiscoveryMode=ANNOTATED`, and the TomEE-aware `Beans` porting
   SPI) and runs the mandatory CDI API signature check (`cdi-api-jdk17.sig`)
   in the core runner, which passes.
2. **Jakarta Authentication SPI (`ServletProfileSPITest`)** — the runner
   registers the TCK's test `AuthConfigProvider` under Tomcat's JASPIC
   app-context naming (`Catalina/localhost /spitests_servlet_web`, the value
   `getVirtualServerName() + " " + contextPath` yields), so Tomcat's
   `AuthConfigFactory` hands the request to the test SAM and 56 of the 57
   servlet-profile SPI assertions pass against Tomcat's implementation. The
   patch rewrites the GlassFish-style `server /...` app-context-ids in
   `spi/common/ProviderConfiguration.xml` and sets the matching
   `logical.hostname.servlet` for the client-side assertions
   (jakartaee/authentication#220). The one exclusion,
   `ServletProfileSPITest#CheckMsgInfoKey`, is a TCK challenge
   (jakartaee/authentication#219): it hard-codes a Jakarta Authorization
   (JACC) requirement — it expects the HttpServlet `MessageInfo` to carry the
   `jakarta.security.jacc.PolicyContext` key — which the Web Profile does not
   mandate. [authentication.txt](runner-standalone/exclusions/authentication.txt).
3. **Johnzon/CXF integration** — CDI injection into `@JsonbTypeDeserializer`
   fields ([TOMEE-4436](https://issues.apache.org/jira/browse/TOMEE-4436)),
   and in the REST stack JSON-P scalar writers, Bean Validation interceptors
   and CDI resource-class handling
   ([TOMEE-4742](https://issues.apache.org/jira/browse/TOMEE-4742), fixed by
   apache/tomee#3234 except the JSON-P scalar writers: CXF's
   `JsrJsonpProvider` limitation is fixed upstream by
   [CXF-9293](https://issues.apache.org/jira/browse/CXF-9293) / [cxf#3833](https://github.com/apache/cxf/pull/3833) for CXF 4.2.6).
4. **Apache Johnzon 2.1.0 (JSON Binding 3.0)** — confirmed at provider level
   by the standalone JSON-B TCK: `JsonbDeserializer` instances are not
   resolved through CDI, leaving `@Inject` fields null (the adapter and
   serializer CDI tests pass — the deserializer half of TOMEE-4436);
   `@JsonbDateFormat` on a `@JsonbCreator` constructor parameter is ignored
   during polymorphic (`@JsonbTypeInfo`) deserialization. These are the 2
   excluded tests in
   [jsonb.txt](runner-standalone/exclusions/jsonb.txt). The runner passes
   `-Djava.locale.providers=COMPAT` (same as Apache Johnzon's jakartaee TCK
   run) so the JVM uses the pre-CLDR-34 locale data the TCK's French
   number-format tests expect (U+00A0 as the grouping separator rather than
   the U+202F CLDR 34+/JDK 13+ emit). It also runs Johnzon with the
   spec-compat switches `johnzon.use-bigdecimal-stringadapter=false` /
   `johnzon.use-biginteger-stringadapter=false` (same as apache/tomee
   `tck/jsonb-standalone`), so BigDecimal/BigInteger serialize as the JSON
   numbers §3.4.1 requires instead of Johnzon's precision-preserving string
   default. JSON-P (johnzon-core) passes its TCK completely.

## Harness work remaining

Not product bugs — gaps in this repository's coverage.

_None outstanding._

## What CI runs

`Jenkinsfile` stages: environment validation, smoke (JDK 17/21), then, for the
distribution selected by `TOMEE_CLASSIFIER` (Plume by default), the full
Platform catalog and the standalone suites `annotations`, `di`, `el`,
`concurrency`, `data`, `servlet`, `pages`, `rest`, `validation`, `websocket`,
`jsonp`, `jsonb`, `debugging`, `persistence`, `transactions`, `cdi`, `cdi-ee`,
`security`, `security-old`, `authentication`, `faces`, `faces-old`, `mail`.
Each suite runs as its own `main-tck-suite` build (`jenkins/suite.Jenkinsfile`).

The Platform catalog runs without exclusions (`TCK_EXCLUSIONS=none`), so its
test report shows every Platform failure, including the gaps listed in
[KNOWN_FAILURES.md](runner-webprofile/KNOWN_FAILURES.md); those suites are
expected unstable until the gaps are fixed. The standalone suites run with their
reviewed exclusions and are expected green. Each runner fails its own build on a
red result through a `verify-tck-result` step: the JavaTest runners (`faces-old`,
`security-old`, `transactions`, `mail`) check the harness exit code, and the
invoker-driven source reactors (`security`, `authentication`, `faces`) aggregate
the inner surefire/failsafe reports and fail on any failure, error, or module
that built but never ran its tests. The `junit`/archive globs also
ingest the surefire/failsafe reports inside the extracted TCK reactors that
the source-reactor runners drive through the Maven invoker, plus the
JavaTest report directories (`security-old`, `faces-old` and `mail` write
theirs to `target/securityreport/**`, `target/facesreport/**` and
`target/mailreport/**`, matched by the `target/*report/**` archive glob).

Every test branch runs its suite inside a container pinned by digest in the
`Jenkinsfile`, so each TomEE/Derby/LDAP/JavaTest port binds a
container-private network namespace and cannot collide with anything else on
the host. Most branches use a plain `eclipse-temurin` JDK image (the smoke
matrix pairs a JDK 17 and a JDK 21 image; everything else uses JDK 21) — the
checked-in Maven wrapper bootstraps Maven inside the container. The modern
`faces` branch instead uses a container that bundles JDK 21, Maven, and a
matching Chrome/chromedriver pair (`markhobson/maven-chrome:jdk-21`), because
its `old-tck-selenium` modules drive a real Chrome through Selenium and the
ASF `ubuntu` agents ship no browser binary; it runs with
`--shm-size=2g` so headless Chrome has enough shared memory. The `faces-old`
JavaTest half needs no browser and uses the plain JDK 21 image like the other
suites.
