# List all the just commands
default:
    @just --list

###################################
# Read-only store lookups
###################################

# Resolve the current result symlink to the most recent local build's store path
store-result:
    realpath result

# Print the pinned revision of a flake input. Usage: `just store-rev nixpkgs`
store-rev input:
    jq -er --arg i "{{ input }}" '.nodes[.nodes.root.inputs[$i]].locked.rev' flake.lock

# Print the store path of this flake's pinned nixpkgs source, or of another input
# Use this as the root for rg/read lookups instead of scanning /nix/store.
nixpkgs-src input="nixpkgs":
    nix eval --raw --impure --expr '(builtins.getFlake (toString ./.)).inputs.{{ input }}.outPath'

# Print the store path of a package's source as a host sees it (overlays and pins applied)
# Fetches the source into the store if missing, builds nothing. Usage: `just pkg-src hyprland [host]`
pkg-src attr host=`hostname`:
    nix build --no-link --print-out-paths {{ if default_subst == "" { "" } else { "--option substituters https://cache.nixos.org" } }} '.#nixosConfigurations.{{ host }}.pkgs.{{ attr }}.src'

###################################
# Various `nixos-rebuild` commands
###################################

# Build flake
build flake="": (_nixos-rebuild "build" flake)

# Switch flake
switch flake="": (_nixos-rebuild "switch" flake)

# Boot flake
boot flake="": (_nixos-rebuild "boot" flake)

# Test flake
test flake="": (_nixos-rebuild "test" flake)

# Deploy flake to remote host
deploy mode flake host=(flake + ".lan"): (_nixos-rebuild mode flake host)

###################################
# Various install commands
###################################

# Build install ISO
iso type="install":
    nix build .#nixosConfigurations.{{ type }}-iso.config.system.build.isoImage

# Build Raspberry Pi SD image
build-sd-image flake:
    nix build .#nixosConfigurations.{{ flake }}.config.system.build.sdImage

# Install flake to remote host
install flake host *ARGS:
    nixos-anywhere --flake .#{{ flake }} {{ host }} --no-use-machine-substituters --no-substitute-on-destination {{ ARGS }}

###################################
# Varuious utility commands
###################################

fetch-pikvm-kernel host="pikvm":
    ./scripts/fetch-pikvm-kernel.sh {{ host }}

###################################
# Various flake commands
###################################

# Lock nixpkgs-prev to locked rev of the nixpkgs input
bump-prev:
    rev=`jq -r '.nodes[.nodes.root.inputs.nixpkgs].locked.rev' flake.lock`; sed -i "s/\(^[ \t]*nixpkgs-prev.url .*\/nixpkgs\/\).*/\1$rev\";/" flake.nix

# Update all the flake inputs
up:
    nix flake update

# Update specific input. Usage: `just upp nixpkgs`
upp input:
    nix flake update {{ input }}

# Use the flake.lock last built by the nix-cache on hyllan (full cache hits)
up-cached:
    curl -fsS http://nix-cache.hyllan.lan/flake.lock -o flake.lock.cached && jq -e .nodes.root flake.lock.cached > /dev/null && mv flake.lock.cached flake.lock || { rm -f flake.lock.cached; exit 1; }
    # Re-lock only inputs that differ from flake.nix (e.g. nixpkgs-prev after bump-prev)
    nix flake lock

# Update all Nixpkgs inputs
up-nix:
    nix flake update nixpkgs nixpkgs-stable

# Format the nix files in this repo
fmt:
    nix fmt

# Lint the nix files. `just lint fix` applies the automatic fixes and formats
lint mode="":
    #!/usr/bin/env bash
    set -u
    run() { nix run --inputs-from . "nixpkgs#$1" -- "${@:2}"; }
    check() {
        local status=0
        run statix check . || status=1
        # nixd in nvim does not report unused plain lambda arguments
        run deadnix --no-lambda-arg --fail . || status=1
        return $status
    }
    case "{{ mode }}" in
        "") check ;;
        fix) run deadnix --no-lambda-arg --edit . && run statix fix . && nix fmt && check ;;
        *) echo "usage: just lint [fix]" >&2; exit 2 ;;
    esac

# List all generations of the system profile
history:
    nix profile history --profile /nix/var/nix/profiles/system

# Open a nix shell with the flake
repl:
    nix repl -f flake:nixpkgs

# Remove all generations older than 7 days
clean:
    # Wipe out NixOS's history
    sudo nix profile wipe-history --profile /nix/var/nix/profiles/system  --older-than 7d

# Garbage collect all unused nix store entries
gc:
    # garbage collect all unused nix store entries(system-wide)
    sudo nix-collect-garbage --delete-older-than 7d
    # garbage collect all unused nix store entries(for the user - home-manager)
    # https://github.com/NixOS/nix/issues/8508
    nix-collect-garbage --delete-older-than 7d

# Show all the auto gc roots in the nix store
gcroot:
    ls -al /nix/var/nix/gcroots/auto/

# Verify all the store entries
# Nix Store can contains corrupted entries if the nix store object has been modified unexpectedly.
# This command will verify all the store entries,
# and we need to fix the corrupted entries manually via `sudo nix store delete <store-path-1> <store-path-2> ...`
verify-store:
    nix store verify --all

# Repair Nix Store Objects
repair-store *paths:
    nix store repair {{ paths }}

###################################
# Internal recipes
###################################
default_subst := env('DEFAULT_SUBST', '')

# generic nixos-rebuild
_nixos-rebuild mode flake="" host="":
    nixos-rebuild {{ mode }} --flake .#{{ if flake == "" { `hostname` } else { flake } }} --sudo {{ if host == "" { "" } else { "--target-host " + host } }} {{ if default_subst == "" { "" } else { "--option substituters https://cache.nixos.org" } }}
