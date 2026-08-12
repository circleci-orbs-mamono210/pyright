# Test fixtures

Fixtures used by `.circleci/test-deploy.yml`. pyright exits 0 when it finds no
Python files, so the tests need real sources to be meaningful.

- `clean/annotated.py` reports no diagnostics at all under pyright's defaults,
  so the default parameters must exit 0 on it.
- `clean/version.py` is also clean on the executor's interpreter, and reports
  `Alternative syntax for unions requires Python 3.10 or newer` at
  `python-version: "3.8"`. That single diagnostic is what proves
  `python-version` reached pyright, and the report-replacement test counts it,
  so keep the file to exactly one such expression.
- `warnings/unused_expression.py` reports one `reportUnusedExpression` warning
  and no errors. It backs the `level`, `warnings` and default-exit-code tests,
  so it must stay free of anything pyright reports as an error.
- `errors/argument_type.py` reports one `reportArgumentType` error and nothing
  else. It backs the `output-file`, `output-json`, `tee` and `exit-zero` tests.
- `project/pyrightconfig.json` sets `typeCheckingMode` to `off` and includes
  its own directory. `project/argument_type.py` is a copy of the error fixture,
  so the same directory reports one error when it is passed as a target and
  nothing when it is passed as a project. Both halves are needed: the pair is
  what proves `project` selected the config file rather than the file list
  simply being empty.

Do not introduce any other diagnostic into these files. Several tests assert on
the absence of a rule as well as its presence, so an extra diagnostic would
make them pass or fail for the wrong reason.

pyright uses `standard` type checking mode when no config file applies, which
is the mode these expectations are written against.
