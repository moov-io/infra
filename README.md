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

To run `lint-project.sh` you need bash, Go, wget, curl, tar, and `sha256sum` or `shasum`. You also need `awk`. Some versions of the script also use `bc` for the coverage check and `/usr/bin/time` for nilaway.

Put `$(go env GOPATH)/bin` on `PATH` so tools installed with `go install` can be found.

To build the Docker images in `images/`, you need Docker and make.

#### Use lint-project.sh

Moov uses `lint-project.sh` to run linters and tests in Moov Go repositories. You can run the script from a raw GitHub URL. Pin the URL to a commit.

Makefile example:

```
lint:
	mkdir -p ./bin
	wget -O ./bin/lint-project.sh https://raw.githubusercontent.com/moov-io/infra/e457807988da42451ddcb7e564a33891ac7e71e4/go/lint-project.sh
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
          wget -O ./bin/lint-project.sh https://raw.githubusercontent.com/moov-io/infra/e457807988da42451ddcb7e564a33891ac7e71e4/go/lint-project.sh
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

### Contributing

Yes please! Please review our [Contributing guide](CONTRIBUTING.md) and [Code of Conduct](CODE_OF_CONDUCT.md) to get started!

### License

Apache License 2.0 See [LICENSE](LICENSE) for details.
