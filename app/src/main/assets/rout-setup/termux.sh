#!/usr/bin/env bash
# Setup Termux: paket dasar, zsh + Oh My Zsh + plugin, tema Powerlevel10k,
# serta container Arch Linux via proot-distro.

set -Eeuo pipefail

ARCH_DISTRO="archlinux"
ARCH_IMAGE="lopsided/archlinux"
ARCH_USER=""
ARCH_CONTAINER_DIR="${PREFIX:-}/var/lib/proot-distro/containers/${ARCH_DISTRO}"
ARCH_ROOTFS_DIR="${ARCH_CONTAINER_DIR}/rootfs"

OMZ_REPO="https://github.com/ohmyzsh/ohmyzsh.git"
P10K_REPO="https://github.com/romkatv/powerlevel10k.git"
PLUGIN_SUGGESTIONS_REPO="https://github.com/zsh-users/zsh-autosuggestions"
PLUGIN_SYNTAX_REPO="https://github.com/zsh-users/zsh-syntax-highlighting.git"
PLUGIN_AUTOCOMPLETE_REPO="https://github.com/marlonrichert/zsh-autocomplete.git"
DEFAULT_PLUGINS="git zsh-autosuggestions zsh-syntax-highlighting zsh-autocomplete"

SCRIPT_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/$(basename "${BASH_SOURCE[0]}")"
SCRIPT_DIR="$(dirname "$SCRIPT_PATH")"

log() {
  printf '\n==> %s\n' "$*"
}

warn() {
  printf 'PERINGATAN: %s\n' "$*" >&2
}

die() {
  printf 'GAGAL: %s\n' "$*" >&2
  exit 1
}

usage() {
  cat <<'EOF'
Usage: termux.sh

Jalankan dari Termux. Script akan:
1. Install paket dasar, zsh, Oh My Zsh, Powerlevel10k, plugin, dan OpenCode.
2. Install proot-distro dan container Arch Linux.
3. Meminta password root, lalu username dan password user admin; membuat sudo untuk user tersebut.
4. Membuat wrapper arch dan symlink home sesuai username.
5. Memasang AGENTS.md global ke ~/.config/opencode/AGENTS.md.
6. Memasang OpenCode di dalam Arch container.
7. Memasang config Powerlevel10k tanpa wizard p10k configure.
8. Memasang font Termux dan Arch agar ikon Powerlevel10k tampil.
EOF
}

require_termux() {
  if [[ -z "${PREFIX:-}" || "$PREFIX" != *com.termux* || ! -d "$PREFIX" ]]; then
    die "Script harus dijalankan di Termux (PREFIX=${PREFIX:-kosong} tidak cocok)."
  fi
  command -v pkg >/dev/null 2>&1 || die "Perintah pkg tidak ditemukan."
}

clone_if_missing() {
  local repo="$1"
  local dest="$2"

  if [[ -d "$dest/.git" ]]; then
    return 0
  fi
  if [[ -e "$dest" ]]; then
    warn "$dest sudah ada tetapi bukan repo git; clone dilewati."
    return 0
  fi

  mkdir -p "$(dirname "$dest")"
  git clone --depth=1 "$repo" "$dest"
}

install_zsh_stack() {
  local home="${HOME}"
  local omz_dir="${home}/.oh-my-zsh"
  local custom_dir="${ZSH_CUSTOM:-${omz_dir}/custom}"
  local zshrc="${home}/.zshrc"
  local created=0

  if [[ ! -d "$omz_dir/.git" ]]; then
    if [[ -e "$omz_dir" ]]; then
      warn "$omz_dir sudah ada tetapi bukan repo git; clone Oh My Zsh dilewati."
    else
      git clone --depth=1 "$OMZ_REPO" "$omz_dir"
    fi
  fi

  [[ -f "${omz_dir}/templates/zshrc.zsh-template" ]] || die "Template .zshrc Oh My Zsh tidak ditemukan."

  clone_if_missing "$P10K_REPO" "${custom_dir}/themes/powerlevel10k"
  clone_if_missing "$PLUGIN_SUGGESTIONS_REPO" "${custom_dir}/plugins/zsh-autosuggestions"
  clone_if_missing "$PLUGIN_SYNTAX_REPO" "${custom_dir}/plugins/zsh-syntax-highlighting"
  clone_if_missing "$PLUGIN_AUTOCOMPLETE_REPO" "${custom_dir}/plugins/zsh-autocomplete"

  if [[ ! -f "$zshrc" ]]; then
    cp "${omz_dir}/templates/zshrc.zsh-template" "$zshrc"
    created=1
  fi

  local tmp
  tmp="$(mktemp "${home}/.zshrc.XXXXXX")"
  cp "$zshrc" "$tmp"

  if grep -q '^ZSH_THEME=' "$tmp"; then
    sed -i 's|^ZSH_THEME=.*|ZSH_THEME="powerlevel10k/powerlevel10k"|' "$tmp"
  else
    printf '\nZSH_THEME="powerlevel10k/powerlevel10k"\n' >> "$tmp"
  fi

  if grep -q '^plugins=' "$tmp"; then
    sed -i "s|^plugins=.*|plugins=(${DEFAULT_PLUGINS})|" "$tmp"
  else
    if grep -q '^source .*oh-my-zsh\.sh' "$tmp"; then
      sed -i "/^source .*oh-my-zsh\\.sh/i plugins=(${DEFAULT_PLUGINS})" "$tmp"
    else
      printf '\nplugins=(%s)\n' "$DEFAULT_PLUGINS" >> "$tmp"
    fi
  fi

  if ! grep -qF 'p10k-instant-prompt' "$tmp"; then
    local preamble
    preamble="$(mktemp "${home}/.zshrc-pre.XXXXXX")"
    cat > "$preamble" <<'P10K_PREAMBLE'
# Enable Powerlevel10k instant prompt. Should stay close to the top of ~/.zshrc.
# Initialization code that may require console input (password prompts, [y/n]
# confirmations, etc.) must go above this block; everything else may go below it.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

P10K_PREAMBLE
    cat "$tmp" >> "$preamble"
    cat "$preamble" > "$tmp"
    rm -f "$preamble"
  fi

  if ! grep -qF 'source ~/.p10k.zsh' "$tmp"; then
    printf '\n# To customize prompt, run `p10k configure` or edit ~/.p10k.zsh.\n[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh\n' >> "$tmp"
  fi

  # Tombol QUIT mengirim "/q"; alias ini membuatnya keluar di shell,
  # sedangkan di opencode "/q" adalah alias perintah /exit
  if ! grep -qF "alias '/q=exit'" "$tmp"; then
    cat >> "$tmp" <<'QUIT_ALIAS'

# Tombol QUIT mengirim "/q"; di shell diartikan keluar.
alias '/q=exit'
QUIT_ALIAS
  fi

  if ! grep -qF "alias ':q=exit'" "$tmp"; then
    cat >> "$tmp" <<'QUIT_ALIAS2'

# Tombol QUIT versi lama ":q"; tetap diartikan keluar di shell.
alias ':q=exit'
QUIT_ALIAS2
  fi

  if ! cmp -s "$zshrc" "$tmp"; then
    if [[ "$created" -eq 0 ]]; then
      local backup="${zshrc}.bak.$(date +%Y%m%d-%H%M%S)"
      if [[ -e "$backup" ]]; then
        backup="${backup}.$$"
      fi
      cp "$zshrc" "$backup"
      log "Backup .zshrc: $backup"
    fi
    cat "$tmp" > "$zshrc"
    log ".zshrc diperbarui: $zshrc"
  else
    log ".zshrc sudah sesuai: $zshrc"
  fi
  rm -f "$tmp"
}

