#!/bin/bash
# Local build script for Ghidra CLI aarch64
# Run this on an aarch64 Linux machine with JDK 21 and Gradle

set -euo pipefail

# Configuration
GHIDRA_VERSION="${GHIDRA_VERSION:-Ghidra_12.2_build}"
RELEASE_DATE="${RELEASE_DATE:-20261016}"
GHIDRA_ZIP="ghidra_${GHIDRA_VERSION}_PUBLIC_${RELEASE_DATE}.zip"
GHIDRA_URL="https://github.com/NationalSecurityAgency/ghidra/releases/download/${GHIDRA_VERSION}/${GHIDRA_ZIP}"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $*"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*"; }

# Check architecture
ARCH=$(uname -m)
if [[ "$ARCH" != "aarch64" && "$ARCH" != "arm64" ]]; then
    log_warn "This script is designed for aarch64/arm64. Current arch: $ARCH"
    log_warn "Build may not produce aarch64 binaries on other architectures."
    read -p "Continue anyway? (y/N) " -n 1 -r
    echo
    [[ ! $REPLY =~ ^[Yy]$ ]] && exit 1
fi

# Check Java
if ! command -v java &> /dev/null; then
    log_error "Java not found. Please install JDK 21+"
    exit 1
fi

JAVA_VERSION=$(java -version 2>&1 | head -1 | cut -d'"' -f2 | cut -d'.' -f1)
if [[ "$JAVA_VERSION" -lt 21 ]]; then
    log_error "Java 21+ required. Found: $JAVA_VERSION"
    exit 1
fi
log_info "Java version: $(java -version 2>&1 | head -1)"

# Check Gradle
if ! command -v gradle &> /dev/null && [[ ! -f ./gradlew ]]; then
    log_error "Gradle not found. Install Gradle or use ./gradlew"
    exit 1
fi

GRADLE_CMD="./gradlew"
command -v gradle &> /dev/null && GRADLE_CMD="gradle"
log_info "Using Gradle: $GRADLE_CMD"

# Download Ghidra source
log_info "Downloading Ghidra source from: $GHIDRA_URL"
wget -q --show-progress "$GHIDRA_URL" -O "$GHIDRA_ZIP"

log_info "Extracting..."
rm -rf ghidra-source
unzip -q "$GHIDRA_ZIP" -d ghidra-source

EXTRACTED_DIR=$(find ghidra-source -maxdepth 1 -type d -name "ghidra*" | head -1)
if [[ -z "$EXTRACTED_DIR" ]]; then
    log_error "Failed to find extracted Ghidra directory"
    exit 1
fi
log_info "Extracted to: $EXTRACTED_DIR"

cd "$EXTRACTED_DIR"

# Build Ghidra
log_info "Building Ghidra (this may take 60-120 minutes)..."
$GRADLE_CMD buildGhidra -PskipLint=true -PskipTests=true --no-daemon --stacktrace

# Verify build
DIST_DIR=$(find build/dist -maxdepth 1 -type d -name "ghidra*" | head -1)
if [[ -z "$DIST_DIR" ]]; then
    log_error "Build output not found!"
    find build -name "ghidra*" -type d
    exit 1
fi
log_info "Build successful: $DIST_DIR"

# Create CLI distribution
CLI_DIR="../ghidra-cli-aarch64"
log_info "Creating CLI distribution at: $CLI_DIR"
mkdir -p "$CLI_DIR"

cp -r "$DIST_DIR/ghidraRun" "$CLI_DIR/" 2>/dev/null || true
cp -r "$DIST_DIR/support" "$CLI_DIR/" 2>/dev/null || true
cp -r "$DIST_DIR/Ghidra" "$CLI_DIR/" 2>/dev/null || true
cp -r "$DIST_DIR/licenses" "$CLI_DIR/" 2>/dev/null || true
cp -r "$DIST_DIR/docs" "$CLI_DIR/" 2>/dev/null || true
cp -r "$DIST_DIR/Extensions" "$CLI_DIR/" 2>/dev/null || true

# Create wrapper scripts
cat > "$CLI_DIR/ghidra-cli" << 'EOF'
#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export GHIDRA_INSTALL_DIR="$SCRIPT_DIR"

JVM_OPTS=(
  -Xms256m
  -Xmx4g
  -Djava.awt.headless=true
  -Dghidra.headless=true
  -Djava.util.logging.config.file="$GHIDRA_INSTALL_DIR/support/ghidra.logging.properties"
)

MODULE_PATH="$GHIDRA_INSTALL_DIR/Ghidra/Framework/Utility.jar:\
$GHIDRA_INSTALL_DIR/Ghidra/Framework/Generic.jar:\
$GHIDRA_INSTALL_DIR/Ghidra/Framework/Platform.jar:\
$GHIDRA_INSTALL_DIR/Ghidra/Framework/SoftwareModeling.jar:\
$GHIDRA_INSTALL_DIR/Ghidra/Features/Base.jar:\
$GHIDRA_INSTALL_DIR/Ghidra/Features/Decompiler.jar:\
$GHIDRA_INSTALL_DIR/Ghidra/Processors/*.jar"

for ext in "$GHIDRA_INSTALL_DIR/Extensions"/*/ghidra_*.jar; do
  [ -f "$ext" ] && MODULE_PATH="$MODULE_PATH:$ext"
done

exec java "${JVM_OPTS[@]}" \
  --module-path "$MODULE_PATH" \
  --add-modules ghidra \
  ghidra.app.util.headless.AnalyzeHeadless "$@"
EOF
chmod +x "$CLI_DIR/ghidra-cli"

cat > "$CLI_DIR/analyze" << 'EOF'
#!/bin/bash
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
"$SCRIPT_DIR/ghidra-cli" "$@"
EOF
chmod +x "$CLI_DIR/analyze"

# Package
cd ..
ARCHIVE_NAME="ghidra-cli-${GHIDRA_VERSION//_/-}-${RELEASE_DATE}-aarch64-linux.tar.gz"
log_info "Creating archive: $ARCHIVE_NAME"
tar -czf "$ARCHIVE_NAME" ghidra-cli-aarch64

log_info "Done! Output: $ARCHIVE_NAME"
log_info "Test with: tar -xzf $ARCHIVE_NAME && cd ghidra-cli-aarch64 && ./analyze --help"