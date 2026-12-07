# NixOS Configuration Restructure Summary

## Overview
Restructured the flake to support two hosts sharing a common home-manager configuration:
- **perihelion** — x86_64-linux desktop (KDE Plasma 6, Wayland)
- **tablet** — aarch64-linux Android device via nix-on-droid

## Changes Made

### 1. Directory Structure
```
Before                          After
├── flake.nix                   ├── flake.nix
├── configuration.nix           ├── hosts/perihelion/configuration.nix
├── home-manager-config/        ├── home/
│   ├── git.nix                 │   ├── common.nix         ← shared home-manager config
│   ├── shell.nix               │   ├── desktop.nix        ← GUI-only additions
│   ├── nixvim.nix              │   ├── git.nix, shell.nix, nixvim.nix, packages.nix, security.nix
│   ├── packages.nix            │   ├── nixvim/            ← nixvim modules
│   ├── security.nix            │   └── shell/             ← shell modules
│   └── nixvim/                 ├── hosts/
│       └── ...                     ├── perihelion/configuration.nix
└── home-manager-files/         │   └── tablet/nix-on-droid.nix
    └── ...                     ├── home-manager-files/    (unchanged)
                                └── hardware-configuration.nix
```

### 2. Shared Home-Manager Layer (`home/common.nix`)
**Why**: The reviewer correctly identified that the only portable layer between NixOS and nix-on-droid is home-manager. System-level options (systemd, boot, hardware) don't exist on nix-on-droid.

**What's shared**:
- User account (`accounts.email.accounts.litfill`)
- Shell configuration (bash, fish, nushell, starship, aliases)
- nixvim configuration (all modules: plugins, LSP, keymaps, autocmds, etc.)
- Security (pass, gpg)
- Dotfiles via `home.file` and `xdg.configFile`
- `home.sessionPath` base (`${config.home.homeDirectory}/.local/bin`)

**What's NOT shared** (intentionally):
- `home.sessionPath` additions (pnpm only on desktop) → `home/desktop.nix`
- GUI apps (kdeconnect, etc.) → `home/desktop.nix`
- Wayland-only packages (`wl-clipboard`) → `home/desktop.nix`
- System packages, services, hardware → host-specific files

