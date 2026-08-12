# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [0.0.1] - 2026-08-12

Initial release of the pyright CircleCI Orb.

### Added

* Added the `pyright/install` command for installing pyright with
  `python -m pip` or with `npm`.
* Added the `pyright/execute` command for running pyright against Python source
  files.
* Added the configurable `pyright/default` Python executor, which uses the
  Node.js variant of the CircleCI Python convenience image because pyright is a
  Node.js application.
* Added `bundled-node` support for installing Node.js binaries from PyPI on
  executor images that provide no Node.js.
* Added an npm installation method that installs into a prefix owned by the job
  user and exports it through `BASH_ENV`, so it needs neither sudo nor root.
* Added support for explicit pyright configuration files with `project`.
* Added Python environment controls with `python-path`, `venv-path`,
  `python-version` and `python-platform`.
* Added diagnostic controls with `level`, `warnings` and `skip-unannotated`.
* Added `typeshed-path` for using type stubs other than the bundled ones.
* Added reporting controls with `output-json`, `stats`, `dependencies` and
  `verbose`.
* Added `verify-types` and `ignore-external` for checking the type completeness
  of a `py.typed` package.
* Added a configurable thread count with `threads`.
* Added `output-file` and `tee` support for saving pyright output as a CircleCI
  artifact.
* Added `exit-zero` support for report-generation steps that should not fail
  when errors are reported.
* Added `extra-args` for pyright command-line options that are not exposed
  directly by the Orb.
* Added examples for checking, installation, dependency resolution and artifact
  reporting.
* Added integration tests covering commands, parameters, both installation
  methods and executor resource classes.
* Added Orb linting, packing, review and ShellCheck to the development
  pipeline.
* Added production publishing from Semantic Versioning tags.

### Changed

* `targets` defaults to empty rather than to the working directory, because
  files given on the command line override the ones the configuration file
  specifies.
* `targets` and `extra-args` are parsed as whitespace-separated Bash arrays
  without pathname expansion.
* `exit-zero` masks pyright's exit code 1 only, so a fatal error, an unreadable
  configuration file and an invalid command line continue to fail the step.
* Documented the limitations of whitespace-separated `targets` and
  `extra-args`.
* Documented pyright exit codes used by the Orb.
* Documented that `output-file` captures standard output only, so messages
  pyright writes to standard error stay in the job log.
* Documented the option combinations pyright refuses, which cover
  `output-json`, `threads`, `verify-types` and `python-path`.

### Fixed

* Prevented a bare `--threads` from being generated, because pyright's optional
  thread count consumes the following argument and would swallow the first
  target.

[Unreleased]: https://github.com/circleci-orbs-mamono210/pyright/compare/v0.0.1...HEAD
[0.0.1]: https://github.com/circleci-orbs-mamono210/pyright/releases/tag/v0.0.1
