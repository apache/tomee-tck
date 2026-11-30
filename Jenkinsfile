#!groovy
/*
 * Licensed to the Apache Software Foundation (ASF) under one or more
 * contributor license agreements. See the NOTICE file distributed with
 * this work for additional information regarding copyright ownership.
 * The ASF licenses this file to You under the Apache License, Version 2.0.
 */

def platformPartitions = []
// the suites to run after the smoke gate, resolved and validated in the Validate environment stage
def selectedSuites = []

// The version of the TomEE built by the 'Build TomEE' stage, read out of its
// reactor rather than derived from the ref: a tomee-11.0.0 tag builds 11.0.0
// and a branch builds whatever -SNAPSHOT it carries. Every suite build is
// passed it as TOMEE_VERSION so the whole pipeline tests one build.
def tomeeVersion = ''

// The tomee-tck commit this run checked out. Every suite build checks out the
// same commit, so a change pushed while the run is in flight cannot mix two
// harness versions into one result.
def harnessCommit = ''

// Standalone specification TCK runners. Every suite runs with its reviewed
// exclusion list from runner-standalone/exclusions/, so a red suite is a
// regression, not a known gap. See runner-standalone/README.md and
// KNOWN_ISSUES.md.
def standaloneSuites = ['annotations', 'di', 'el', 'concurrency', 'data', 'servlet', 'pages', 'rest',
                        'validation', 'websocket', 'jsonp', 'jsonb', 'debugging', 'persistence',
                        'transactions', 'cdi', 'cdi-ee', 'security', 'security-old', 'authentication',
                        'faces', 'faces-old', 'mail']

// The outcome of every suite build of this run: suite -> [result, number, url].
// The Report step at the end collects their test reports from it.
def suiteRuns = [:]

// Markers shared with the suite job (jenkins/suite.Jenkinsfile). ci-builds
// deletes completed builds of a job beyond its newest few, whatever the job's
// own build discarder says, so a suite build must not complete before this run
// has read it. A suite build therefore marks itself done in its description
// (SUITE_DONE plus its result) and keeps running, without an agent, until this
// run has collected all suites and says so in its own description
// (SUITES_COLLECTED), or has finished.
def SUITE_DONE = '[suite done: '
def SUITES_COLLECTED = '[suites collected]'

// Reads the result a suite build reported with SUITE_DONE, or null.
def suiteDoneResult = { String description ->
  def text = description ?: ''
  def start = text.lastIndexOf(SUITE_DONE)
  if (start < 0) {
    return null
  }
  def end = text.indexOf(']', start)
  return end < 0 ? null : text.substring(start + SUITE_DONE.length(), end).trim()
}

// Triggers one build of the suite job, waits until it reports itself done and
// maps its result onto this run, with a link to the suite build so a red stage
// leads straight to its report. A suite build that cannot be followed (e.g. it
// was deleted) is reported as LOST instead of aborting the other suites.
def runSuite = { String suiteJob, String suite ->
  def run = null
  def result = null
  try {
    run = build(
      job: suiteJob,
      waitForStart: true,
      propagate: false,
      parameters: [
        string(name: 'SUITE', value: suite),
        string(name: 'TOMEE_VERSION', value: tomeeVersion),
        string(name: 'TOMEE_CLASSIFIER', value: params.TOMEE_CLASSIFIER),
        string(name: 'UPSTREAM_JOB', value: currentBuild.fullProjectName),
        string(name: 'UPSTREAM_BUILD', value: env.BUILD_NUMBER),
        string(name: 'HARNESS_COMMIT', value: harnessCommit),
      ]
    )
    // The suite build stays running after it is done, so wait for its marker.
    // It sets the marker from post { always }, so also when it fails or is
    // aborted. (No "has it finished" check: RunWrapper.duration reports the
    // elapsed time of a running build, and its result can be set mid-run.)
    waitUntil(initialRecurrencePeriod: 15000, quiet: true) {
      result = suiteDoneResult(run.description)
      return result != null
    }
  } catch (e) {
    suiteRuns[suite] = [result: 'LOST', number: run?.number, url: '']
    catchError(buildResult: 'FAILURE', stageResult: 'FAILURE') {
      error("${suite}: LOST (${e.message})")
    }
    return 'LOST'
  }
  suiteRuns[suite] = [result: result, number: run.number, url: run.absoluteUrl]
  def message = "${suite}: ${result} ${run.absoluteUrl}"
  if (result == 'SUCCESS') {
    echo message
  } else if (result == 'UNSTABLE') {
    unstable(message)
  } else {
    catchError(buildResult: 'FAILURE', stageResult: 'FAILURE') {
      error(message)
    }
  }
  return result
}

