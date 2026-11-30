# Diffnav with Tomorrow Night

Diff content uses Git's delta configuration via `ui.useUserDeltaTheme`.
The surrounding UI uses OneHalfDark; Tomorrow Night is not a built-in diffnav UI theme.

## Install

The Homebrew 0.13.1 release does not support `useUserDeltaTheme`. Until a release
includes it, install this tested upstream revision (requires Go 1.26+):

```sh
GOBIN="$HOME/go/bin" go install github.com/dlvhdr/diffnav@8b74a2178350c84a7ac5cd8600d5c733ed2d0f48
```

Ensure `$HOME/go/bin` precedes Homebrew in PATH (`command -v diffnav`).
Run the dotfiles symlink bootstrap to link this directory to `~/.config/diffnav`.

The Tomorrow Night TextMate theme is tracked in `bat/themes/Tomorrow-Night.tmTheme`.
After linking the bat configuration, rebuild the theme cache:

```sh
bat cache --build
delta --list-syntax-themes | grep Tomorrow-Night
```

Theme source: https://github.com/chriskempson/tomorrow-theme/blob/master/textmate/Tomorrow-Night.tmTheme

The existing delta `zebra-dark` feature still controls added/removed background
colors; Tomorrow Night controls syntax foreground colors. Unified view is the
default; press `s` to toggle side-by-side.