install_p10k_config() {
  local src="$1"
  local dest="${HOME}/.p10k.zsh"

  [[ -f "$src" ]] || die "Config Powerlevel10k tidak ditemukan: $src"
  if [[ -f "$dest" ]] && cmp -s "$src" "$dest"; then
    log ".p10k.zsh sudah sama: $dest"
    return 0
  fi

  if [[ -f "$dest" ]]; then
    local backup="${dest}.bak.$(date +%Y%m%d-%H%M%S)"
    if [[ -e "$backup" ]]; then
      backup="${backup}.$$"
    fi
    cp "$dest" "$backup"
    log "Backup .p10k.zsh lama: $backup"
  fi

  cp "$src" "$dest"
  log ".p10k.zsh dipasang: $dest"
}

verify_zsh_stack() {
  local omz_dir="${HOME}/.oh-my-zsh"
  local custom_dir="${ZSH_CUSTOM:-${omz_dir}/custom}"

  command -v zsh >/dev/null 2>&1 || die "zsh belum terpasang."
  command -v git >/dev/null 2>&1 || die "git belum terpasang."
  command -v lsd >/dev/null 2>&1 || die "lsd belum terpasang."

  [[ -d "$omz_dir" ]] || die "Oh My Zsh tidak ditemukan di $omz_dir."
  [[ -d "${custom_dir}/themes/powerlevel10k" ]] || die "Powerlevel10k tidak ditemukan."
  for plugin in zsh-autosuggestions zsh-syntax-highlighting zsh-autocomplete; do
    [[ -d "${custom_dir}/plugins/${plugin}" ]] || die "Plugin ${plugin} tidak ditemukan."
  done

  grep -qF 'ZSH_THEME="powerlevel10k/powerlevel10k"' "${HOME}/.zshrc" || die "ZSH_THEME belum benar."
  grep -qF "plugins=(${DEFAULT_PLUGINS})" "${HOME}/.zshrc" || die "Daftar plugin belum benar."
  grep -qF 'p10k-instant-prompt' "${HOME}/.zshrc" || die "Instant prompt Powerlevel10k belum ada di .zshrc."
  grep -qF 'source ~/.p10k.zsh' "${HOME}/.zshrc" || die "Baris source .p10k.zsh belum ada di .zshrc."
  [[ -f "${HOME}/.p10k.zsh" ]] || die ".p10k.zsh tidak ditemukan."
}

install_agents_md() {
  local src="${SCRIPT_DIR}/AGENTS.md"
  local dest="${HOME}/.config/opencode/AGENTS.md"
  local dest_dir
  dest_dir="$(dirname "$dest")"

  if [[ ! -f "$src" ]]; then
    warn "AGENTS.md tidak ditemukan di ${src}; pemasangan dilewati."
    return 0
  fi

  mkdir -p "$dest_dir"

  if [[ -f "$dest" ]] && cmp -s "$src" "$dest"; then
    log "AGENTS.md sudah sama: $dest"
    return 0
  fi

  if [[ -f "$dest" ]]; then
    local backup="${dest}.bak.$(date +%Y%m%d-%H%M%S)"
    if [[ -e "$backup" ]]; then
      backup="${backup}.$$"
    fi
    cp "$dest" "$backup"
    log "Backup AGENTS.md lama: $backup"
  fi

  cp "$src" "$dest"
  log "AGENTS.md dipasang: $dest"
}

