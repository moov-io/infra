## Golang Linter Script

`lint-project.sh` runs linters and tests for Moov Go repositories. You can run the script from a raw GitHub URL. Pin the URL to a commit.

```
mkdir -p ./bin
wget -O ./bin/lint-project.sh https://raw.githubusercontent.com/moov-io/infra/d0dfca6f503da029f136e4934288fd788f7cb7a5/go/lint-project.sh
chmod +x ./bin/lint-project.sh
./bin/lint-project.sh
```

Replace the commit SHA with the commit that you want to use. See the root [README](../README.md) for prerequisites.

#### Check changes to a Moov Go repository

Run the checks from the root of the Moov Go repository:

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

The `check` target in Moov Go repositories downloads this script from the `master` branch of moov-io/infra. These repositories use each change after it is merged into `master`. The download example at the top of this page pins the script to a commit.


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
- `sqlvet`
- `shuffle`: add `-test.shuffle=on` to `go test` when `GOTEST_FLAGS` is empty.
- `parallel`: add `-parallel` to `go test` when `GOTEST_FLAGS` is empty. The default count is 8, or `GOTEST_PARALLEL` when that variable is set.

`gitleaks` remains accepted as an alias for `betterleaks`.

### Versions

- `GOLANGCI_LINT_VERSION`: Overrides the `golangci-lint` version. Defaults to `latest`.
- `BETTERLEAKS_VERSION`: Overrides the betterleaks release. Defaults to `1.10.1`.

`GOLANGCI_LINT_VERSION=latest` and `@latest` installs for `govulncheck`, `nilaway`, and `xmlencoderclose` make CI non-reproducible. Pin `GOLANGCI_LINT_VERSION` to a release tag (for example `v2.16.0`) in CI.

The default versions are:

| Tool | Default |
| ---- | ------- |
| golangci-lint | Latest release. `GOLANGCI_LINT_VERSION` can override it. |
| betterleaks | `1.10.1`. `BETTERLEAKS_VERSION` can override it. |
| govulncheck, nilaway, xmlencoderclose | Latest release, installed with `go install ...@latest`. The script has no version override. |
| sqlvet | `v1.1.5`, set in the script. |

### Go Linters

