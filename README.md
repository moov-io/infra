## moov-io/infra

This repository holds tools that Moov uses.

If you believe you have identified a security vulnerability please responsibly report the issue via email to security@moov.io. Please do not post it to a public issue tracker.

[![GoDoc](https://godoc.org/github.com/moov-io/infra?status.svg)](https://godoc.org/github.com/moov-io/infra)
[![Build Status](https://github.com/moov-io/infra/workflows/Go/badge.svg)](https://github.com/moov-io/infra/actions)
[![Apache 2 licensed](https://img.shields.io/badge/license-Apache2-blue.svg)](https://raw.githubusercontent.com/moov-io/infra/master/LICENSE)

### What's here

| Path | Description |
| ---- | ----------- |
| [go/lint-project.sh](go/lint-project.sh) | Script that runs linters and tests in Moov Go repositories. |
| [images/fsftp](images/fsftp) | FTP server image for tests. The image is published as `moov/fsftp` on Docker Hub. |
| [images/tarsnap](images/tarsnap) | Dockerfile for a Tarsnap client. Build the image from this repository. There is no published `moov/tarsnap` image on Docker Hub. |
| [cmd/dockertest](cmd/dockertest) | Internal tool that builds each Dockerfile under `images/`. This tool is not a stable interface. |
| [pkg/gofuzz](pkg/gofuzz) | Parser for go-fuzz log lines. |

### Getting started

#### Prerequisites

To run `lint-project.sh` you need bash, Go, wget, curl, tar, awk, and `sha256sum` or `shasum`. The script uses awk to calculate coverage and the bash reserved word `time` for nilaway. It does not need bc or `/usr/bin/time`.

- Go: Use the latest patch release of a supported Go version. govulncheck reports known vulnerabilities in the Go standard library, so an older patch release can cause this check to fail.
- C compiler: On macOS, install the Xcode Command Line Tools to get a C compiler. On Linux and Windows, the race detector (`-race`) needs a C compiler, such as gcc or clang. Set `DISABLE_GORACE=yes` to disable the race detector. Tests that use cgo also need a C compiler on all platforms, including macOS.
- Docker: Docker and make are necessary to build the images in `images/` and to run `make test-docker`. Some tests in Moov Go repositories also use Docker.
- shellcheck: shellcheck is necessary to run `make test-shell` in this repository. `lint-project.sh` does not run shellcheck.

`lint-project.sh` finds the tools that it installs with `go install` on `PATH`, in `$(go env GOBIN)`, and in `$(go env GOPATH)/bin`. These directories do not need to be on `PATH` for the script. Add them to `PATH` if you want to run the tools directly.

#### Supported platforms

- Linux and macOS: CI for this repository runs `lint-project.sh` on both platforms. The script detects these platforms automatically.
- Windows: This platform is not fully supported, and CI for this repository does not run on Windows. Many Moov Go repositories run only `go test ./...` for `make check` on Windows. If you run the script in bash on Windows, set `OS_NAME=windows` because the script does not detect Windows automatically. On Windows, the script skips golangci-lint and sqlvet, skips betterleaks unless `EXPERIMENTAL` enables it, and runs the tests with `-short`.

#### Use lint-project.sh

Moov uses `lint-project.sh` to run linters and tests in Moov Go repositories. You can run the script from a raw GitHub URL. Pin the URL to a commit.

Makefile example:

```
lint:
	mkdir -p ./bin
	wget -O ./bin/lint-project.sh https://raw.githubusercontent.com/moov-io/infra/d0dfca6f503da029f136e4934288fd788f7cb7a5/go/lint-project.sh
	chmod +x ./bin/lint-project.sh
	./bin/lint-project.sh
```

GitHub Actions example:

```
jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - uses: actions/setup-go@v7
        with:
          go-version-file: go.mod
      - name: Run lint-project.sh
        run: |
          mkdir -p ./bin
          wget -O ./bin/lint-project.sh https://raw.githubusercontent.com/moov-io/infra/d0dfca6f503da029f136e4934288fd788f7cb7a5/go/lint-project.sh
          chmod +x ./bin/lint-project.sh
          ./bin/lint-project.sh
```

Replace the commit SHA with the commit that you want to use. Environment variables and check defaults are documented in [go/README.md](go/README.md).

### Getting Help

 channel | info
 ------- | -------
Twitter [@moov](https://twitter.com/moov) | You can follow Moov.io's Twitter feed to get updates on our project(s). You can also tweet us questions or just share blogs or stories.
[GitHub Issue](https://github.com/moov-io) | If you are able to reproduce a problem please open a GitHub Issue under the specific project that caused the error.
[moov-io slack](https://slack.moov.io/) | Join our slack channel (`#infra`) to have an interactive discussion about the development of the project.

### Check changes to Moov Go repositories

Run `make check` from the root of a Moov Go repository before you open a pull request:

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

The `check` target in Moov Go repositories downloads `lint-project.sh` from the `master` branch of this repository. The examples above show how to pin the URL to a commit. This repository runs its local copy of the script. See [go/README.md](go/README.md) for all options.

### Contributing

Yes please! Please review our [Contributing guide](CONTRIBUTING.md) and [Code of Conduct](CODE_OF_CONDUCT.md) to get started!

### License

Apache License 2.0 See [LICENSE](LICENSE) for details.