install_termux_font() {
  local src="${SCRIPT_DIR}/font.ttf"
  local dest="${HOME}/.termux/font.ttf"

  [[ -f "$src" ]] || die "Font Termux tidak ditemukan: $src"
  mkdir -p "${HOME}/.termux"

  if [[ -f "$dest" ]] && cmp -s "$src" "$dest"; then
    log "Font Termux sudah sesuai: $dest"
  else
    if [[ -f "$dest" ]]; then
      local backup="${dest}.bak.$(date +%Y%m%d-%H%M%S)"
      if [[ -e "$backup" ]]; then
        backup="${backup}.$$"
      fi
      cp "$dest" "$backup"
      log "Backup font Termux lama: $backup"
    fi
    cp "$src" "$dest"
    log "Font Termux dipasang: $dest"
  fi

  if command -v termux-reload-settings >/dev/null 2>&1; then
    termux-reload-settings
  else
    warn "termux-reload-settings tidak ditemukan; restart Termux agar font aktif."
  fi
}

install_arch_font() {
  local src="${SCRIPT_DIR}/font.ttf"
  local dest_dir="${HOME}/.local/share/fonts"
  local dest="${dest_dir}/MesloLGS-NF-Regular.ttf"

  [[ -f "$src" ]] || die "Font tidak ditemukan: $src"
  mkdir -p "$dest_dir"

  if [[ -f "$dest" ]] && cmp -s "$src" "$dest"; then
    log "Font Arch sudah sesuai: $dest"
  else
    if [[ -f "$dest" ]]; then
      local backup="${dest}.bak.$(date +%Y%m%d-%H%M%S)"
      if [[ -e "$backup" ]]; then
        backup="${backup}.$$"
      fi
      cp "$dest" "$backup"
      log "Backup font Arch lama: $backup"
    fi
    cp "$src" "$dest"
    log "Font Arch dipasang: $dest"
  fi

  if command -v fc-cache >/dev/null 2>&1; then
    fc-cache -f "$dest_dir" >/dev/null
    log "Font cache Arch diperbarui"
  else
    warn "fc-cache tidak ditemukan; font Arch belum masuk cache."
  fi
}

ensure_opencode_path() {
  local zshrc="${HOME}/.zshrc"

  [[ -f "$zshrc" ]] || return 0
  if grep -qF '.opencode/bin' "$zshrc"; then
    return 0
  fi

  local backup="${zshrc}.bak.$(date +%Y%m%d-%H%M%S)"
  if [[ -e "$backup" ]]; then
    backup="${backup}.$$"
  fi
  cp "$zshrc" "$backup"
  printf '\n# OpenCode PATH\nexport PATH="$HOME/.opencode/bin:$PATH"\n' >> "$zshrc"
  log "PATH OpenCode ditambahkan ke ${zshrc} (backup: ${backup})"
}

install_opencode() {
  local bin_dir="${HOME}/.opencode/bin"

  export PATH="${bin_dir}:${PATH}"

  if command -v opencode >/dev/null 2>&1; then
    log "OpenCode sudah terpasang: $(opencode --version 2>/dev/null | head -n 1 || true)"
  else
    command -v curl >/dev/null 2>&1 || die "curl belum terpasang untuk install OpenCode."
    log "Install OpenCode"
    curl -fsSL https://opencode.ai/v2/install | bash -s -- --no-modify-path
    [[ -x "${bin_dir}/opencode" ]] || die "Binary OpenCode tidak ditemukan di ${bin_dir}/opencode."
    export PATH="${bin_dir}:${PATH}"
    log "OpenCode terpasang: $(opencode --version 2>/dev/null | head -n 1 || true)"
  fi

  if [[ -x "${bin_dir}/opencode" ]]; then
    ensure_opencode_path
  fi
}

termux_setup() {
  # Folder bersama Rout di home Termux (di-symlink dari home Arch)
  mkdir -p "${HOME}/Rout"

  # Jawab otomatis prompt konflik config dpkg (mis. openssl.cnf) agar setup tidak berhenti
  export DEBIAN_FRONTEND=noninteractive
  local dpkg_opts=(
    -o Dpkg::Options::="--force-confdef"
    -o Dpkg::Options::="--force-confold"
  )

  log "Update indeks paket Termux"
  pkg update -y "${dpkg_opts[@]}"

  log "Install paket Termux"
  pkg install -y "${dpkg_opts[@]}" git zsh lsd proot-distro opencode
  command -v opencode >/dev/null 2>&1 || die "OpenCode belum terpasang."

  log "Pasang Oh My Zsh, Powerlevel10k, dan plugin"
  install_zsh_stack
  install_p10k_config "${SCRIPT_DIR}/p10k-t.zsh"
  verify_zsh_stack
  install_agents_md

  log "Pasang font Termux agar ikon Powerlevel10k tampil"
  install_termux_font

  log "Set zsh sebagai shell default"
  if ! chsh -s zsh; then
    warn "Gagal set shell default zsh. Jalankan manual: chsh -s zsh"
  fi
}

prompt_visible_password() {
  local label="$1" pass confirm
  while true; do
    read -r -p "${label}: " pass || die "Input password dibatalkan."
    [[ -n "$pass" ]] || { warn "Password tidak boleh kosong."; continue; }
    read -r -p "Ulangi ${label}: " confirm || die "Input password dibatalkan."
    if [[ "$pass" == "$confirm" ]]; then
      PASSWORD_PROMPT_VALUE="$pass"
      return 0
    fi
    warn "Password tidak cocok; ulangi."
  done
}

prompt_admin_username() {
  local input
  while true; do
    read -r -p "Username admin: " input || die "Input username dibatalkan."
    if [[ "$input" == "root" ]]; then
      warn "Username root tidak dipakai; pilih username lain."
      continue
    fi
    if [[ "$input" =~ ^[a-z_][a-z0-9_-]*$ ]]; then
      ARCH_USER="$input"
      return 0
    fi
    warn "Username tidak valid. Gunakan huruf kecil, angka, '_' atau '-', diawali huruf atau '_'."
  done
}

