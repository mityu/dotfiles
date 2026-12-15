{
  pkgs,
  lib,
  inputs,
  username,
  config,
  ...
}:
let
  uutils-coreutils = import ./pkgs/uutils-coreutils.nix { inherit pkgs; };
  override-coreutils = config.feat.hardware == "laptop-hp-envy";
  vimExtraPackages = with pkgs; [
    actionlint
    bash-language-server
    cmake-language-server
    # rocqPackages.rocq-lsp
    efm-langserver
    fish-lsp
    gopls
    haskell-language-server
    lua-language-server
    nixd
    ocamlPackages.ocaml-lsp
    rust-analyzer
    texlab
    tinymist
    typescript
  ];
  update-nix-bash =
    let
      feat = config.feat;
      build-target =
        if feat.platformName == "darwin" then
          feat.platformName
        else
          "${feat.hardware}-${feat.platformName}";
      scriptFile = pkgs.replaceVars ./update-nix.templ { inherit build-target; };
    in
    pkgs.writeShellScriptBin "update-nix" (builtins.readFile scriptFile);
in
{
  imports = [
    ./pkgs/vim-overlay.nix
    ./pkgs/vim-wrapper.nix
    ./pkgs/sping.nix
  ];

  nixpkgs.overlays = [
    inputs.neovim-nightly-overlay.overlays.default
  ];

  nixpkgs.config.permittedInsecurePackages =
    lib.warn
      ''
        Firefox ESR 140 (the "firefox-esr-140-bin-unwrapped-140.17.0esr" package), which is deprecated at 2026/10/13,
        is marked as "permittedInsecurePackages".
        Remove this as soon as zotero updates its firefox.
      ''
      [
        "firefox-esr-140-bin-unwrapped-140.17.0esr"
      ];

  programs.home-manager.enable = true;

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };

  home.username = "${username}";

  home.packages =
    with pkgs;
    [
      # act
      # actionlint
      # ffmpeg
      ast-grep
      bat
      bottom
      btop
      cmake
      comma
      curl
      deno
      eza
      fd
      gauche
      gh
      gh-dash
      ghc
      ghq
      go
      htop
      hyperfine
      jq
      # libgcc  # FIXME: I don't know why but this cause build failure on darwin.
      license-generator
      llvmPackages.mlir
      lstr
      lua
      ninja
      nixfmt
      ocaml
      ocamlPackages.ocamlformat
      opam
      # p7zip
      # pstree
      ripgrep
      rlwrap
      satysfi
      satyrographos
      serie
      shellcheck
      skim
      stylua
      sping
      tdf
      tlrc
      tokei
      typst
      vhs
      vim-startuptime
      vimPlugins.vim-themis
      with-shell
      yazi
      yq-go
      zellij
      (writeShellScriptBin "gpg-test" "gpg --clearsign <<<'test'")
      update-nix-bash
    ]
    ++ lib.optional (!override-coreutils) (lib.hiPrio uutils-coreutils)
    ++ lib.optionals override-coreutils (
      let
        uutils = with pkgs; [
          uutils-coreutils-noprefix
          uutils-diffutils
          uutils-findutils
          uutils-procps
        ];
      in
      map (v: lib.hiPrio v) uutils
    )
    ++ (with pkgs.haskellPackages; [
      (if pkgs.stdenv.hostPlatform.isDarwin then lib.hiPrio cabal-install else cabal-install)
      stack
    ]);

  programs.myvim = {
    enable = true;
    extraPackages = vimExtraPackages;
  };
  programs.neovim = {
    enable = true;
    extraPackages = vimExtraPackages;
    sideloadInitLua = true;
  };
}
