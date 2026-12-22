# Known issues

Open TomEE gaps against the Jakarta EE 11 TCKs, as of
[main-tck-pipeline #30](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/30/)
(2026-12-21, TomEE `main` at apache/tomee@97f8bb1cf0, Plume, Java 21): 37 of
39 suites green. `platform/rest` is unstable, and `standalone/mail` failed
before running a test because its runner still expected `angus-activation`;
fixed in 5b3fe09, not yet confirmed by a run.
All TomEE issues are collected under
[TOMEE-4746](https://issues.apache.org/jira/browse/TOMEE-4746).

An exclusion records a gap; it is not a pass. Remove the entry as soon as the
test passes.

## Platform catalog

10,107 of 10,111 tests pass (99.96%). CI runs it without exclusions, apart from
TCK bugs with a challenge. Open gaps:
[runner-webprofile/KNOWN_FAILURES.md](runner-webprofile/KNOWN_FAILURES.md).

## Standalone suites

All standalone suites except `mail` (see above) pass with these exclusions
([runner-standalone/exclusions/](runner-standalone/exclusions/)). Suites not
listed have none.

| Suite | Excluded | Cause | Tracking |
|---|---|---|---|
| `authentication` | 1 method | `ServletProfileSPITest#CheckMsgInfoKey` requires Jakarta Authorization, which the Web Profile does not mandate (TCK challenge) | [TOMEE-4745](https://issues.apache.org/jira/browse/TOMEE-4745), [authentication#219](https://github.com/jakartaee/authentication/issues/219) |
| `cdi` | 79 entries | OpenWebBeans 4.1 has no build-compatible extensions (`BuildServices`), which the method invoker tests also use; some observer, specialization and interceptor cases. In progress: [openwebbeans#150](https://github.com/apache/openwebbeans/pull/150) (extensions, an optional module TomEE has to add), [openwebbeans#148](https://github.com/apache/openwebbeans/pull/148) (stereotypes), [openwebbeans#149](https://github.com/apache/openwebbeans/pull/149) (invokers, merged), [apache/tomee#3251](https://github.com/apache/tomee/pull/3251) (discovery) | [TOMEE-4744](https://issues.apache.org/jira/browse/TOMEE-4744), [OWB-1476](https://issues.apache.org/jira/browse/OWB-1476) |
| `cdi-ee` | 104 entries | as `cdi` | [TOMEE-4744](https://issues.apache.org/jira/browse/TOMEE-4744), [OWB-1476](https://issues.apache.org/jira/browse/OWB-1476) |
| `faces` | 11 entries | `Spec1760IT`'s `faces-config.xml` binds `xsi` to the https XSI namespace and does not conform to the Faces schema (accepted TCK challenge; TomEE accepts the descriptor since TOMEE-4644) | [TOMEE-4644](https://issues.apache.org/jira/browse/TOMEE-4644), [faces#2303](https://github.com/jakartaee/faces/issues/2303) |
| | | OWB client proxies of interfaces do not forward `toString()`, so the implicit-object maps print the proxy (OpenWebBeans; fix in [openwebbeans#145](https://github.com/apache/openwebbeans/pull/145)) | [TOMEE-4645](https://issues.apache.org/jira/browse/TOMEE-4645), [OWB-1475](https://issues.apache.org/jira/browse/OWB-1475) |
| | | `<f:validateWholeBean>`: Mojarra matches inputs with `equals()` on the CDI proxy, which OWB forwards to the instance, so nothing is validated (Mojarra; fix in [mojarra#6251](https://github.com/eclipse-ee4j/mojarra/pull/6251)) | [TOMEE-4646](https://issues.apache.org/jira/browse/TOMEE-4646) |
| | | `MethodValidationIT` expects Hibernate Validator's `ConstraintViolationException` message text (TCK challenge) | [TOMEE-4647](https://issues.apache.org/jira/browse/TOMEE-4647), [faces#2302](https://github.com/jakartaee/faces/issues/2302) |
| | | `Issue2162IT`: ajax script count differs under Chrome (passes under HtmlUnit) | — |
| `rest` | 1 method | `PUT` and `DELETE` on a path no resource matches answer 405 instead of 404, from Tomcat's `DefaultServlet`; fix in [apache/tomee#3256](https://github.com/apache/tomee/pull/3256) | [TOMEE-4659](https://issues.apache.org/jira/browse/TOMEE-4659) |

Found while fixing the REST gaps, not covered by a TCK test:

- [TOMEE-4773](https://issues.apache.org/jira/browse/TOMEE-4773): the return
  value of a getter resource method on a CDI bean is not validated.
- [TOMEE-4774](https://issues.apache.org/jira/browse/TOMEE-4774): an invalid
  return value of a CDI resource method answers 400 instead of 500.

The system properties and overlays the runners need are documented in
[runner-standalone/README.md](runner-standalone/README.md) and
[runner-webprofile/README.md](runner-webprofile/README.md).

## Plus

[main-tck-pipeline #29](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/29/)
(2026-12-21, apache/tomee@542d238b6a, MyFaces, OpenJPA 4.3.0-SNAPSHOT
r133d072): 33 of 39 suites green. `platform/rest` and `standalone/mail` fail as
on Plume. The exclusions above are written for Plume; on Plus these suites fail
in addition:

| Suite | Failing | Cause |
|---|---|---|
| `platform/persistence-javatest` | 19 of 3,816 tests (171 in #28) | mostly OpenJPA gaps, see [runner-webprofile/KNOWN_FAILURES.md](runner-webprofile/KNOWN_FAILURES.md) ([TOMEE-4743](https://issues.apache.org/jira/browse/TOMEE-4743)) |
| `platform/signature` | `ClientSignature{Jsp,Servlet}Test` | MyFaces 4.1.4 signature, fixed for 4.1.5 ([MYFACES-4788](https://issues.apache.org/jira/browse/MYFACES-4788)) |
| `standalone/faces` | `Spec1582*IT` (7, injected implicit-object maps answer 500), `Spec1337IT#testResourceEL3`, `Spec1260IT` (3), `ExtensionlessMappingIT#testExtensionlessMappingFoo` | MyFaces on TomEE, to be analyzed |
| `standalone/faces-old` | `applicationFactoryGetSetApplicationTest`, `facesFlowWebInfEntryExitTest` | MyFaces on TomEE, to be analyzed |

`standalone/rest` failed in #27 and passes since #28 (`sseBroadcastTest` was
flaky). `standalone/persistence` passes on OpenJPA since its forked JVM gets
4g.

## CI

`main-tck-pipeline` builds TomEE once, runs the smoke gate (JDK 17 and 21),
then each suite as a `main-tck-suite` build. The Platform catalog is expected
UNSTABLE until its gaps are fixed; the standalone suites are expected green.
See [README.md](README.md).
