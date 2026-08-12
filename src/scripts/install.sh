#!/bin/bash
set -eo pipefail

NPM_ARGS=()
NPM_PREFIX="${HOME}/.npm-global"
PACKAGE=''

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

case "${PARAM_METHOD}" in
  pip)
    # The 'nodejs' extra pulls Node.js binaries from PyPI. Without it the
    # package downloads Node.js with nodeenv on first use, which needs
    # network access from the step that runs pyright rather than from the
    # step that installs it.
    if is_true "${PARAM_BUNDLED_NODE}"; then
      PACKAGE='pyright[nodejs]'
    else
      PACKAGE='pyright'
    fi

    if [ -n "${PARAM_VERSION}" ]; then
      PACKAGE="${PACKAGE}==${PARAM_VERSION}"
    fi

    printf 'Installing:'
    printf ' %q' python -m pip install --upgrade "${PACKAGE}"
    printf '\n'

    python -m pip install --upgrade "${PACKAGE}"
    ;;
  npm)
    # 'bundled-node' installs Node.js from PyPI, which cannot help a method
    # that already needs a working npm to run at all.
    if is_true "${PARAM_BUNDLED_NODE}"; then
      echo \
        "'bundled-node' applies to 'method: pip' only, because 'method: npm' already requires Node.js." \
        >&2
      exit 1
    fi

    if [ -n "${PARAM_VERSION}" ]; then
      PACKAGE="pyright@${PARAM_VERSION}"
    else
      PACKAGE='pyright'
    fi

    # Install into a prefix the job user owns. A global npm install would
    # write to the Node.js installation directory, which needs sudo on the
    # CircleCI convenience images and is unavailable in some others.
    NPM_ARGS=(install --global --prefix "${NPM_PREFIX}" "${PACKAGE}")

    printf 'Installing:'
    printf ' %q' npm "${NPM_ARGS[@]}"
    printf '\n'

    mkdir -p "${NPM_PREFIX}"
    npm "${NPM_ARGS[@]}"

    # BASH_ENV is sourced before every later step, which is how the prefix
    # reaches PATH in the step that runs pyright.
    if [ -n "${BASH_ENV:-}" ]; then
      echo "export PATH=\"${NPM_PREFIX}/bin:\${PATH}\"" >> "${BASH_ENV}"
      echo "Added ${NPM_PREFIX}/bin to PATH for subsequent steps."
    else
      echo \
        "BASH_ENV is not set, so ${NPM_PREFIX}/bin was not added to PATH." \
        >&2
    fi
    ;;
  *)
    echo "Unknown install method '${PARAM_METHOD}'. Use 'pip' or 'npm'." >&2
    exit 1
    ;;
esac