prompt_admin_credentials() {
  prompt_admin_username
  prompt_visible_password "Password user ${ARCH_USER}"
  ADMIN_PASSWORD="$PASSWORD_PROMPT_VALUE"
  unset PASSWORD_PROMPT_VALUE
}

prompt_root_password() {
  [[ "$(id -u)" -eq 0 ]] || die "Prompt password root harus dijalankan sebagai root."
  prompt_visible_password "Password root"
  printf 'root:%s\n' "$PASSWORD_PROMPT_VALUE" | chpasswd
  unset PASSWORD_PROMPT_VALUE
  log "Password root diset."
}

arch_root_setup() {
  [[ "$(id -u)" -eq 0 ]] || die "Setup root Arch harus dijalankan sebagai root."

  local pacman_conf="/etc/pacman.conf"
  if ! grep -qE '^[[:space:]]*DisableSandbox[[:space:]]*$' "$pacman_conf"; then
    grep -qE '^\[options\]' "$pacman_conf" || die "Bagian [options] tidak ditemukan di $pacman_conf."
    sed -i '/^\[options\]/a DisableSandbox' "$pacman_conf"
  fi

  log "Update dan install paket Arch"
  pacman -Syu --noconfirm
  pacman -S --needed --noconfirm sudo zsh git lsd curl tar unzip fontconfig nodejs npm jq

  local root_hash
  root_hash="$(awk -F: '$1 == "root" { print $2; exit }' /etc/shadow 2>/dev/null || true)"
  if [[ -n "$root_hash" && "$root_hash" != !* && "$root_hash" != "*" ]]; then
    log "Password root sudah diatur; dilewati."
  else
    prompt_root_password
  fi

  getent group wheel >/dev/null 2>&1 || groupadd wheel
}

arch_get_admin() {
  [[ "$(id -u)" -eq 0 ]] || return 1

  local user hash
  if [[ -s /etc/rout-setup-admin ]]; then
    user="$(head -n 1 /etc/rout-setup-admin)"
  else
    # Lewati baris root bawaan sudoers; cari user admin yang dibuat setup
    user="$(awk '$1 ~ /^[a-z_][a-z0-9_-]*$/ && $1 != "root" && $2 == "ALL=(ALL:ALL)" && $3 == "ALL" { print $1; exit }' /etc/sudoers 2>/dev/null || true)"
  fi
  [[ -n "$user" && "$user" != "root" ]] || return 1
  id "$user" >/dev/null 2>&1 || return 1
  hash="$(awk -F: -v u="$user" '$1 == u { print $2; exit }' /etc/shadow 2>/dev/null || true)"
  [[ -n "$hash" && "$hash" != !* && "$hash" != "*" ]] || return 1
  printf '%s\n' "$user"
}

arch_create_admin() {
  [[ "$(id -u)" -eq 0 ]] || die "Pembuatan user admin harus dijalankan sebagai root."

  local user pass sudoers_line
  IFS= read -r user || die "Username kosong."
  IFS= read -r pass || die "Password kosong."
  [[ "$user" != "root" ]] || die "Username root tidak boleh dipakai untuk admin."
  ARCH_USER="$user"

  if ! id "$user" >/dev/null 2>&1; then
    useradd -m -s /usr/bin/zsh "$user"
  else
    usermod -s /usr/bin/zsh "$user"
  fi
  printf '%s:%s\n' "$user" "$pass" | chpasswd
  printf '%s\n' "$user" > /etc/rout-setup-admin

  getent group wheel >/dev/null 2>&1 || groupadd wheel
  usermod -aG wheel "$user"

  sudoers_line="${user} ALL=(ALL:ALL) ALL"
  if ! grep -qxF "$sudoers_line" /etc/sudoers; then
    printf '%s\n' "$sudoers_line" >> /etc/sudoers
  fi
  chmod 440 /etc/sudoers
  visudo -cf /etc/sudoers >/dev/null

  mkdir -p "/home/${user}/sdcard"
  chown "${user}:${user}" "/home/${user}/sdcard"

  if [[ -e "/home/${user}/termux" && ! -L "/home/${user}/termux" ]]; then
    warn "/home/${user}/termux sudah ada dan bukan symlink; dilewati."
  else
    ln -sfn /data/data/com.termux/files/home "/home/${user}/termux"
  fi
}

sync_skills_from_repo() {
  local name="$1" url="$2" src_dir="$3" dest="$4"
  shift 4
  local -a wanted=("$@")
  local n missing=0 remote marker_dir marker tmp

  for n in "${wanted[@]}"; do
    [[ -d "$dest/$n" ]] || missing=1
  done

  marker_dir="$HOME/.cache/routline-setup"
  marker="${marker_dir}/${name}.rev"
  remote="$(git ls-remote "$url" HEAD 2>/dev/null | awk '{print $1; exit}' || true)"

  if [[ "$missing" -eq 0 && -n "$remote" && -f "$marker" && "$(cat "$marker")" == "$remote" ]]; then
    log "Skills ${name} sudah terbaru; dilewati."
    return 0
  fi

  tmp="$(mktemp -d "${TMPDIR:-/tmp}/rout-skills.XXXXXX")"
  if ! git clone --depth=1 --quiet "$url" "$tmp/repo"; then
    warn "Gagal mengunduh skills ${name} dari ${url}."
    rm -rf "$tmp"
    return 0
  fi

  mkdir -p "$dest" "$marker_dir"
  for n in "${wanted[@]}"; do
    if [[ -d "$tmp/repo/${src_dir}/${n}" ]]; then
      rm -rf "$dest/$n"
      cp -a "$tmp/repo/${src_dir}/${n}" "$dest/$n"
      log "Skill dipasang: ${n}"
    else
      warn "Skill ${n} tidak ditemukan di repo ${name}."
    fi
  done
  rm -rf "$tmp"
  if [[ -n "$remote" ]]; then
    printf '%s\n' "$remote" > "$marker"
  fi
}

