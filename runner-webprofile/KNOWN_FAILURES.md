# Known Web Profile compatibility gaps

CI runs the Platform catalog without exclusions (`TCK_EXCLUSIONS=none`), so
the latest `main-tck-pipeline` run is the source of truth for what fails. The
exclusion files in `exclusions/` record the same gaps for local runs with the
default `TCK_EXCLUSIONS=reviewed`; every entry there corresponds to a row
below. Exclusions do not turn a result into a compatibility pass.

The EclipseLink-based TomEE Plume distribution is the default target under
test. `TOMEE_CLASSIFIER=webprofile` runs use the overrides in
`exclusions/webprofile/` instead (OpenJPA, see
[TOMEE-4743](https://issues.apache.org/jira/browse/TOMEE-4743)).

The generated TomEE overlay also replaces `taglibs-shade`, which still contains
legacy JSTL TLD URIs, with the Jakarta Tags 3.0 API and GlassFish
implementation. Since TOMEE-4651 TomEE registers the `jakarta.tags.*` TLD
URIs, so the Tags partition and the EJB Lite JSP vehicles run.

## Results of main-tck-pipeline #17

TomEE 11.0.0-SNAPSHOT (`main`, Plume), Java 21, 2026-12-02, no exclusions:
**9,969 of 10,096 tests pass (98.7%)**, 1,098 of 1,132 classes fully.

| Partition | Tests passed | Classes fully passing |
|---|---|---|
| `jdbc` | 2,462 / 2,462 | 152 / 152 |
| `enterprise-beans-30` | 1,725 / 1,745 | 270 / 282 |
| `enterprise-beans-32` | 456 / 456 | 72 / 72 |
| `expression-language` | 717 / 717 | 72 / 72 |
| `json-binding` | 8 / 10 | 4 / 6 |
| `json-processing` | 38 / 38 | 4 / 4 |
| `pages` | 18 / 18 | 2 / 2 |
| `persistence-servlet` | 0 / 1 | 0 / 1 |
| `persistence-javatest` | 3,809 / 3,811 | 448 / 450 |
| `rest` | 95 / 129 | 12 / 18 |
| `tags` | 482 / 541 | 42 / 50 |
| `transactions` | 147 / 154 | 15 / 16 |
| `websocket-platform` | 12 / 12 | 5 / 5 |
| `signature` | 0 / 2 | 0 / 2 |

All 59 `tags` failures of #17 were harness work. The 57 SQL tests (Derby
"Table/View 'JSTL_TAB1' does not exist") need the JSTL tables, which the Tags
partition now creates from `environment/database/jstl-derby.ddl.sql`. The two
XML systemId tests need the JAXP options `javax.xml.accessExternalStylesheet=all`,
`accessExternalSchema=all` and `accessExternalDTD=file,http` on the server JVM,
as the Platform TCK's GlassFish tags runner sets them. A local run of the `tags`
partition without exclusions (TomEE 11.0.0-SNAPSHOT Plume, 2026-12-02) passed
all 541 tests in 50 classes.

## Open gaps

| Partition | Failing | Cause | Tracking |
|---|---|---|---|
| `enterprise-beans-30` | 5 Faces vehicle classes (`interceptor/singleton/lifecycle/{annotated,descriptor}`, `singleton/concurrency/{bean,container/annotated}`, `singleton/lifecycle/interceptor`) | Deployment fails ("couldn't start owb context"): OpenWebBeans refuses to proxy interceptor hierarchies with final lifecycle or business-interceptor methods. The servlet and JSP variants pass. | [TOMEE-4750](https://issues.apache.org/jira/browse/TOMEE-4750) |
| `enterprise-beans-30` | `list`, `listBindings`, `close` in all 4 `naming/context` vehicles (12 tests) | `java:comp/env` in web components is Tomcat's `NamingContext`, which lists extra bindings and fails `close()`. | [TOMEE-4658](https://issues.apache.org/jira/browse/TOMEE-4658), [Tomcat 70401](https://bz.apache.org/bugzilla/show_bug.cgi?id=70401) / [tomcat#1290](https://github.com/apache/tomcat/pull/1290) |
| `enterprise-beans-30` | `tx/bm/singleton/rw` `postConstructTransaction` in the servlet, filtered-servlet and JSF vehicles (3 tests) | A transaction started by the bean-managed singleton's `@PostConstruct` is not handled as required. The other 24 `tx/**` classes (164 tests) now pass. | [TOMEE-4653](https://issues.apache.org/jira/browse/TOMEE-4653) |
| `json-binding` | `SerializersCustomizationCDI{Jsp,Servlet}Test#testCDISupport` | TCK bug: `AnimalListDeserializerInjected` assumes a parser position the JSON-B TCK challenge [jsonb-api#344](https://github.com/jakartaee/jsonb-api/issues/344) ruled out ([jsonb-api#413](https://github.com/jakartaee/jsonb-api/pull/413)); Platform TCK 11.0.3 does not carry the fix. | [platform-tck#2757](https://github.com/jakartaee/platform-tck/pull/2757) |
| `persistence-servlet` | `ServletEMLookupTest` | TomEE does not register the Jakarta Persistence 3.2 CDI beans for `persistence.xml` units; deployment fails with `UnsatisfiedResolutionException` for `@CtsEm2Qualifier`. | [TOMEE-4661](https://issues.apache.org/jira/browse/TOMEE-4661) |
| `persistence-javatest` | `core/entityManager/Client1{Pm,Pu}servletTest#autoCloseableTest`, new since #16 | The `EntityManagerFactory` the test creates is an OpenJPA one on Plume and fails for want of `openjpa.ConnectionDriverName`. To triage. | [TOMEE-4752](https://issues.apache.org/jira/browse/TOMEE-4752) |
| `rest` | 34 tests: `jaxrs21/platform/providers/jsonp` (2), `platform/beanvalidation/*` (24), `platform/environment/servlet#checkServletExtensionTest` (1), `platform/managedbean299` (7) | No CXF client writer for scalar JSON-P entities; no JAX-RS Bean Validation interceptors when CDI is active; `@Context ServletConfig` is `null` through `OpenEJBRestServlet`; the CDI-managed `Application` is handed to CXF as a resource class. | [TOMEE-4742](https://issues.apache.org/jira/browse/TOMEE-4742) |
| `transactions` | 7 methods of `jta/ee/transactional/ClientEjblitejsfTest` | The JSF vehicle answers HTTP 500. The JSP, servlet and filtered-servlet vehicles now pass. | [TOMEE-4740](https://issues.apache.org/jira/browse/TOMEE-4740) |
| `signature` | `ClientSignature{Jsp,Servlet}Test`, webprofile only | MyFaces 4.1.4 `UIComponent.getRenderer` differs from the Faces 4.1 signature. The webprofile run ignores the Jakarta Batch and Messaging packages its `jakartaee-api` jar carries; plume and plus declare them (`javaee.level=web jms batch`) and pass. | [TOMEE-4739](https://issues.apache.org/jira/browse/TOMEE-4739) |

All open TomEE gaps are collected under
[TOMEE-4746](https://issues.apache.org/jira/browse/TOMEE-4746).
