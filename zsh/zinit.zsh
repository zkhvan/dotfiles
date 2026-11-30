# zsh/zinit.zsh

export KZ_SOURCE="${KZ_SOURCE} -> zinit.zsh {"

local man1="${ZINIT[MAN_DIR]}/man1"

# ----------------------------------------------------------------------------
# Docker
# ----------------------------------------------------------------------------

# zinit lucid has'docker' for \
  # as'completion' is-snippet \
  # 'https://github.com/docker/cli/blob/master/contrib/completion/zsh/_docker' \
  # \
  # as'completion' is-snippet \
  # 'https://github.com/docker/compose/blob/master/contrib/completion/zsh/_docker-compose' \
  # \
  # from'gh-r' as'program' \
  # 'jesseduffield/lazydocker' \

# ----------------------------------------------------------------------------
# Git
# ----------------------------------------------------------------------------

zinit lucid as'program' for \
  pick"${ZPFX}/bin/git-*" src'etc/git-extras-completion.zsh' \
  make"PREFIX=${ZPFX}" \
  'tj/git-extras'

# ----------------------------------------------------------------------------
# FZF and friends
# ----------------------------------------------------------------------------

# Binary release in archive, from GitHub-releases page.
# After automatic unpacking it provides program "fzf".
! __kz_has fzf && zinit lucid from'gh-r' as'program' for \
  'junegunn/fzf'

export forgit_ignore='fgi'
export forgit_checkout_file='gcof'
export FORGIT_GI_REPO_LOCAL="${XDG_DATA_HOME}/forgit/gi/repos/dvcs/gitignore"
# Use readable gray for relative timestamps in forgit.
export FORGIT_LOG_FORMAT='%C(auto)%h%d %s %C(246)%cr%Creset'
# Prefer the source-built diffnav with useUserDeltaTheme support over Homebrew.
[[ -x "$HOME/go/bin/diffnav" ]] && path=("$HOME/go/bin" $path)
# Render previews with delta, but pass raw diffs to diffnav on Enter.
if __kz_has diffnav; then
  export FORGIT_PREVIEW_PAGER='delta --paging=never'
  export FORGIT_DIFF_PAGER='cat'
  export FORGIT_SHOW_PAGER='cat'
  export FORGIT_ENTER_PAGER='diffnav'
  # Open the whole commit instead of upstream's intermediate file selector.
  export FORGIT_LOG_FZF_OPTS='--bind="enter:execute(echo {} | grep -Eo [a-f0-9]+ | head -1 | xargs git show --color=never -U10 | diffnav)"'
fi
# fzf-git -- `` compl for git commands
zinit lucid for \
  'wfxr/forgit' \
  'torifat/npms'

# zinit light 'Aloxaf/fzf-tab'

# ----------------------------------------------------------------------------
# Misc
# ----------------------------------------------------------------------------

export _ZO_DATA="${XDG_DATA_HOME}/zoxide"

# no wait, want programs available so i can type before prompt ready
zinit lucid from'gh-r' as'program' for \
  mv'bat* -> bat' pick'bat/bat' \
  atclone'cp -vf bat/bat.1 $ZPFX/share/man/man1' atpull'%atclone' \
  '@sharkdp/bat' \
  \
  pick'delta*/delta' \
  atload'export GIT_PAGER="delta --dark"' \
  'dandavison/delta' \
  \
  mv'fd* -> fd' pick'fd/fd' \
  atclone'cp -vf fd/fd.1 $ZPFX/share/man/man1' atpull'%atclone' \
  '@sharkdp/fd' \
  \
  mv'nvim-ctrl* -> nvctl'   'chmln/nvim-ctrl'   \
  mv'shfmt* -> shfmt'       '@mvdan/sh'         \
  \
  mv'zoxide* -> zoxide' \
  atload'eval "$(zoxide init --no-aliases zsh)" && alias j=__zoxide_z && alias ji=__zoxide_zi' \
  'ajeetdsouza/zoxide' \

# ----------------------------------------------------------------------------
# mise -- runtime version manager
# ----------------------------------------------------------------------------

# pick the release asset matching this OS/arch
local mise_bpick="" mise_arch="$(uname -m)"
[[ $DOTFILES_OS == "Linux" ]] && {
  mise_bpick="*-linux-x64.tar.gz"
  [[ $mise_arch == "aarch64" || $mise_arch == "arm64" ]] && mise_bpick="*-linux-arm64.tar.gz"
}
[[ $DOTFILES_OS == "Darwin" ]] && {
  mise_bpick="*-macos-x64.tar.gz"
  [[ $mise_arch == "arm64" ]] && mise_bpick="*-macos-arm64.tar.gz"
}
# no lucid / no wait -- want mise active before the prompt is ready
zinit ice from'gh-r' as'program' bpick"$mise_bpick" \
  pick'mise/bin/mise' \
  atclone"cp -vf **/*.1 \"$man1\"" \
  atpull'%atclone' \
  atload'eval "$(mise activate zsh)"'
zinit light 'jdx/mise'

zinit lucid for \
  'OMZP::cp' \
  'OMZP::extract' \
  trigger-load'!man' 'OMZP::colored-man-pages'

# ----------------------------------------------------------------------------
# Completion
# ----------------------------------------------------------------------------

# In-line best history match suggestion
# don't suggest lines longer than
export ZSH_AUTOSUGGEST_BUFFER_MAX_SIZE=78
# as of v4.0 use ZSH/zpty module to async retrieve
export ZSH_AUTOSUGGEST_USE_ASYNC=1
# Removed forward-char
export ZSH_AUTOSUGGEST_ACCEPT_WIDGETS=(vi-end-of-line)
export ZSH_AUTOSUGGEST_STRATEGY=(history completion)
export ZSH_AUTOSUGGEST_MANUAL_REBIND=1

zinit lucid wait for \
  atload'_zsh_autosuggest_start && bindkey "^n" autosuggest-accept' \
  'zsh-users/zsh-autosuggestions' \
  \
  blockf atpull'zinit creinstall -q .' \
  'zsh-users/zsh-completions'

# ----------------------------------------------------------------------------
# Syntax last, and compinit before it
# ----------------------------------------------------------------------------

# don't add wait, messes with zsh-autosuggest
zinit lucid atinit"ZINIT[COMPINIT_OPTS]=-C; zicompinit; zicdreplay" for \
  'zdharma-continuum/fast-syntax-highlighting'

KZ_SOURCE="${KZ_SOURCE} }"
