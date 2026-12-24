# Known Platform failures

CI runs the Platform catalog without exclusions (`TCK_EXCLUSIONS=none`), apart
from the TCK challenges below, so the latest `main-tck-pipeline` run is the
source of truth. The files in
[exclusions/](exclusions/) record the same gaps for local runs
(`TCK_EXCLUSIONS=reviewed`, the default). `TOMEE_CLASSIFIER=webprofile` adds
the overrides in [exclusions/webprofile/](exclusions/webprofile/).

## main-tck-pipeline #32

TomEE `main` at apache/tomee@97f8bb1cf0, Plume, Java 21, 2026-12-23:
**10,107 of 10,111 tests pass (99.96%)**, 1,128 of 1,130 classes. Only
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
| `persistence-javatest` | 3,811 / 3,811 | 450 / 450 |
| `rest` | 125 / 129 | 16 / 18 |
| `tags` | 541 / 541 | 50 / 50 |
| `transactions` | 154 / 154 | 16 / 16 |
| `websocket-platform` | 12 / 12 | 5 / 5 |
| `signature` | 2 / 2 | 2 / 2 |

Since #22, `enterprise-beans-30` passes with the harness setting below, and
apache/tomee#3234 ([TOMEE-4742](https://issues.apache.org/jira/browse/TOMEE-4742))
fixed 32 `rest` tests. `json-binding` counts without the challenged classes.

Plus ([main-tck-pipeline #31](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/31/),
same TomEE commit, MyFaces and OpenJPA 4.3.0-20261222.155310-40) adds the
`signature` and `persistence-javatest` gaps below; `rest` fails the same 4 tests.

## Open gaps

| Partition | Failing | Cause | Tracking |
|---|---|---|---|
| `rest` | `jaxrs21/platform/providers/jsonp` (2 tests) | CXF `JsrJsonpProvider` cannot write scalar JSON-P values; fixed by [cxf#3833](https://github.com/apache/cxf/pull/3833) for CXF 4.2.6 (TomEE ships 4.2.4) | [CXF-9293](https://issues.apache.org/jira/browse/CXF-9293) |
| `rest` | `platform/beanvalidation/annotation`: `validateExecutableIsInvalidForBeingShortTest`, `validateExecutableIsNotValidatedTest` | since apache/tomee#3234, getters whose validation `@ValidateOnExecution` turns off are not validated with the resource: 500 instead of 400; fix in [apache/tomee#3255](https://github.com/apache/tomee/pull/3255) | [TOMEE-4742](https://issues.apache.org/jira/browse/TOMEE-4742) |
| `signature` | `ClientSignature{Jsp,Servlet}Test`, webprofile and plus | MyFaces 4.1.4 `UIComponent.getRenderer` signature; fixed for MyFaces 4.1.5 | [MYFACES-4788](https://issues.apache.org/jira/browse/MYFACES-4788), [TOMEE-4739](https://issues.apache.org/jira/browse/TOMEE-4739) |
| `persistence-javatest` | webprofile and plus: 6 tests (plus #31), broken down below | OpenJPA or TomEE; Plume (EclipseLink) passes all 450 classes | [TOMEE-4743](https://issues.apache.org/jira/browse/TOMEE-4743) |

### `persistence-javatest` on OpenJPA (plus #31)

6 of 3,815 tests fail, 19 in #29. Fixed since: apache/openjpa#400 to #403
([OPENJPA-3174](https://issues.apache.org/jira/browse/OPENJPA-3174),
[OPENJPA-3175](https://issues.apache.org/jira/browse/OPENJPA-3175),
[OPENJPA-3176](https://issues.apache.org/jira/browse/OPENJPA-3176),
[OPENJPA-2485](https://issues.apache.org/jira/browse/OPENJPA-2485)) and
[TOMEE-4772](https://issues.apache.org/jira/browse/TOMEE-4772). The failed
undeploy of the `orderby` application did not occur again.

| Tests | Failing | Cause | Tracking |
|---|---|---|---|
| 1 | `annotations.temporal.fieldElementCollectionTemporalTest` (pmservlet) | `List<Date>` element collection returns `GregorianCalendar` proxies, because another entity maps the same column as `Calendar` | [OPENJPA-3179](https://issues.apache.org/jira/browse/OPENJPA-3179) |
| 2 | `ee.entityManager` `createEntityManagerSynchronizationTypeTest`, `...TypeMapTest` (pmservlet) | OpenJPA: `SynchronizationType.UNSYNCHRONIZED is not yet supported`; the map variant also hits a `Boolean` to `String` `ClassCastException` in `EntityManagerFactoryImpl.doCreateEM` | [OPENJPA-2670](https://issues.apache.org/jira/browse/OPENJPA-2670), [OPENJPA-3181](https://issues.apache.org/jira/browse/OPENJPA-3181) |
| 2 | `core.entityManager.Client1` `autoCloseableTest` | TCK challenge, excluded since #31: the test needs the optional `Persistence.createEntityManagerFactory` inside the container | [platform-tck#2761](https://github.com/jakartaee/platform-tck/issues/2761) |
| 1 | `core.entityManager.Client1` `isJoinedToTransactionTest` (pmservlet) | OpenJPA returns false for an entity manager created inside the JTA transaction | [OPENJPA-3180](https://issues.apache.org/jira/browse/OPENJPA-3180) |

## TCK challenges

Excluded in every mode, also in CI ([exclusions/tck-challenges/](exclusions/tck-challenges/)):

| Partition | Excluded | Reason |
|---|---|---|
| `json-binding` | `SerializersCustomizationCDI{Jsp,Servlet}Test` | TCK bug, fixed in the JSON-B TCK ([jsonb-api#413](https://github.com/jakartaee/jsonb-api/pull/413)) but not in Platform TCK 11.0.3 ([platform-tck#2757](https://github.com/jakartaee/platform-tck/pull/2757)) |
| `persistence-javatest` | `core.entityManager` `Client1{Pm,Pu}servletTest#autoCloseableTest` | requires the Java SE bootstrapping API inside the container, which Jakarta Persistence 3.2 section 9.7 makes optional; challenge open, not accepted yet ([platform-tck#2761](https://github.com/jakartaee/platform-tck/issues/2761)). Fails on OpenJPA, passes on EclipseLink |

## Harness settings

- `openejb.forceReadOnlyAppNamingContext=true` makes `java:comp` read-only, as
  the EJB naming tests require
  ([TOMEE-4654](https://issues.apache.org/jira/browse/TOMEE-4654)).
- `jndiExceptionOnFailedWrite="false"` in `run/src/tomee-conf/context.xml`, so
  `close()` on Tomcat's read-only `java:comp/env` does not fail. Temporary:
  remove it once TomEE ships a Tomcat release with
  [tomcat#1290](https://github.com/apache/tomcat/pull/1290)
  ([BZ 70401](https://bz.apache.org/bugzilla/show_bug.cgi?id=70401)).
- The `persistence-javatest` partition passes
  `-Dopenjpa.jdbc.SynchronizeMappings=buildSchema(SchemaAction=none)` to the
  server, which TomEE adds to every OpenJPA persistence unit. It keeps the TCK
  schema unchanged and only gives the property a value. Temporary: remove it
  once OpenJPA ships the fix for
  [OPENJPA-3173](https://issues.apache.org/jira/browse/OPENJPA-3173).
- The `tags` partition creates the JSTL tables
  (`environment/database/jstl-derby.ddl.sql`) and sets the JAXP
  `accessExternal*` options on the server JVM.
