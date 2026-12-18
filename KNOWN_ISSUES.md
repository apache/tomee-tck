# Known issues

Open TomEE gaps against the Jakarta EE 11 TCKs, as of
[main-tck-pipeline #22](https://ci-builds.apache.org/job/Tomee/job/main-tck-pipeline/22/)
(2026-12-17, TomEE `main` at apache/tomee@d7bc955cb0, Plume, Java 21).
All TomEE issues are collected under
[TOMEE-4746](https://issues.apache.org/jira/browse/TOMEE-4746).

An exclusion records a gap; it is not a pass. Remove the entry as soon as the
test passes.

## Platform catalog

10,073 of 10,113 tests pass (99.6%). CI runs it without exclusions, apart from
TCK bugs with a challenge. Open gaps:
[runner-webprofile/KNOWN_FAILURES.md](runner-webprofile/KNOWN_FAILURES.md).

## Standalone suites

All standalone suites pass with these exclusions
([runner-standalone/exclusions/](runner-standalone/exclusions/)). Suites not
listed have none.

| Suite | Excluded | Cause | Tracking |
|---|---|---|---|
| `authentication` | 1 method | `ServletProfileSPITest#CheckMsgInfoKey` requires Jakarta Authorization, which the Web Profile does not mandate (TCK challenge) | [TOMEE-4745](https://issues.apache.org/jira/browse/TOMEE-4745), [authentication#219](https://github.com/jakartaee/authentication/issues/219) |
| `cdi` | 79 entries | OpenWebBeans 4.1 has no build-compatible extensions (`BuildServices`), which the method invoker tests also use; some observer, specialization and interceptor cases | [TOMEE-4744](https://issues.apache.org/jira/browse/TOMEE-4744) |
| `cdi-ee` | 104 entries | as `cdi` | [TOMEE-4744](https://issues.apache.org/jira/browse/TOMEE-4744) |
| `faces` | 11 entries | `faces-config.xml` with an https XSI `schemaLocation` is rejected (TomEE; fix in apache/tomee#3249) | [TOMEE-4644](https://issues.apache.org/jira/browse/TOMEE-4644) |
| | | OWB client proxies of interfaces do not forward `toString()`, so the implicit-object maps print the proxy (OpenWebBeans; fix in apache/openwebbeans#145) | [TOMEE-4645](https://issues.apache.org/jira/browse/TOMEE-4645), [OWB-1475](https://issues.apache.org/jira/browse/OWB-1475) |
| | | `<f:validateWholeBean>`: Mojarra matches inputs with `equals()` on the CDI proxy, which OWB forwards to the instance, so nothing is validated (Mojarra) | [TOMEE-4646](https://issues.apache.org/jira/browse/TOMEE-4646) |
| | | `MethodValidationIT` expects Hibernate Validator's `ConstraintViolationException` message text (TCK, challenge needed) | [TOMEE-4647](https://issues.apache.org/jira/browse/TOMEE-4647) |
| | | `Issue2162IT`: ajax script count differs under Chrome (passes under HtmlUnit) | — |
| `jsonb` | 2 methods | TCK 3.0.0 bugs, fixed by accepted challenges in TCK 3.0.3 ([jsonb-api#344](https://github.com/jakartaee/jsonb-api/issues/344), [#347](https://github.com/jakartaee/jsonb-api/issues/347)); remove with the move to TCK 3.0.4 | [TOMEE-4768](https://issues.apache.org/jira/browse/TOMEE-4768) |
| `rest` | 1 method | a path matching only the superclass `@Path` answers 405 instead of 404 | [TOMEE-4741](https://issues.apache.org/jira/browse/TOMEE-4741) |
| `security` | 2 classes | OpenID default modules fail token validation | [TOMEE-4660](https://issues.apache.org/jira/browse/TOMEE-4660) |
| `websocket` | 3 methods | the client container always advertises `permessage-deflate` | [TOMEE-4656](https://issues.apache.org/jira/browse/TOMEE-4656) |

The system properties and overlays the runners need are documented in
[runner-standalone/README.md](runner-standalone/README.md) and
[runner-webprofile/README.md](runner-webprofile/README.md).

## CI

`main-tck-pipeline` builds TomEE once, runs the smoke gate (JDK 17 and 21),
then each suite as a `main-tck-suite` build. The Platform catalog is expected
UNSTABLE until its gaps are fixed; the standalone suites are expected green.
See [README.md](README.md).
