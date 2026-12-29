# Known Platform failures

CI runs the Platform catalog without exclusions (`TCK_EXCLUSIONS=none`), apart
from the TCK challenges below, so the latest `main-tck-pipeline` run is the
source of truth. The files in
[exclusions/](exclusions/) record the same gaps for local runs
(`TCK_EXCLUSIONS=reviewed`, the default). `TOMEE_CLASSIFIER=webprofile` adds
the overrides in [exclusions/webprofile/](exclusions/webprofile/).

## main-tck-pipeline #37

TomEE `main` at apache/tomee@ab9cb4e652, Plume, Java 21, 2026-12-26:
**10,107 of 10,109 tests pass (99.98%)**, 1,129 of 1,130 classes. Only
`rest` is not green. Four skipped `persistence-javatest` tests are not counted.

| Partition | Tests | Classes |
|---|---|---|
| `jdbc` | 2,462 / 2,462 | 152 / 152 |
| `enterprise-beans-30` | 1,760 / 1,760 | 282 / 282 |
| `enterprise-beans-32` | 456 / 456 | 72 / 72 |
| `expression-language` | 717 / 717 | 72 / 72 |
| `json-binding` | 8 / 8 | 4 / 4 |
| `json-processing` | 38 / 38 | 4 / 4 |
| `pages` | 18 / 18 | 2 / 2 |
| `persistence-servlet` | 3 / 3 | 1 / 1 |
| `persistence-javatest` | 3,809 / 3,809 | 450 / 450 |
| `rest` | 127 / 129 | 17 / 18 |
| `tags` | 541 / 541 | 50 / 50 |
| `transactions` | 154 / 154 | 16 / 16 |
| `websocket-platform` | 12 / 12 | 5 / 5 |
| `signature` | 2 / 2 | 2 / 2 |

Since #22, `enterprise-beans-30` passes with the harness setting below, and
apache/tomee#3234 and apache/tomee#3255
([TOMEE-4742](https://issues.apache.org/jira/browse/TOMEE-4742)) fixed the
`rest` tests for Bean Validation. `json-binding` and `persistence-javatest` count without
the challenged tests.

Plus ([main-tck-pipeline #39](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/39/),
2026-12-27, apache/tomee@a83f4c9177, MyFaces 4.1.4, OpenJPA 4.3.0 release
candidate) passes 10,105 of 10,109: `rest` fails the same 2 tests, and the
`signature` gap below is added. `persistence-javatest` needs OpenJPA 4.3.0
([TOMEE-4743](https://issues.apache.org/jira/browse/TOMEE-4743)), which is under
vote.

## Open gaps

| Partition | Failing | Cause | Tracking |
|---|---|---|---|
| `rest` | `jaxrs21/platform/providers/jsonp` (2 tests) | CXF `JsrJsonpProvider` cannot write scalar JSON-P values; fixed by [cxf#3833](https://github.com/apache/cxf/pull/3833) for CXF 4.2.6 (TomEE ships 4.2.5) | [CXF-9293](https://issues.apache.org/jira/browse/CXF-9293) |
| `signature` | `ClientSignature{Jsp,Servlet}Test`, webprofile and plus | MyFaces 4.1.4 `UIComponent.getRenderer` signature; fixed for MyFaces 4.1.5 | [MYFACES-4788](https://issues.apache.org/jira/browse/MYFACES-4788), [TOMEE-4739](https://issues.apache.org/jira/browse/TOMEE-4739) |

## TCK challenges

Excluded in every mode, also in CI ([exclusions/tck-challenges/](exclusions/tck-challenges/)):

| Partition | Excluded | Reason |
|---|---|---|
| `json-binding` | `SerializersCustomizationCDI{Jsp,Servlet}Test` | TCK bug, fixed in the JSON-B TCK ([jsonb-api#413](https://github.com/jakartaee/jsonb-api/pull/413)) but not in Platform TCK 11.0.3 ([platform-tck#2757](https://github.com/jakartaee/platform-tck/pull/2757)) |
| `persistence-javatest` | `core.entityManager` `Client1{Pm,Pu}servletTest#autoCloseableTest` | requires the Java SE bootstrapping API inside the container, which Jakarta Persistence 3.2 section 9.7 makes optional; challenge open, not accepted yet ([platform-tck#2761](https://github.com/jakartaee/platform-tck/issues/2761), fix proposed in [platform-tck#2762](https://github.com/jakartaee/platform-tck/pull/2762)). Fails on OpenJPA, passes on EclipseLink |

## Harness settings

- `openejb.forceReadOnlyAppNamingContext=true` makes `java:comp` read-only, as
  the EJB naming tests require
  ([TOMEE-4654](https://issues.apache.org/jira/browse/TOMEE-4654)).
- `jndiExceptionOnFailedWrite="false"` in `run/src/tomee-conf/context.xml`, so
  `close()` on Tomcat's read-only `java:comp/env` does not fail. Temporary:
  remove it once TomEE ships a Tomcat release with
  [6abc6c8](https://github.com/apache/tomcat/commit/6abc6c87bc23ca85ec5ef5872f339fa77247c96b),
  which 11.0.30 does not contain ([BZ 70401](https://bz.apache.org/bugzilla/show_bug.cgi?id=70401)).
- The `persistence-javatest` partition passes
  `-Dopenjpa.jdbc.SynchronizeMappings=buildSchema(SchemaAction=none)` to the
  server, which TomEE adds to every OpenJPA persistence unit. It keeps the TCK
  schema unchanged and only gives the property a value. Temporary: remove it
  once OpenJPA 4.3.0, which contains the fix for
  [OPENJPA-3173](https://issues.apache.org/jira/browse/OPENJPA-3173), is released.
- The `tags` partition creates the JSTL tables
  (`environment/database/jstl-derby.ddl.sql`) and sets the JAXP
  `accessExternal*` options on the server JVM.
