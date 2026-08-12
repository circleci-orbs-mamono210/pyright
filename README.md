# Pyright Orb

[![CircleCI Build Status](https://circleci.com/gh/circleci-orbs-mamono210/pyright.svg?style=shield)](https://circleci.com/gh/circleci-orbs-mamono210/pyright) [![CircleCI Orb Version](https://badges.circleci.com/orbs/orbss/pyright.svg)](https://circleci.com/orbs/registry/orb/orbss/pyright) [![GitHub License](https://img.shields.io/badge/license-MIT-lightgrey.svg)](https://github.com/circleci-orbs-mamono210/pyright/blob/main/LICENSE)

A CircleCI Orb for running [pyright](https://microsoft.github.io/pyright/), the Python static type checker.

This Orb provides:

* A command for installing pyright with `python -m pip` or with `npm`
* A command for executing pyright
* A configurable Python executor
* Python environment selection for import resolution
* Diagnostic level control, including failing on warnings
* Type completeness verification for `py.typed` packages
* Report capture to a file, as text or JSON, for storage as a build artifact
* Support for `pyrightconfig.json` and the `[tool.pyright]` section of `pyproject.toml`

## Orb Registry

The published Orb, parameter reference and generated examples are available in the CircleCI Orb Registry:

https://circleci.com/developer/orbs/orb/orbss/pyright

## Quick Start

The default executor uses the Node.js variant of the CircleCI Python convenience image. pyright is not preinstalled, so run `pyright/install` before `pyright/execute`.

```yaml
version: 2.1

orbs:
  pyright: orbss/pyright@0.0.1

jobs:
  execute-pyright:
    executor: pyright/default
    steps:
      - checkout
      - pyright/install
      - pyright/execute

workflows:
  pyright:
    jobs:
      - execute-pyright
```

By default, pyright type checks the files named by the project configuration, falling back to the working directory when there is no configuration file, and the job fails when any error is reported.

Before running the checks, `pyright/execute` prints the installed version using `pyright --version`.

## Node.js

pyright is a Node.js application, and this is the one thing that makes it different from a pip-installable linter in CI.

The default executor image is `cimg/python:3.14-node`, which provides both Python and Node.js. If an existing executor has no Node.js, use `bundled-node: true`, which installs the `nodejs` extra of the PyPI package so the Node.js binaries come from PyPI as well:

```yaml
- pyright/install:
    bundled-node: true
```

Without either, the PyPI package downloads Node.js with `nodeenv` the first time pyright runs. That works, but it moves a network download into the step that type checks the code rather than the step that installs the tool.

Recent releases of the PyPI package ship the pyright JavaScript bundle inside the wheel, so the pip install itself is self-contained.

## Installation Methods

`method: pip` is the default and installs the PyPI package with `python -m pip`, so packages land in the Python environment associated with the executor's `python` command.

`method: npm` installs the upstream npm package instead:

```yaml
- pyright/install:
    method: npm
    version: "1.1.411"
```

The npm method installs into `$HOME/.npm-global` and adds that directory to `PATH` through `BASH_ENV`. A plain global npm install would write to the Node.js installation directory, which needs sudo on the CircleCI convenience images and is unavailable in some others, so the Orb avoids it entirely.

Pinning the version is strongly recommended with either method. pyright releases weekly, and a new release can report errors in code that used to pass without any change to the repository.

## Using an Existing Executor

The commands can be used with an existing Docker executor.

```yaml
version: 2.1

orbs:
  pyright: orbss/pyright@0.0.1

jobs:
  execute-pyright:
    docker:
      - image: cimg/python:3.13-node
    steps:
      - checkout
      - pyright/install:
          version: "1.1.411"
      - pyright/execute:
          targets: src

workflows:
  pyright:
    jobs:
      - execute-pyright
```

## Selecting Files

`targets` defaults to **empty**, which is deliberate and differs from most lint Orbs.

Files specified on the command line override the files or directories specified in `pyrightconfig.json` or `pyproject.toml`. Setting `targets` therefore discards the project's own file list, and a project whose configuration excludes generated code would silently start type checking it.

Leave `targets` empty to let the configuration decide:

```yaml
- pyright/execute:
    project: pyrightconfig.json
```

Set it only when the step is meant to check a specific subset:

```yaml
- pyright/execute:
    targets: src tests
```

`targets` is parsed as a whitespace-separated list. Each resulting item is passed to pyright as a separate argument.

The Orb does not ask Bash to perform pathname expansion while parsing this parameter. Characters such as `*`, `?` and `[]` are preserved and passed literally to pyright, which understands wildcard paths itself.

Because the parameter is whitespace-separated, paths containing whitespace are not currently supported.

## Configuration Files

pyright reads `pyrightconfig.json`, or the `[tool.pyright]` section of `pyproject.toml`, from the working directory.

```json
{
  "include": ["src"],
  "exclude": ["**/node_modules", "**/__pycache__", "build"],
  "typeCheckingMode": "standard",
  "reportMissingImports": "error"
}
```

Use `project` to point at a different file, or at the directory containing it:

```yaml
- pyright/execute:
    project: build/pyrightconfig.ci.json
```

Paths inside a configuration file are resolved relative to that file, not to the working directory.

A `project` path that cannot be read is a critical failure in pyright, so it fails the step even when `exit-zero: true` is enabled.

## Python Environment

pyright resolves imports through a Python environment rather than by running the code. Third party imports are reported as missing unless the dependencies are installed and pyright is told where they are.

```yaml
- run:
    name: Install project dependencies
    command: |
      python -m venv .venv
      .venv/bin/python -m pip install --requirement requirements.txt

- pyright/execute:
    python-path: .venv/bin/python
```

`python-path` is recommended over `venv-path`, which exists for configuration files that refer to environments by name. pyright rejects the two together and exits with its command-line error code, so the mistake fails the step rather than being ignored.

`python-version` and `python-platform` analyze for a target other than the one the job runs on:

```yaml
- pyright/execute:
    python-platform: Windows
    python-version: "3.9"
```

Both are useful for a library that supports a wider range than the executor provides. Empty values let pyright take the version from the configured Python environment and assume the platform it is running on, which is Linux on CircleCI.

## Diagnostic Levels

pyright reports errors, warnings and information diagnostics. **Only errors fail a run by default**, so a job stays green while warnings accumulate.

`warnings: true` makes reported warnings fail the step as well:

```yaml
- pyright/execute:
    warnings: true
```

`level` works in the other direction and drops the quieter diagnostics from the report:

```yaml
- pyright/execute:
    level: error
```

`level: warning` drops information diagnostics, and `level: error` drops warnings as well. Which rules produce an error, a warning or nothing at all is decided by `typeCheckingMode` and the individual rule settings in the configuration file, not by this Orb.

`skip-unannotated: true` skips type analysis of functions that carry no annotations, which is useful while a partially annotated code base is being migrated.

## Saving the Report as an Artifact

Use `output-file` to write the report to a file. The parent directory is created automatically.

```yaml
version: 2.1

orbs:
  pyright: orbss/pyright@0.0.1

jobs:
  execute-pyright:
    executor: pyright/default
    steps:
      - checkout
      - pyright/install

      - pyright/execute:
          exit-zero: true
          output-file: reports/pyright.json
          output-json: true
          tee: false

      - store_artifacts:
          path: reports

      - pyright/execute:
          warnings: true

workflows:
  pyright:
    jobs:
      - execute-pyright
```

`exit-zero: true` prevents the reporting step from stopping the job when errors are found, so the artifact is stored. The second run is the one that decides whether the job passes.

Three details are worth knowing about `output-file`:

* pyright has no option of its own for writing its report to a file, so the Orb redirects standard output. Each run replaces the file, so a repeated step does not stack a second report on top of an earlier one.
* Only standard output is captured. Messages pyright writes to standard error, such as an unreadable configuration file, stay in the job log. A report file that looks empty is usually explained there.
* `tee` controls whether the report also reaches the job log. It defaults to `true`, and is worth disabling for `output-json`, where the log is not the useful form of the output.

`output-json: true` is the form to use when a later step parses the report. pyright refuses it together with `stats`, `verbose` or `dependencies`, since those write plain text that would break the JSON. The JSON carries a `summary` object with `errorCount`, `warningCount` and `informationCount`, and a `generalDiagnostics` array where each entry has a `severity`, a `message` and, for rules that can be enabled or disabled, a `rule`.

## Type Completeness

`verify-types` checks how completely a `py.typed` package is annotated, instead of type checking the targets:

```yaml
- pyright/execute:
    exit-zero: true
    ignore-external: true
    verify-types: my_package
```

`ignore-external` limits the report to the package's public interface. pyright rejects it unless `verify-types` is set as well, and exits with its command-line error code, so the pair cannot be misconfigured silently.

An incomplete package is reported as an error, so pair the step with `exit-zero` while a package is still being annotated.

## Mutually Exclusive Options

pyright refuses certain combinations outright, exiting with its command-line error code and a message naming both options. The Orb passes the flags through rather than duplicating these checks, so the failure is pyright's own and stays accurate as pyright changes.

| Option          | Cannot be combined with                                          |
| --------------- | ---------------------------------------------------------------- |
| `output-json`   | `dependencies`, `stats`, `verbose`                               |
| `threads`       | `dependencies`, `stats`                                          |
| `verify-types`  | `dependencies`, `skip-unannotated`, `stats`, `threads`           |
| `python-path`   | `venv-path`                                                      |

The `output-json` row is the one worth remembering: each of those three writes plain text that would not be valid JSON, so a report step asking for JSON has to leave them off.

`--createstub`, which is available through `extra-args`, conflicts with the same set as `verify-types`.

Because a rejected combination exits with code 4, `exit-zero` does not mask it.


pyright returns the following exit codes:

| Code | Meaning                                                                          |
| ---- | -------------------------------------------------------------------------------- |
| 0    | No errors reported                                                               |
| 1    | One or more errors reported                                                      |
| 2    | Fatal error occurred with no errors or warnings reported                         |
| 3    | Configuration file could not be read or parsed                                   |
| 4    | Illegal command-line parameters specified, including a target that does not exist |

`exit-zero` masks code 1 only. A fatal error, an unreadable configuration file and an invalid command line continue to fail the step, so a reporting step cannot turn a broken setup into a passing one.

A target path that does not exist is a command-line error rather than a reported diagnostic, which is why a typo in `targets` fails the step even under `exit-zero`.

## Options Not Exposed

Three pyright options are intentionally left out of `pyright/execute`:

* `--watch` never returns, so it would hang the job until the CircleCI timeout.
* `--version` is already run by the step that precedes the checks.
* The bare `--threads` form takes an optional count, and pyright consumes the following argument when no count is given, which would silently swallow the first target. `threads` therefore accepts a positive integer only, and the step fails with an explanatory message for anything else.

Anything else pyright accepts can be passed with `extra-args`:

```yaml
- pyright/execute:
    extra-args: --createstub my_package
```

Multiple arguments can be supplied as a whitespace-separated string. The Orb splits `extra-args` on whitespace and passes each item to pyright as a separate argument.

Bash pathname expansion is not performed during this parsing, and `extra-args` is not evaluated as a shell command line, so shell quoting syntax inside the parameter is not reinterpreted.

## Commands

### `pyright/install`

Installs pyright with `python -m pip` or with `npm`.

| Parameter      | Type    | Default | Description                                                            |
| -------------- | ------- | ------- | ---------------------------------------------------------------------- |
| `bundled-node` | boolean | `false` | Install Node.js binaries from PyPI; applies to `method: pip` only      |
| `method`       | enum    | `pip`   | Installation method: `pip` or `npm`                                    |
| `version`      | string  | `""`    | pyright version to install; empty installs the latest release          |

### `pyright/execute`

Runs pyright against the selected source files or directories.

Before the checks run, the Orb reports the installed version with `pyright --version`.

| Parameter          | Type    | Default   | Description                                                                            |
| ------------------ | ------- | --------- | -------------------------------------------------------------------------------------- |
| `dependencies`     | boolean | `false`   | Emit import dependency information                                                     |
| `exit-zero`        | boolean | `false`   | Exit successfully when errors are reported; a broken setup still fails                 |
| `extra-args`       | string  | `""`      | Whitespace-separated additional pyright arguments                                      |
| `ignore-external`  | boolean | `false`   | Limit `verify-types` to the public interface; requires `verify-types`                  |
| `level`            | enum    | `default` | Minimum diagnostic level: `default`, `error` or `warning`                              |
| `output-file`      | string  | `""`      | Path to write standard output to                                                       |
| `output-json`      | boolean | `false`   | Output the diagnostics as JSON                                                         |
| `project`          | string  | `""`      | Configuration file, or the directory containing it                                     |
| `python-path`      | string  | `""`      | Interpreter whose environment supplies the imports                                     |
| `python-platform`  | enum    | `default` | Platform to analyze for: `default`, `Darwin`, `Linux`, `Windows`, `iOS` or `Android`   |
| `python-version`   | string  | `""`      | Python version to analyze for                                                          |
| `skip-unannotated` | boolean | `false`   | Skip type analysis of unannotated functions                                            |
| `stats`            | boolean | `false`   | Print detailed performance statistics                                                  |
| `targets`          | string  | `""`      | Whitespace-separated files or directories; overrides the configured file list          |
| `tee`              | boolean | `true`    | With `output-file`, also print the report to the job log                               |
| `threads`          | string  | `""`      | Number of threads used to type check in parallel; positive integer only                |
| `typeshed-path`    | string  | `""`      | Directory holding typeshed stubs to use instead of the bundled ones                    |
| `venv-path`        | string  | `""`      | Directory containing virtual environments; cannot be combined with `python-path`       |
| `verbose`          | boolean | `false`   | Emit verbose diagnostics, including how imports were resolved                          |
| `verify-types`     | string  | `""`      | Verify the type completeness of the named `py.typed` package                           |
| `warnings`         | boolean | `false`   | Treat reported warnings as a failure                                                   |

## Executor

### `pyright/default`

A configurable CircleCI Python executor for running pyright.

pyright is not preinstalled. Run `pyright/install` before `pyright/execute`.

| Parameter        | Type   | Default                 | Description                       |
| ---------------- | ------ | ----------------------- | --------------------------------- |
| `image`          | string | `cimg/python:3.14-node` | Docker image used by the executor |
| `resource_class` | enum   | `small`                 | CircleCI resource class           |

Supported resource classes are `small`, `medium`, `medium+` and `large`.

```yaml
executor:
  name: pyright/default
  image: cimg/python:3.13-node
  resource_class: medium
```

The default image is the Node.js variant, because pyright needs Node.js. An image without it needs `bundled-node: true` on the install step.

pyright type checks on a single thread by default. `threads` is available for large projects, though the feature is marked experimental upstream and cannot be combined with `stats` or `dependencies`.

## Changelog

Release history and notable changes are recorded in [CHANGELOG.md](https://github.com/circleci-orbs-mamono210/pyright/blob/main/CHANGELOG.md).

## Development

The Orb source is stored under `src/` in unpacked Orb format.

The CircleCI pipeline performs:

* Orb linting
* Orb packing
* Orb review
* ShellCheck
* Integration tests
* Production publishing from semantic version tags

The Orb slug has to exist in the registry before the first publish:

```console
circleci orb create orbss/pyright --no-prompt
```

Production releases use Semantic Versioning tags:

```console
v0.0.1
```

The `v0.0.1` tag publishes Orb version `0.0.1`.

## License

This project is released under the [MIT License](https://github.com/circleci-orbs-mamono210/pyright/blob/main/LICENSE).