install_opencode_plugins() {
  local cfg_dir="$HOME/.config/opencode"
  local plugin_dir="${cfg_dir}/plugins/caveman"
  local tmp repo

  log "Pasang plugin caveman dan ponytail"
  mkdir -p "$plugin_dir" "${cfg_dir}/agents" "${cfg_dir}/commands"

  tmp="$(mktemp -d "${TMPDIR:-/tmp}/rout-caveman.XXXXXX")"
  if git clone --depth=1 --quiet https://github.com/JuliusBrussee/caveman.git "$tmp/repo"; then
    if [[ -f "$tmp/repo/src/plugins/opencode/plugin.js" ]]; then
      cp -f "$tmp/repo/src/plugins/opencode/plugin.js" "${plugin_dir}/plugin.js"
      cp -f "$tmp/repo/src/plugins/opencode/server.js" "${plugin_dir}/server.js"
      cp -f "$tmp/repo/src/hooks/caveman-config.js" "${plugin_dir}/caveman-config.cjs"
      cp -f "$tmp/repo/src/hooks/caveman-parse.js" "${plugin_dir}/caveman-parse.cjs"
      cat > "${plugin_dir}/package.json" <<'CAVEMAN_PKG'
{
  "name": "caveman-opencode-plugin",
  "version": "0.1.0",
  "description": "caveman plugin for opencode — terse mode tracking + slash commands",
  "type": "module",
  "main": "plugin.js",
  "private": true
}
CAVEMAN_PKG
      log "Plugin caveman dipasang: ${plugin_dir}"
    else
      warn "File plugin caveman tidak ditemukan di repo."
    fi
    if [[ -d "$tmp/repo/plugins/caveman/agents" ]]; then
      cp -a "$tmp/repo/plugins/caveman/agents/." "${cfg_dir}/agents/"
    fi
    if [[ -d "$tmp/repo/src/plugins/opencode/commands" ]]; then
      cp -a "$tmp/repo/src/plugins/opencode/commands/." "${cfg_dir}/commands/"
    fi
  else
    warn "Gagal mengunduh repo caveman."
  fi
  rm -rf "$tmp"

  local opencode_bin="$HOME/.opencode/bin/opencode"
  if [[ ! -x "$opencode_bin" ]]; then
    opencode_bin="$(command -v opencode || true)"
  fi
  if [[ -n "$opencode_bin" ]]; then
    "$opencode_bin" plugin add @dietrichgebert/ponytail >/dev/null 2>&1 || true
  fi
}

install_codebase_memory_skill() {
  local dest="$HOME/.config/opencode/skills/codebase-memory"
  if [[ -f "${dest}/SKILL.md" ]]; then
    log "Skill codebase-memory sudah ada; dilewati."
    return 0
  fi
  mkdir -p "$dest"
  if curl -fsSL --retry 3 \
    "https://raw.githubusercontent.com/Nmor/the-council/main/skills/codebase-memory/SKILL.md" \
    -o "${dest}/SKILL.md"; then
    log "Skill dipasang: codebase-memory"
  else
    rm -f "${dest}/SKILL.md"
    warn "Gagal mengunduh skill codebase-memory."
  fi
}

install_opencode_skills() {
  local oc="$HOME/.config/opencode/skills"
  local ag="$HOME/.agents/skills"

  log "Pasang skills opencode"
  mkdir -p "$oc" "$ag"

  sync_skills_from_repo "anti-slop" "https://github.com/miqdadbadjuber/anti-slop.git" "skills" "$oc" \
    antislop antislop-code antislop-copywriting antislop-human antislop-layoutmobile antislop-ui

  sync_skills_from_repo "agent-skills" "https://github.com/msobczyk-x/agent-skills.git" "skills" "$ag" \
    cleanup-comments code-refactor code-simplify commit-plan pragmatic-review precommit-simplify

  sync_skills_from_repo "anthropics-skills" "https://github.com/anthropics/skills.git" "skills" "$ag" \
    frontend-design

  sync_skills_from_repo "remotion-skills" "https://github.com/remotion-dev/skills.git" "skills" "$ag" \
    remotion-best-practices remotion-captions remotion-create remotion-docs \
    remotion-interactivity remotion-license remotion-maps remotion-markup \
    remotion-multimedia remotion-render remotion-saas remotion-studio remotion-upgrade

  sync_skills_from_repo "karpathy-skills" "https://github.com/multica-ai/andrej-karpathy-skills.git" "skills" "$oc" \
    karpathy-guidelines

  sync_skills_from_repo "logo-design-skill" "https://github.com/kaankiziltug/logo-design-skill.git" "skills" "$oc" \
    logo-design

  install_codebase_memory_skill
}

install_caveman_skills() {
  local oc="$HOME/.config/opencode/skills"
  local tmp repo

  log "Pasang skills, agents, dan commands caveman"
  mkdir -p "$oc"
  tmp="$(mktemp -d "${TMPDIR:-/tmp}/rout-caveman-skills.XXXXXX")"
  if git clone --depth=1 --quiet https://github.com/JuliusBrussee/caveman.git "$tmp/repo"; then
    local n
    for n in cavecrew caveman caveman-commit caveman-compress caveman-help \
             caveman-review caveman-stats megacave ultracave; do
      if [[ -d "$tmp/repo/skills/$n" ]]; then
        rm -rf "$oc/$n"
        cp -a "$tmp/repo/skills/$n" "$oc/$n"
        log "Skill dipasang: ${n}"
      else
        warn "Skill caveman ${n} tidak ditemukan di repo."
      fi
    done
  else
    warn "Gagal mengunduh skills caveman."
  fi
  rm -rf "$tmp"
}

