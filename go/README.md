## Golang Linter Script

`lint-project.sh` runs linters and tests for Moov Go repositories. You can run the script from a raw GitHub URL. Pin the URL to a commit.

```
mkdir -p ./bin
wget -O ./bin/lint-project.sh https://raw.githubusercontent.com/moov-io/infra/e457807988da42451ddcb7e564a33891ac7e71e4/go/lint-project.sh
chmod +x ./bin/lint-project.sh
./bin/lint-project.sh
```

Replace the commit SHA with the commit that you want to use. See the root [README](../README.md) for prerequisites.


### Default checks

These checks run unless you disable them:

- `golangci-lint`. Skip with `SKIP_GOLANGCI` or `SKIP_LINTERS`.
- `govulncheck`. This check is on by default. Skip with `DISABLE_GOVULNCHECK` or `SKIP_LINTERS`. The script also skips `govulncheck` when `.github/workflows/govulncheck.yml` exists, so a dedicated workflow can run the scan.
- `betterleaks`. This check is on by default only when the module path is under `github.com/moov-io`. In other modules it stays off unless you set `EXPERIMENTAL=betterleaks` (or the `gitleaks` alias). Skip with `DISABLE_BETTERLEAKS` or `DISABLE_GITLEAKS`.
- A rejected-dependency check. In `moov-io` modules the script fails when it finds `moovfinancial` dependencies.
- A retracted-module check. The run fails when a used module version is retracted. Skip with `SKIP_RETRACTED=yes`.
- `go build` and `go test`, unless you skip them.

### Optional checks

Add these names to `EXPERIMENTAL` (comma-separated) to opt in:

