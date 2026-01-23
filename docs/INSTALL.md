# RepoBar Installation Guide

## Windows

### Prerequisites

- Windows 10 or later
- Git for Windows (recommended)

### Option 1: Download Release Binary

1. Go to the [Releases](../../releases) page
2. Download `repobar-windows-x64-VERSION.zip`
3. Verify the checksum (optional but recommended):
   ```powershell
   Get-FileHash repobar-windows-x64-VERSION.zip -Algorithm SHA256
   ```
4. Extract to a directory (e.g., `C:\Tools\repobar`)
5. Add the directory to your PATH:
   - Open System Properties > Environment Variables
   - Edit the `Path` variable and add the installation directory
6. Open a new terminal and verify: `repobar --version`

### Option 2: Build from Source

**Requirements:**
- Swift 6.0+ for Windows ([Download](https://swift.org/download/))
- Visual Studio 2022 with "Desktop development with C++" workload
- Git for Windows

**Build steps:**

```powershell
# Clone the repository
git clone https://github.com/user/RepoBar.git
cd RepoBar

# Build release binary
swift build -c release --product repobar

# Binary is at .build\release\repobar.exe
```

### Configuration

1. Create a GitHub Personal Access Token:
   - Go to [GitHub Settings > Developer Settings > Personal Access Tokens](https://github.com/settings/tokens)
   - Click "Generate new token (classic)"
   - Select scopes: `repo`, `read:user`, `read:org`
   - Copy the token

2. Set the token:

   **Option A: Secure storage** (recommended)
   ```powershell
   repobar auth login
   # Enter your token when prompted
   # Token is stored securely in Windows Credential Manager
   ```

   **Option B: Environment variable** (for CI/scripts)
   ```powershell
   # Set for current session only
   $env:GITHUB_TOKEN = "your_token_here"
   ```

   > **Security Note:** Avoid storing tokens in plain text files like PowerShell profiles.
   > Use `repobar auth login` for secure storage, or set environment variables
   > only for the current session when needed for scripts.

3. Verify authentication:
   ```powershell
   repobar auth status
   # Expected output: "Authenticated to github.com"
   # "Logged in as: yourusername"
   ```

## macOS

### Prerequisites

- macOS 12 or later
- Xcode Command Line Tools

### Option 1: Download Release Binary

1. Go to the [Releases](../../releases) page
2. Download `repobar-macos-universal.tar.gz`
3. Verify the checksum (optional but recommended):
   ```bash
   shasum -a 256 repobar-macos-universal.tar.gz
   ```
4. Extract and install:
   ```bash
   tar -xzf repobar-macos-universal.tar.gz
   sudo mv repobar /usr/local/bin/
   ```
5. Verify: `repobar --version`

### Option 2: Build from Source

```bash
# Clone the repository
git clone https://github.com/user/RepoBar.git
cd RepoBar

# Build release binary
swift build -c release --product repobar

# Install
sudo cp .build/release/repobar /usr/local/bin/
```

### Configuration

1. Store token securely (recommended):
   ```bash
   repobar auth login
   # Enter your token when prompted
   ```

2. Or use environment variable for scripts:
   ```bash
   export GITHUB_TOKEN="your_token_here"
   ```

3. Verify:
   ```bash
   repobar auth status
   ```

## Linux

### Prerequisites

- Ubuntu 20.04+ or equivalent
- Swift 6.0+ ([Download](https://swift.org/download/))

### Option 1: Download Release Binary

1. Go to the [Releases](../../releases) page
2. Download `repobar-linux-x64.tar.gz`
3. Verify the checksum:
   ```bash
   sha256sum repobar-linux-x64.tar.gz
   ```
4. Extract and install:
   ```bash
   tar -xzf repobar-linux-x64.tar.gz
   sudo mv repobar /usr/local/bin/
   ```

### Option 2: Build from Source

```bash
# Clone the repository
git clone https://github.com/user/RepoBar.git
cd RepoBar

# Build release binary
swift build -c release --product repobar

# Install
sudo cp .build/release/repobar /usr/local/bin/
```

### Configuration

Same as macOS.

## Troubleshooting

### "repobar: command not found"

Make sure the installation directory is in your PATH.

**Windows:**
```powershell
$env:Path -split ";"  # Check if repobar directory is listed
```

**macOS/Linux:**
```bash
echo $PATH  # Check if /usr/local/bin is listed
which repobar  # Show where repobar is installed
```

### "Not authenticated" error

1. Check if token is set:
   ```
   repobar auth status
   ```

2. Verify token has correct scopes:
   - Go to GitHub Settings > Developer Settings > Personal Access Tokens
   - Check that the token has `repo` and `read:user` scopes

3. Test token directly:
   ```bash
   curl -H "Authorization: token YOUR_TOKEN" https://api.github.com/user
   ```

### Rate limiting

GitHub API has a rate limit of 5,000 requests per hour for authenticated users.

Check your rate limit status:
```
repobar rate-limit
```

### Windows: "swift: command not found"

1. Ensure Swift is installed from [swift.org](https://swift.org/download/)
2. Open a new "Developer PowerShell for VS 2022" terminal
3. Verify with: `swift --version`

### Build errors on Windows

1. Open "Developer PowerShell for VS 2022" (not regular PowerShell)
2. Ensure Visual Studio 2022 is installed with C++ workload
3. Run: `swift build -v` for verbose output
