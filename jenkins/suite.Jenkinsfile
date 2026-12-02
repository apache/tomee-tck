#!groovy
/*
 * Licensed to the Apache Software Foundation (ASF) under one or more
 * contributor license agreements. See the NOTICE file distributed with
 * this work for additional information regarding copyright ownership.
 * The ASF licenses this file to You under the Apache License, Version 2.0.
 */

// Runs exactly one suite of the harness. The root Jenkinsfile (the
// orchestrator) builds the TomEE under test once and triggers one build of
// this job per suite, so every suite has its own test report, history and
// "Rebuild" button. A rebuild reuses the orchestrator build it came from
// (UPSTREAM_JOB/UPSTREAM_BUILD), as long as that build still keeps its
// artifacts.
//
// SUITE names the suite as <kind>/<id>:
//   smoke/jdk17, smoke/jdk21        runner-smoke on the given JDK
//   platform/<partition>            a runner-webprofile/platform-suite.tsv row
//   standalone/<id>                 a runner-standalone suite
//
// Started by hand without UPSTREAM_JOB, the suite resolves TOMEE_VERSION (or
// the pom's snapshot when that is empty too) from the remote repositories
// instead of an orchestrator build.
//
// ci-builds deletes completed builds of a job beyond its newest few, whatever
// the job's own build discarder says, so a suite build that finished while
// later suites of the same run were still going was deleted before the
// orchestrator could read it. A running build is never deleted, so once the
// suite has run and recorded its reports it marks itself done (SUITE_DONE in
// its description, with its result) and stays running without an agent until
// the orchestrator has collected every suite (SUITES_COLLECTED in the
// orchestrator's description). Only then may it be discarded.

// Every suite runs inside a container so each TomEE, Derby, LDAP and JavaTest
// port binds a container-private network namespace: nothing else on the host
// can collide with a chosen port, and no foreign server can answer on one (the
// Arquillian adapter silently attaches to whatever already listens on its
// port). The images are pinned by digest like the rest of the repo's inputs. A
// plain JDK is all an image must provide: the checked-in Maven wrapper
// bootstraps Maven itself, and the temurin images ship bash for the port
// scripts' /dev/tcp probe.
def jdk21Image =
  'eclipse-temurin@sha256:35685c7e23352983a48882d97cd9875f5284c228db71d1e2476e5e6c1bab1080' // 21-jdk-noble
def smokeImages = [
  jdk17: 'eclipse-temurin@sha256:0386aaf49d6756b4856119f8e037f40cc865c7c8fbdda7c81733cc806f462daf', // 17-jdk-noble
  jdk21: jdk21Image,
]
// The modern faces suite needs a Chrome binary its old-tck-selenium modules
// drive through Selenium, and the ASF 'ubuntu' agents ship no
// browser, so it runs inside a container that bundles JDK 21, Maven, and a
// matching Chrome/chromedriver pair: markhobson/maven-chrome:jdk-21 ships
// Temurin JDK 21, Maven 3.9.15, and Chrome + chromedriver 147 on Ubuntu 24.04
// (so Selenium Manager resolves the driver offline). --shm-size=2g gives
// headless Chrome enough shared memory: the TCK's ChromeDevtoolsDriver sets
// --headless=new --no-sandbox --disable-gpu but not --disable-dev-shm-usage,
// so the default 64 MB /dev/shm would crash the renderer.
def facesImage =
  'markhobson/maven-chrome@sha256:90b0a104dd7236b5fcef71c342e4f6392fb204a4df030fad4bbf4c7990aaee00'

// Timeouts in minutes. ~5,400 JavaTest tests plus an old-tck source build and
// a 245-webapp deployment: a full faces-old run takes ~2.5 h on a warm
// workstation, so it gets more headroom than the other suites. The modern
// faces reactor takes ~45-60 min warm (TCK download, provision, 298
// Selenium/Arquillian/sigtest tests); a cold CI node also pulls the browser
// image and repopulates the Maven repository from scratch. security-old
// shares the plain default: even with the one-off old-tck source build it
// runs only ~83 JavaTest tests. mail runs 321 JavaTest tests against an
// embedded James in ~2-3 min warm; 60 min leaves room for a cold node.
def timeouts = [
  smoke: 30,
  platform: 360,
  standalone: 240,
  'standalone/faces-old': 420,
  'standalone/faces': 300,
  'standalone/mail': 60,
]

