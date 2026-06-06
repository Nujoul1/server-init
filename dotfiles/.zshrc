# =========================
# Proxy / Mihomo helpers for Ubuntu
# 1. mihomo core: systemd
# 2. CLI proxy env
# 3. GNOME system proxy
# 4. Mihomo node selection
# =========================

export MIHOMO_DIR="/etc/mihomo"
export MIHOMO_CONFIG="$MIHOMO_DIR/config.yaml"
export MIHOMO_HOST="127.0.0.1"
export MIHOMO_PORT="7890"
export MIHOMO_API="http://127.0.0.1:9090"
export MIHOMO_GROUP="PROXY"

# ---------- 1. Mihomo core management ----------
mihomo_start() {
  sudo systemctl start mihomo
}

mihomo_stop() {
  sudo systemctl stop mihomo
}

mihomo_restart() {
  sudo systemctl restart mihomo
}

mihomo_status() {
  systemctl status mihomo --no-pager
  echo
  echo "listen status:"
  ss -lntp | grep -E '7890|9090' || echo "mihomo ports not listening"
}

mihomo_log() {
  journalctl -u mihomo -f
}

mihomo_test() {
  sudo mihomo -d "$MIHOMO_DIR" -f "$MIHOMO_CONFIG" -t
}

# ---------- 2. CLI proxy env ----------
cli_proxy_on() {
  export HTTP_PROXY="http://$MIHOMO_HOST:$MIHOMO_PORT"
  export HTTPS_PROXY="http://$MIHOMO_HOST:$MIHOMO_PORT"
  export ALL_PROXY="socks5://$MIHOMO_HOST:$MIHOMO_PORT"

  export http_proxy="$HTTP_PROXY"
  export https_proxy="$HTTPS_PROXY"
  export all_proxy="$ALL_PROXY"

  echo "CLI proxy on: $MIHOMO_HOST:$MIHOMO_PORT"
}

cli_proxy_off() {
  unset HTTP_PROXY HTTPS_PROXY ALL_PROXY
  unset http_proxy https_proxy all_proxy

  echo "CLI proxy off"
}

cli_proxy_status() {
  echo "HTTP_PROXY=${HTTP_PROXY:-}"
  echo "HTTPS_PROXY=${HTTPS_PROXY:-}"
  echo "ALL_PROXY=${ALL_PROXY:-}"
  echo "http_proxy=${http_proxy:-}"
  echo "https_proxy=${https_proxy:-}"
  echo "all_proxy=${all_proxy:-}"
}

proxy_on() {
  cli_proxy_on
}

proxy_off() {
  cli_proxy_off
}

proxy_status() {
  cli_proxy_status
}

proxy_test() {
  curl -x "http://$MIHOMO_HOST:$MIHOMO_PORT" https://ipinfo.io/ip
}

# ---------- 3. GNOME system proxy ----------
system_proxy_on() {
  gsettings set org.gnome.system.proxy mode 'manual'

  gsettings set org.gnome.system.proxy.http host "$MIHOMO_HOST"
  gsettings set org.gnome.system.proxy.http port "$MIHOMO_PORT"

  gsettings set org.gnome.system.proxy.https host "$MIHOMO_HOST"
  gsettings set org.gnome.system.proxy.https port "$MIHOMO_PORT"

  gsettings set org.gnome.system.proxy.socks host "$MIHOMO_HOST"
  gsettings set org.gnome.system.proxy.socks port "$MIHOMO_PORT"

  echo "GNOME system proxy on: $MIHOMO_HOST:$MIHOMO_PORT"
}

system_proxy_off() {
  gsettings set org.gnome.system.proxy mode 'none'
  echo "GNOME system proxy off"
}

system_proxy_status() {
  echo "mode:  $(gsettings get org.gnome.system.proxy mode)"
  echo "http:  $(gsettings get org.gnome.system.proxy.http host):$(gsettings get org.gnome.system.proxy.http port)"
  echo "https: $(gsettings get org.gnome.system.proxy.https host):$(gsettings get org.gnome.system.proxy.https port)"
  echo "socks: $(gsettings get org.gnome.system.proxy.socks host):$(gsettings get org.gnome.system.proxy.socks port)"
}

system_proxy_auto_off() {
  gsettings set org.gnome.system.proxy mode 'none'
  echo "GNOME system auto proxy off"
}

# ---------- 4. Mihomo node selection ----------
_node_json() {
  curl -fsS "$MIHOMO_API/proxies/$MIHOMO_GROUP"
}

_node_names() {
  _node_json \
    | sed -n 's/.*"all":\[\([^]]*\)\].*/\1/p' \
    | sed 's/","/"\
"/g' \
    | sed 's/^"//; s/"$//'
}

node_current() {
  _node_json | sed -n 's/.*"now":"\([^"]*\)".*/\1/p'
}

node_list() {
  local now
  local i
  local name

  now="$(node_current)"
  echo "Current: $now"
  echo

  i=1
  _node_names | while IFS= read -r name; do
    if [ "$name" = "$now" ]; then
      printf "%3d. * %s\n" "$i" "$name"
    else
      printf "%3d.   %s\n" "$i" "$name"
    fi
    i=$((i + 1))
  done
}

node_select() {
  local node
  local json_node

  if [ -z "$1" ]; then
    echo "usage: node_select 'node name'"
    return 1
  fi

  node="$1"
  json_node="$(printf '%s' "$node" | sed 's/\\/\\\\/g; s/"/\\"/g')"

  curl -fsS \
    -X PUT \
    -H "Content-Type: application/json" \
    --data "{\"name\":\"$json_node\"}" \
    "$MIHOMO_API/proxies/$MIHOMO_GROUP" >/dev/null

  echo "selected: $node"
}

node_choose() {
  local tmpfile
  local choice
  local node
  local now
  local i
  local name

  tmpfile="$(mktemp)"
  _node_names > "$tmpfile"

  now="$(node_current)"
  echo "Current: $now"
  echo

  i=1
  while IFS= read -r name; do
    if [ "$name" = "$now" ]; then
      printf "%3d. * %s\n" "$i" "$name"
    else
      printf "%3d.   %s\n" "$i" "$name"
    fi
    i=$((i + 1))
  done < "$tmpfile"

  echo
  printf "Choose node number: "
  IFS= read -r choice

  if ! echo "$choice" | grep -Eq '^[0-9]+$'; then
    echo "invalid choice: $choice"
    rm -f "$tmpfile"
    return 1
  fi

  node="$(sed -n "${choice}p" "$tmpfile")"
  rm -f "$tmpfile"

  if [ -z "$node" ]; then
    echo "invalid choice: $choice"
    return 1
  fi

  node_select "$node"
}

node_auto() {
  node_select "AUTO"
}

node_direct() {
  node_select "DIRECT"
}

node_vps() {
  node_select "my-vps-la-reality"
}

# ===== Custom Zsh prompt colors =====

autoload -Uz colors && colors
setopt PROMPT_SUBST

PROMPT='%F{#60FA67}%n@%m%f:%F{#6871FF}%~%f %# '

# ===== Default colored ls / grep =====
autoload -U colors && colors

alias ls='ls --color=auto'
alias ll='ls -alF'
alias la='ls -A'
alias l='ls -CF'

alias grep='grep --color=auto'
alias fgrep='fgrep --color=auto'
alias egrep='egrep --color=auto'
