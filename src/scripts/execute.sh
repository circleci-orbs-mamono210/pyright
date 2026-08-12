#!/bin/bash
set -eo pipefail

PYRIGHT_ARGS=()
EXTRA_ARGS=()
TARGETS=()
STATUS=0

is_true() {
  case "${1,,}" in
    true | 1 | yes | on)
      return 0
      ;;
    *)
      return 1
      ;;
  esac
}

# pyright's '--threads' takes an OPTIONAL count, so a bare '--threads'
# consumes whatever follows it on the command line and would silently swallow
# the first target. Refuse anything that is not a count instead.
if [ -n "${PARAM_THREADS}" ]; then
  if ! [[ "${PARAM_THREADS}" =~ ^[1-9][0-9]*$ ]]; then
    echo "'threads' must be a positive integer, got '${PARAM_THREADS}'." >&2
    echo \
      "pyright's bare '--threads' form consumes the next argument, so it is not supported." \
      >&2
    exit 1
  fi
fi

if [ -n "${PARAM_PROJECT}" ]; then
  PYRIGHT_ARGS+=('--project' "${PARAM_PROJECT}")
fi

# pyright rejects '--pythonpath' together with '--venvpath' itself, exiting
# with its command line error code, so the orb passes both through and lets
# pyright report the conflict.
if [ -n "${PARAM_PYTHON_PATH}" ]; then
  PYRIGHT_ARGS+=('--pythonpath' "${PARAM_PYTHON_PATH}")
fi

if [ -n "${PARAM_VENV_PATH}" ]; then
  PYRIGHT_ARGS+=('--venvpath' "${PARAM_VENV_PATH}")
fi

if [ -n "${PARAM_PYTHON_VERSION}" ]; then
  PYRIGHT_ARGS+=('--pythonversion' "${PARAM_PYTHON_VERSION}")
fi

case "${PARAM_PYTHON_PLATFORM}" in
  Darwin | Linux | Windows | iOS | Android)
    PYRIGHT_ARGS+=('--pythonplatform' "${PARAM_PYTHON_PLATFORM}")
    ;;
  *)
    ;;
esac

if [ -n "${PARAM_TYPESHED_PATH}" ]; then
  PYRIGHT_ARGS+=('--typeshedpath' "${PARAM_TYPESHED_PATH}")
fi

case "${PARAM_LEVEL}" in
  error | warning)
    PYRIGHT_ARGS+=('--level' "${PARAM_LEVEL}")
    ;;
  *)
    ;;
esac

if is_true "${PARAM_SKIP_UNANNOTATED}"; then
  PYRIGHT_ARGS+=('--skipunannotated')
fi

if is_true "${PARAM_WARNINGS}"; then
  PYRIGHT_ARGS+=('--warnings')
fi

if [ -n "${PARAM_VERIFY_TYPES}" ]; then
  PYRIGHT_ARGS+=('--verifytypes' "${PARAM_VERIFY_TYPES}")
fi

# pyright refuses '--ignoreexternal' without '--verifytypes', so a mismatched
# pair fails the step with its command line error code rather than being
# ignored.
if is_true "${PARAM_IGNORE_EXTERNAL}"; then
  PYRIGHT_ARGS+=('--ignoreexternal')
fi

if is_true "${PARAM_OUTPUT_JSON}"; then
  PYRIGHT_ARGS+=('--outputjson')
fi

if is_true "${PARAM_DEPENDENCIES}"; then
  PYRIGHT_ARGS+=('--dependencies')
fi

if is_true "${PARAM_STATS}"; then
  PYRIGHT_ARGS+=('--stats')
fi

if is_true "${PARAM_VERBOSE}"; then
  PYRIGHT_ARGS+=('--verbose')
fi

if [ -n "${PARAM_THREADS}" ]; then
  PYRIGHT_ARGS+=('--threads' "${PARAM_THREADS}")
fi

# Split extra-args on shell whitespace without evaluating shell syntax or
# performing pathname expansion.
if [ -n "${PARAM_EXTRA_ARGS}" ]; then
  read -r -a EXTRA_ARGS <<< "${PARAM_EXTRA_ARGS}"
  PYRIGHT_ARGS+=("${EXTRA_ARGS[@]}")
fi

# Split targets the same way. An empty value leaves the array empty, which is
# what lets pyright fall back to the files named by the config file.
# Paths containing whitespace are not supported by this parameter format.
if [ -n "${PARAM_TARGETS}" ]; then
  read -r -a TARGETS <<< "${PARAM_TARGETS}"
fi

printf 'PARAM_EXIT_ZERO=%q\n' "${PARAM_EXIT_ZERO}"
printf 'Command:'
printf ' %q' pyright "${PYRIGHT_ARGS[@]}" "${TARGETS[@]}"
printf '\n'

# pyright has no option for writing its report to a file, so the orb captures
# standard output. Both branches replace the file, which keeps a repeated step
# from stacking a second report on top of an earlier one.
if [ -n "${PARAM_OUTPUT_FILE}" ]; then
  mkdir -p "$(dirname "${PARAM_OUTPUT_FILE}")"

  if is_true "${PARAM_TEE}"; then
    set +e
    pyright "${PYRIGHT_ARGS[@]}" "${TARGETS[@]}" | tee "${PARAM_OUTPUT_FILE}"
    STATUS="${PIPESTATUS[0]}"
    set -e
  else
    set +e
    pyright "${PYRIGHT_ARGS[@]}" "${TARGETS[@]}" > "${PARAM_OUTPUT_FILE}"
    STATUS=$?
    set -e
  fi
else
  set +e
  pyright "${PYRIGHT_ARGS[@]}" "${TARGETS[@]}"
  STATUS=$?
  set -e
fi

# pyright exits 1 for reported errors, 2 for a fatal error, 3 for a config
# file it cannot read and 4 for an invalid command line, which includes a
# target path that does not exist. Masking the first only keeps a broken
# setup from passing as a clean run.
if is_true "${PARAM_EXIT_ZERO}" && [ "${STATUS}" -eq 1 ]; then
  echo "pyright reported errors, and 'exit-zero' is enabled."
  STATUS=0
fi

exit "${STATUS}"
