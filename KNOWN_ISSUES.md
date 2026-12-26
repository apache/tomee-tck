# Known issues

Open TomEE gaps against the Jakarta EE 11 TCKs, as of
[main-tck-pipeline #36](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/36/)
(2026-12-25, TomEE `main` at apache/tomee@c8aa8d0ebf, Plume, Java 21): 37 of
39 suites green. `platform/rest` is unstable with the same 4 tests as in #33,
`standalone/faces` fails with `Issue2162IT`, which is no longer excluded.
All TomEE issues are collected under
[TOMEE-4746](https://issues.apache.org/jira/browse/TOMEE-4746).

An exclusion records a gap; it is not a pass. Remove the entry as soon as the
test passes.

## Platform catalog

10,105 of 10,109 tests pass (99.96%). CI runs it without exclusions, apart from
TCK bugs with a challenge. Open gaps:
[runner-webprofile/KNOWN_FAILURES.md](runner-webprofile/KNOWN_FAILURES.md).

## Standalone suites

Apart from the six `faces` tests below, all standalone suites pass on Plume with these exclusions
([runner-standalone/exclusions/](runner-standalone/exclusions/)). Suites not
listed have none.

| Suite | Excluded | Cause | Tracking |
|---|---|---|---|
| `authentication` | 1 method | `ServletProfileSPITest#CheckMsgInfoKey` requires Jakarta Authorization, which the Web Profile does not mandate (TCK challenge) | [TOMEE-4745](https://issues.apache.org/jira/browse/TOMEE-4745), [authentication#219](https://github.com/jakartaee/authentication/issues/219) |
| `cdi` | 79 entries | OpenWebBeans 4.1 has no build-compatible extensions (`BuildServices`), which the method invoker tests also use; some observer, specialization and interceptor cases. In progress: [openwebbeans#150](https://github.com/apache/openwebbeans/pull/150) (extensions, an optional module TomEE has to add), [openwebbeans#148](https://github.com/apache/openwebbeans/pull/148) (stereotypes), [openwebbeans#149](https://github.com/apache/openwebbeans/pull/149) (invokers, merged), [apache/tomee#3251](https://github.com/apache/tomee/pull/3251) (discovery) | [TOMEE-4744](https://issues.apache.org/jira/browse/TOMEE-4744), [OWB-1476](https://issues.apache.org/jira/browse/OWB-1476) |
| `cdi-ee` | 104 entries | as `cdi` | [TOMEE-4744](https://issues.apache.org/jira/browse/TOMEE-4744), [OWB-1476](https://issues.apache.org/jira/browse/OWB-1476) |
| `faces` | 8 entries | `Spec1760IT`'s `faces-config.xml` binds `xsi` to the https XSI namespace and does not conform to the Faces schema (accepted TCK challenge; TomEE accepts the descriptor since TOMEE-4644) | [TOMEE-4644](https://issues.apache.org/jira/browse/TOMEE-4644), [faces#2303](https://github.com/jakartaee/faces/issues/2303) |
| | | `Spec1260IT` (3 methods) does not accept the prefix-mapped URLs the specification defines (accepted TCK challenge; fails on MyFaces, passes on Mojarra) | [faces#2306](https://github.com/jakartaee/faces/issues/2306) |
| | | `<f:validateWholeBean>`: Mojarra matches inputs with `equals()` on the CDI proxy, which OWB forwards to the instance, so nothing is validated (Mojarra; fixed by [mojarra#6251](https://github.com/eclipse-ee4j/mojarra/pull/6251), merged for 4.0.34; TomEE needs a 4.1 release with it) | [TOMEE-4646](https://issues.apache.org/jira/browse/TOMEE-4646) |
| | | `MethodValidationIT` expects Hibernate Validator's `ConstraintViolationException` message text (accepted TCK challenge; fixed in the TCK by [faces#2308](https://github.com/jakartaee/faces/pull/2308)) | [TOMEE-4647](https://issues.apache.org/jira/browse/TOMEE-4647), [faces#2302](https://github.com/jakartaee/faces/issues/2302) |

Six `faces` tests are no longer excluded and need an OpenWebBeans
4.1.2-SNAPSHOT newer than 4.1.2-20261224.174656-7, which #35 and #36 used
(4.1.2-20261226.174701-8 has both fixes):

- `Issue2162IT` fails on Plume and passes on Plus: equal EL method expressions
  were not equal once OpenWebBeans wrapped them, so Mojarra called a
  `preRenderView` listener twice
  ([OWB-1482](https://issues.apache.org/jira/browse/OWB-1482), merged in
  [openwebbeans#158](https://github.com/apache/openwebbeans/pull/158)).
- `Issue3729IT`, `Issue3730IT`, `Issue3731IT`, `Spec1582RequestCookieMap2IT` and
  `Spec1582ViewMap2IT` were excluded in both runs: client proxies of interfaces
  did not forward `toString()`
  ([TOMEE-4645](https://issues.apache.org/jira/browse/TOMEE-4645),
  [OWB-1475](https://issues.apache.org/jira/browse/OWB-1475), merged in
  [openwebbeans#145](https://github.com/apache/openwebbeans/pull/145)).

`incorrectPathOnClassTest` of the `rest` suite is no longer excluded either: a
`PUT` or `DELETE` on a path no resource matches answers 404 since
apache/tomee@578270e0be
([TOMEE-4659](https://issues.apache.org/jira/browse/TOMEE-4659)). It was
excluded in #35 and #36.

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

[main-tck-pipeline #35](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/35/)
(2026-12-25, Plus, MyFaces 4.1.4, OpenJPA 4.3.0-20261225.134625-46,
OpenWebBeans 4.1.2-20261224.174656-7): 35 of 39 suites green, 15 failing tests.
`platform/rest` fails as on Plume. The exclusions above are written for Plume;
on Plus these suites fail in addition:

| Suite | Failing | Cause |
|---|---|---|
| `platform/signature` | `ClientSignature{Jsp,Servlet}Test` | MyFaces 4.1.4 signature, fixed for 4.1.5 ([MYFACES-4788](https://issues.apache.org/jira/browse/MYFACES-4788)) |
| `standalone/faces` | `Spec1582*IT` (7) | OpenWebBeans ignores the type parameters in `Instance.select(TypeLiteral)` ([OWB-1480](https://issues.apache.org/jira/browse/OWB-1480)); fix in [openwebbeans#154](https://github.com/apache/openwebbeans/pull/154) |
| | `Spec1337IT#testResourceEL3` | MyFaces leaves the partially rendered page in the response, so Tomcat does not write its error page; fixed for 4.1.5 ([MYFACES-4791](https://issues.apache.org/jira/browse/MYFACES-4791)) |
| `standalone/faces-old` | `facesFlowWebInfEntryExitTest` | MyFaces does not find the start node of a flow defined in `/WEB-INF`; fixed for 4.1.5 ([MYFACES-4790](https://issues.apache.org/jira/browse/MYFACES-4790)) |

Fixed since #34: all `platform/persistence-javatest` tests pass with the
OpenJPA snapshot above
([TOMEE-4743](https://issues.apache.org/jira/browse/TOMEE-4743)), and
`standalone/persistence` ran again and passes. OpenJPA 4.3.0, OpenWebBeans 4.1.2
and MyFaces 4.1.5 are not released yet.

## CI

`main-tck-pipeline` builds TomEE once, runs the smoke gate (JDK 17 and 21),
then each suite as a `main-tck-suite` build. The Platform catalog is expected
UNSTABLE until its gaps are fixed; the standalone suites are expected green.
See [README.md](README.md).
