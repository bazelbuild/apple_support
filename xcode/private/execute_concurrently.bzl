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

"""Runs several commands from a repository rule at the same time."""

_TMPDIR = "_execute_concurrently"

def _shell_quote(s):
    return "'" + s.replace("'", "'\\''") + "'"

def execute_concurrently(repository_ctx, commands, timeout):
    """Runs commands at the same time and returns their results.

    `repository_ctx.execute` runs one process at a time, so commands that each
    take seconds to start, like `xcodebuild`, add those seconds up. This runs
    all the commands from one shell script and reads each one's output back
    from files.

    Args:
      repository_ctx: The repository context.
      commands: A list of `(arguments, environment)` pairs. The environment
          entries are added to the inherited environment, like the
          `environment` argument of `repository_ctx.execute`.
      timeout: The timeout in seconds for all the commands together.

    Returns:
      A list with a struct per command, in order, with the `return_code`,
      `stdout` and `stderr` fields of an `exec_result`. A command that has not
      finished when the timeout is reached gets the script's result, which is
      the same result a timed out `repository_ctx.execute` call returns.
    """
    script = []
    for i, (arguments, environment) in enumerate(commands):
        prefix = "%s/%d" % (_TMPDIR, i)
        command_line = " ".join(
            ["%s=%s" % (k, _shell_quote(v)) for k, v in environment.items()] +
            [_shell_quote(a) for a in arguments],
        )
        script.append("(%s >%s.stdout 2>%s.stderr; echo $? >%s.rc) &" % (
            command_line,
            prefix,
            prefix,
            prefix,
        ))
    script.append("wait")
    script_path = repository_ctx.path(_TMPDIR + "/run.sh")
    repository_ctx.file(script_path, "\n".join(script) + "\n")

    # On a timeout Bazel kills the script's whole process group, so no command
    # keeps running or writing its files after this returns.
    script_result = repository_ctx.execute(["/bin/sh", str(script_path)], timeout)

    results = []
    for i in range(len(commands)):
        prefix = "%s/%d" % (_TMPDIR, i)
        rc_path = repository_ctx.path(prefix + ".rc")
        return_code = ""
        if rc_path.exists:
            return_code = repository_ctx.read(rc_path, watch = "no").strip()
        if return_code.isdigit():
            results.append(struct(
                return_code = int(return_code),
                stdout = repository_ctx.read(prefix + ".stdout", watch = "no"),
                stderr = repository_ctx.read(prefix + ".stderr", watch = "no"),
            ))
        else:
            results.append(struct(
                return_code = script_result.return_code,
                stdout = script_result.stdout,
                stderr = script_result.stderr,
            ))
    repository_ctx.delete(_TMPDIR)
    return results