- `DISABLE_BETTERLEAKS`: Set to skip running [betterleaks](https://github.com/betterleaks/betterleaks). `DISABLE_GITLEAKS` is kept as an alias.
- `BETTERLEAKS_EXCLUDE` / `GITLEAKS_EXCLUDE`: Top-level path name to skip (in addition to `vendor`, `bin`, `.git`, `node_modules`).
- `BETTERLEAKS_STRICT`: Set to enable `generic-password` and `generic-credential-uri` (noisy on Go test fixtures).
- `DISABLE_GOVULNCHECK`: Set to skip running [govulncheck](https://pkg.go.dev/golang.org/x/vuln/cmd/govulncheck).
- `DISABLE_NILAWAY`: The script does not apply this variable. Remove `nilaway` from `EXPERIMENTAL` to skip [nilaway](https://github.com/uber-go/nilaway).
- `DISABLE_XMLENCODERCLOSE`: The script does not apply this variable. Remove `xmlencoderclose` from `EXPERIMENTAL` to skip [xmlencoderclose](https://github.com/adamdecaf/xmlencoderclose).
- `DISABLED_GOLANGCI_LINTERS`: Linters to disable in [golangci-lint](https://github.com/golangci/golangci-lint).
- `GOLANGCI_LINTERS`: List of additional [Go linters to run with golangci-lint](https://golangci-lint.run/usage/linters/). (Example: `gosec`)
- `SET_GOLANGCI_LINTERS`: Replace the enabled golangci-lint set instead of appending to the default list.
- `GOLANGCI_FLAGS`: Additional flags for the `golangci-lint run` command.
- `GOLANGCI_ALLOW_PRINT`: Set to `yes` to allow `fmt.Print*` in the generated forbidigo rules.
- `SKIP_FORBIDIGO`: Don't run forbidigo linter with golangci-lint.
- `SKIP_GOLANGCI`: Don't run the golangci-lint checks.
- `SKIP_LINTERS`: Set to any non-empty value to skip all linters, govulncheck, and the initial `go build`. This also skips betterleaks and the experimental linters nilaway, sqlvet, and xmlencoderclose. The tests still run. On Linux and macOS, the `EXPERIMENTAL` test options `shuffle` and `parallel` still apply when `GOTEST_FLAGS` is empty.
- `GOLANGCI_SKIP_DIR`: Don't run linters on a directory.
- `GOLANGCI_SKIP_FILES`: Don't run linters on files. The script adds the value as one path expression to the generated configuration.
- `STRICT_GOLANGCI_LINTERS`: Enable more linters packaged with golangci-lint. For `moov-io` modules this defaults to `yes`.
- `GOLANGCI_DO_FIX`: Set to `true` to pass the `--fix` flag to automatically fix some issues found by the linter.
- `GOLANGCI_TIMEOUT`: Timeout for the golangci-lint run. Defaults to `5m`.
- `ONLY_GOLANGCI`: Set to `yes` to run only golangci-lint (and `--fix` when `GOLANGCI_DO_FIX=true`). This skips the rejected-dependency check, the retracted-module check, betterleaks, govulncheck, the initial build, experimental checks, and tests.
- `STRICT_TOOLS`: Set to `yes` to fail the run when a requested tool (govulncheck, xmlencoderclose, or nilaway) cannot be found. The default is to print a WARNING and continue.
- `NILAWAY_MEMORY_LIMIT`: Memory limit for nilaway (`GOMEMLIMIT`). Defaults to `7168MiB`.
- `NILAWAY_PACKAGES`: Package pattern for nilaway. Defaults to `./...`.

### golangci-lint configuration

The generated configuration sets `default: none`, so golangci-lint runs only the linters that the script enables.

- Default linters: `asciicheck`, `bidichk`, `bodyclose`, `durationcheck`, `exhaustive`, `fatcontext`, `forcetypeassert`, `gosec`, `misspell`, `nolintlint`, `protogetter`, `rowserrcheck`, `sqlclosecheck`, `testifylint`, `wastedassign`, and `forbidigo`.
- Strict linters, enabled by default for `moov-io` modules: `dupword`, `exptostd`, `gocheckcompilerdirectives`, `iface`, `mirror`, `nilnesserr`, `sloglint`, `testableexamples`, and `usetesting`. The script adds these linters after `GOLANGCI_LINTERS` or `SET_GOLANGCI_LINTERS`.
- When the script generates the configuration, it passes `--disable=depguard,errcheck` to golangci-lint.
- Formatter: `gofmt`, with `simplify: true`. Use `GOLANGCI_DO_FIX=true` to apply formatting changes.
- gosec exclusions: `G101`, `G104`, `G304`, `G404`, `G703`, `G704`, and `G705`.

The forbidden rules of `forbidigo` are:

- The `math/rand` package.
- The `plugin` package.
- `panic`.
- Functions and methods in `reflect` whose names contain `.Call`, such as `reflect.Value.Call` and `reflect.Value.CallSlice`.
- `fmt` functions whose names match the regular expression `^fmt[.]Print.*$`, such as `fmt.Print`, `fmt.Printf`, and `fmt.Println`, unless `GOLANGCI_ALLOW_PRINT=yes`.
- UUID checks in `moovfinancial` modules. See [lint-project.sh](lint-project.sh) for these rules.

Set `SKIP_FORBIDIGO=yes` to disable forbidigo.

The generated configuration excludes:

- Test files (`tests: false`).
- Generated files (`generated: lax`).
- Paths that match the regular expressions `admin`, `client`, and `pkg/test/fixtures`. These expressions also match other paths that contain the same text.
- Paths that match `GOLANGCI_SKIP_DIR` and `GOLANGCI_SKIP_FILES`.
- For forbidigo only: `main.go` in the root directory and the root directories `cmd/`, `docs/`, `examples/`, and `scripts/`.
- Issues that match the golangci-lint presets `comments`, `common-false-positives`, `legacy`, and `std-error-handling`.

The betterleaks scan skips the top-level paths `vendor`, `.git`, `bin`, `node_modules`, `gitleaks.tar.gz`, and `betterleaks.tar.gz`, plus the path set by `BETTERLEAKS_EXCLUDE` or `GITLEAKS_EXCLUDE`. When the script checks `COVER_THRESHOLD` and `PROFILE_GOTEST` is not `yes`, it removes coverage lines that match these regular expressions: `/client/`, `/pkg*/*test`, `/internal*/*test`, `/examples/`, and `/gen/`.

If the root of the project contains `.golangci.yml`, the script uses that file instead of the generated configuration. That file controls all linter settings. The script then does not apply its default linters or the settings from `GOLANGCI_LINTERS`, `SET_GOLANGCI_LINTERS`, `STRICT_GOLANGCI_LINTERS`, `DISABLED_GOLANGCI_LINTERS`, `SKIP_FORBIDIGO`, `GOLANGCI_ALLOW_PRINT`, `GOLANGCI_SKIP_DIR`, or `GOLANGCI_SKIP_FILES`.

The script recognizes only `.golangci.yml`. If the project has only `.golangci.yaml`, the script silently ignores that file and uses the generated configuration. Rename the file to `.golangci.yml` to use a custom configuration. If both files exist, golangci-lint v2 uses `.golangci.yaml`, because the script runs golangci-lint without a specified configuration file in that case. Keep only one of these files.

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
- `.golangci-lint-generated.yml` (removed after a successful golangci-lint run; it can remain if the run fails or stops early)
- `cpu.out`, `mem.out`, and `coverage.txt` in each package directory on Linux and macOS when `PROFILE_GOTEST=yes` and coverage is not disabled.
- `*.test` binaries on Linux and macOS when `PROFILE_GOTEST=yes` and coverage is not disabled. Go writes these binaries with the CPU and memory profiles.
- `sqlvet.tar.gz` when `EXPERIMENTAL=sqlvet`. An extracted `sqlvet` file can also remain if the script stops before it moves the file to `./bin/`.
- `vendor/`, and possible changes to `go.mod` and `go.sum`, when `VENDOR_FOR_TESTS=yes`. The repository may already track these files, so decide whether to add `vendor/` to `.gitignore` for that repository.
- `lint-project.sh`, if the repository downloads the script into its root, as `make check` does in many Moov Go repositories.

Add these entries to `.gitignore` when they are not already ignored:

```
/bin/
coverage.txt
.golangci-lint-generated.yml
cpu.out
mem.out
*.test
/sqlvet.tar.gz
/sqlvet
/lint-project.sh
```
