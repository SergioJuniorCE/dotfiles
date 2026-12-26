# Ultra-fast WSL zsh config (cached compinit, lazy completions, zero-subprocess native prompt)

typeset -U path PATH fpath FPATH
export BUN_INSTALL="$HOME/.bun"
path=("$HOME/.local/bin" "$BUN_INSTALL/bin" $path)

# Lazy-load bun completion via fpath (0ms startup cost)
[[ -d "$HOME/.bun" ]] && fpath=("$HOME/.bun" $fpath)

# Cached compinit: full dump at most once per 24h, otherwise skip security check (-C)
autoload -Uz compinit
() {
  local zcd="${ZDOTDIR:-$HOME}/.zcompdump"
  local -a fresh
  fresh=($zcd(N.mh-24))
  if (( $#fresh )); then
    compinit -C -d "$zcd"
  else
    compinit -d "$zcd"
    { zcompile "$zcd" } &!
  fi
}

# Clean partial-line handling without printing an inverse '%' marker
PROMPT_EOL_MARK=''

# ---- Native pure-zsh atomic-styled single-line prompt (<1ms, zero subprocesses) ----
zmodload zsh/datetime

typeset -g __p_cmd_start=''
typeset -g __p_last_dir=''
typeset -g __p_head_file=''

# Precomputed ANSI + Nerd Font segments (every escape wrapped in %{...%} for exact ZLE width)
# Single-line, real ASCII spaces, zero \u200b / \u2800 / right-prompt wrap glitches
typeset -gr __p_shell=$'%{\e[38;2;0;119;194m%}\ue0b6%{\e[48;2;0;119;194;38;2;255;255;255m%} \uf120 zsh %{\e[48;2;255;146;72;38;2;0;119;194m%}\ue0b0%{\e[38;2;45;52;54m%} \uf07b '
typeset -gr __p_path_to_git=$' %{\e[48;2;255;251;56;38;2;255;146;72m%}\ue0b0%{\e[38;2;1;22;39m%} \ue725 '
typeset -gr __p_path_to_tim=$' %{\e[48;2;131;118;156;38;2;255;146;72m%}\ue0b0%{\e[38;2;255;255;255m%} \ueba2 '
typeset -gr __p_git_to_tim=$' %{\e[48;2;131;118;156;38;2;255;251;56m%}\ue0b0%{\e[38;2;255;255;255m%} \ueba2 '
typeset -gr __p_path_end=$' %{\e[0m\e[38;2;255;146;72m%}\ue0b4'
typeset -gr __p_git_end=$' %{\e[0m\e[38;2;255;251;56m%}\ue0b4'
typeset -gr __p_tim_end=$' %{\e[0m\e[38;2;131;118;156m%}\ue0b4'
typeset -gr __p_arrow_ok=$'%{\e[0m%} %{\e[38;2;33;199;199m%}\u276f%{\e[0m%} '
typeset -gr __p_arrow_err=$'%{\e[0m%} %{\e[38;2;239;83;80m%}\u276f%{\e[0m%} '

_prompt_preexec() {
  __p_cmd_start=$EPOCHREALTIME
}

_prompt_precmd() {
  local exit_status=$?

  # Report plain file:// URI to WezTerm so new tabs/splits inherit the exact WSL cwd
  printf '\033]7;file://%s\a' "${PWD// /%20}"

  # 1. Execution time of previous command (pure zsh float math, zero forks)
  local dur=''
  if [[ -n $__p_cmd_start ]]; then
    local -i ms=$(( (EPOCHREALTIME - __p_cmd_start) * 1000 ))
    __p_cmd_start=''
    if (( ms >= 60000 )); then
      dur="$(( ms / 60000 ))m $(( (ms % 60000) / 1000 ))s"
    elif (( ms >= 1000 )); then
      dur="$(( ms / 1000 )).$(( (ms % 1000) / 100 ))s"
    else
      dur="${ms}ms"
    fi
  fi

  # 2. Current folder label
  local label
  if [[ $PWD == "$HOME" ]]; then
    label='~'
  elif [[ $PWD == '/' ]]; then
    label='/'
  else
    label=${PWD:t}
  fi
  # Escape '%' in folder name so prompt expansion stays safe
  label=${label//\%/%%}

  # 3. Git branch via direct .git/HEAD read with per-PWD path cache (zero git subprocess)
  local branch=''
  if [[ $PWD != $__p_last_dir ]]; then
    __p_last_dir=$PWD
    __p_head_file=''
    local cur=$PWD
    while true; do
      if [[ -d "$cur/.git" ]]; then
        __p_head_file="$cur/.git/HEAD"
        break
      elif [[ -f "$cur/.git" ]]; then
        local line=$(<"$cur/.git")
        if [[ $line == gitdir:* ]]; then
          local gd=${line#gitdir:}
          gd=${gd##[[:space:]]##}
          gd=${gd%%[[:space:]]##}
          [[ $gd != /* ]] && gd="$cur/$gd"
          __p_head_file="$gd/HEAD"
        fi
        break
      fi
      [[ $cur == '/' || -z $cur ]] && break
      cur=${cur:h}
    done
  elif [[ -z $__p_head_file && -d "$PWD/.git" ]]; then
    __p_head_file="$PWD/.git/HEAD"
  fi

  if [[ -n $__p_head_file && -r $__p_head_file ]]; then
    local head=$(<"$__p_head_file")
    if [[ $head == ref:\ refs/heads/* ]]; then
      branch=${head#ref: refs/heads/}
    elif (( ${#head} >= 7 )); then
      branch=${head[1,7]}
    fi
    branch=${branch//\%/%%}
  fi

  # 4. Assemble prompt
  local out="${__p_shell}${label}"
  if [[ -n $branch ]]; then
    out+="${__p_path_to_git}${branch}"
    if [[ -n $dur ]]; then
      out+="${__p_git_to_tim}${dur}${__p_tim_end}"
    else
      out+="${__p_git_end}"
    fi
  else
    if [[ -n $dur ]]; then
      out+="${__p_path_to_tim}${dur}${__p_tim_end}"
    else
      out+="${__p_path_end}"
    fi
  fi

  if (( exit_status == 0 )); then
    PROMPT="${out}${__p_arrow_ok}"
  else
    PROMPT="${out}${__p_arrow_err}"
  fi
}

autoload -Uz add-zsh-hook
add-zsh-hook preexec _prompt_preexec
add-zsh-hook precmd _prompt_precmd

# ---- ported from the Windows PowerShell profile ----

# gx: add everything, commit, push
gx() {
  if [ $# -eq 0 ]; then
    print -u2 "Usage: gx <commit message>"
    return 1
  fi
  git add . && git commit -m "$*" && git push
}

# killport: the Windows `fuser` helper, renamed so it does not shadow /usr/bin/fuser
killport() {
  local port=$1
  if [ -z "$port" ]; then
    print -u2 "Usage: killport <port>"
    return 1
  fi
  local pids
  pids=$(ss -lptnH "sport = :$port" 2>/dev/null | grep -oP 'pid=\K[0-9]+' | sort -u)
  if [ -z "$pids" ]; then
    print "No process listening on port $port."
    return 0
  fi
  for p in ${(f)pids}; do
    print "Killing $(ps -p $p -o comm= 2>/dev/null) (pid $p) on port $port..."
    kill -9 "$p" 2>/dev/null
  done
  print "Port $port is now free."
}
