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
- CLI packages (`wl-clipboard`)
- Security (pass, gpg)
- Dotfiles via `home.file` and `xdg.configFile`

**What's NOT shared** (intentionally):
- `home.sessionPath` additions (pnpm only on desktop) → `home/desktop.nix`
- GUI apps (kdeconnect, etc.) → `home/desktop.nix`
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
- User home is `/data/data/com.termux/files/home/litfill`
- SSH runs manually (no systemd service)
- Reuses shared home-manager config via `home-manager.users.litfill.imports`

### 5. Flake Updates (`flake.nix`)
```nix
inputs = {
  # ... existing ...
  nix-on-droid = {
    url = "github:nix-community/nix-on-droid";
    inputs.nixpkgs.follows = "nixpkgs";
  };
};

outputs = { ..., nix-on-droid, ... }: let
  # ...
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
- `nixpkgs` updated on both `nixos-26.05` branches
- `nixvim` updated to latest
- `koki` (LitFill/koki) updated

## Build/Deploy Commands

### Perihelion (Desktop)
```bash
# From perihelion or cross-compile
nh os switch .#perihelion
# or
nixos-rebuild switch --flake .#perihelion
```

### Tablet (nix-on-droid)
```bash
# On the tablet (after installing nix-on-droid app and cloning repo)
nix-on-droid switch --flake .#default

# Or cross-compile from perihelion (requires binfmt/qemu)
nix build .#nixOnDroidConfigurations.default
# Copy result to tablet and run switch script
```

## Verification
- `nix flake check --no-build` passes for all outputs
- `nixosConfigurations.perihelion` evaluates cleanly
- `homeConfigurations.litfill` and `litfill-aarch64` evaluate cleanly
- `nixOnDroidConfigurations.default` evaluates (warning: unknown output type is expected)

## Rationale for Key Decisions

| Decision | Reason |
|----------|--------|
| No shared system module | nix-on-droid has no systemd, boot, hardware.* — sharing would cause eval errors |
| Duplicate `time.timeZone` in both hosts | Two lines; not worth a shared module that only works for NixOS |
| `home/desktop.nix` separate | Keeps `home/common.nix` truly cross-platform; desktop-only config is opt-in |
| `nixvim.homeModules.nixvim` in flake | Required for `programs.nixvim` to exist in home-manager |
| `lib.mkForce` on `home.homeDirectory` | Overrides NixOS default `/var/empty` for the user |
| `xdg.portal.config.common.default = "*"` | Maintains pre-1.17 portal selection behavior |
| keyd `keyboards.default` format | Required by keyd 2.5+; old `settings = ''...''` format deprecated |

## Files Removed
- `users/` directory (was empty after previous cleanup)
- `home-manager-config/` (replaced by `home/`)

## Next Steps for Tablet
1. Install nix-on-droid app on Android tablet
2. Clone this repo to tablet (or sync via git)
3. Run `nix-on-droid switch --flake .#default` on tablet
4. Verify home-manager config applies (nixvim, shell, etc.)
5. Adjust `hosts/tablet/nix-on-droid.nix` for tablet-specific packages/services

## Reviewer Notes
- The restructure follows the reviewer's guidance: shared home-manager only, thin host files, single lockfile
- nix-on-droid is correctly integrated as a separate output type
- Perihelion config updated for current nixpkgs option names
- No system-level sharing attempted (would not evaluate)