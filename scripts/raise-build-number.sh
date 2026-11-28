#!/bin/sh

# The MIT License (MIT)

# Copyright 2026 Halfmarble LLC

# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:

# The above copyright notice and this permission notice shall be included in
# all copies or substantial portions of the Software.

# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
# OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN
# THE SOFTWARE.

# Run by the "Raise Build Number" build phase. Every build takes the next
# build number and writes it into the built app's Info.plist as
# CFBundleVersion, which About and Preferences show.
#
# The last number is kept in this clone's git directory, which its worktrees
# share and git never commits, so each clone counts on its own, from 2048.
# Set CPUTOPBARS_BUILD_NUMBER_FILE to keep the count in another file.

plist="${TARGET_BUILD_DIR}/${INFOPLIST_PATH}"

# Use the git directory of this checkout, not one named in the environment.
unset GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR

if [ -n "${UPMONITOR_BUILD_NUMBER_FILE}" ]; then
  echo "error: UPMONITOR_BUILD_NUMBER_FILE was renamed to CPUTOPBARS_BUILD_NUMBER_FILE"
  exit 1
fi

counter="${CPUTOPBARS_BUILD_NUMBER_FILE}"
if [ -z "${counter}" ]; then
  # Count only in a clone or worktree of this project, not in another git
  # repository that holds a copy of it.
  prefix=$(git -C "${SRCROOT}" rev-parse --show-prefix 2>/dev/null)
  if [ $? -ne 0 ] || [ -n "${prefix}" ]; then
    echo "note: not a git clone, so the build number stays as Info.plist sets it"
    exit 0
  fi
  gitdir=$(git -C "${SRCROOT}" rev-parse --path-format=absolute --git-common-dir)
  counter="${gitdir}/cputopbars-build-number"
fi

# A missing counter starts at 2048; one that exists must hold a positive decimal number.
if [ -e "${counter}" ]; then
  if [ ! -f "${counter}" ] || [ ! -r "${counter}" ]; then
    echo "error: the build number file ${counter} is not a readable file; fix or remove it" >&2
    exit 1
  fi
  last=$(cat "${counter}" 2>/dev/null)
  case "${last}" in
    ''|0*|*[!0-9]*)
      shown=$(printf '%s' "${last}" | LC_ALL=C tr -c '[:print:]' '?')
      echo "error: the build number file ${counter} holds '${shown}'; fix or remove it" >&2
      exit 1 ;;
  esac
  build=$((last + 1))
else
  build=2048
fi

if ! { echo "${build}" > "${counter}.tmp" && mv -f "${counter}.tmp" "${counter}"; }; then
  echo "error: cannot write the build number to ${counter}"
  exit 1
fi
if ! /usr/libexec/PlistBuddy -c "Set :CFBundleVersion ${build}" "${plist}"; then
  echo "error: cannot set CFBundleVersion in ${plist}"
  exit 1
fi
echo "note: build number ${build}"