// Copies the artifacts of every suite build (test reports, test output and
// server logs) into this run, archives them under suites/<suite> and publishes
// the test reports, so all failures of a run show up on the orchestrator
// build, plus a summary table of the suites. Runs from post, so it also reports failed runs.
def collectSuites = { String suiteJob ->
  node('ubuntu') {
    deleteDir()
    def rows = []
    def failed = []
    for (String suite : suiteRuns.keySet().sort()) {
      def run = suiteRuns[suite]
      if (run.number != null) {
        copyArtifacts(
          projectName: suiteJob,
          selector: specific("${run.number}"),
          filter: '**',
          target: "suites/${suite}",
          optional: true,
          fingerprintArtifacts: false
        )
      }
      if (run.result != 'SUCCESS') {
        failed << "${suite} (${run.result})"
      }
      rows << "| ${suite} | ${run.result} | ${run.url ?: '-'} |"
    }
    writeFile(file: 'suite-results.md', text: (['| Suite | Result | Build |', '|---|---|---|'] + rows).join('\n') + '\n')
    // everything a suite archived (reports, *-output.txt, server logs), kept
    // here because the suite builds themselves are discarded soon after
    archiveArtifacts(artifacts: 'suite-results.md,suites/**', allowEmptyArchive: true)
    junit(testResults: 'suites/**/TEST-*.xml', allowEmptyResults: true)
    currentBuild.description = failed ?
      "${failed.size()} of ${suiteRuns.size()} suites not green: ${failed.join(', ')}" :
      "all ${suiteRuns.size()} suites green"
    echo((['Suite results:'] + rows).join('\n'))
    deleteDir()
  }
}

// Collects the suites (see collectSuites) and then releases the suite builds.
def reportSuites = { String suiteJob ->
  if (!suiteRuns) {
    return
  }
  try {
    collectSuites(suiteJob)
  } finally {
    // releases the suite builds, which wait for this marker (see SUITE_DONE)
    currentBuild.description = "${currentBuild.description ?: ''} ${SUITES_COLLECTED}".trim()
  }
}

