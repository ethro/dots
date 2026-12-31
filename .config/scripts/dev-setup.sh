#!/bin/bash

LOCAL_BIN=$HOME/.local/bin
TMP_DIR="/tmp/setup/"

mkdir -p "$LOCAL_BIN"
mkdir -p "$TMP_DIR"

cd "$HOME" || return

dnf update -y
dnf install -y git python3.14 unzip xz go vim-common jq man rust cargo tmux

if ! [ -x "$(command -v nvim)" ]; then
    NVIM_VERSION=$(curl -s https://api.github.com/repos/neovim/neovim/releases/latest | jq -r '.tag_name')
    echo $NVIM_VERSION
    if [ ! -f "nvim-linux-x86_64.tar.gz" ]; then
        curl -Lo "nvim-linux-x86_64.tar.gz" "https://github.com/neovim/neovim/releases/download/${NVIM_VERSION}/nvim-linux-x86_64.tar.gz"
    fi
    if [ -f "nvim-linux-x86_64.tar.gz" ]; then
        tar -C /opt -xf "nvim-linux-x86_64.tar.gz"
        ln -sf /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim
    fi
fi

if ! [ -x "$(command -v rg)" ]; then
    RIPGREP_VERSION=$(curl -s https://api.github.com/repos/BurntSushi/ripgrep/releases/latest | jq -r '.tag_name')
    if [ ! -f "ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-gnu.tar.gz" ]; then
        curl -Lo "ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-gnu.tar.gz" "https://github.com/BurntSushi/ripgrep/releases/download/${RIPGREP_VERSION}/ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-gnu.tar.gz"
        curl -Lo "ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-gnu.tar.gz.sha256" "https://github.com/BurntSushi/ripgrep/releases/download/${RIPGREP_VERSION}/ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-gnu.tar.gz.sha256"
        sha256sum -c "ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-gnu.tar.gz.sha256"
    fi
    if [ -f "ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-gnu.tar.gz" ]; then
        tar xf "ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-gnu.tar.gz"
        cp "ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-gnu/rg" "$LOCAL_BIN"
        cp "ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-gnu/complete/rg.bash" "/etc/bash_completion.d/"
        cp "ripgrep-${RIPGREP_VERSION}-x86_64-unknown-linux-gnu/doc/rg.1" "/usr/local/share/man/man1/"
        chmod 0644 "/usr/local/share/man/man1/rg.1"
    fi
fi

if ! [ -x "$(command -v lazygit)" ]; then
    LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": "v\K[^"]*')
    if [ ! -f "lazygit.tar.gz" ]; then
        curl -Lo lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz"
    fi
    if [ -f "lazygit.tar.gz" ]; then
        tar xf lazygit.tar.gz lazygit
        install lazygit /usr/local/bin
    fi
fi

if ! [ -x "$(command -v fd)" ]; then
    FD_VERSION=$(curl -s https://api.github.com/repos/sharkdp/fd/releases/latest | jq -r '.tag_name')
    # https://github.com/sharkdp/fd/releases/download/v10.5.2/fd-v10.5.2-x86_64-unknown-linux-gnu.tar.gz
    if [ ! -f "fd-${FD_VERSION}-x86_64-unknown-linux-gnu.tar.gz" ]; then
        curl -Lo "fd-${FD_VERSION}-x86_64-unknown-linux-gnu.tar.gz" "https://github.com/sharkdp/fd/releases/download/${FD_VERSION}/fd-${FD_VERSION}-x86_64-unknown-linux-gnu.tar.gz"
    fi
    if [ -f "fd-${FD_VERSION}-x86_64-unknown-linux-gnu.tar.gz" ]; then
        tar xf "fd-${FD_VERSION}-x86_64-unknown-linux-gnu.tar.gz"
        cp "fd-${FD_VERSION}-x86_64-unknown-linux-gnu/fd" "$LOCAL_BIN"
        cp "fd-${FD_VERSION}-x86_64-unknown-linux-gnu/autocomplete/fd.bash" "/etc/bash_completion.d/"
        cp "fd-${FD_VERSION}-x86_64-unknown-linux-gnu/fd.1" "/usr/local/share/man/man1/"
        chmod 0644 "/usr/local/share/man/man1/fd.1"
    fi
fi

if ! [ -x "$(command -v yadm)" ]; then
    curl -fLo "$LOCAL_BIN/yadm" https://github.com/yadm-dev/yadm/raw/master/yadm && chmod a+x "$LOCAL_BIN/yadm"
fi

yadm clone https://github.com/ethro/dots.git
yadm switch feature/0.13

if ! [ -x "$(command -v tree-sitter)" ]; then
    rustc --version && cargo --version
    cargo install tree-sitter-cli git-delta bat
    cp "$HOME/.cargo/bin/tree-sitter" "$LOCAL_BIN/"
    cp "$HOME/.cargo/bin/delta" "$LOCAL_BIN/"
    cp "$HOME/.cargo/bin/bat" "$LOCAL_BIN/"
fi

mkdir -p "$HOME/.config/tmux/plugins"
git clone https://github.com/tmux-plugins/tpm ~/.config/tmux/plugins/tpm

$HOME/.config/tmux/plugins/tpm/scripts/install_plugins.sh

nvim

rm -rf "dev-setup.tar.gz"

cat <<'EOF' >setup.sh
#!/bin/bash
dnf update -y
dnf install -y git python3.14 unzip xz go vim-common jq man rust cargo tmux

tar -C /opt/ -xf nvim-linux-x86_64.tar.gz
ln -sf /opt/nvim-linux-x86_64/bin/nvim /usr/local/bin/nvim

yadm checkout .

EOF

chmod +x setup.sh

rm "$HOME/.config/nvim/nvim-pack-lock.json"
tar -czf dev-setup.tar.gz nvim-linux-x86_64.tar.gz .local/bin .local/share/yadm .local/share/nvim .local/state/nvim .cache/nvim .config/tmux setup.sh

cp dev-setup.tar.gz /tmp/

echo "Development env setup and collected. Avaialble at /tmp/dev-setup.tar.gz. Extract and run the setup.sh inside."