def standaloneReports = 'runner-standalone/*/target/surefire-reports/TEST-*.xml,runner-standalone/*/target/failsafe-reports/TEST-*.xml,runner-standalone/*/target/**/tck/**/surefire-reports/TEST-*.xml,runner-standalone/*/target/**/tck/**/failsafe-reports/TEST-*.xml'
def reports = [
  smoke: [
    archive: 'runner-smoke/target/surefire-reports/**/*,runner-smoke/target/failsafe-reports/**/*,runner-smoke/target/**/logs/**/*',
    junit: 'runner-smoke/target/surefire-reports/TEST-*.xml,runner-smoke/target/failsafe-reports/TEST-*.xml',
  ],
  platform: [
    archive: 'runner-webprofile/run/target/surefire-reports/**/*,runner-webprofile/run/target/failsafe-reports/**/*,runner-webprofile/run/target/**/logs/**/*',
    junit: 'runner-webprofile/run/target/**/TEST-*.xml',
  ],
  // The source-reactor runners (security, authentication, faces) drive the
  // downloaded TCK reactors through the Maven invoker; their surefire/failsafe
  // reports live inside the extracted TCK module targets, which the recursive
  // tck/** globs ingest. The JavaTest runners (faces-old, security-old,
  // transactions, mail) land their report in target/*report; the mail runner
  // keeps the first attempt of a run whose failed tests it reran in
  // target/mail-attempt1, archived as evidence but kept out of junit.
  standalone: [
    archive: 'runner-standalone/*/target/surefire-reports/**/*,runner-standalone/*/target/failsafe-reports/**/*,runner-standalone/*/target/**/tck/**/surefire-reports/**/*,runner-standalone/*/target/**/tck/**/failsafe-reports/**/*,runner-standalone/*/target/**/logs/**/*,runner-standalone/*/target/*report/**/*,runner-standalone/*/target/mail-attempt*/report/**/*',
    junit: standaloneReports,
  ],
]

def kind = ''
def id = ''

// Markers shared with the orchestrator (Jenkinsfile).
def SUITE_DONE = '[suite done: '
def SUITES_COLLECTED = '[suites collected]'

// Marks this suite build done and keeps it running until its orchestrator
// build has collected the results. Holds no agent while waiting.
def holdForOrchestrator = { ->
  currentBuild.description = "${currentBuild.description ?: ''} ${SUITE_DONE}${currentBuild.currentResult}]".trim()
  def upstreams = params.UPSTREAM_JOB ? currentBuild.upstreamBuilds : []
  if (!upstreams) {
    return
  }
  def orchestrator = upstreams[0]
  echo "Waiting for ${orchestrator.fullDisplayName} to collect this suite"
  timeout(time: 24, unit: 'HOURS') {
    waitUntil(initialRecurrencePeriod: 15000, quiet: true) {
      try {
        // The orchestrator sets the marker from post, so also when it fails or
        // is aborted. (No "has it finished" check: RunWrapper.duration reports
        // the elapsed time of a running build, and its result can be set
        // mid-run.)
        return (orchestrator.description ?: '').contains(SUITES_COLLECTED)
      } catch (e) {
        // the orchestrator build is gone, nothing left to wait for
        return true
      }
    }
  }
}

