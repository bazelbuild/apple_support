# How to Contribute

We'd love to accept your patches and contributions to this project. There are
just a few small guidelines you need to follow.

## Contributor License Agreement

Contributions to this project must be accompanied by a Contributor License
Agreement. You (or your employer) retain the copyright to your contribution;
this simply gives us permission to use and redistribute your contributions as
part of the project. Head over to <https://cla.developers.google.com/> to see
your current agreements on file or to sign a new one.

You generally only need to submit a CLA once, so if you've already submitted one
(even if it was for a different project), you probably don't need to do it
again.

### AI-Assisted Contributions

We follow Bazel's [guidelines for AI-assisted contributions](https://bazel.build/contribute/ai-assisted-contributions), and we ask that you do as well. To summarize:

- **Understand and Own the Changes**: You are fully accountable for any work you submit to this project, AI-assisted or otherwise. You must understand the contents thoroughly, the architectural and testing decisions, and any performance trade-offs. You should self-review prior to submission.
- **Write for Humans**: Pull request descriptions and code review threads are records for the future, and are a form of communication with both maintainers and future users. Keep descriptions concise and focused on motivations and impact, rather than simply what has changed. Avoid automated responses in discussions or code review.
- **Complexity is not free**: The cost to maintainers of carrying code is not zero. Use your best judgement in whether or not a changeset is sensible and solves a real problem, irrespective of how simple the solution was to generate with an LLM.

Maintainers reserve the right to close or modify an open pull request or issue for any reason, including failure to adhere to these guidelines.

## Setting up your development environment

To enforce a consistent code style through our code base, we use `buildifier`
from the [bazelbuild/buildtools](https://github.com/bazelbuild/buildtools) to
format `BUILD` and `*.bzl` files. We also use `buildifier --lint=warn` to check
for common issues.

You can download `buildifier` from
[bazelbuild/buildtools Releases Page](https://github.com/bazelbuild/buildtools/releases).

Bazel's CI is configured to ensure that files in pull requests are formatted
correctly and that there are no lint issues.

## Community Guidelines

We expect everyone who interacts with this project to follow [Google's Open
Source Community Guidelines](https://opensource.google.com/conduct/).
