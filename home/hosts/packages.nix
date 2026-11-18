{ pkgs, ... }:

with pkgs;
[
  bat
  curl
  networkmanager
  darktable
  entr
  fd
  feh
  fzf
  htop
  jq
  krita
  # Calibri-metric font so Office documents render correctly
  carlito
  libreoffice
  nixfmt-rfc-style
  nmap
  nvimpager
  parallel
  pass
  ripgrep
  setxkbmap
  silver-searcher-ng
  sops
  sshfs
  # stremio
  teams-for-linux
  tldr
  tree
  unzip
  vimPlugins.vim-plug
  vscode
  wget
  godot_4
]