pipeline {
  agent none

  parameters {
    string(
      name: 'TOMEE_REF',
      defaultValue: 'main',
      description: 'Git tag, branch, or commit of apache/tomee to build and test. ' +
                   'The build stage clones this ref, builds the distributions and the ' +
                   'Arquillian adapter, and feeds them to every branch below.'
    )
    string(
      name: 'TOMEE_REPO_URL',
      defaultValue: 'https://github.com/apache/tomee.git',
      description: 'Repository to clone TOMEE_REF from. Point at a fork to test an ' +
                   'unmerged branch.'
    )
    choice(
      name: 'TOMEE_CLASSIFIER',
      choices: ['plume', 'webprofile', 'microprofile', 'plus'],
      description: 'TomEE distribution to test. The Platform catalog manifest and ' +
                   'the reviewed exclusion lists describe plume and webprofile; a ' +
                   'microprofile or plus run falls back to the plume expectations, ' +
                   'so read its failures against that distribution\'s scope.'
    )
    string(
      name: 'SUITES',
      defaultValue: 'all',
      description: 'Suites to run after the smoke gate: "all", or a comma-separated ' +
                   'list such as "platform/jdbc,standalone/servlet". Platform suites are ' +
                   'platform/<partition> (runner-webprofile/platform-suite.tsv), ' +
                   'standalone suites standalone/<id> (runner-standalone).'
    )
    string(
      name: 'SUITE_JOB',
      defaultValue: 'main-tck-suite',
      description: 'Jenkins job, configured with jenkins/suite.Jenkinsfile, that runs ' +
                   'one suite. Relative names resolve from this job\'s folder.'
    )
  }

  options {
    // The archived TomEE build is ~300 MB, so only the last few runs keep it:
    // enough to rebuild a suite of a recent run, without piling up on the
    // controller.
    buildDiscarder(logRotator(daysToKeepStr: '14', numToKeepStr: '10', artifactNumToKeepStr: '3'))
    // Lets the suite job copy the archived TomEE build (Copy Artifact plugin).
    copyArtifactPermission('main-tck-suite')
    disableConcurrentBuilds()
    skipDefaultCheckout()
  }

  environment {
    MAVEN_OPTS = '-Xmx2g -Djava.awt.headless=true'
  }

  stages {
    stage('Validate environment') {
      agent { label 'ubuntu' }
      tools { jdk 'jdk_21_latest' }
      options { timeout(time: 15, unit: 'MINUTES') }
      steps {
        deleteDir()

        script {
          harnessCommit = checkout(scm).GIT_COMMIT
        }

        sh 'sh environment/verify-inputs.sh --metadata-only'
        sh '''
          sh -n environment/verify-inputs.sh
          sh -n environment/reset-generated-test-environment.sh
          sh -n environment/database/require-derby-port-free.sh
          sh -n environment/database/wait-for-derby.sh
          sh -n environment/tomee/require-tomee-ports-free.sh
          sh -n environment/tomee/build-tomee.sh
          sh -n environment/ports/select-free-port.sh
          sh -n environment/certificates/generate-test-certificates.sh
          sh -n runner-webprofile/run-platform-suite.sh
          sh -n runner-standalone/run-standalone-suite.sh
          sh -n runner-standalone/verify-invoker-result.sh
          sh -n runner-standalone/javatest-report-to-junit.sh
          sh -n runner-smoke/run-smoke-suite.sh
        '''
        sh '''python3 -c '
from pathlib import Path
from xml.etree import ElementTree
[(ElementTree.parse(source), print(f"valid XML: {source}")) for source in sorted(Path("environment/tomee/conf").glob("*.xml"))]
' '''
        script {
          platformPartitions = readFile('runner-webprofile/platform-suite.tsv')
            .readLines()
            .findAll { line -> line && !line.startsWith('#') }
            .collect { line -> line.split('\\t')[0] }

          // fail before building TomEE and running the smoke suites when SUITES names an unknown suite
          def available = platformPartitions.collect { "platform/${it}".toString() } +
                          standaloneSuites.collect { "standalone/${it}".toString() }
          selectedSuites = available
          if (params.SUITES.trim() != 'all') {
            def requested = params.SUITES.split(',').collect { it.trim() }.findAll { it }
            def unknown = requested.findAll { !(it in available) }
            if (unknown) {
              error("Unknown suites ${unknown}; available: ${available.join(', ')}")
            }
            selectedSuites = requested
          }
        }
      }
      post {
        always { deleteDir() }
      }
    }

    // Build the TomEE under test once, from the requested ref, and hand the
    // result to every suite build. The harness needs more than the
    // distribution ZIP -- arquillian-tomee-remote and its TomEE dependencies
    // -- so the stage installs the whole reactor into a workspace-local
    // repository and archives the org/apache/tomee slice of it. Each suite
    // build copies that slice into its own workspace repository before
    // running, which is why every suite sets HOME to its workspace: the Maven
    // wrapper's ${HOME}/.m2/repository is then the directory the slice lands
    // in. Nothing is deployed anywhere, so concurrent jobs and workstation
    // repositories are untouched; every other dependency is resolvable from
    // Maven Central and Apache snapshots.
    //
    // The git clone and the TomEE build run on the node rather than in a
    // container: the build needs no fixed ports and produces artifacts the
    // node must archive afterwards. It checks out the harness commit the
    // Validate stage saw, like every suite build does.
    stage('Build TomEE') {
      agent { label 'ubuntu' }
      tools { jdk 'jdk_21_latest' }
      options { timeout(time: 90, unit: 'MINUTES') }
      steps {
        deleteDir()
        checkout scmGit(branches: [[name: harnessCommit]], userRemoteConfigs: scm.userRemoteConfigs)

        script {
          def output = sh(
            returnStdout: true,
            script: """
              TOMEE_REPO_URL='${params.TOMEE_REPO_URL}' \
              sh environment/tomee/build-tomee.sh '${params.TOMEE_REF}' "\${WORKSPACE}/.m2/repository"
            """
          ).trim()

          // The script prints diagnostics to stderr and the version to
          // stdout, so this reads the one line the pipeline consumes. Plain
          // string work rather than a java.util.regex.Matcher, which is not
          // serializable and would break the CPS transform.
          tomeeVersion = output.readLines()
            .findAll { it.startsWith('TOMEE_VERSION=') }
            .collect { it.substring('TOMEE_VERSION='.length()).trim() }
            .find { it }
          if (!tomeeVersion) {
            error("build-tomee.sh did not report a TOMEE_VERSION; output was:\n${output}")
          }
          echo "Built TomEE ${tomeeVersion} from ${params.TOMEE_REF} (${params.TOMEE_REPO_URL})"
          currentBuild.description = "TomEE ${tomeeVersion} @ ${params.TOMEE_REF} (${params.TOMEE_CLASSIFIER})"
        }

        // Every runner resolves apache-tomee:zip:${tomee.classifier} plus the
        // arquillian-tomee-remote adapter and the TomEE jars and parent poms
        // it depends on. The tar.gz bundles, the webapp ZIPs and the ZIPs of
        // the other distributions are never resolved, and they are most of
        // the slice's ~1.6 GB, so they stay behind.
        script {
          def otherZips = ['plume', 'webprofile', 'microprofile', 'plus']
            .findAll { it != params.TOMEE_CLASSIFIER }
            .collect { ".m2/repository/org/apache/tomee/apache-tomee/*/apache-tomee-*-${it}.zip" }
          archiveArtifacts(
            artifacts: '.m2/repository/org/apache/tomee/**',
            excludes: (['**/*.tar.gz', '.m2/repository/org/apache/tomee/tomee-*-webapp/**'] + otherZips).join(','),
            fingerprint: false
          )
        }
      }
      post {
        always { deleteDir() }
      }
    }

    // Every suite runs as its own build of SUITE_JOB (jenkins/suite.Jenkinsfile)
    // on an 'ubuntu' agent, inside a digest-pinned container, with
    // the TomEE build copied from this run's archived artifacts. The branches
    // here only wait for those builds, so they hold no executor: Jenkins queues
    // the suite builds when fewer agents are available, and the pipeline uses
    // whatever capacity there is without a fixed partition count. A red suite
    // can be rerun on its own with "Rebuild" on the suite build.
    stage('Smoke') {
      steps {
        script {
          def results = [:]
          parallel(['smoke/jdk17', 'smoke/jdk21'].collectEntries { suite ->
            [(suite): { -> stage(suite) { results[suite] = runSuite(params.SUITE_JOB, suite) } }]
          })
          // The smoke suites gate the full run: if TomEE cannot even start and
          // serve a deployment, every catalog and standalone suite would fail
          // the same way.
          if (results.size() != 2 || results.values().any { it != 'SUCCESS' }) {
            error('Smoke failed, skipping the Platform catalog and standalone suites')
          }
        }
      }
    }

    stage('Suites') {
      steps {
        script {
          def suites = selectedSuites
          parallel(suites.collectEntries { suite ->
            [(suite): { -> stage(suite) { runSuite(params.SUITE_JOB, suite) } }]
          })
        }
      }
    }
  }

  post {
    always {
      script {
        reportSuites(params.SUITE_JOB)
      }
    }
  }
}
