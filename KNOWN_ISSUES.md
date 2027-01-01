# Known issues

TomEE targets the Jakarta EE 11 Web Profile with the Plume and Plus
distributions. Open gaps against the TCKs, as of
[main-tck-pipeline #37](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/37/)
(2026-12-26, TomEE `main` at apache/tomee@ab9cb4e652, Plume, Java 21): 38 of
39 suites green. Only `platform/rest` is unstable, with 2 failing tests that
need CXF 4.2.6.
All TomEE issues are collected under
[TOMEE-4746](https://issues.apache.org/jira/browse/TOMEE-4746).

An exclusion records a gap; it is not a pass. Remove the entry as soon as the
test passes.

## Platform catalog

10,107 of 10,109 tests pass (99.98%). CI runs it without exclusions, apart from
TCK bugs with a challenge. Open gaps:
[runner-webprofile/KNOWN_FAILURES.md](runner-webprofile/KNOWN_FAILURES.md).

## Standalone suites

All standalone suites pass on Plume with these exclusions
([runner-standalone/exclusions/](runner-standalone/exclusions/)). Suites not
listed have none.

| Suite | Excluded | Cause | Tracking |
|---|---|---|---|
| `authentication` | 1 method | `ServletProfileSPITest#CheckMsgInfoKey` always requires the `PolicyContext` key of a Jakarta Authorization compatible container; Tomcat does not pass it and the Web Profile does not include Jakarta Authorization (TCK challenge, not accepted yet; fix proposed in [authentication#253](https://github.com/jakartaee/authentication/pull/253)) | [TOMEE-4745](https://issues.apache.org/jira/browse/TOMEE-4745), [authentication#219](https://github.com/jakartaee/authentication/issues/219) |
| `cdi` | 79 entries | OpenWebBeans 4.1 has no build-compatible extensions (`BuildServices`), which the method invoker tests also use; some observer, specialization and interceptor cases. In progress: [openwebbeans#150](https://github.com/apache/openwebbeans/pull/150) (extensions, an optional module TomEE has to add), [openwebbeans#148](https://github.com/apache/openwebbeans/pull/148) (stereotypes, merged), [openwebbeans#149](https://github.com/apache/openwebbeans/pull/149) (invokers, merged), [apache/tomee#3251](https://github.com/apache/tomee/pull/3251) (discovery) | [TOMEE-4744](https://issues.apache.org/jira/browse/TOMEE-4744), [OWB-1476](https://issues.apache.org/jira/browse/OWB-1476) |
| `cdi-ee` | 103 entries | as `cdi` | [TOMEE-4744](https://issues.apache.org/jira/browse/TOMEE-4744), [OWB-1476](https://issues.apache.org/jira/browse/OWB-1476) |
| `faces` | 8 entries | `Spec1760IT`'s `faces-config.xml` binds `xsi` to the https XSI namespace and does not conform to the Faces schema (accepted TCK challenge; TomEE accepts the descriptor since TOMEE-4644) | [TOMEE-4644](https://issues.apache.org/jira/browse/TOMEE-4644), [faces#2303](https://github.com/jakartaee/faces/issues/2303) |
| | | `Spec1260IT` (3 methods) does not accept the prefix-mapped URLs the specification defines (accepted TCK challenge; fails on MyFaces, passes on Mojarra) | [faces#2306](https://github.com/jakartaee/faces/issues/2306) |
| | | `<f:validateWholeBean>`: Mojarra matches inputs with `equals()` on the CDI proxy, which OWB forwards to the instance, so nothing is validated (Mojarra; fixed by [mojarra#6251](https://github.com/eclipse-ee4j/mojarra/pull/6251), merged for 4.0.34; TomEE needs a 4.1 release with it) | [TOMEE-4646](https://issues.apache.org/jira/browse/TOMEE-4646) |
| | | `MethodValidationIT` expects Hibernate Validator's `ConstraintViolationException` message text (accepted TCK challenge; fixed in the TCK by [faces#2308](https://github.com/jakartaee/faces/pull/2308)) | [TOMEE-4647](https://issues.apache.org/jira/browse/TOMEE-4647), [faces#2302](https://github.com/jakartaee/faces/issues/2302) |

The CDI lists were checked on 2026-12-29 with a local run without exclusions
(Plume, OpenWebBeans 4.1.2-20261227.174702-9, which contains
openwebbeans#148): all entries still fail and no other test does.

Fixed and no longer excluded, confirmed by #37:

- `faces`: `Issue2162IT`
  ([OWB-1482](https://issues.apache.org/jira/browse/OWB-1482)), and
  `Issue3729IT`, `Issue3730IT`, `Issue3731IT`, `Spec1582RequestCookieMap2IT` and
  `Spec1582ViewMap2IT`
  ([TOMEE-4645](https://issues.apache.org/jira/browse/TOMEE-4645),
  [OWB-1475](https://issues.apache.org/jira/browse/OWB-1475)). Both fixes need
  OpenWebBeans 4.1.2, which is not released yet.
- `platform/rest`: the two `validateExecutable*` tests
  ([TOMEE-4742](https://issues.apache.org/jira/browse/TOMEE-4742)).

Confirmed by #39: `incorrectPathOnClassTest` (`annotationprecedence.subclass`,
`rest` suite), no longer excluded since tomee-tck 9fb14bd
([TOMEE-4659](https://issues.apache.org/jira/browse/TOMEE-4659)).

Spec violations no TCK test covers:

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

[main-tck-pipeline #40](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/40/)
(2026-12-31, TomEE `main` at apache/tomee@2c78f82dbd, Plus, Java 21, MyFaces
4.1.5 release candidate, OpenJPA 4.3.0, OpenWebBeans 4.1.2-SNAPSHOT): 37 of 39
suites green, 12 failing tests. `platform/rest` fails the same 2 tests as Plume
(CXF 4.2.6). The exclusions above are written for Plume; on Plus this suite
fails in addition:

| Suite | Failing | Cause |
|---|---|---|
| `standalone/faces` | `Spec1582*IT` (9) | OpenWebBeans ignores the type parameters in `Instance.select(TypeLiteral)` ([OWB-1480](https://issues.apache.org/jira/browse/OWB-1480)); fix in [openwebbeans#154](https://github.com/apache/openwebbeans/pull/154) |
| | `AjaxTestsIT#ajaxTagWrappingTest` (`old-tck-selenium`) | `ajaxTagWrap.xhtml` has `<f:ajax render="form">`, but the id of its form is `form1`. MyFaces throws a `ComponentNotFoundException` and answers 500. MyFaces 4.1.4 does the same, but left the partially rendered page in the response, in which the test found its elements. Since [MYFACES-4791](https://issues.apache.org/jira/browse/MYFACES-4791) the response is the error page. TCK challenge, not accepted yet: [faces#2314](https://github.com/jakartaee/faces/issues/2314), fix proposed in [faces#2315](https://github.com/jakartaee/faces/pull/2315); with it the test passes on MyFaces 4.1.5 and Mojarra 4.1.24. Exclude it once the challenge is accepted |

Fixed by MyFaces 4.1.5 and confirmed by #40:

- `platform/signature`: `ClientSignature{Jsp,Servlet}Test`
  ([MYFACES-4788](https://issues.apache.org/jira/browse/MYFACES-4788))
- `standalone/faces`: `Spec1337IT#testResourceEL3`
  ([MYFACES-4791](https://issues.apache.org/jira/browse/MYFACES-4791))
- `standalone/faces-old`: `facesFlowWebInfEntryExitTest`
  ([MYFACES-4790](https://issues.apache.org/jira/browse/MYFACES-4790))

MyFaces 4.1.5 is under vote; OpenWebBeans 4.1.2 is not released yet.

## CI

`main-tck-pipeline` builds TomEE once, runs the smoke gate (JDK 17 and 21),
then each suite as a `main-tck-suite` build. The Platform catalog is expected
UNSTABLE until its gaps are fixed; the standalone suites are expected green.
See [README.md](README.md).
