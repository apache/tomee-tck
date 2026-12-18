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

## Results of main-tck-pipeline #22

TomEE 11.0.0-SNAPSHOT (`main` at apache/tomee@d7bc955cb0, Plume), Java 21,
2026-12-17, no exclusions: **10,073 of 10,113 tests pass (99.6%)**, 1,120 of
1,132 classes fully. #17 (2026-12-02) passed 9,969 of 10,096 tests.

| Partition | Tests passed | Classes fully passing |
|---|---|---|
| `jdbc` | 2,462 / 2,462 | 152 / 152 |
| `enterprise-beans-30` | 1,756 / 1,760 | 278 / 282 |
| `enterprise-beans-32` | 456 / 456 | 72 / 72 |
| `expression-language` | 717 / 717 | 72 / 72 |
| `json-binding` | 8 / 10 | 4 / 6 |
| `json-processing` | 38 / 38 | 4 / 4 |
| `pages` | 18 / 18 | 2 / 2 |
| `persistence-servlet` | 3 / 3 | 1 / 1 |
| `persistence-javatest` | 3,811 / 3,811 | 450 / 450 |
| `rest` | 95 / 129 | 12 / 18 |
| `tags` | 541 / 541 | 50 / 50 |
| `transactions` | 154 / 154 | 16 / 16 |
| `websocket-platform` | 12 / 12 | 5 / 5 |
| `signature` | 2 / 2 | 2 / 2 |

The 4 `enterprise-beans-30` failures are the `naming/context` `close` tests,
which #22 ran before the Platform run set `jndiExceptionOnFailedWrite="false"`
(see below). Since #17 the following passed for the first time: the five
singleton Faces vehicle classes (OWB-1474, TOMEE-4750), `postConstructTransaction`
of `tx/bm/singleton/rw` (TOMEE-4653), `ServletEMLookupTest` (TOMEE-4661), the
JSF vehicle of `jta/ee/transactional` (TOMEE-4740) and the whole `tags`
partition.

All 59 `tags` failures of #17 were harness work. The 57 SQL tests (Derby
"Table/View 'JSTL_TAB1' does not exist") need the JSTL tables, which the Tags
partition now creates from `environment/database/jstl-derby.ddl.sql`. The two
XML systemId tests need the JAXP options `javax.xml.accessExternalStylesheet=all`,
`accessExternalSchema=all` and `accessExternalDTD=file,http` on the server JVM,
as the Platform TCK's GlassFish tags runner sets them. A local run of the `tags`
partition without exclusions (TomEE 11.0.0-SNAPSHOT Plume, 2026-12-02) passed
all 541 tests in 50 classes.

The `close` tests of the four `naming/context` vehicles need
`jndiExceptionOnFailedWrite="false"`, which the Platform run sets in its own
`conf/context.xml` (`runner-webprofile/run/src/tomee-conf`). In web components
`java:comp/env` is Tomcat's `NamingContext`, whose `close()` fails on a
read-only context ([Tomcat 70401](https://bz.apache.org/bugzilla/show_bug.cgi?id=70401),
fixed by [tomcat#1290](https://github.com/apache/tomcat/pull/1290)). The
setting is temporary: remove it once TomEE ships a Tomcat release with the fix.

## Open gaps

| Partition | Failing | Cause | Tracking |
|---|---|---|---|
| `json-binding` | `SerializersCustomizationCDI{Jsp,Servlet}Test#testCDISupport` | TCK bug: `AnimalListDeserializerInjected` assumes a parser position the JSON-B TCK challenge [jsonb-api#344](https://github.com/jakartaee/jsonb-api/issues/344) ruled out ([jsonb-api#413](https://github.com/jakartaee/jsonb-api/pull/413)); Platform TCK 11.0.3 does not carry the fix. | [platform-tck#2757](https://github.com/jakartaee/platform-tck/pull/2757) |
| `rest` | 34 tests in #22: `jaxrs21/platform/providers/jsonp` (2), `platform/beanvalidation/*` (24), `platform/environment/servlet#checkServletExtensionTest` (1), `platform/managedbean299` (7) | Fixed in TomEE by apache/tomee#3234 (merged after #22) except the 2 JSON-P tests: CXF's `JsrJsonpProvider` has no writer for scalar JSON-P entities, fixed upstream by [CXF-9293](https://issues.apache.org/jira/browse/CXF-9293) / [cxf#3833](https://github.com/apache/cxf/pull/3833) for CXF 4.2.6 (TomEE ships 4.2.4). | [TOMEE-4742](https://issues.apache.org/jira/browse/TOMEE-4742), [CXF-9293](https://issues.apache.org/jira/browse/CXF-9293) / [cxf#3833](https://github.com/apache/cxf/pull/3833) |
| `signature` | `ClientSignature{Jsp,Servlet}Test`, webprofile only | MyFaces 4.1.4 `UIComponent.getRenderer` differs from the Faces 4.1 signature, fixed upstream for MyFaces 4.1.5. The webprofile run ignores the Jakarta Batch and Messaging packages its `jakartaee-api` jar carries; plume and plus declare them (`javaee.level=web jms batch`) and pass. | [TOMEE-4739](https://issues.apache.org/jira/browse/TOMEE-4739), [MYFACES-4788](https://issues.apache.org/jira/browse/MYFACES-4788) / [myfaces#1161](https://github.com/apache/myfaces/pull/1161) |

All open TomEE gaps are collected under
[TOMEE-4746](https://issues.apache.org/jira/browse/TOMEE-4746).