install_opencode_mcp() {
  local tools_dir="$HOME/.rout-tools"
  local jadx_dir="${tools_dir}/jadx"
  local jar="${jadx_dir}/jadx-headless-mcp-0.7.1-all.jar"
  local expected_sha="6e5eacf500b64292bfb73c49797c1958f6ee44646e43e868039ae7feb573ff75"
  local url="https://github.com/1013503897/jadx-headless-mcp/releases/download/v0.7.1/jadx-headless-mcp-0.7.1-all.jar"
  local cfg_dir="$HOME/.config/opencode"
  local cfg tmp

  log "Pasang MCP rea + JADX"
  mkdir -p "$jadx_dir" "$HOME/.local/bin"

  if [[ -f "$jar" ]] && printf '%s  %s\n' "$expected_sha" "$jar" | sha256sum -c --status - 2>/dev/null; then
    log "JADX 0.7.1 sudah terpasang: ${jar}"
  else
    if curl -fsSL --retry 3 -o "${jar}.tmp" "$url"; then
      if printf '%s  %s\n' "$expected_sha" "${jar}.tmp" | sha256sum -c --status - 2>/dev/null; then
        mv -f "${jar}.tmp" "$jar"
        printf '%s  %s\n' "$expected_sha" "$(basename "$jar")" > "${jadx_dir}/jadx-headless-mcp.sha256"
        log "JADX 0.7.1 diunduh: ${jar}"
      else
        rm -f "${jar}.tmp"
        warn "Checksum JADX tidak cocok; unduhan dibuang."
      fi
    else
      rm -f "${jar}.tmp"
      warn "Gagal mengunduh JADX."
    fi
  fi

  if [[ ! -x "$HOME/.local/bin/rea" ]]; then
    log "Install rea-agents (npm)"
    npm install -g --prefix "$HOME/.local" --silent rea-agents || warn "Gagal npm install rea-agents."
  fi
  if [[ ! -e "$HOME/.local/bin/rea" && -f "$HOME/.local/lib/node_modules/rea-agents/scripts/rea.mjs" ]]; then
    ln -sfn ../lib/node_modules/rea-agents/scripts/rea.mjs "$HOME/.local/bin/rea"
    chmod 755 "$HOME/.local/bin/rea"
  fi

  local rea_skill="$HOME/.local/lib/node_modules/rea-agents/skills/reverse-engineer-anything"
  if [[ -d "$rea_skill" ]]; then
    mkdir -p "$HOME/.agents/skills"
    rm -rf "$HOME/.agents/skills/reverse-engineer-anything"
    cp -a "$rea_skill" "$HOME/.agents/skills/reverse-engineer-anything"
    log "Skill dipasang: reverse-engineer-anything"
  fi

  mkdir -p "$cfg_dir"
  cfg="${cfg_dir}/opencode.jsonc"
  if [[ ! -f "$cfg" ]]; then
    if [[ -f "${cfg_dir}/opencode.json" ]]; then
      cfg="${cfg_dir}/opencode.json"
    else
      printf '{}\n' > "$cfg"
    fi
  fi
  tmp="${cfg}.tmp.$$"
  if jq --arg rea "$HOME/.local/bin/rea" --arg jar "$jar" --arg java "$tools_dir/java" '
      .mcp = ((.mcp // {}) | .rea = {
        "type": "local",
        "command": [$rea, "mcp"],
        "enabled": true,
        "environment": {"JAVA_HOME": $java, "REA_JADX_MCP_JAR": $jar}
      })
      | .plugin = ((.plugin // []) + ["./plugins/caveman", "@dietrichgebert/ponytail"] | unique)
    ' "$cfg" > "$tmp" 2>/dev/null; then
    cp -p "$cfg" "${cfg}.bak.$(date +%Y%m%d-%H%M%S)" 2>/dev/null || true
    mv -f "$tmp" "$cfg"
    log "Config opencode diperbarui: ${cfg}"
  else
    rm -f "$tmp"
    warn "Config ${cfg} bukan JSON valid; entri MCP/plugin tidak di-merge."
  fi
}

ensure_arch_tools_path() {
  local zshrc="${HOME}/.zshrc"
  [[ -f "$zshrc" ]] || return 0

  sed -i \
    -e 's|^export JAVA_HOME="\$HOME/opt/jdk"|# &|' \
    -e 's|\$HOME/opt/gradle/bin|$HOME/.rout-tools/gradle/bin|g' \
    "$zshrc"

  if ! grep -qF '# Routline: java-tools' "$zshrc"; then
    cat >> "$zshrc" <<'EOF'

# Routline: java-tools
export JAVA_HOME="$HOME/.rout-tools/java"
export PATH="$JAVA_HOME/bin:$HOME/.rout-tools/gradle/bin:$HOME/.local/bin:$PATH"
EOF
    log "PATH Java/Gradle ditambahkan ke ${zshrc}"
  fi
}

install_arch_tools() {
  local tools_dir="${HOME}/.rout-tools"
  local jdk_dir="${tools_dir}/java"
  local gradle_dir="${tools_dir}/gradle"
  local machine arch tmp_dir gradle_version

  mkdir -p "$tools_dir"

  if [[ -x "${jdk_dir}/bin/java" ]] && "${jdk_dir}/bin/java" -version 2>&1 | grep -q 'version "25'; then
    log "Java 25 LTS sudah terpasang: ${jdk_dir}"
  else
    machine="$(uname -m)"
    case "$machine" in
      aarch64|arm64) arch="aarch64" ;;
      x86_64|amd64) arch="x64" ;;
      armv7l|armv7*) arch="arm" ;;
      *) die "Arsitektur tidak didukung untuk JDK: ${machine}" ;;
    esac

    log "Unduh Java 25 LTS (${arch})"
    tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/rout-jdk.XXXXXX")"
    curl -fsSL --retry 3 -o "${tmp_dir}/jdk.tar.gz" \
      "https://api.adoptium.net/v3/binary/latest/25/ga/linux/${arch}/jdk/hotspot/normal/eclipse"
    rm -rf "$jdk_dir"
    mkdir -p "$jdk_dir"
    tar -xzf "${tmp_dir}/jdk.tar.gz" -C "$jdk_dir" --strip-components=1
    rm -rf "$tmp_dir"
    [[ -x "${jdk_dir}/bin/java" ]] || die "Java 25 LTS gagal dipasang."
    log "Java 25 LTS dipasang: ${jdk_dir}"
  fi

  gradle_version="$(curl -fsSL https://services.gradle.org/versions/current \
    | tr -d '\n' \
    | sed -n 's/.*"version"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')"
  [[ -n "$gradle_version" ]] || die "Gagal mengambil versi Gradle terbaru."

  local installed_version=""
  if [[ -x "${gradle_dir}/bin/gradle" ]]; then
    installed_version="$(JAVA_HOME="$jdk_dir" PATH="${jdk_dir}/bin:${PATH}" \
      "${gradle_dir}/bin/gradle" --version 2>/dev/null \
      | awk '/^Gradle / { print $2; exit }')"
  fi

  if [[ "$installed_version" == "$gradle_version" ]]; then
    log "Gradle ${gradle_version} sudah terpasang: ${gradle_dir}"
  else
    log "Unduh Gradle ${gradle_version}"
    tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/rout-gradle.XXXXXX")"
    curl -fsSL --retry 3 -o "${tmp_dir}/gradle.zip" \
      "https://services.gradle.org/distributions/gradle-${gradle_version}-bin.zip"
    unzip -q "${tmp_dir}/gradle.zip" -d "${tmp_dir}/extract"
    rm -rf "$gradle_dir"
    mkdir -p "$gradle_dir"
    cp -a "${tmp_dir}/extract/gradle-${gradle_version}/." "$gradle_dir/"
    rm -rf "$tmp_dir"
    [[ -x "${gradle_dir}/bin/gradle" ]] || die "Gradle ${gradle_version} gagal dipasang."
    log "Gradle ${gradle_version} dipasang: ${gradle_dir}"
  fi

  ensure_arch_tools_path
}

