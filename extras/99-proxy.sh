# Optional shell helpers to toggle an opt-in LAN HTTP proxy per terminal session.
# Proxy is OFF by default in new shells. Replace placeholder host/port as needed.
PX_DEFAULT_PROXY_URL="${PX_PROXY_URL:-http://your-proxy-host.local:1082}"

proxy-on() {
  export http_proxy="$PX_DEFAULT_PROXY_URL"
  export https_proxy="$http_proxy"
  export HTTP_PROXY="$http_proxy"
  export HTTPS_PROXY="$http_proxy"
  export all_proxy="$http_proxy"
  export ALL_PROXY="$http_proxy"
  export no_proxy="localhost,127.0.0.1,::1,192.168.0.0/16,10.0.0.0/8,*.local"
  export NO_PROXY="$no_proxy"
  echo "Proxy ON -> $http_proxy"
}

proxy-off() {
  unset http_proxy https_proxy HTTP_PROXY HTTPS_PROXY all_proxy ALL_PROXY no_proxy NO_PROXY
  echo "Proxy OFF"
}

proxy() {
  case "${1:-}" in
    on) proxy-on ;;
    off) proxy-off ;;
    status)
      if [ -n "${http_proxy:-}" ]; then
        echo "Proxy ON -> $http_proxy"
      else
        echo "Proxy OFF"
      fi
      ;;
    *) /usr/local/bin/px "$@" ;;
  esac
}
