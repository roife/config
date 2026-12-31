#!/usr/bin/env bash
set +xva
set -euo pipefail

config_dir="$HOME/.config"
keygrip=295FEF9E1BEA886C9AAE2C92D49F4A90C4D60477
key_file="$HOME/secret-keys.asc"

die() { printf '%s\n' "$*" >&2; exit 1; }
user_uid="$(id -u)"
username="$(id -un)"
graphical=true
while (( $# )); do
    case "$1" in
        --no-gui) graphical=false; shift ;;
        *) die 'Usage: init.sh [--no-gui]' ;;
    esac
done
if [[ "$user_uid" == 0 && "${SUDO_UID:-0}" != 0 ]]; then
    die 'Run init.sh without sudo. Use a root login session to configure root.'
fi

platform="$(uname -s)"
case "$platform" in
    Darwin) system=aarch64-darwin ;;
    Linux) system=x86_64-linux ;;
    *) die 'Unsupported platform.' ;;
esac
if [[ "$graphical" == false ]]; then
    [[ "$platform" == Linux ]] || die '--no-gui is only supported on Linux.'
    system+=-headless
fi
target="homeConfigurations.\"$username@$system\".activationPackage"

# Ask for the administrator password once and keep the sudo timestamp fresh
# until this script exits (the Nix installer, Homebrew setup, casks and the
# login shell change all need it).
if [[ "$user_uid" == 0 ]]; then
    sudo() { "$@"; }
else
    sudo -v
    while sleep 60; do sudo -n -v || exit; done 2>/dev/null &
    sudo_keepalive=$!
    trap 'kill "$sudo_keepalive" 2>/dev/null' EXIT
fi

# Nix
if [[ "$user_uid" == 0 ]]; then
    sudo mkdir -p /nix /etc/nix
    printf '%s\n' 'build-users-group =' | sudo tee /etc/nix/nix.conf >/dev/null
    export USER=root
fi
daemon_profile=/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
user_profile="$HOME/.nix-profile/etc/profile.d/nix.sh"
if ! command -v nix >/dev/null; then
    if [[ ! -f "$daemon_profile" && ! -f "$user_profile" ]]; then
        installer="$(curl -fsSL https://nixos.org/nix/install)"
        sh -c "$installer"
    fi
fi
if [[ -f "$daemon_profile" ]]; then
    . "$daemon_profile"
elif [[ -f "$user_profile" ]]; then
    . "$user_profile"
fi

## Trust this user so the daemon accepts the binary caches in nix/nix.conf.
if [[ -f "$daemon_profile" && " $(nix config show trusted-users) " != *" $username "* ]]; then
    printf '\nextra-trusted-users = %s\n' "$username" | sudo tee -a /etc/nix/nix.conf >/dev/null
    case "$platform" in
        Darwin) sudo launchctl kickstart -k system/org.nixos.nix-daemon ;;
        Linux) sudo systemctl restart nix-daemon ;;
    esac
fi

# Activate
activation="$(
    export HOME_MANAGER_USERNAME="$username"
    if [[ -n "${GITHUB_TOKEN-}" ]]; then
        export NIX_CONFIG="${NIX_CONFIG-}"$'\n'"extra-access-tokens = github.com=$GITHUB_TOKEN"
    fi
    nix build --impure --no-update-lock-file --no-link --print-out-paths "git+file://${config_dir}#$target"
)"

# Switch before replacing a profile that already provides zsh. Fresh installs
# need activation first to put the executable in the profile.
login_shell="$HOME/.nix-profile/bin/zsh"
set_login_shell() {
    if ! grep -Fqx "$login_shell" /etc/shells; then
        printf '%s\n' "$login_shell" | sudo tee -a /etc/shells >/dev/null
    fi
    if [[ "$platform" == Darwin ]]; then
        [[ "$(dscl . -read "/Users/$username" UserShell)" == "UserShell: $login_shell" ]] && return 0
        sudo chsh -s "$login_shell" "$username"
    else
        sudo usermod --shell "$login_shell" "$username"
    fi
}
if [[ -x "$login_shell" ]]; then
    set_login_shell
    "$activation/activate"
else
    "$activation/activate"
    set_login_shell
fi
export PATH="$HOME/.nix-profile/bin:$PATH"

# GPG / SSH
## Import key
install -d -m 700 "$HOME/.gnupg" "$HOME/.ssh"
export GPG_TTY
if [[ -t 0 ]]; then
    GPG_TTY="$(tty)"
fi
if [[ -f "$key_file" ]]; then
    gpg --import "$key_file"
fi
## Add to SSH
if ! gpg-connect-agent "KEYATTR $keygrip Use-for-ssh:" /bye | grep -Fxq 'D true'; then
    reply="$(gpg-connect-agent "KEYATTR $keygrip Use-for-ssh: true" /bye)"
    if [[ "$reply" == *"ERR "* ]]; then
        die "$reply"
    fi
fi
gpgconf --reload gpg-agent
export SSH_AUTH_SOCK
SSH_AUTH_SOCK="$(gpgconf --list-dirs agent-ssh-socket)"
unset SSH_AGENT_PID
if [[ -t 0 ]]; then
    gpg-connect-agent updatestartuptty /bye >/dev/null
fi
## Export public key
ssh_reply="$(gpg-connect-agent "READKEY --format=ssh $keygrip" /bye)"
read -r tag key_type key_data _ <<< "$ssh_reply"
if [[ "$tag" != D || "$key_type" != ssh-* || -z "$key_data" ]]; then
    die 'SSH public key unavailable.'
fi
ssh_key="$key_type $key_data"
if ! ssh-add -L | cut -d ' ' -f1,2 | grep -Fxq "$ssh_key"; then
    die 'SSH key unavailable.'
fi
printf '%s\n' "$ssh_key" >"$HOME/.ssh/gpg-auth.pub"
chmod 644 "$HOME/.ssh/gpg-auth.pub"
rm -f -- "$key_file"

# Emacs configuration
if [[ ! -e "$config_dir/emacs/.git" ]]; then
    checkout="$(mktemp -d)"
    git clone https://github.com/roife/.emacs.d.git "$checkout"
    mkdir -p "$config_dir/emacs"
    cp -a "$checkout/." "$config_dir/emacs/"
    rm -rf -- "$checkout"
fi
git -C "$config_dir/emacs" remote set-url origin git@github.com:roife/.emacs.d.git

# Restart
if [[ "$platform" == Darwin ]]; then
    launchctl setenv SSH_AUTH_SOCK "$SSH_AUTH_SOCK"
    launchctl setenv PATH "$PATH"
    launchctl kickstart -k "gui/$user_uid/org.nix-community.home.emacs"
else
    systemctl --user import-environment SSH_AUTH_SOCK PATH
    systemctl --user --no-block restart emacs.service
fi

printf '%s\n' 'Done. Log out and back in.'