ensure_rout_symlink() {
  local termux_rout="/data/data/com.termux/files/home/Rout"
  local link="${HOME}/Rout"
  if [[ -e "$link" && ! -L "$link" ]]; then
    warn "${link} sudah ada dan bukan symlink; dilewati."
    return 0
  fi
  ln -sfn "$termux_rout" "$link"
  log "Symlink Rout dibuat: ${link} -> ${termux_rout}"
}

arch_user_setup() {
  install_zsh_stack
  install_p10k_config "${SCRIPT_DIR}/p10k-a.zsh"
  verify_zsh_stack
  install_opencode
  install_agents_md
  install_arch_font
  install_arch_tools
  ensure_rout_symlink
}

run_in_arch() {
  local mode="$1"
  shift

  # Salin aset ke tmp bersama agar tidak perlu file setup di home dan tetap terlihat di Arch
  local host_setup_dir="${PREFIX:-}/tmp/rout-setup"
  local guest_setup_dir="/tmp/rout-setup"
  mkdir -p "$host_setup_dir"
  cp -f "${SCRIPT_DIR}/termux.sh" "${SCRIPT_DIR}/p10k-a.zsh" "${SCRIPT_DIR}/p10k-t.zsh" \
    "${SCRIPT_DIR}/AGENTS.md" "${SCRIPT_DIR}/font.ttf" "$host_setup_dir/"

  local rc=0
  if [[ "$mode" == "root" ]]; then
    proot-distro login "$ARCH_DISTRO" --user root \
      --shared-tmp \
      -- bash "${guest_setup_dir}/termux.sh" "$@" || rc=$?
  else
    proot-distro login "$ARCH_DISTRO" --user "$ARCH_USER" \
      --shared-tmp \
      -- bash "${guest_setup_dir}/termux.sh" "$@" || rc=$?
  fi
  rm -rf "$host_setup_dir"
  return "$rc"
}

