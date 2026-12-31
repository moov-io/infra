#!/usr/bin/env bash
set -e

betterleaks_version="${BETTERLEAKS_VERSION:-1.10.1}"
golangci_version="${GOLANGCI_LINT_VERSION:-latest}"
sqlvet_version=v1.1.5

# Additional flags for the golangci-lint run command (set by callers)
GOLANGCI_FLAGS="${GOLANGCI_FLAGS:-}"

# golangci-lint run timeout (for example 7m on slower runners)
GOLANGCI_TIMEOUT="${GOLANGCI_TIMEOUT:-5m}"

# Temporary paths to remove on exit. Coverage files, profile
# output (cpu.out, mem.out), and ./bin tools are not tracked.
# profile_bin_dir is set only from mktemp. Initialize it so an inherited
# environment value is never passed to rm -rf.
cleanup_paths=()
profile_bin_dir=""

# Record a path for exit cleanup only when it does not already exist.
mark_for_cleanup() {
    local path="$1"
    if [[ -e "$path" || -L "$path" ]]; then
        return 0
    fi
    cleanup_paths+=("$path")
}

# Remove a path early when this run marked it.
# The exit trap removes anything still marked if the run stops first.
remove_marked_file() {
    local path="$1"
    local existing
    if [[ ${#cleanup_paths[@]} -eq 0 ]]; then
        return 0
    fi
    for existing in "${cleanup_paths[@]}"; do
        if [[ "$existing" == "$path" ]]; then
            rm -f -- "$path"
            return 0
        fi
    done
    return 0
}

# Preserve the status of the command that caused the shell to exit.
cleanup_on_exit() {
    _cleanup_status=$?
    set +e
    if [[ ${#cleanup_paths[@]} -gt 0 ]]; then
        local path
        for path in "${cleanup_paths[@]}"; do
            rm -f -- "$path"
        done
    fi
    if [[ -n "$profile_bin_dir" && -d "$profile_bin_dir" ]]; then
        rm -rf -- "$profile_bin_dir"
    fi
    exit "$_cleanup_status"
}
trap cleanup_on_exit EXIT

# Set these to any non-blank value to disable the linter
disable_golangci=""
if [[ "$SKIP_GOLANGCI" != "" ]];
then
    disable_golangci="$SKIP_GOLANGCI"
fi

mkdir -p ./bin/

# Collect all our files for processing
MODNAME=$(go list .)
GOPKGS=($(go list ./...))
GOFILES=($(find . -type f -not -path "./nginx/*" -name '*.go' -not -name '*.pb.go' | grep -v client | grep -v vendor))

# Print (and capture) the host's Go version.
# go env GOVERSION keeps the full patch (for example 1.27.13).
# The previous grep pattern truncated two-digit patch versions.
GO_VERSION=$(go env GOVERSION 2>/dev/null | sed 's/^go//')
if [[ -z "$GO_VERSION" ]]; then
    GO_VERSION=$(go version | awk '{print $3}' | sed 's/^go//')
fi
echo "Detected Go version $GO_VERSION"

# Set OS_NAME if it's empty (local dev). Do not read TRAVIS_OS_NAME.
OS_NAME="${OS_NAME:-}"
UNAME=$(uname -s | tr [:upper:] [:lower:])
if [[ "$OS_NAME" == "" ]]; then
    if [[ "$UNAME" == "darwin" ]]; then
        export OS_NAME=osx
    else
        export OS_NAME=linux
    fi
fi


# Look up a binary that `go install` may have placed in GOBIN or GOPATH/bin.
# Prints the path to stdout when the binary is found.
find_go_tool() {
    local name="$1"
    if command -v "$name" > /dev/null 2>&1; then
        command -v "$name"
        return 0
    fi
    local gobin
    gobin="$(go env GOBIN 2>/dev/null || true)"
    if [[ -n "$gobin" && -x "$gobin/$name" ]]; then
        echo "$gobin/$name"
        return 0
    fi
    local gopath
    gopath="$(go env GOPATH 2>/dev/null || true)"
    if [[ -n "$gopath" && -x "$gopath/bin/$name" ]]; then
        echo "$gopath/bin/$name"
        return 0
    fi
    local p
    for p in /home/runner/go/bin /home/actions/bin; do
        if [[ -x "$p/$name" ]]; then
            echo "$p/$name"
            return 0
        fi
    done
    return 1
}

# Warn when a requested optional tool is missing.
# Exit 1 only when STRICT_TOOLS=yes. The default is to continue.
warn_missing_tool() {
    local name="$1"
    echo "WARNING: cannot find $name after install. The $name check did not run."
    echo "WARNING: add $(go env GOPATH)/bin to PATH, or set STRICT_TOOLS=yes to fail when this tool is missing."
    if [[ "$STRICT_TOOLS" == "yes" ]]; then
        echo "ERROR: STRICT_TOOLS=yes requires $name"
        exit 1
    fi
}

if [[ "$SKIP_LINTERS" != "" ]]; then
    echo "SKIPPING linters for $OS_NAME"
else
    echo "running go linters for $OS_NAME"
fi

# ONLY_GOLANGCI=yes skips all checks except golangci-lint (and its --fix via GOLANGCI_DO_FIX=true)
if [[ "$ONLY_GOLANGCI" == "yes" ]]; then
    DISABLE_BETTERLEAKS=yes
    DISABLE_GOVULNCHECK=yes
    EXPERIMENTAL=""
    SKIP_TESTS=yes
fi

# Would be set to 'moov-io' or 'moovfinancial'
org=$(go mod why | head -n1  | awk -F'/' '{print $2}')

# Reject moovfinancial dependencies in moov-io projects
if [[ "$ONLY_GOLANGCI" != "yes" && "$org" == "moov-io" ]];
then
    # Fail our build if we find moovfinancial dependencies
    if go list -m all | grep moovfinancial;
    then
        echo "Found github.com/moovfinancial dependencies in OSS. Please remove"
        exit 1
    fi
fi

# Allow for build tags to be set
if [[ "$GOTAGS" != "" ]]; then
    GOLANGCI_TAGS=" --build-tags $GOTAGS "
    GOTAGS=" -tags $GOTAGS "
fi

GORACE='-race'
if [[ "$CGO_ENABLED" == "0" || "$GOOS" == "js" || "$GOARCH" == "wasm" ]];
then
    GORACE=''
fi
if [[ "$DISABLE_GORACE" != "" ]];
then
    GORACE=''
fi

# Verify no retracted module versions are in the build
# Set SKIP_RETRACTED=yes to skip this check, e.g. in test-only CI jobs where
# the `go list -m -u all` network round-trip is wasted time.
if [[ "$ONLY_GOLANGCI" == "yes" || "$SKIP_RETRACTED" == "yes" ]]; then
    retracted_mods=()
else
retracted_mods=($(go list -m -u all | grep retracted | cut -f1 -d' '))
skip_modules=(
    "github.com/moby/sys/user"
)
for dep in "${retracted_mods[@]}"
do
    # Check if the project actually uses this mod
    if go mod why "$dep" | grep -q "module does not need package";
    then
        echo "INFO: $dep is retracted, but not used in this project"
    else
        # Check if the module is in skip_modules
        skip=false
        for skip_mod in "${skip_modules[@]}"
        do
            if [ "$dep" = "$skip_mod" ]; then
                skip=true
                break
            fi
        done

        if [ "$skip" = true ]; then
            echo "INFO: $dep is retracted but in skip list, ignoring"
        else
            echo "ERROR: $dep needs to be updated, current version is retracted"
            go list -m -u -json "$dep"
            exit 1
        fi
    fi
done
fi

# Build the source code (to discover compile errors prior to linting)
if [[ "$SKIP_LINTERS" == "" && "$ONLY_GOLANGCI" != "yes" ]]; then
    echo "Building Go source code"
    go build $GORACE $GOTAGS $GOBUILD_FLAGS ./...
    echo "SUCCESS: Go code built without errors"
fi

# betterleaks (secret scanning). Replaces gitleaks. Default-on for moov-io
# modules; set DISABLE_BETTERLEAKS or DISABLE_GITLEAKS to skip. EXPERIMENTAL
# still accepts gitleaks as an alias so existing makefiles keep working.
run_betterleaks=true
if [[ "$OS_NAME" == "windows" ]]; then
    run_betterleaks=false
fi
if [[ "$org" != "moov-io" ]]; then
    run_betterleaks=false
fi
if [[ "$EXPERIMENTAL" == *"betterleaks"* || "$EXPERIMENTAL" == *"gitleaks"* ]]; then
    run_betterleaks=true
fi
if [[ "$SKIP_LINTERS" != "" ]]; then
    run_betterleaks=false
fi
if [[ "$DISABLE_BETTERLEAKS" != "" || "$DISABLE_GITLEAKS" != "" ]]; then
    run_betterleaks=false
fi
if [[ "$run_betterleaks" == "true" ]]; then
    bl_arch=$(uname -m)
    case "$bl_arch" in
        x86_64) bl_arch=x64 ;;
        aarch64|arm64) bl_arch=arm64 ;;
        *) bl_arch=x64 ;;
    esac
    bl_tarball="betterleaks_${betterleaks_version}_${UNAME}_${bl_arch}.tar.gz"
    wget -q -O "./bin/${bl_tarball}" "https://github.com/betterleaks/betterleaks/releases/download/v${betterleaks_version}/${bl_tarball}"
    tar xf "./bin/${bl_tarball}" -C ./bin betterleaks
    rm -f "./bin/${bl_tarball}" ./gitleaks.tar.gz ./betterleaks.tar.gz

    echo "betterleaks version: $(./bin/betterleaks version)"

    bl_args=(dir --no-banner --verbose --max-archive-depth 0)
    if [[ -f .betterleaks.toml ]]; then
        bl_args+=(--config .betterleaks.toml)
    elif [[ -f .gitleaks.toml ]]; then
        bl_args+=(--config .gitleaks.toml)
    else
        # These extra rules flag Go test fixtures (`password = "password"`,
        # postgres:// URIs in tests) across the org. Repos can opt in with
        # BETTERLEAKS_STRICT=yes. Do not pass --disable-rule when a custom
        # config is loaded: signedxml's allowlist does not define those IDs.
        if [[ "$BETTERLEAKS_STRICT" == "" ]]; then
            bl_args+=(--disable-rule generic-password --disable-rule generic-credential-uri)
        fi
    fi

    # Filesystem scan of top-level paths. Skip third-party trees and leftover
    # scanner archives. GITLEAKS_EXCLUDE remains as an alias for BETTERLEAKS_EXCLUDE.
    bl_exclude="vendor|.git|bin|node_modules|gitleaks.tar.gz|betterleaks.tar.gz"
    extra_exclude="${BETTERLEAKS_EXCLUDE:-$GITLEAKS_EXCLUDE}"
    if [[ -n "$extra_exclude" ]]; then
        bl_exclude="${bl_exclude}|${extra_exclude}"
    fi
    bl_paths=()
    while IFS= read -r p; do
        [[ -z "$p" ]] && continue
        bl_paths+=("$p")
    done < <(find . -mindepth 1 -maxdepth 1 | sed 's|^\./||' | grep -Ev "^($bl_exclude)$" | sort || true)

    if [[ ${#bl_paths[@]} -eq 0 ]]; then
        echo "No paths to scan with betterleaks"
    else
        echo "Running betterleaks on ${bl_paths[*]}"
        ./bin/betterleaks "${bl_args[@]}" "${bl_paths[@]}"
    fi

    echo "FINISHED betterleaks check"
fi

## Run govulncheck which parses the compiled/used code for known vulnerabilities.
run_govulncheck=true
if [[ "$DISABLE_GOVULNCHECK" != "" ]]; then
    run_govulncheck=false
fi
if [[ "$SKIP_LINTERS" != "" ]]; then
    run_govulncheck=false
fi
if [[ -f ".github/workflows/govulncheck.yml" ]]; then
    # Dedicated govulncheck workflow handles scanning (including weekly scheduled runs);
    # skip here to avoid running twice on PRs.
    run_govulncheck=false
fi
if [[ "$run_govulncheck" == "true" ]]; then
    echo "STARTING govulncheck check"

    # Install the latest govulncheck release
    go install golang.org/x/vuln/cmd/govulncheck@latest

    # Find govulncheck (PATH, GOBIN, GOPATH/bin, then known runner paths)
    bin=$(find_go_tool govulncheck || true)

    # Run govulncheck
    if [[ "$bin" != "" ]];
    then
        "$bin" -test ./...
        echo "FINISHED govulncheck check"
    else
        warn_missing_tool govulncheck
    fi
fi

# sqlvet
run_sqlvet=false
if [[ "$EXPERIMENTAL" == *"sqlvet"* ]]; then
    run_sqlvet=true
fi
if [[ "$SKIP_LINTERS" != "" ]]; then
    run_sqlvet=false
fi
if [[ "$run_sqlvet" == "true" ]]; then
    # Download only on linux or macOS
    if [[ "$OS_NAME" != "windows" ]]; then
        # Track the archive and extracted binary before they are created.
        # ./bin/sqlvet is a tool and is not removed. The script always removes
        # sqlvet.tar.gz because it overwrites that archive.
        if [[ "$OS_NAME" == "linux" || "$OS_NAME" == "osx" ]]; then
            cleanup_paths+=(sqlvet.tar.gz)
        fi
        if [[ "$OS_NAME" == "linux" ]]; then wget -q -O sqlvet.tar.gz https://github.com/houqp/sqlvet/releases/download/"$sqlvet_version"/sqlvet-"$sqlvet_version"-linux-amd64.tar.gz; fi
        if [[ "$OS_NAME" == "osx" ]]; then wget -q -O sqlvet.tar.gz https://github.com/houqp/sqlvet/releases/download/"$sqlvet_version"/sqlvet-"$sqlvet_version"-darwin-amd64.tar.gz; fi
        mark_for_cleanup sqlvet
        tar xf sqlvet.tar.gz sqlvet
        mv sqlvet ./bin/sqlvet
        remove_marked_file sqlvet.tar.gz
        remove_marked_file sqlvet

        echo "sqlvet version: "$(./bin/sqlvet --version)
        ./bin/sqlvet .
        echo "FINISHED sqlvet check"
    else
        echo "sqlvet is not supported on windows"
    fi
fi

run_xmlencoderclose=false
if [[ "$DISABLE_XMLENCODERCLOSE" != "" ]]; then
    run_xmlencoderclose=false
fi
if [[ "$EXPERIMENTAL" == *"xmlencoderclose"* ]];
then
    run_xmlencoderclose=true
fi
if [[ "$SKIP_LINTERS" != "" ]]; then
    run_xmlencoderclose=false
fi
if [[ "$run_xmlencoderclose" == "true" ]]; then
    echo "STARTING xmlencoderclose check"

    # Install xmlencoderclose
    go install github.com/adamdecaf/xmlencoderclose@latest

    # Find xmlencoderclose (PATH, GOBIN, GOPATH/bin, then known runner paths)
    bin=$(find_go_tool xmlencoderclose || true)

    # Run xmlencoderclose
    if [[ "$bin" != "" ]];
    then
        "$bin" -test ./...
        echo "FINISHED xmlencoderclose check"
    else
        warn_missing_tool xmlencoderclose
    fi
fi

run_nilaway=false
if [[ "$EXPERIMENTAL" == *"nilaway"* ]];
then
    run_nilaway=true
fi
if [[ "$SKIP_LINTERS" != "" ]];
then
    run_nilaway=false
fi
if [[ "$run_nilaway" == "true" ]];
then
    # nilaway can deliver false positives so it's not currently allowed inside of golangci-lint,
    # however this linter is useful so we offer it.
    #
    # https://github.com/golangci/golangci-lint/issues/4045
    echo "STARTING nilaway check"

    # Install nilaway
    go install go.uber.org/nilaway/cmd/nilaway@latest

    # Find nilaway (PATH, GOBIN, GOPATH/bin, then known runner paths)
    bin=$(find_go_tool nilaway || true)

    nilaway_memory_limit="7168MiB"
    if [[ "$NILAWAY_MEMORY_LIMIT" != "" ]]; then
        nilaway_memory_limit="$NILAWAY_MEMORY_LIMIT"
    fi

    nilaway_packages="./..."
    if [[ "$NILAWAY_PACKAGES" != "" ]]; then
        nilaway_packages="$NILAWAY_PACKAGES"
    fi

    # Run nilaway. Use the shell builtin `time` (env assignment after `time`)
    # so the check does not fail when /usr/bin/time is not installed.
    if [[ "$bin" != "" ]];
    then
        echo "Running nilaway with GOMEMLIMIT=""$nilaway_memory_limit"" in ""$nilaway_packages"
        time GOMEMLIMIT="$nilaway_memory_limit" "$bin" -test=false "$nilaway_packages"
        echo "FINISHED nilaway check"
    else
        warn_missing_tool nilaway
    fi
fi

# Download a golangci-lint release binary into ./bin/golangci-lint.
# Fetched directly from GitHub releases instead of the upstream install.sh,
# whose checksum verification breaks on releases that include sbom assets.
# If ./bin/golangci-lint already exists and matches the requested version it is
# reused, so callers can pre-place their own build (for example one made with
# 'golangci-lint custom' to link in module plugins).
install_golangci_lint() {
    version="$1"

    # Resolve "latest" to a tag via the GitHub releases redirect.
    if [[ "$version" == "latest" ]]; then
        version=$(curl -sSfL -o /dev/null -w '%{url_effective}' \
            https://github.com/golangci/golangci-lint/releases/latest \
            | grep -Eo 'v[0-9][0-9.]*$')
    fi

    # Reuse a pre-existing binary of the requested version instead of
    # downloading the release build. A custom build reports its version with
    # a leading 'v' and a build suffix (e.g. v2.13.1-custom-gcl-<hash>), so
    # the match allows both forms. The trailing character guard keeps v2.13.1
    # from matching a v2.13.10 binary.
    if [[ -x "./bin/golangci-lint" ]] &&
        ./bin/golangci-lint version 2>/dev/null | grep -qE "version v?${version#v}($|[^0-9.])"; then
        echo "Reusing existing ./bin/golangci-lint for ${version}"
        return
    fi

    arch=$(uname -m)
    case "$arch" in
        x86_64)  arch=amd64 ;;
        aarch64) arch=arm64 ;;
    esac
    name="golangci-lint-${version#v}-${UNAME}-${arch}"
    release_url="https://github.com/golangci/golangci-lint/releases/download/${version}"

    wget -q -O "./bin/${name}.tar.gz" "${release_url}/${name}.tar.gz"
    wget -q -O ./bin/golangci-lint-checksums.txt "${release_url}/golangci-lint-${version#v}-checksums.txt"

    # The anchored grep keeps the sbom checksum line from matching.
    sha_cmd="sha256sum"
    command -v sha256sum >/dev/null 2>&1 || sha_cmd="shasum -a 256"
    (cd ./bin && grep " ${name}.tar.gz\$" golangci-lint-checksums.txt | $sha_cmd -c -)

    tar -xzf "./bin/${name}.tar.gz" -C ./bin --strip-components=1 "${name}/golangci-lint"
    rm -f "./bin/${name}.tar.gz" ./bin/golangci-lint-checksums.txt
}

# golangci-lint
if [[ "$org" == "moov-io" ]];
then
    STRICT_GOLANGCI_LINTERS=${STRICT_GOLANGCI_LINTERS:="yes"}
fi
if [[ "$SKIP_LINTERS" != "" ]]; then
    disable_golangci=true
fi
if [[ "$OS_NAME" != "windows" ]]; then
    if [[ "$disable_golangci" != "" ]];
    then
        echo "SKIPPING golangci-lint"
    else
        echo "STARTING golangci-lint checks"

        install_golangci_lint "$golangci_version"

        ./bin/golangci-lint version

        GOLANGCI_FIX_FLAG=""
        if [[ "$GOLANGCI_DO_FIX" == "true" ]]; then
            GOLANGCI_FIX_FLAG="--fix"
        fi

        # If the project has a committed .golangci.yml, use it directly and skip
        # dynamic config generation — the file controls all linter settings.
        if [[ -f ".golangci.yml" ]]; then
            ./bin/golangci-lint $GOLANGCI_FLAGS run $GOLANGCI_FIX_FLAG --verbose --timeout="$GOLANGCI_TIMEOUT" $GOLANGCI_TAGS
        else
        # Build the linters list
        # TODO(adam): re-add unused when they fix some bugs
        default_linters="asciicheck,bidichk,bodyclose,durationcheck,exhaustive,fatcontext,forcetypeassert,gosec,misspell,nolintlint,protogetter,rowserrcheck,sqlclosecheck,testifylint,wastedassign"
        enabled="$default_linters"

        if [ -n "$GOLANGCI_LINTERS" ]; then
            # Append additional linters
            enabled="$enabled,$GOLANGCI_LINTERS"
        fi

        # If SET_GOLANGCI_LINTERS is set, it completely replaces the current set
        if [ -n "$SET_GOLANGCI_LINTERS" ]; then
            enabled="$SET_GOLANGCI_LINTERS"
        fi

        # Add strict linters if STRICT_GOLANGCI_LINTERS is set to "yes"
        if [[ "$STRICT_GOLANGCI_LINTERS" == "yes" ]]; then
            enabled="$enabled,dupword,exptostd,gocheckcompilerdirectives,iface,mirror,nilnesserr,sloglint,testableexamples,usetesting"
        fi

        # Add forbidigo unless skipped
        if [[ "$SKIP_FORBIDIGO" != "yes" ]];
        then
            enabled="$enabled,forbidigo"
        fi

        # Create config file in the project directory so golangci-lint v2
        # resolves file paths relative to the project root, not the config location.
        configFilepath=".golangci-lint-generated.yml"
        # The script overwrites this config and removes it on exit,
        # including after a failed run.
        cleanup_paths+=("$configFilepath")

        cat <<EOF > "$configFilepath"
version: "2"
run:
  tests: false
  go: "$GO_VERSION"
formatters:
  enable:
    - gofmt
  settings:
    gofmt:
      simplify: true
linters:
  default: none
  settings:
    gosec:
      excludes:
        - G101 # Potential hardcoded credentials
        - G104 # Audit errors not checked
        - G304 # File path provided as taint input
        - G404 # Insecure random number source (rand)
        - G703 # Path traversal via taint analysis (false positive)
        - G704 # SSRF via taint analysis (false positive)
        - G705 # XSS via taint analysis (false positive)
    forbidigo:
      analyze-types: true
      forbid:
        - pkg: ^math/rand$
        - pkg: ^plugin$
        - pattern: ^panic$
        - pattern: .*\.Call.*$
          pkg: reflect
EOF
        # Add Moov Financial specific overrides
        if [[ "$org" == "moovfinancial" ]];
        then
            # Prevent UUID direct inspections in favor of moovfinancial/go-http
            echo "        - pattern: .*\.IsUUID" >> "$configFilepath"
            echo "          pkg: github.com/moovfinancial/go-libs/mvalidation" >> "$configFilepath"
            echo "          msg: Update to moovfinancial/go-libs/mvalidation IsID[(id type goes here)]" >> "$configFilepath"
            # ozzo validators
            echo "        - pattern: is.UUID[\d]{0,}" >> "$configFilepath"
            echo "          pkg: github.com/go-ozzo/ozzo-validation/v4/is" >> "$configFilepath"
            echo "          msg: Update to moovfinancial/go-libs/mvalidation IsID[(id type goes here)]" >> "$configFilepath"
        fi

        # Add some specific overrides
        if [[ "$GOLANGCI_ALLOW_PRINT" != "yes" ]];
        then
            echo "        - pattern: ^fmt\.Print.*$" >> "$configFilepath"
        fi

        # Enable staticcheck with auto-fixable rules only: all S1* (simplifications)
        # and a curated subset of QF* (quickfixes). SA* and ST* require manual fixes
        # but should be considered to be turned on at some point...
        cat <<EOF >> "$configFilepath"
    staticcheck:
      checks:
        - "none"
        - "S1*"
        - "QF1004"
        - "QF1005"
        - "QF1006"
        - "QF1009"
        - "QF1010"
        - "QF1012"
EOF

        # Build --enable and --disable flags from env vars rather than config
        GOLANGCI_ENABLE_FLAG="--enable=$enabled"

        disabled="depguard,errcheck"
        if [[ "$DISABLED_GOLANGCI_LINTERS" != "" ]]; then
            disabled="$disabled,$DISABLED_GOLANGCI_LINTERS"
        fi
        GOLANGCI_DISABLE_FLAG="--disable=$disabled"

        cat <<EOF >> "$configFilepath"
  exclusions:
    generated: lax
    presets:
      - comments
      - common-false-positives
      - legacy
      - std-error-handling
    paths:
      - admin
      - client
      - pkg/test/fixtures
EOF
        if [[ "$GOLANGCI_SKIP_DIR" != "" ]];
        then
            echo "      - ""$GOLANGCI_SKIP_DIR" >> "$configFilepath"
        fi
        if [[ "$GOLANGCI_SKIP_FILES" != "" ]];
        then
            echo "      - ""$GOLANGCI_SKIP_FILES" >> "$configFilepath"
        fi

        # forbidigo requires broader path exclusions than other linters; use
        # linter-specific exclusion rules (supported since golangci-lint v2).
        cat <<EOF >> "$configFilepath"
    rules:
      - linters: [forbidigo]
        path: '^(main\.go|cmd/|docs/|examples/|scripts/)'
EOF

        ./bin/golangci-lint $GOLANGCI_FLAGS run --config="$configFilepath" $GOLANGCI_FIX_FLAG $GOLANGCI_ENABLE_FLAG $GOLANGCI_DISABLE_FLAG --verbose --timeout="$GOLANGCI_TIMEOUT" $GOLANGCI_TAGS

        # Remove the generated config.
        # The EXIT trap covers a failed run.
        remove_marked_file "$configFilepath"
        fi

        echo "FINISHED golangci-lint checks"
    fi
fi

if [[ "$SKIP_TESTS" == "yes" ]];
then
    echo "SKIPPING Go tests from env var"
    exit 0;
fi

if [[ "$VENDOR_FOR_TESTS" == "yes" ]];
then
    echo "Vendoring deps before running tests"
    go mod tidy
    go mod vendor
fi

## Clear GOARCH and GOOS for testing...
GOARCH=''
GOOS=''

gotest_packages="./..."
if [ -n "$GOTEST_PKGS" ];
then
    gotest_packages="$GOTEST_PKGS"
fi

coveredStatements=0
maximumCoverage=0
coveragePath=$(mktemp -d)"/coverage.txt"

# Find "gotest" or "go test"
GOTEST=$(command -v go)" test"
if command -v gotest > /dev/null 2>&1;
then
    GOTEST=$(command -v gotest)
fi

echo "======"

# Run 'go test'
if [[ "$OS_NAME" == "windows" ]]; then
    # Just run short tests on Windows as we don't have Docker support in tests worked out for the database tests
    echo "Running $GOTEST on $OS_NAME with extra flags: $GOTEST_FLAGS"
    $GOTEST $GOTAGS "$gotest_packages" "$GORACE" -short -coverprofile="$coveragePath" -covermode=atomic $GOTEST_FLAGS
fi
# Add some default flags to every 'go test' case
if [[ "$GOTEST_FLAGS" == "" ]]; then
    # Enable test shuffling
    if [[ "$EXPERIMENTAL" == *"shuffle"* ]]; then
        GOTEST_FLAGS="$GOTEST_FLAGS -test.shuffle=on"
    fi

    # Enable -parallel
    if [[ "$EXPERIMENTAL" == *"parallel"* || "$GOTEST_PARALLEL" != "" ]]; then
        if [[ "$GOTEST_PARALLEL" == "" ]]; then
            GOTEST_PARALLEL=8
        fi
        GOTEST_FLAGS="$GOTEST_FLAGS -parallel=$GOTEST_PARALLEL"
    fi
fi
if [[ "$OS_NAME" != "windows" ]]; then
    if [[ "$COVER_THRESHOLD" == "disabled" ]]; then
        echo "Running $GOTEST on $OS_NAME with coverage disabled and extra flags: $GOTEST_FLAGS"
        $GOTEST $GOTAGS "$gotest_packages" "$GORACE" -count 1 $GOTEST_FLAGS
    else
        # Optionally profile each package
        if [[ "$PROFILE_GOTEST" == "yes" ]]; then
            echo "Running $GOTEST on $OS_NAME package by package and extra flags: $GOTEST_FLAGS"

            # CPU and memory profiles make go test keep the test binary.
            # Compile it into a temp directory with -o so a *.test file that
            # was already in the module is not replaced or deleted.
            profile_bin_dir=$(mktemp -d)
            if [[ -z "$profile_bin_dir" || ! -d "$profile_bin_dir" ]]; then
                echo "ERROR: could not create a temp directory for profile test binaries"
                exit 1
            fi
            profile_bin_index=0

            for pkg in "${GOPKGS[@]}"
            do
                # fixup the sub-package for writing cpu/mem profile
                dir=${pkg#$MODNAME"/"}
                if [[ "$pkg" == "$dir" ]];
                then
                    dir="."
                fi

                profile_bin_index=$((profile_bin_index + 1))
                profile_test_bin="${profile_bin_dir}/pkg${profile_bin_index}.test"

                $GOTEST $GOTAGS "$pkg" "$GORACE" \
                   -o "$profile_test_bin" \
                   -covermode=atomic \
                   -coverprofile="$dir"/coverage.txt \
                   -test.cpuprofile="$dir"/cpu.out \
                   -test.memprofile="$dir"/mem.out \
                   -count 1 $GOTEST_FLAGS

                coverage=$(go tool cover -func="$dir"/coverage.txt | grep total | grep -Eo '[0-9]+\.[0-9]+')
                if [[ "$coverage" > "0.0" ]];
                then
                    coveredStatements=$(awk -v a="$coveredStatements" -v b="$coverage" 'BEGIN { print a+b }')
                    maximumCoverage=$((maximumCoverage+100))
                fi
            done
        else
            # Otherwise just run Go tests with coverage
            echo "Running $GOTEST on $OS_NAME with coverage and extra flags: $GOTEST_FLAGS"
            $GOTEST $GOTAGS "$gotest_packages" "$GORACE" -coverprofile="$coveragePath" -covermode=atomic -count 1 $GOTEST_FLAGS
        fi
    fi
fi

# Run Go Tests on submodules
if [[ "$SKIP_SUBMODULE_TESTS" == "" ]];
then
    submodules=$(find . -mindepth 2 -name go.mod)
    if [ -n "$submodules" ]; then
        echo "Testing Submodules..."

        for mod_file in $submodules; do
            dir=$(dirname "$mod_file")
            (cd "$dir" && $GOTEST $GOTAGS "$gotest_packages" "$GORACE" && cd -)
        done
    fi
fi

# Verify Code Coverage Threshold
if [[ "$COVER_THRESHOLD" != "" && "$COVER_THRESHOLD" != "disabled" ]]; then
    if [[ -f "$coveragePath" && "$PROFILE_GOTEST" != "yes" ]];
    then
        # Ignore test directories in coverage analysis
        cat "$coveragePath" | grep -v -E "/client/" | grep -v -E "/pkg*/*test" | grep -v -E "/internal*/*test" | grep -v -E "/examples/" | grep -v -E "/gen/"  > coverage.txt
        coveredStatements=$(go tool cover -func=coverage.txt | grep -E '^total:' | grep -Eo '[0-9]+\.[0-9]+')
        maximumCoverage=100
    fi

    if [[ -z "$coveredStatements" ]]; then
        echo "ERROR: could not read statement coverage"
        exit 1
    fi
    # Guard a zero denominator. Without this, a missing coverage file left
    # maximumCoverage at 0 and the old `bc` comparison failed open.
    if awk -v max="$maximumCoverage" 'BEGIN { exit (max+0 <= 0) ? 0 : 1 }'; then
        echo "ERROR: maximum coverage is 0, cannot compute statement coverage"
        exit 1
    fi

    avgCoverage=$(awk -v covered="$coveredStatements" -v max="$maximumCoverage" 'BEGIN { printf "%.1f", (covered / max)*100 }')
    echo "Project has $avgCoverage% statement coverage."

    if awk -v avg="$avgCoverage" -v thr="$COVER_THRESHOLD" 'BEGIN { exit (avg+0 < thr+0) ? 0 : 1 }'; then
        echo "ERROR: statement coverage is not sufficient, $COVER_THRESHOLD% is required"
        exit 1
    else
        echo "SUCCESS: project has sufficient statement coverage (over $COVER_THRESHOLD%)"
    fi
else
    echo "Skipping code coverage threshold, consider setting COVER_THRESHOLD. (Example: 85.0)"
fi

echo "finished running Go tests"
