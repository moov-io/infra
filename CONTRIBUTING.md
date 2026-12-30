# Contributing

[Getting Started](README.md#getting-started) | [Pull Requests](#pull-requests) | [Getting Help](#getting-help)

Wow, we really appreciate that you even looked at this section! We are trying to make the worlds best atomic building blocks for financial services that accelerate innovation in banking and we need your help!

You only have a fresh set of eyes once! The easiest way to contribute is to give feedback on the documentation that you are reading right now. This can be as simple as sending a message to our [Slack workspace](https://slack.moov.io/) (`#infra`) with your feedback or updating the markdown in this documentation and issuing a pull request.

Stability is the hallmark of any good software. If you find an edge case that isn't handled please open an GitHub issue with the example data so that we can make our software more robust for everyone. We also welcome pull requests if you want to get your hands dirty.

Have a use case that we don't handle; or handle well! Start the discussion on Slack or open a GitHub Issue. We want to make the project meet the needs of the community and keeps you using our code.

Please review our [Code of Conduct](CODE_OF_CONDUCT.md) to ensure you agree with the values of this project.

We use GitHub to manage reviews of pull requests.

* If you have a trivial fix or improvement, go ahead and create a pull
  request, addressing (with `@...`) one or more of the maintainers
  (see [CODEOWNERS](.github/CODEOWNERS)) in the description of the pull request.

* If you plan to do something more involved, first propose your ideas
  in a Github issue. This will avoid unnecessary work and surely give
  you and us a good deal of inspiration.

## Run checks

Before you open a pull request for a Moov Go repository, run these checks from the root of that repository:

```
make check
```

Optional alternatives to fix lint issues or to run the checks without tests:

```
ONLY_GOLANGCI=yes GOLANGCI_DO_FIX=true make check
SKIP_TESTS=yes make check
```

- `make check`: On Linux and macOS, run the linters, build the code, and run the tests with coverage.
- `ONLY_GOLANGCI=yes`: Run only golangci-lint. This skips the rejected-dependency check, the retracted-module check, betterleaks, govulncheck, the build, the `EXPERIMENTAL` checks, and the tests.
- `GOLANGCI_DO_FIX=true`: Apply the automatic fixes from golangci-lint. Examine the changed files before you commit them.
- `SKIP_TESTS=yes`: Run the other checks, but do not run the Go tests or the coverage check.

The `make check` target in Moov Go repositories downloads `lint-project.sh` from the `master` branch of this repository each time it runs. A change to `go/lint-project.sh` applies to those repositories when the change is merged into `master`. In this repository, `make check` runs the local `go/lint-project.sh`.

See the [prerequisites](README.md#prerequisites) for the tools to install and [go/README.md](go/README.md) for all options.

## Pull Requests

A good quality PR will have the following characteristics:

* It will be a complete piece of work that adds value in some way.
* It will have a title that reflects the work within, and a summary that helps to understand the context of the change.
* There will be well written commit messages, with well crafted commits that tell the story of the development of this work.
* Ideally it will be small and easy to understand. Single commit PRs are usually easy to submit, review, and merge.
* The code contained within will meet the best practices set by the team wherever possible.
* The code is able to be merged.
* A PR does not end at submission though. A code change is not made until it is merged and used in production.

A good PR should be able to flow through a peer review system easily and quickly.

Our Build pipeline utilizes [GitHub Actions](https://github.com/moov-io/infra/actions) to enforce many tools that you should add to your editor before issuing a pull request.

## Getting Help

See [Getting Help](README.md#getting-help) in the README for Slack, GitHub Issues, and Twitter.
