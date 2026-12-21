# Known Platform failures

CI runs the Platform catalog without exclusions (`TCK_EXCLUSIONS=none`), apart
from the TCK challenges below, so the latest `main-tck-pipeline` run is the
source of truth. The files in
[exclusions/](exclusions/) record the same gaps for local runs
(`TCK_EXCLUSIONS=reviewed`, the default). `TOMEE_CLASSIFIER=webprofile` adds
the overrides in [exclusions/webprofile/](exclusions/webprofile/).

## main-tck-pipeline #26

TomEE `main` at apache/tomee@c872c5828a, Plume, Java 21, 2026-12-19:
**10,111 of 10,115 tests pass (99.96%)**, 1,128 of 1,130 classes. Only
`rest` is not green.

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
| `rest` | 129 / 133 | 16 / 18 |
| `tags` | 541 / 541 | 50 / 50 |
| `transactions` | 154 / 154 | 16 / 16 |
| `websocket-platform` | 12 / 12 | 5 / 5 |
| `signature` | 2 / 2 | 2 / 2 |

Since #22, `enterprise-beans-30` passes with the harness setting below, and
apache/tomee#3234 ([TOMEE-4742](https://issues.apache.org/jira/browse/TOMEE-4742))
fixed 32 `rest` tests. `json-binding` counts without the challenged classes.

Plus ([main-tck-pipeline #27](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/27/),
same commit, MyFaces and OpenJPA) adds the `signature` and
`persistence-javatest` gaps below; `rest` fails the same 4 tests.

## Open gaps

| Partition | Failing | Cause | Tracking |
|---|---|---|---|
| `rest` | `jaxrs21/platform/providers/jsonp` (2 tests) | CXF `JsrJsonpProvider` cannot write scalar JSON-P values; fixed for CXF 4.2.6 (TomEE ships 4.2.4) | [CXF-9293](https://issues.apache.org/jira/browse/CXF-9293) |
| `rest` | `platform/beanvalidation/annotation`: `validateExecutableIsInvalidForBeingShortTest`, `validateExecutableIsNotValidatedTest` | still failing after apache/tomee#3234, to be analyzed | [TOMEE-4742](https://issues.apache.org/jira/browse/TOMEE-4742) |
| `signature` | `ClientSignature{Jsp,Servlet}Test`, webprofile and plus | MyFaces 4.1.4 `UIComponent.getRenderer` signature; fixed for MyFaces 4.1.5 | [MYFACES-4788](https://issues.apache.org/jira/browse/MYFACES-4788), [TOMEE-4739](https://issues.apache.org/jira/browse/TOMEE-4739) |
| `persistence-javatest` | webprofile and plus: 171 tests in 27 classes (plus #27, OpenJPA 4.3.0-SNAPSHOT; 247 classes before) | OpenJPA gaps; Plume (EclipseLink) passes all 450 classes | [TOMEE-4743](https://issues.apache.org/jira/browse/TOMEE-4743) |

## TCK challenges

Excluded in every mode, also in CI ([exclusions/tck-challenges/](exclusions/tck-challenges/)):

| Partition | Excluded | Reason |
|---|---|---|
| `json-binding` | `SerializersCustomizationCDI{Jsp,Servlet}Test` | TCK bug, fixed in the JSON-B TCK ([jsonb-api#413](https://github.com/jakartaee/jsonb-api/pull/413)) but not in Platform TCK 11.0.3 ([platform-tck#2757](https://github.com/jakartaee/platform-tck/pull/2757)) |

## Harness settings

- `openejb.forceReadOnlyAppNamingContext=true` makes `java:comp` read-only, as
  the EJB naming tests require
  ([TOMEE-4654](https://issues.apache.org/jira/browse/TOMEE-4654)).
- `jndiExceptionOnFailedWrite="false"` in `run/src/tomee-conf/context.xml`, so
  `close()` on Tomcat's read-only `java:comp/env` does not fail. Temporary:
  remove it once TomEE ships a Tomcat release with
  [tomcat#1290](https://github.com/apache/tomcat/pull/1290)
  ([BZ 70401](https://bz.apache.org/bugzilla/show_bug.cgi?id=70401)).
- The `tags` partition creates the JSTL tables
  (`environment/database/jstl-derby.ddl.sql`) and sets the JAXP
  `accessExternal*` options on the server JVM.
- The overlay replaces `taglibs-shade` with the Jakarta Tags 3.0 API and the
  GlassFish implementation.