pipeline {
  agent none

  parameters {
    string(
      name: 'SUITE',
      defaultValue: '',
      description: 'Suite to run: smoke/jdk17, smoke/jdk21, platform/<partition> ' +
                   '(a runner-webprofile/platform-suite.tsv row) or standalone/<id> ' +
                   '(a runner-standalone suite, e.g. standalone/cdi).'
    )
    string(
      name: 'TOMEE_VERSION',
      defaultValue: '',
      description: 'TomEE version to test, as built by the orchestrator. Empty uses ' +
                   'the snapshot version of the harness poms.'
    )
    choice(
      name: 'TOMEE_CLASSIFIER',
      choices: ['plume', 'webprofile', 'microprofile', 'plus'],
      description: 'TomEE distribution to test.'
    )
    string(
      name: 'UPSTREAM_JOB',
      defaultValue: '',
      description: 'Full name of the orchestrator job whose archived TomEE build to ' +
                   'test. Empty resolves TomEE from the remote repositories instead.'
    )
    string(
      name: 'UPSTREAM_BUILD',
      defaultValue: '',
      description: 'Build number of UPSTREAM_JOB to copy the TomEE build from.'
    )
    string(
      name: 'HARNESS_COMMIT',
      defaultValue: '',
      description: 'tomee-tck commit to run, so every suite of one orchestrator run ' +
                   'uses the same harness. Empty uses the configured branch head.'
    )
  }

  options {
    // One orchestrator run starts ~40 builds of this job, so keep enough of
    // them to cover the orchestrator's own retention.
    buildDiscarder(logRotator(daysToKeepStr: '14', numToKeepStr: '500'))
    // lets the orchestrator collect the test reports of this build
    copyArtifactPermission('main-tck-pipeline')
    skipDefaultCheckout()
  }

  environment {
    MAVEN_OPTS = '-Xmx2g -Djava.awt.headless=true'
  }

  stages {
    stage('Suite') {
      agent { label 'ubuntu' }
      stages {
        stage('Prepare') {
          steps {
            deleteDir()
            script {
              def parts = params.SUITE.trim().split('/')
              if (parts.length != 2 || !(parts[0] in ['smoke', 'platform', 'standalone']) || !parts[1]) {
                error("SUITE must be smoke/<jdk>, platform/<partition> or standalone/<id>, got '${params.SUITE}'")
              }
              kind = parts[0]
              id = parts[1]
              if (kind == 'smoke' && !smokeImages.containsKey(id)) {
                error("Unknown smoke JDK '${id}'; supported: ${smokeImages.keySet().join(', ')}")
              }

              currentBuild.displayName = "#${env.BUILD_NUMBER} ${params.SUITE}"
              currentBuild.description = params.UPSTREAM_JOB ?
                "TomEE ${params.TOMEE_VERSION} (${params.TOMEE_CLASSIFIER}) from ${params.UPSTREAM_JOB} #${params.UPSTREAM_BUILD}" :
                "TomEE ${params.TOMEE_VERSION ?: 'snapshot'} (${params.TOMEE_CLASSIFIER})"

              if (params.HARNESS_COMMIT) {
                checkout scmGit(branches: [[name: params.HARNESS_COMMIT]], userRemoteConfigs: scm.userRemoteConfigs)
              } else {
                checkout scm
              }

              // The orchestrator archived the org/apache/tomee slice of its
              // workspace repository under the same relative path, so it lands
              // where the Maven wrapper's ${HOME}/.m2/repository points once HOME
              // is the workspace (see Run).
              if (params.UPSTREAM_JOB) {
                copyArtifacts(
                  projectName: params.UPSTREAM_JOB,
                  selector: specific(params.UPSTREAM_BUILD),
                  filter: '.m2/repository/org/apache/tomee/**',
                  fingerprintArtifacts: false
                )
              }
            }
          }
        }

        // Inside the container the image's own JDK is used
        // (JAVA_HOME=/opt/java/openjdk), never a host tool(...) install, and
        // checkout/archive/junit/deleteDir stay on the node, around the container.
        // HOME points at the workspace: .inside() runs the container as the host
        // uid, which has no passwd entry in the image, so HOME otherwise resolves
        // to / and the Maven wrapper's ${HOME}/.m2 default lands on an unwritable
        // //.m2. With the override, the wrapper dist and local repo live under the
        // workspace, populated from scratch each build and removed by deleteDir().
        stage('Run') {
          steps {
            script {
              def image = jdk21Image
              def dockerArgs = ''
              def command
              if (kind == 'smoke') {
                image = smokeImages[id]
                command = 'runner-smoke/run-smoke-suite.sh'
              } else if (kind == 'platform') {
                // a plain loop rather than collection methods with closures, which matched no row here
                def row = null
                def partitions = []
                for (String line : readFile('runner-webprofile/platform-suite.tsv').readLines()) {
                  if (!line.trim() || line.startsWith('#')) {
                    continue
                  }
                  String[] columns = line.split('\t')
                  partitions << columns[0].trim()
                  if (columns[0].trim() == id.toString().trim()) {
                    row = columns
                    break
                  }
                }
                if (row == null) {
                  error("Unknown Platform partition '${id}'; available: ${partitions.join(', ')} " +
                        "(runner-webprofile/platform-suite.tsv)")
                }
                command = "runner-webprofile/run-platform-suite.sh ${row[2]} ${id}"
              } else {
                if (id == 'faces') {
                  image = facesImage
                  dockerArgs = '--shm-size=2g'
                }
                command = "runner-standalone/run-standalone-suite.sh ${id}"
              }

              def environment = ["HOME=${env.WORKSPACE}",
                                 'JAVA_HOME=/opt/java/openjdk',
                                 'PATH+JDK=/opt/java/openjdk/bin',
                                 "TOMEE_CLASSIFIER=${params.TOMEE_CLASSIFIER}"]
              if (params.TOMEE_VERSION) {
                environment << "TOMEE_VERSION=${params.TOMEE_VERSION}"
              }
              // The Platform catalog runs without its exclusion lists, so CI
              // shows every Platform failure: failing tests mark the suite
              // unstable, a partition that did not run completely fails it.
              // The standalone suites keep their reviewed exclusion lists.
              if (kind == 'platform') {
                environment << 'TCK_EXCLUSIONS=none'
              }

              timeout(time: timeouts[params.SUITE.trim()] ?: timeouts[kind], unit: 'MINUTES') {
                docker.image(image).inside(dockerArgs) {
                  withEnv(environment) {
                    sh command
                  }
                }
              }
            }
          }
        }
      }
      post {
        always {
          script {
            if (kind) {
              archiveArtifacts(artifacts: reports[kind].archive, allowEmptyArchive: true)
              junit(testResults: reports[kind].junit, allowEmptyResults: true)
            }
          }
          deleteDir()
        }
      }
    }
  }

  post {
    always {
      script {
        holdForOrchestrator()
      }
    }
  }
}
