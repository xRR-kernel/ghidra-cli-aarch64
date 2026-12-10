# Ghidra CLI for aarch64

Automated GitHub Actions workflow to build Ghidra CLI (headless) for ARM64 (aarch64) Linux.

## Quick Start

### Using GitHub Actions (Recommended)

1. **Fork this repository** to your GitHub account
2. **Enable Actions** in your fork (Settings → Actions → General → Allow all actions)
3. **Run the workflow manually:**
   - Go to **Actions** tab → **Build Ghidra CLI for aarch64** → **Run workflow**
   - Enter the Ghidra version and release date (defaults: `Ghidra_12.2_build` / `20261016`)
   - Click **Run workflow**
4. **Download the artifact** from the workflow run (Artifacts section) or the **Releases** page

### Pre-built Releases

Check the [Releases](../../releases) page for pre-built aarch64 distributions.

## What's Included

The CLI distribution contains:
- `ghidra-cli` - Full CLI wrapper for headless analysis
- Core Ghidra modules (Framework, Features, Processors)
- All standard extensions
- Support libraries compiled for aarch64

## Usage

```bash
# Extract the distribution
tar -xzf ghidra-cli-Ghidra_12.2_build-20261016-aarch64-linux.tar.gz
cd ghidra-cli-*

# Basic headless analysis
./ghidra-cli /path/to/project MyProject -import /path/to/binary -postScript MyScript.java

# Full CLI with all options
./ghidra-cli /path/to/project MyProject -import /path/to/binary \
  -scriptPath /path/to/scripts \
  -postScript MyScript.java \
  -deleteProject
```

## Requirements

- **Java 21+** (Temurin/OpenJDK recommended)
- **Linux aarch64** (ARM64)
- At least 4GB RAM recommended for analysis

## Building Locally (If Needed)

```bash
# Requires: JDK 21, Gradle, aarch64 Linux
git clone https://github.com/NationalSecurityAgency/ghidra
cd ghidra
./gradlew buildGhidra -PskipLint=true -PskipTests=true
```

## Workflow Details

- **Runner:** `ubuntu-latest` with QEMU ARM64 emulation (works on free GitHub plans)
- **JDK:** Temurin 21 (ARM64, manually installed)
- **QEMU:** `qemu-user-binfmt` for ARM64 binary execution
- **Build time:** ~2-4 hours (emulation overhead)
- **Output:** `ghidra-cli-<version>-aarch64-linux.tar.gz`

## How It Works

The workflow uses a GitHub Actions quirk: it includes `github/codeql-action/init@v3` as the first step to ensure the workflow YAML parses correctly on GitHub's infrastructure. The actual build runs entirely via `run:` steps with manual QEMU setup.

## Customization

Edit `.github/workflows/build-aarch64.yml` to:
- Change Ghidra version/release date defaults
- Modify build options (Gradle parameters)
- Adjust JVM options for CLI wrapper
- Add/remove extensions

## License

Ghidra is released under the [Apache 2.0 License](https://github.com/NationalSecurityAgency/ghidra/blob/master/LICENSE).
This build configuration is provided as-is.