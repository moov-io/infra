## Golang Linter Script

### Experiments

- `EXPERIMENTAL`: List of additional checks to perform. (Example: `betterleaks,...`)
   - Current experiments: `betterleaks`, `govulncheck`, `shuffle`
   - `gitleaks` remains accepted as an alias for `betterleaks`

### Versions

- `GOLANGCI_LINT_VERSION`: Overrides the `golangci-lint` version used. Defaults to `latest`.

### Go Linters

- `DISABLE_BETTERLEAKS`: Set to skip running [betterleaks](https://github.com/betterleaks/betterleaks). `DISABLE_GITLEAKS` is kept as an alias.
- `BETTERLEAKS_VERSION`: Overrides the betterleaks release. Defaults to `1.10.1` (latest stable v1).
- `BETTERLEAKS_EXCLUDE` / `GITLEAKS_EXCLUDE`: Top-level path name to skip (in addition to `vendor`, `bin`, `.git`, `node_modules`).
- `BETTERLEAKS_STRICT`: Set to enable `generic-password` and `generic-credential-uri` (noisy on Go test fixtures).
- `DISABLE_GOVULNCHECK`: Set to skip running [govulncheck](https://pkg.go.dev/golang.org/x/vuln/cmd/govulncheck)
- `DISABLED_GOLANGCI_LINTERS`: Linters to disable in [golangci-lint](https://github.com/golangci/golangci-lint)
- `DISABLE_NILAWAY`: Set to skip running [nilaway](https://github.com/uber-go/nilaway)
- `GOLANGCI_LINTERS`: List of additional [Go linters to run with golangci-lint](https://golangci-lint.run/usage/linters/). (Example: `gosec`)
- `SKIP_FORBIDIGO`: Don't run forbidigo linter with golangci-lint
- `SKIP_GOLANGCI`: Don't run the golangci-lint checks
- `SKIP_LINTERS`: Don't run any linter (except for those specified in `EXPERIMENTAL`)
- `GOLANGCI_SKIP_DIR`: Don't run linters on a directory
- `GOLANGCI_SKIP_FILES`: Don't run linters on files (comma separated)
- `STRICT_GOLANGCI_LINTERS`: Enable more linters packaged with golangci-lint
- `GOLANGCI_DO_FIX`: Pass the --fix flag to auto fix some things found by the linter
- `GOLANGCI_TIMEOUT`: Timeout for the golangci-lint run. Defaults to `5m`.

### Testing

- `COVER_THRESHOLD`: Minimum threshold of code statements required to be ran during tests. (Example: `85.0`)
- `GOTEST_PARALLEL`: Specify parallelism with Go's `-parallel=N` flag.
- `GOTEST_FLAGS`: Additional flags to include on `go test` commands. (Example `-test.shuffle=on`)
- `GOTEST_PKGS`: Selector of packages to test (Examples: `./...`, `./internal/foo/`)
- `PROFILE_GOTEST`: Run each package with CPU and memory profiling. (Example: `yes`)
- `SKIP_TESTS`: Don't run any Go tests when set to `yes`.
- `SKIP_SUBMODULE_TESTS`: Don't run Go tests in submodules (subfolders with `go.mod` files)
