# Copyright 2026 The Bazel Authors. All rights reserved.
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#    http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

"""A repository that records the results of `execute_concurrently`.

`concurrent.json` has the results of running the commands below with
`execute_concurrently`, and `serial.json` the results of running each with its
own `repository_ctx.execute` call. Both are compared with
`execute_concurrently_test.golden.json`.
"""

load("//xcode/private:execute_concurrently.bzl", "execute_concurrently")  # buildifier: disable=bzl-visibility

_TIMEOUT = 10

_COMMANDS = [
    # Arguments and environment values with characters the shell would expand.
    (
        ["/bin/sh", "-c", 'printf "%s|" "$@"; printf "%s" "$TEST_ENV"', "sh", "it's", "a b", "$(echo x)", ""],
        {"TEST_ENV": "it's \"$(echo x)\" `echo x` $HOME"},
    ),
    # A failing command keeps its own return code and output.
    (["/bin/sh", "-c", "echo out; echo err >&2; exit 3"], {}),
    # Finishes only if the next command runs at the same time.
    (["/bin/sh", "-c", "while [ ! -e started ]; do sleep 0.1; done; echo waited"], {}),
    (["/bin/sh", "-c", "touch started"], {}),
    # Gets the result of a timed out repository_ctx.execute call, while the
    # commands that finished keep theirs.
    (["/bin/sh", "-c", "echo partial; exec sleep 600"], {}),
]

def _timed_out(result):
    # Bazel enforces the timeout both in process-wrapper and in its own timer.
    # When process-wrapper's SIGALRM wins, repository_ctx.execute reports the
    # wrapper's exit by that signal instead of "Timed out".
    return ((result.return_code == 256 and result.stderr == "Timed out") or
            result.return_code == 128 + 14)

def _encode(results):
    return json.encode_indent(
        [
            {"timed_out": True} if _timed_out(r) else {"return_code": r.return_code, "stderr": r.stderr, "stdout": r.stdout}
            for r in results
        ],
    ) + "\n"

def _impl(repository_ctx):
    concurrent = execute_concurrently(repository_ctx, _COMMANDS, _TIMEOUT)
    repository_ctx.delete("started")

    # In reverse order, so the command that waits for "started" runs after the
    # one that creates it.
    serial = [
        repository_ctx.execute(arguments, _TIMEOUT, environment)
        for arguments, environment in reversed(_COMMANDS)
    ]
    serial = reversed(serial)
    repository_ctx.delete("started")

    repository_ctx.file("concurrent.json", _encode(concurrent))
    repository_ctx.file("serial.json", _encode(serial))
    repository_ctx.file("BUILD", 'exports_files(["concurrent.json", "serial.json"])\n')

execute_concurrently_test_repo = repository_rule(implementation = _impl)