install_arch_wrapper() {
  local target="${PREFIX}/bin/arch"
  local tmp
  tmp="$(mktemp)"

  cat > "$tmp" <<'WRAPPER'
#!/data/data/com.termux/files/usr/bin/bash
# Wrapper proot-distro Arch Linux: bind home Termux, storage, dan shared tmp.
set -euo pipefail

CURRENT_DIR="$PWD"
DISTRO_NAME="archlinux"
ARCH_USER="__ROUT_ARCH_USER__"
TERMUX_HOME="/data/data/com.termux/files/home"
SDCARD="/storage/emulated/0"

show_help() {
  cat <<EOF
Usage: arch [OPTION]

Options:
  (tanpa argumen)  Login sebagai user ${ARCH_USER}
  -f               Login sebagai user ${ARCH_USER}, pertahankan direktori kerja
  -su              Login sebagai root, pertahankan direktori kerja
  -h, --help       Tampilkan bantuan ini
EOF
}

# proot-distro sudah me-bind Termux home otomatis, tidak perlu ditambah manual
BIND_ARGS=()
if [[ -d "$SDCARD" ]]; then
  BIND_ARGS+=(--bind "${SDCARD}:/home/${ARCH_USER}/sdcard")
fi

add_cwd_bind() {
  case "$CURRENT_DIR" in
    "$TERMUX_HOME"|"$TERMUX_HOME"/*) ;;
    *) BIND_ARGS+=(--bind "${CURRENT_DIR}:${CURRENT_DIR}") ;;
  esac
}

case "${1:-}" in
  "")
    exec proot-distro login "$DISTRO_NAME" --user "$ARCH_USER" "${BIND_ARGS[@]}" --shared-tmp
    ;;
  -f)
    add_cwd_bind
    exec proot-distro login "$DISTRO_NAME" --user "$ARCH_USER" "${BIND_ARGS[@]}" --shared-tmp -w "$CURRENT_DIR"
    ;;
  -su)
    add_cwd_bind
    exec proot-distro login "$DISTRO_NAME" --user root "${BIND_ARGS[@]}" --shared-tmp -w "$CURRENT_DIR"
    ;;
  -h|--help)
    show_help
    ;;
  *)
    printf 'Argumen tidak dikenal: %s\n' "$1" >&2
    show_help >&2
    exit 1
    ;;
esac
WRAPPER

  sed -i "s|__ROUT_ARCH_USER__|${ARCH_USER}|g" "$tmp"
  chmod 755 "$tmp"

  if [[ -f "$target" ]] && cmp -s "$tmp" "$target"; then
    rm -f "$tmp"
    log "Wrapper arch sudah sesuai: $target"
    return 0
  fi

  if [[ -f "$target" ]]; then
    local backup="${target}.bak.$(date +%Y%m%d-%H%M%S)"
    if [[ -e "$backup" ]]; then
      backup="${backup}.$$"
    fi
    cp -p "$target" "$backup"
    log "Backup wrapper lama: $backup"
  fi

  install -m 755 "$tmp" "$target"
  rm -f "$tmp"
  log "Wrapper arch dibuat: $target"
}

create_termux_symlink() {
  local target="../usr/var/lib/proot-distro/containers/${ARCH_DISTRO}/rootfs/home/${ARCH_USER}"

  [[ -d "${ARCH_ROOTFS_DIR}/home/${ARCH_USER}" ]] || die "Home Arch tidak ditemukan: ${ARCH_ROOTFS_DIR}/home/${ARCH_USER}"
  if [[ -e "${HOME}/arch" && ! -L "${HOME}/arch" ]]; then
    warn "${HOME}/arch sudah ada dan bukan symlink; dilewati."
    return 0
  fi

  ln -sfn "$target" "${HOME}/arch"
  log "Symlink Termux dibuat: ${HOME}/arch -> ${target}"
}

arch_setup() {
  command -v proot-distro >/dev/null 2>&1 || die "proot-distro belum terpasang."

  if [[ ! -d "$ARCH_ROOTFS_DIR" ]]; then
    log "Install container Arch Linux dari ${ARCH_IMAGE}"
    proot-distro install "$ARCH_IMAGE"
  else
    log "Container Arch Linux sudah ada; install dilewati."
  fi

  log "Setup root container Arch Linux"
  run_in_arch root --arch-root-setup

  local existing_user=""
  existing_user="$(run_in_arch root --arch-get-admin 2>/dev/null || true)"
  if [[ -n "$existing_user" ]]; then
    ARCH_USER="$existing_user"
    log "User admin ${ARCH_USER} sudah diatur; prompt username/password dilewati."
  else
    log "Input user admin"
    prompt_admin_credentials
    printf '%s\n%s\n' "$ARCH_USER" "$ADMIN_PASSWORD" | run_in_arch root --arch-create-admin
    unset ADMIN_PASSWORD
  fi

  log "Setup zsh user ${ARCH_USER} di Arch Linux"
  run_in_arch user --arch-user-setup

  install_arch_wrapper
  create_termux_symlink
}

print_summary() {
  cat <<EOF

Setup selesai.

Langkah berikut:
- Restart Termux atau jalankan: exec zsh
- Masuk Arch Linux: arch
- Masuk Arch sambil mempertahankan direktori: arch -f
- Masuk Arch sebagai root: arch -su
- Kalau password ${ARCH_USER} belum di-set: jalankan arch -su lalu passwd ${ARCH_USER}
- Kalau izin storage belum ada: jalankan termux-setup-storage
- AGENTS.md global dipasang di ~/.config/opencode/AGENTS.md (Termux dan Arch)
- OpenCode Termux: opencode
- OpenCode Arch: arch lalu opencode
- Tema Powerlevel10k memakai config bawaan; tidak perlu p10k configure
- Font Termux dipasang di ~/.termux/font.ttf; restart Termux bila ikon belum muncul
- Font Arch dipasang di ~/.local/share/fonts/MesloLGS-NF-Regular.ttf
EOF
}

main() {
  case "${1:-}" in
    --arch-root-setup)
      arch_root_setup
      return 0
      ;;
    --arch-create-admin)
      arch_create_admin
      return 0
      ;;
    --arch-get-admin)
      arch_get_admin
      return $?
      ;;
    --arch-user-setup)
      arch_user_setup
      return 0
      ;;
    -h|--help)
      usage
      return 0
      ;;
    "")
      ;;
    *)
      die "Argumen tidak dikenal: $1"
      ;;
  esac

  require_termux
  termux_setup
  arch_setup
  print_summary
}

main "$@"
