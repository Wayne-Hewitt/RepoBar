# RepoBar Installation Guide

## Windows

### Prerequisites

- Windows 10 or later
- Git for Windows (recommended)

### Option 1: Download Release Binary

1. Go to [Releases](https://github.com/yourusername/repobar/releases)
2. Download `repobar-windows-x64-VERSION.zip`
3. Extract to a directory (e.g., `C:\Tools\repobar`)
4. Add the directory to your PATH:
   - Open System Properties > Environment Variables
   - Edit the `Path` variable and add the installation directory
5. Open a new terminal and verify: `repobar --version`

### Option 2: Build from Source

**Requirements:**
- Swift 6.0+ for Windows ([Download](https://swift.org/download/))
- Visual Studio 2022 with "Desktop development with C++" workload
- Git for Windows

**Build steps:**

```powershell
# Clone the repository
git clone https://github.com/yourusername/repobar.git
cd repobar

# Build release binary
swift build -c release

# Binary is at .build\release\repobar.exe
```

### Configuration

1. Create a GitHub Personal Access Token:
   - Go to [GitHub Settings > Developer Settings > Personal Access Tokens](https://github.com/settings/tokens)
   - Click "Generate new token (classic)"
   - Select scopes: `repo`, `read:user`, `read:org`
   - Copy the token

2. Set the token:

   **Option A: Environment variable** (recommended for scripts)
   ```powershell
   # PowerShell
   $env:GITHUB_TOKEN = "your_token_here"

   # To make permanent, add to your PowerShell profile:
   # notepad $PROFILE
   # Add: $env:GITHUB_TOKEN = "your_token_here"
   ```

   **Option B: Secure storage** (recommended for interactive use)
   ```powershell
   repobar auth login
   # Enter your token when prompted
   ```

3. Verify authentication:
   ```powershell
   repobar auth status
   ```

## macOS

### Prerequisites

- macOS 12 or later
- Xcode Command Line Tools

### Option 1: Download Release Binary

1. Go to [Releases](https://github.com/yourusername/repobar/releases)
2. Download `repobar-macos-universal.tar.gz`
3. Extract and install:
   ```bash
   tar -xzf repobar-macos-universal.tar.gz
   sudo mv repobar /usr/local/bin/
   ```
4. Verify: `repobar --version`

### Option 2: Build from Source

```bash
# Clone the repository
git clone https://github.com/yourusername/repobar.git
cd repobar

# Build release binary
swift build -c release

# Install
cp .build/release/repobar /usr/local/bin/
```

### Configuration

Same as Windows, but use:
```bash
# Bash/Zsh
export GITHUB_TOKEN="your_token_here"

# Add to ~/.zshrc or ~/.bashrc for persistence
```

## Linux

### Prerequisites

- Ubuntu 20.04+ or equivalent
- Swift 6.0+ ([Download](https://swift.org/download/))

### Option 1: Download Release Binary

1. Go to [Releases](https://github.com/yourusername/repobar/releases)
2. Download `repobar-linux-x64.tar.gz`
3. Extract and install:
   ```bash
   tar -xzf repobar-linux-x64.tar.gz
   sudo mv repobar /usr/local/bin/
   ```

### Option 2: Build from Source

```bash
# Clone the repository
git clone https://github.com/yourusername/repobar.git
cd repobar

# Build release binary
swift build -c release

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

**Unix:**
```bash
echo $PATH  # Check if /usr/local/bin is listed
which repobar  # Show where repobar is installed
```

### "Not authenticated" error

1. Check if token is set:
   ```bash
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
```bash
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