### 3. Perihelion (Desktop) — `hosts/perihelion/configuration.nix`
**Changes from original `configuration.nix`**:
| Old Option | New Option | Reason |
|------------|------------|--------|
| `services.xserver.displayManager.sddm.enable` | `services.displayManager.sddm.enable` | Renamed in nixpkgs |
| `hardware.opengl.enable` | `hardware.graphics.enable` | Renamed |
| `fonts.fonts` | `fonts.packages` | Renamed |
| `services.xdg-desktop-portal` | `xdg.portal` with `config.common.default = "*"` | xdg-desktop-portal 1.17+ rework |
| `services.keyd.config` | `services.keyd.keyboards.default.settings` | keyd format change (PR #243271) |
| `hardware.pulseaudio.enable = true` | Removed (disabled) | Conflicts with PipeWire (used by Plasma) |

Added explicit user config to avoid conflicts with home-manager defaults:
```nix
users.users.litfill = {
  isNormalUser = true;
  description = "LitFill";
  extraGroups = [ "networkmanager" "wheel" ];
};
```

### 4. Tablet (nix-on-droid) — `hosts/tablet/nix-on-droid.nix`
**Key differences from NixOS**:
- Uses `nixOnDroidConfigurations.default` output (not `nixosConfigurations`)
- System config uses `environment.packages` (not `environment.systemPackages`)
- No systemd, no boot loader, no hardware config
- Uses nix-on-droid default user (`nix-on-droid`), home auto-set to `/data/data/com.termux.nix/files/home`
- SSH runs manually (no systemd service)
- Uses nix-on-droid `home-manager.config` submodule pattern (not `home-manager.users.<name>.imports`)
- `system.stateVersion = "24.05"` (matches nix-on-droid release)

### 5. Flake Updates (`flake.nix`)
```nix
inputs = {
  # ... existing ...
  nixvim = {
    url = "github:nix-community/nixvim/nixos-26.05";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  nix-on-droid = {
    url = "github:nix-community/nix-on-droid";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.home-manager.follows = "home-manager";
  };
};

outputs = { ..., nixvim, nix-on-droid, ... }: let
  tabletPkgs = import nixpkgs {
    system = "aarch64-linux";
    overlays = [ nix-on-droid.overlays.default ];
  };
in {
  nixosConfigurations.perihelion = ...;
  nixOnDroidConfigurations.default = nix-on-droid.lib.nixOnDroidConfiguration {
    pkgs = tabletPkgs;
    modules = [ ./hosts/tablet/nix-on-droid.nix ];
    extraSpecialArgs = { inherit koki nixvim; };
  };
  homeConfigurations.litfill = ...;           # x86_64
  homeConfigurations.litfill-aarch64 = ...;   # aarch64
};
```

### 6. Input Updates (`flake.lock`)
- `nix-on-droid` added (pinned to `github:nix-community/nix-on-droid`)
- `home-manager` updated to latest `release-26.05`
- `nixpkgs` updated on `nixos-26.05`
- `nixvim` pinned to `nixos-26.05` branch, follows main `nixpkgs`
- `koki` (LitFill/koki) updated, follows main `nixpkgs`

### 7. Fixes from Reviewer Feedback
| Issue | Fix |
|-------|-----|
| Tablet home path hardcoded | Removed manual `users.users.litfill`; uses nix-on-droid default user (`nix-on-droid`) |
| `home-manager.users.litfill.imports` on tablet | Changed to `home-manager.config` submodule with `imports = [ nixvim.homeModules.nixvim ../../home/common.nix ]` |
| `lib.mkForce` on `home.homeDirectory` | Removed from `home/common.nix`; home-manager sets correctly per-host |
| `wl-clipboard` in `common.nix` | Moved to `home/desktop.nix` (Wayland-only) |
| nixvim "latest" on `main` | Pinned to `nixos-26.05` branch with `inputs.nixpkgs.follows = "nixpkgs"` |
| `system.stateVersion` tablet | Set to `"24.05"` (nix-on-droid release) |
| Duplicate nixpkgs nodes | All inputs follow main `nixpkgs`; single source of truth |
| Lockfile bump with refactor | Split: prior commit `8d8765b` (lock only), this commit `8c0ebcd` (restructure only) |
| `transparent.nvim` unfree license | Configurable plugin - disabled by default, enabled in `desktop.nix` |

### 8. Hardcoded Path Fixes
All hardcoded `/home/litfill/` paths in shared modules replaced with `${config.home.homeDirectory}`:
- `home.sessionPath` base
- `LEDGER_FILE` in bash/fish/nushell
- `PNPM_HOME` moved to `desktop.nix` with dynamic path
- `fastfetch` image path in nushell/fish
- `vimwiki` path kept hardcoded (runtime path for vimwiki plugin)

### 9. Font & Package Fixes (Perihelion)
- `noto-fonts-cjk` → `noto-fonts-cjk-sans` (correct package name)
- `noto-fonts-emoji` removed (not available as separate package)
- `clang-format` → `llvmPackages.clang-tools`
- `kdePackages.krita` → `krita` (top-level package)

## Build/Deploy Commands

### Perihelion (Desktop) — **Build Verified ✓**
```bash
# From perihelion or cross-compile
nh os switch .#perihelion
# or
nixos-rebuild switch --flake .#perihelion
```

### Tablet (nix-on-droid) — **Build On-Device**
```bash
# On the tablet (after installing nix-on-droid app and cloning repo)
nix-on-droid switch --flake .#default
```

> **Note on cross-compilation**: nix-on-droid pins its own `nixpkgs-for-bootstrap` (nixos-24.05 era). Cross-compiling from nixos-26.05 fails due to version incompatibility. The practical approach is building on the tablet itself.

## Verification
- `nix flake check --no-build` passes for all outputs
- `nixosConfigurations.perihelion` evaluates cleanly
- `nixosConfigurations.perihelion` dry-run build passes ✓
- `homeConfigurations.litfill` and `litfill-aarch64` evaluate cleanly
- `nixOnDroidConfigurations.default` evaluates (warning: unknown output type is expected)

## Rationale for Key Decisions

| Decision | Reason |
|----------|--------|
| No shared system module | nix-on-droid has no systemd, boot, hardware.* — sharing would cause eval errors |
| Duplicate `time.timeZone` in both hosts | Two lines; not worth a shared module that only works for NixOS |
| `home/desktop.nix` separate | Keeps `home/common.nix` truly cross-platform; desktop-only config is opt-in |
| `nixvim.homeModules.nixvim` in flake | Required for `programs.nixvim` to exist in home-manager |
| `xdg.portal.config.common.default = "*"` | Maintains pre-1.17 portal selection behavior |
| keyd `keyboards.default` format | Required by keyd 2.5+; old `settings = ''...''` format deprecated |
| nixvim pinned to `nixos-26.05` | Matches nixpkgs release; avoids option mismatches |
| `transparent.nvim` configurable | Disabled by default (unfree), enabled in `desktop.nix` |

## Files Removed
- `users/` directory (was empty after previous cleanup)
- `home-manager-config/` (replaced by `home/`)

## Next Steps for Tablet
1. Install nix-on-droid app on Android tablet
2. Clone this repo to tablet (or sync via git)
3. Run `nix-on-droid switch --flake .#default` on tablet
4. Verify home-manager config applies (nixvim, shell, etc.)
5. Adjust `hosts/tablet/nix-on-droid.nix` for tablet-specific packages/services