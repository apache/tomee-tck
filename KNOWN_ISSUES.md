# Known issues

Open TomEE gaps against the Jakarta EE 11 TCKs, as of
[main-tck-pipeline #33](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/33/)
(2026-12-24, TomEE `main` at apache/tomee@97f8bb1cf0, Plume, Java 21): 38 of
39 suites green, `platform/rest` is unstable. Same results as #32, apart
from the challenged `autoCloseableTest`, which is excluded since.
All TomEE issues are collected under
[TOMEE-4746](https://issues.apache.org/jira/browse/TOMEE-4746).

An exclusion records a gap; it is not a pass. Remove the entry as soon as the
test passes.

## Platform catalog

10,105 of 10,109 tests pass (99.96%). CI runs it without exclusions, apart from
TCK bugs with a challenge. Open gaps:
[runner-webprofile/KNOWN_FAILURES.md](runner-webprofile/KNOWN_FAILURES.md).

## Standalone suites

All standalone suites pass with these exclusions
([runner-standalone/exclusions/](runner-standalone/exclusions/)). Suites not
listed have none.

| Suite | Excluded | Cause | Tracking |
|---|---|---|---|
| `authentication` | 1 method | `ServletProfileSPITest#CheckMsgInfoKey` requires Jakarta Authorization, which the Web Profile does not mandate (TCK challenge) | [TOMEE-4745](https://issues.apache.org/jira/browse/TOMEE-4745), [authentication#219](https://github.com/jakartaee/authentication/issues/219) |
| `cdi` | 79 entries | OpenWebBeans 4.1 has no build-compatible extensions (`BuildServices`), which the method invoker tests also use; some observer, specialization and interceptor cases. In progress: [openwebbeans#150](https://github.com/apache/openwebbeans/pull/150) (extensions, an optional module TomEE has to add), [openwebbeans#148](https://github.com/apache/openwebbeans/pull/148) (stereotypes), [openwebbeans#149](https://github.com/apache/openwebbeans/pull/149) (invokers, merged), [apache/tomee#3251](https://github.com/apache/tomee/pull/3251) (discovery) | [TOMEE-4744](https://issues.apache.org/jira/browse/TOMEE-4744), [OWB-1476](https://issues.apache.org/jira/browse/OWB-1476) |
| `cdi-ee` | 104 entries | as `cdi` | [TOMEE-4744](https://issues.apache.org/jira/browse/TOMEE-4744), [OWB-1476](https://issues.apache.org/jira/browse/OWB-1476) |
| `faces` | 13 entries | `Spec1760IT`'s `faces-config.xml` binds `xsi` to the https XSI namespace and does not conform to the Faces schema (accepted TCK challenge; TomEE accepts the descriptor since TOMEE-4644) | [TOMEE-4644](https://issues.apache.org/jira/browse/TOMEE-4644), [faces#2303](https://github.com/jakartaee/faces/issues/2303) |
| | | `Spec1260IT` (3 methods) does not accept the prefix-mapped URLs the specification defines (accepted TCK challenge; fails on MyFaces, passes on Mojarra) | [faces#2306](https://github.com/jakartaee/faces/issues/2306) |
| | | OWB client proxies of interfaces do not forward `toString()`, so the implicit-object maps print the proxy (OpenWebBeans; fix in [openwebbeans#145](https://github.com/apache/openwebbeans/pull/145)) | [TOMEE-4645](https://issues.apache.org/jira/browse/TOMEE-4645), [OWB-1475](https://issues.apache.org/jira/browse/OWB-1475) |
| | | `<f:validateWholeBean>`: Mojarra matches inputs with `equals()` on the CDI proxy, which OWB forwards to the instance, so nothing is validated (Mojarra; fixed by [mojarra#6251](https://github.com/eclipse-ee4j/mojarra/pull/6251), merged for 4.0.34; TomEE needs a 4.1 release with it) | [TOMEE-4646](https://issues.apache.org/jira/browse/TOMEE-4646) |
| | | `MethodValidationIT` expects Hibernate Validator's `ConstraintViolationException` message text (accepted TCK challenge; fixed in the TCK by [faces#2308](https://github.com/jakartaee/faces/pull/2308)) | [TOMEE-4647](https://issues.apache.org/jira/browse/TOMEE-4647), [faces#2302](https://github.com/jakartaee/faces/issues/2302) |
| `rest` | 1 method | `PUT` and `DELETE` on a path no resource matches answer 405 instead of 404, from Tomcat's `DefaultServlet`; fix in [apache/tomee#3256](https://github.com/apache/tomee/pull/3256) | [TOMEE-4659](https://issues.apache.org/jira/browse/TOMEE-4659) |

`Issue2162IT` of the `faces` suite is no longer excluded. It passes on Plus
(MyFaces) and fails on Plume until OpenWebBeans is fixed: equal EL method
expressions are not equal once OpenWebBeans wraps them, so Mojarra registers and
calls a `preRenderView` listener twice
([OWB-1482](https://issues.apache.org/jira/browse/OWB-1482), fix in
[openwebbeans#158](https://github.com/apache/openwebbeans/pull/158)).

Spec violations no TCK test covers:

- [TOMEE-4773](https://issues.apache.org/jira/browse/TOMEE-4773): the return
  value of a getter resource method on a CDI bean is not validated. Needs
  [BVAL-235](https://issues.apache.org/jira/browse/BVAL-235).
- [TOMEE-4774](https://issues.apache.org/jira/browse/TOMEE-4774): an invalid
  return value of a CDI resource method answers 400. Jakarta REST 4.0,
  [section 7.6](https://jakarta.ee/specifications/restful-ws/4.0/jakarta-restful-ws-spec-4.0.html#validation_and_error_reporting),
  requires 500.
- [TOMEE-4775](https://issues.apache.org/jira/browse/TOMEE-4775):
  `@Transactional` applies the rollback decision for the first exception of a
  method to all later ones, so a `RuntimeException` can commit (Jakarta
  Transactions 2.0, section 3.7).
- [TOMEE-4776](https://issues.apache.org/jira/browse/TOMEE-4776):
  `metadata-complete="true"` in `web.xml` switches off CDI (Jakarta Servlet
  6.1, section 8.1).

TOMEE-4775 and TOMEE-4776 were reproduced on the 11.0.0-SNAPSHOT builds of
2026-12-24 and 2026-12-22.

The system properties and overlays the runners need are documented in
[runner-standalone/README.md](runner-standalone/README.md) and
[runner-webprofile/README.md](runner-webprofile/README.md).

## Plus

[main-tck-pipeline #34](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/34/)
(2026-12-24, apache/tomee@d06f654040, MyFaces 4.1.4, OpenJPA
4.3.0-20261224.115544-42, OpenWebBeans 4.1.2-20261224.174656-7): 33 of 39
suites green. `platform/rest` fails as on Plume. The exclusions above are
written for Plume; on Plus these suites fail in addition:

| Suite | Failing | Cause |
|---|---|---|
| `platform/persistence-javatest` | 4 of 3,813 tests | OpenJPA. Fixed after the run for 4.3.0: [OPENJPA-3180](https://issues.apache.org/jira/browse/OPENJPA-3180), [OPENJPA-2670](https://issues.apache.org/jira/browse/OPENJPA-2670). Open: [openjpa#406](https://github.com/apache/openjpa/pull/406), [openjpa#408](https://github.com/apache/openjpa/pull/408). See [runner-webprofile/KNOWN_FAILURES.md](runner-webprofile/KNOWN_FAILURES.md) ([TOMEE-4743](https://issues.apache.org/jira/browse/TOMEE-4743)) |
| `platform/signature` | `ClientSignature{Jsp,Servlet}Test` | MyFaces 4.1.4 signature, fixed for 4.1.5 ([MYFACES-4788](https://issues.apache.org/jira/browse/MYFACES-4788)) |
| `standalone/faces` | `Spec1582*IT` (7) | OpenWebBeans ignores the type parameters in `Instance.select(TypeLiteral)` ([OWB-1480](https://issues.apache.org/jira/browse/OWB-1480)); fix in [openwebbeans#154](https://github.com/apache/openwebbeans/pull/154) |
| | `Spec1337IT#testResourceEL3` | MyFaces leaves the partially rendered page in the response, so Tomcat does not write its error page; fixed for 4.1.5 ([MYFACES-4791](https://issues.apache.org/jira/browse/MYFACES-4791)) |
| | `Spec1260IT` (3) | Accepted TCK challenge, excluded since the run (see above). MyFaces 4.1.5 also changes the mapping it picks ([MYFACES-4792](https://issues.apache.org/jira/browse/MYFACES-4792)) |
| `standalone/faces-old` | `facesFlowWebInfEntryExitTest` | MyFaces does not find the start node of a flow defined in `/WEB-INF`; fixed for 4.1.5 ([MYFACES-4790](https://issues.apache.org/jira/browse/MYFACES-4790)) |
| `standalone/persistence` | no test ran | The CI build failed before the tests started; its log is gone. The same TomEE zip passes the suite locally on Java 21 (2,135 tests, 0 failures, 4 skipped), so this is no OpenJPA gap |

Fixed since #31: `applicationFactoryGetSetApplicationTest`
([OWB-1481](https://issues.apache.org/jira/browse/OWB-1481), OpenWebBeans
4.1.2-SNAPSHOT) and `ExtensionlessMappingIT` (`COOKIE` session tracking mode
in the runner). MyFaces 4.1.5 is not released yet.

## CI

`main-tck-pipeline` builds TomEE once, runs the smoke gate (JDK 17 and 21),
then each suite as a `main-tck-suite` build. The Platform catalog is expected
UNSTABLE until its gaps are fixed; the standalone suites are expected green.
See [README.md](README.md).
