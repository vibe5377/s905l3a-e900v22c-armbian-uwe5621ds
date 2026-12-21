# Minimal S905L3A prompt (warm orange chip name + soft cyan path)
if [ -n "${BASH_VERSION:-}" ]; then
  if [ "${TERM:-}" = "linux" ]; then
    if [ "${EUID:-$(id -u)}" -eq 0 ]; then
      PS1='\[\e[1;33m\]s905l3a\[\e[0m\] \[\e[36m\]\w\[\e[0m\] \[\e[1;31m\]#\[\e[0m\] '
    else
      PS1='\[\e[1;33m\]s905l3a\[\e[0m\] \[\e[36m\]\w\[\e[0m\] \[\e[1;37m\]\$\[\e[0m\] '
    fi
  else
    if [ "${EUID:-$(id -u)}" -eq 0 ]; then
      PS1='\[\e[38;5;208m\]s905l3a\[\e[0m\] \[\e[38;5;80m\]\w\[\e[0m\] \[\e[38;5;203m\]#\[\e[0m\] '
    else
      PS1='\[\e[38;5;208m\]s905l3a\[\e[0m\] \[\e[38;5;80m\]\w\[\e[0m\] \[\e[38;5;230m\]\$\[\e[0m\] '
    fi
  fi
fi