- `betterleaks` (or `gitleaks`): run betterleaks when the module is not under `github.com/moov-io`.
- `nilaway`
- `xmlencoderclose`
- `sqlvet`: Check raw SQL queries with [sqlvet](https://github.com/houqp/sqlvet). See [sqlvet requirements](#sqlvet-requirements).
- `shuffle`: add `-test.shuffle=on` to `go test` when `GOTEST_FLAGS` is empty.
- `parallel`: add `-parallel` to `go test` when `GOTEST_FLAGS` is empty. The default count is 8, or `GOTEST_PARALLEL` when that variable is set.

`gitleaks` remains accepted as an alias for `betterleaks`.

#### sqlvet requirements

`EXPERIMENTAL=sqlvet` builds a fixed upstream commit after sqlvet v1.2.0 and installs it as `./bin/sqlvet`. It runs on Linux and macOS and is skipped on Windows.

- Use Go 1.26 or later. Also use a Go version that can read the code in your project.
- Install a C compiler, such as gcc or clang. On macOS, install the Xcode Command Line Tools. The script enables cgo for the installation of sqlvet.
- The project must use Go modules. sqlvet checks SQL queries that are reachable from the `main` and `init` functions in `main` packages. It does not check test files or unreachable code.
- To validate table names and column names, create `sqlvet.toml` in the project root and set `schema_path` to a PostgreSQL schema file, for example `schema_path = "schema.sql"`. Without this file, sqlvet does not validate tables and columns.
- Add a `sqlvet: ignore` comment to ignore findings on a line.

If the installation fails or sqlvet finds an error, the script fails.

### Versions

- `GOLANGCI_LINT_VERSION`: Overrides the `golangci-lint` version. Defaults to `latest`.
- `BETTERLEAKS_VERSION`: Overrides the betterleaks release. Defaults to `1.10.1` (latest stable v1).

`GOLANGCI_LINT_VERSION=latest` and `@latest` installs for `govulncheck`, `nilaway`, and `xmlencoderclose` make CI non-reproducible. Pin `GOLANGCI_LINT_VERSION` to a release tag (for example `v2.15.0`) in CI.

### Go Linters

- `DISABLE_BETTERLEAKS`: Set to skip running [betterleaks](https://github.com/betterleaks/betterleaks). `DISABLE_GITLEAKS` is kept as an alias.
- `BETTERLEAKS_EXCLUDE` / `GITLEAKS_EXCLUDE`: Top-level path name to skip (in addition to `vendor`, `bin`, `.git`, `node_modules`).
- `BETTERLEAKS_STRICT`: Set to enable `generic-password` and `generic-credential-uri` (noisy on Go test fixtures).
- `DISABLE_GOVULNCHECK`: Set to skip running [govulncheck](https://pkg.go.dev/golang.org/x/vuln/cmd/govulncheck).
- `DISABLE_NILAWAY`: Set to skip running [nilaway](https://github.com/uber-go/nilaway).
- `DISABLE_XMLENCODERCLOSE`: Set to skip running [xmlencoderclose](https://github.com/adamdecaf/xmlencoderclose).
- `DISABLED_GOLANGCI_LINTERS`: Linters to disable in [golangci-lint](https://github.com/golangci/golangci-lint).
- `GOLANGCI_LINTERS`: List of additional [Go linters to run with golangci-lint](https://golangci-lint.run/usage/linters/). (Example: `gosec`)
- `SET_GOLANGCI_LINTERS`: Replace the enabled golangci-lint set instead of appending to the default list.
- `GOLANGCI_FLAGS`: Additional flags for the `golangci-lint run` command.
- `GOLANGCI_ALLOW_PRINT`: Set to `yes` to allow `fmt.Print*` in the generated forbidigo rules.
- `SKIP_FORBIDIGO`: Don't run forbidigo linter with golangci-lint.
- `SKIP_GOLANGCI`: Don't run the golangci-lint checks.
- `SKIP_LINTERS`: Don't run any linter (except for those specified in `EXPERIMENTAL`).
- `GOLANGCI_SKIP_DIR`: Don't run linters on a directory.
- `GOLANGCI_SKIP_FILES`: Don't run linters on files (comma separated).
- `STRICT_GOLANGCI_LINTERS`: Enable more linters packaged with golangci-lint. For `moov-io` modules this defaults to `yes`.
- `GOLANGCI_DO_FIX`: Pass the --fix flag to auto fix some things found by the linter.
- `GOLANGCI_TIMEOUT`: Timeout for the golangci-lint run. Defaults to `5m`.
- `ONLY_GOLANGCI`: Set to `yes` to run only golangci-lint (and `--fix` when `GOLANGCI_DO_FIX=true`). This skips betterleaks, govulncheck, experimental checks, and tests.
- `STRICT_TOOLS`: Set to `yes` to fail the run when a requested tool (govulncheck, xmlencoderclose, or nilaway) cannot be found. The default is to print a WARNING and continue.
- `NILAWAY_MEMORY_LIMIT`: Memory limit for nilaway (`GOMEMLIMIT`). Defaults to `7168MiB`.
- `NILAWAY_PACKAGES`: Package pattern for nilaway. Defaults to `./...`.

### Build and modules

- `GOTAGS`: Build tags for `go build`, `go test`, and golangci-lint (`--build-tags`).
- `GOBUILD_FLAGS`: Additional flags for `go build`.
- `DISABLE_GORACE`: Set to disable `-race`. `CGO_ENABLED=0`, `GOOS=js`, and `GOARCH=wasm` also disable `-race`.
- `SKIP_RETRACTED`: Set to `yes` to skip the retracted-module check (for example in a test-only CI job).

### Testing

- `COVER_THRESHOLD`: Minimum threshold of code statements required to be ran during tests. (Example: `85.0`). Set to `disabled` to run tests without a coverage profile.
- `GOTEST_PARALLEL`: Specify parallelism with Go's `-parallel=N` flag.
- `GOTEST_FLAGS`: Additional flags to include on `go test` commands. (Example `-test.shuffle=on`)
- `GOTEST_PKGS`: Selector of packages to test (Examples: `./...`, `./internal/foo/`)
- `PROFILE_GOTEST`: Run each package with CPU and memory profiling. (Example: `yes`)
- `SKIP_TESTS`: Don't run any Go tests when set to `yes`.
- `SKIP_SUBMODULE_TESTS`: Don't run Go tests in submodules (subfolders with `go.mod` files)
- `VENDOR_FOR_TESTS`: Set to `yes` to run `go mod tidy` and `go mod vendor` before tests.

### Behaviors

- The script fails when a used module version is retracted, unless `SKIP_RETRACTED=yes`.
- In `moov-io` modules the script fails when it finds `moovfinancial` dependencies.
- If `./bin/golangci-lint` already exists and matches the requested version, the script reuses that binary. You can place a custom build in `./bin` (for example one made with `golangci-lint custom`).
- After `go install`, the script looks for tools on `PATH`, in `$(go env GOBIN)`, in `$(go env GOPATH)/bin`, and in known GitHub Actions paths.

### Files left in the repository

The script may create or leave these paths in the caller repository:

- `./bin/` (downloaded tools, including `golangci-lint`)
- `coverage.txt`
- `.golangci-lint-generated.yml` (removed after a successful golangci-lint run; it can remain if the run stops early)
- `cpu.out` and `mem.out` when `PROFILE_GOTEST=yes`

Add these entries to `.gitignore` when they are not already ignored:

```
/bin/
coverage.txt
.golangci-lint-generated.yml
cpu.out
mem.out
```
