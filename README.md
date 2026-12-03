# 🪟 Windows Debloater

![Windows 11](https://img.shields.io/badge/Windows-11-0078D4?style=for-the-badge&logo=windows11&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE?style=for-the-badge&logo=powershell&logoColor=white)
![Personal Tool](https://img.shields.io/badge/status-personal_tool-7A3EBA?style=for-the-badge)
![Admin Required](https://img.shields.io/badge/admin-required-C62828?style=for-the-badge)

An interactive PowerShell utility for trimming Windows 11 bloat, disabling noisy system features, and applying a practical personal workstation setup.

This project is built primarily for personal use. It favours explicit, understandable actions over a fully reversible enterprise management framework.

## ✨ What It Does

The main script, `Windows 11 Debloater.ps1`, opens a console menu with sections for:

- 🧩 Built-in AppX apps
- 🛠️ Windows capabilities
- 📦 Windows optional features
- ☁️ OneDrive
- 🎛️ Customisation actions for telemetry, PowerShell, WSL, SSH Server, USB wake devices, Terminal settings, and personalisation

## ✅ Requirements

- Windows 11
- PowerShell 5.1 or newer
- Administrator rights
- Internet access for install/restore paths that use tools such as `winget`, `wsl`, or Windows Optional Capabilities

The main script attempts to self-elevate if it is not already running as Administrator.

## 🚀 Running The Main Script

From an elevated PowerShell window:

```powershell
Set-Location "C:\Path\To\windows-debloater"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Windows 11 Debloater.ps1"
```

The script is menu-driven. Use the listed keys to choose sections and actions.

## 🧭 Main Menu Areas

### 🧩 Built-In Apps

Lists, removes, and attempts to restore selected AppX packages.

There are two removal modes:

- `Remove Built-In Apps` removes installed packages for the current context.
- `Remove Built-In Apps (Provisioned)` also removes selected packages from the Windows image so they are not automatically installed for new user profiles.

Provisioned package removal is intentionally a stronger action. If an app has been removed from provisioning, restoring it may require manual retrieval from the Microsoft Store, `winget`, or original package sources. The script does not maintain a package archive.

Windows Terminal is treated as preferred and is kept by default.

### 🛠️ Windows Capabilities

Lists, removes, and restores selected Windows capabilities, such as Internet Explorer components, Steps Recorder, handwriting, OCR, speech, text-to-speech, and Windows Media Player capability packages.

### 📦 Optional Features

Lists, disables, and enables selected Windows optional features, such as media playback, printing features, SMB Direct, Recall, Work Folders, and .NET/WCF components.

### ☁️ OneDrive

Removes or reinstalls OneDrive.

The removal flow protects the current OneDrive user folder from accidental deletion, uninstalls OneDrive, disables related services and policies, removes Explorer/sidebar integration, removes default-user setup hooks, removes scheduled tasks, and restarts Explorer.

The restore flow uses `winget` when available and reapplies the expected OneDrive service and Explorer integration settings. It is intended to set OneDrive up again, not to be a byte-for-byte reversal of every removal step.

## 🎛️ Customisation

Contains telemetry, PowerShell, WSL, SSH Server, USB wake-device, Terminal, and personalisation actions.

### 📡 Telemetry

Imports `RegFiles/Telemetry_Disable.reg` to disable telemetry and related privacy settings.

### 💙 PowerShell

The PowerShell submenu can:

- Install PowerShell 7 using `winget`
- Uninstall PowerShell 7 using `winget`
- Hide Windows PowerShell 5.1 from common UI surfaces
- Restore Windows PowerShell 5.1 UI entries

The PowerShell 7 install action requests the MSI package so it has a stable machine-wide path at `C:\Program Files\PowerShell\7\pwsh.exe`, and also sets its Windows Terminal profile to run elevated where Terminal settings are available.

Installing or uninstalling PowerShell 7 does not silently change the Windows OpenSSH shell. SSH shell selection is managed separately from the SSH Server submenu.

Windows PowerShell 5.1 itself is not uninstalled. It is a built-in Windows component and is left available for compatibility.

The hide action removes Start Menu shortcuts, takes ownership of the three protected built-in Windows PowerShell context-menu keys under `HKEY_CLASSES_ROOT`, grants Administrators Full Control, hides those entries, and hides the Windows PowerShell profile in Windows Terminal where possible.

The restore action recreates the basic Windows PowerShell Start Menu shortcuts, removes the context-menu hide marker, attempts to restore TrustedInstaller ownership on those protected context-menu keys, and unhides the Windows Terminal profile where possible.

### 🐧 WSL

The WSL submenu can:

- Install WSL with Debian using `wsl --install --distribution Debian --no-launch`
- Uninstall WSL using `wsl --uninstall`
- Install or uninstall a hidden startup keepalive scheduled task
- Hide or restore WSL/Linux shell context-menu entries such as `Open Linux shell here`

The install option is idempotent. If the `Debian` distribution already exists, it treats that as success and still reapplies the supporting setup.

WSL install ensures `%UserProfile%\.wslconfig` contains the following settings.

```ini
[wsl2]
networkingMode=mirrored
vmIdleTimeout=86400000

[experimental]
hostAddressLoopback=true
```

Install WSL preserves unrelated settings. With mirrored networking, Windows can reach a WSL service through its own LAN IPv4 address or a hostname that resolves to that address. If setup changes the file while WSL is running, save your work in all distributions, manually run `wsl --shutdown`, then reopen your distribution. [Microsoft WSL configuration reference](https://learn.microsoft.com/en-us/windows/wsl/wsl-config#experimental-settings)

The keepalive task runs as the current Windows user at startup, with a short startup delay so WSL has time to become available:

```text
wsl.exe -d Debian --exec /bin/bash -lc "exec sleep infinity"
```

It is hidden, has no execution time limit, and is intended to keep Debian running in the background for services such as SSH or Docker.

A second trigger repeats every five minutes indefinitely, so the task can recover after a WSL update or another exit even when its three one-minute failure retries have been exhausted. If the task is already running, the trigger is ignored: it does not restart Debian or create another keepalive process. Recovery does not require a Windows login, but cannot resolve an update that requires a reboot or a hung keepalive process.

To update an existing installation, run **Customisation > WSL > Install WSL Keepalive Task** again under the Windows user who owns Debian. This replaces the existing task definition and starts it if necessary. To intentionally leave Debian stopped for maintenance, disable the task in Task Scheduler first; re-enable and start it afterwards.

When the task is installed for an existing Debian distribution, the script starts it immediately and verifies that it enters the `Running` state. A newly installed distribution may need its first-launch setup before the task can be validated.

During install, the script also prompts for managed WSL firewall rules. All are selected by default:

| Rule | Port |
| --- | ---: |
| `WSL SSH` | TCP `22` |
| `WSL HTTP` | TCP `80` |
| `WSL HTTPS` | TCP `443` |

Rerunning install treats the selected boxes as the desired WSL firewall rule set. Unticking a managed rule removes it. Selecting none is allowed.

The WSL uninstall option removes the keepalive task and managed WSL firewall rules, but does not call `wsl --unregister`, so it does not intentionally delete Linux distribution files.

### 🔐 SSH Server

The SSH Server submenu manages the Windows host OpenSSH Server, separate from WSL SSH.

It can:

- Install and configure OpenSSH Server
- Open `%ProgramData%\ssh\administrators_authorized_keys` in Notepad
- Select Windows PowerShell 5.1 or PowerShell 7 as the SSH shell
- Restart `sshd`
- Remove OpenSSH Server

Install prompts for:

- SSH port, defaulting to `22`
- PowerShell shell version, `5` or `7`, when a stable machine-wide PowerShell 7 installation is available

The install flow:

- Adds the `OpenSSH.Server~~~~0.0.1.0` capability if needed
- Starts and stops `sshd` once so Windows generates the base config
- Updates `sshd_config` with the selected port
- Ensures `PasswordAuthentication no`
- Ensures `PermitEmptyPasswords no`
- Ensures `PubkeyAuthentication yes`
- Ensures the administrators authorized-keys file exists without wiping existing keys
- Applies the expected ACL to `administrators_authorized_keys`
- Sets `HKLM:\SOFTWARE\OpenSSH\DefaultShell`
- Creates or updates the stable firewall rule `Windows-SSH-Server`
- Removes default Windows OpenSSH firewall rules such as `OpenSSH SSH Server (sshd)`

Windows PowerShell 5.1 is the safe default for SSH. The PowerShell 7 SSH option only uses `C:\Program Files\PowerShell\7\pwsh.exe`; versioned Microsoft Store/AppX paths are rejected because they become invalid after PowerShell updates. If a configured shell path disappears, the SSH restart action repairs the setting by falling back to Windows PowerShell 5.1.

Installing PowerShell 7 later does not automatically switch SSH to it. Use `Use PowerShell 7 (stable install)` from the SSH Server submenu when that stable path is available.

If PowerShell 7 is already installed as an MSIX package, the installer leaves it in place and reports that it cannot be used as the stable SSH shell. Windows PowerShell 5.1 remains the SSH default until a machine-wide MSI installation is available.

Remove cleans up the managed firewall rule, removes the OpenSSH default-shell registry value, and removes the OpenSSH Server capability. Existing SSH config and authorized-keys files are left in place.

### 🔌 USB Wake Devices

The USB wake-device submenu can:

- List devices currently allowed to wake the computer
- Disable wake for those devices

### 🖥️ Terminal Settings

The Terminal settings action updates Windows Terminal settings where available:

- Hides the Command Prompt profile
- Sets `warning.confirmCloseAllTabs` to `false`

### 🎨 Personalisation

The registry actions import presets from `RegFiles`:

- `Apply.reg` applies preferred personalisation, privacy, Explorer, Windows Update, Copilot, Edge, Start menu, taskbar, and context-menu settings.
- `Revert.reg` applies inverse/default-style values where practical.

`Apply.reg` also disables Game DVR capture flags to stop `ms-gamingoverlay` prompts after Xbox Game Bar has been removed, and disables the CDP drag tray.

It sets `DevicePasswordLessBuildVersion` to `0` so the user name and password checkbox is available in `netplwiz.exe`. Automatic login and the sleep sign-in preference are configured manually using the steps below.

`Revert.reg` is not a backup of the machine's previous state. It is a best-effort inverse preset.

## 🔓 Disabling Sign-In Prompts

For this setup, use a **local administrator account with a password set** and **no Windows Hello sign-in methods enabled**, including PIN, facial recognition, or fingerprint recognition. Keep the account password set after completing these steps; Windows will use it for automatic login.

### Stop Sign-In Prompts After Sleep

1. Open **Settings > Accounts > Sign-in options**. Set an account password if needed and remove any configured Windows Hello sign-in methods.
2. Under **Additional settings**, find **If you've been away, when should Windows require you to sign in again?**
3. Change the dropdown from **When PC wakes up from sleep** to **Never**.
4. Windows will ask you to confirm your account password. Enter it to confirm the change.

### Sign In Automatically At Startup

1. Run **Customisation > Apply Personalisation** to make the user name and password checkbox available.
2. Run `netplwiz.exe` from the Start menu to open **User Accounts**.
3. Select the user you want Windows to log in automatically at startup.
4. Untick **Users must enter a user name and password to use this computer**, then click **Apply**.
5. In the automatic sign-in prompt, confirm the selected username, enter the account password in both password fields, and click **OK**. Click **OK** to close User Accounts.
6. Restart Windows to test startup auto-login, then test a sleep/resume cycle separately.

**Checkbox missing?** Close `netplwiz.exe`, then either run **Customisation > Apply Personalisation** or run this command in **Terminal as administrator**:

```powershell
reg ADD "HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion\PasswordLess\Device" /v DevicePasswordLessBuildVersion /t REG_DWORD /d 0 /f
```

Reopen `netplwiz.exe` and continue with user selection and unticking the checkbox. If the checkbox is still missing, restart Windows and try again.

**Undoing this setup:** Re-enable the checkbox in `netplwiz.exe` to require sign-in at startup, and change the Settings dropdown back to **When PC wakes up from sleep** to require sign-in after sleep. Do this before running **Revert Personalisation**, which resets `DevicePasswordLessBuildVersion` to `2` but does not undo the automatic login configured in `netplwiz.exe`.

## ⚠️ Safety Notes

- Review selections before confirming destructive actions.
- Provisioned package removal can require manual app retrieval later.
- Registry presets change both user and machine policy locations.
- Some changes require a reboot.
- SSH and firewall actions affect remote access paths. Keep an active local admin session while changing them.
- The script intentionally has a `$g_NerfScript` switch in the main script for dry-run style development.

## 🧪 Development Checks

PowerShell parser check:

```powershell
$tokens = $null
$errors = $null
[System.Management.Automation.Language.Parser]::ParseFile(
    ".\Windows 11 Debloater.ps1",
    [ref]$tokens,
    [ref]$errors
) | Out-Null
$errors
```

Git whitespace check:

```powershell
git diff --check
```

## 🗂️ Repository Layout

```text
.
|-- Windows 11 Debloater.ps1
|-- README.md
|-- agent.md
`-- RegFiles
    |-- Apply.reg
    |-- Revert.reg
    `-- Telemetry_Disable.reg
```
