# modules/nix-settings.nix — comportamento do proprio Nix
{ pkgs, ... }:

{
  # Flakes + comando novo 'nix'
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Otimizacao do store (deduplica arquivos identicos por hardlink)
  nix.settings.auto-optimise-store = true;

  # Garbage collection automatico — impede o /nix/store de crescer sem fim.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 3d";
  };


  # -------------------------------------------------------------------
  # ZRAM + Sintonia de Kernel para 8 GB de RAM
  # Cria swap comprimida na propria RAM (zstd) antes de tocar no SSD.
  # -------------------------------------------------------------------
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 100;
    priority = 100;
  };

  boot.kernel.sysctl = {
    "vm.swappiness" = 150;          # Prioriza comprimir paginas na ZRAM em vez de descartar cache
    "vm.page-cluster" = 0;          # ZRAM e RAM (acesso aleatorio), dispensa read-ahead de disco
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
  };


  # Pacotes unfree liberados (vscode, etc.)
  nixpkgs.config.allowUnfree = true;

  # -------------------------------------------------------------------
  # nix-ld: faz binarios dinamicos "de fora do Nix" funcionarem.
  # Resolve o classico 'libstdc++.so.6: cannot open shared object file'
  # que aparece com wheels do pip/uv (pyzmq, numpy, torch), toolchains
  # do rustup, etc. Sem isso voce teria que patchar LD_LIBRARY_PATH em
  # cada projeto.
  # -------------------------------------------------------------------
  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    stdenv.cc.cc.lib   # libstdc++
    zlib
    zstd
    openssl
    curl
    glib
    util-linux
    glibc
    # graficos / libs que wheels cientificas as vezes pedem
    libGL
    libX11
    libXext
    libXrender
    libXi
    fontconfig
    freetype
  ];

  # -------------------------------------------------------------------
  # direnv + nix-direnv: ao entrar numa pasta de projeto com .envrc
  # contendo 'use flake', o ambiente de dev carrega sozinho (sem
  # precisar rodar 'nix develop' na mao). nix-direnv adiciona cache,
  # deixando a entrada quase instantanea depois da primeira vez.
  # -------------------------------------------------------------------
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Nerd Font — necessaria para o logo do NixOS no prompt.
  fonts.packages = with pkgs; [ nerd-fonts.jetbrains-mono ];

  # -------------------------------------------------------------------
  # Prompt do bash com o logo do NixOS (precisa de Nerd Font no
  # terminal). O 'if' impede que o prompt vaze para containers
  # distrobox, que definem $CONTAINER_ID.
  # -------------------------------------------------------------------
  programs.bash.promptInit = ''
    if [ -z "$CONTAINER_ID" ]; then
      nix_icon=$(printf '\u2744\ufe0f')   # ❄️
      PS1='\n''${nix_icon} \[\e[1;32m\][\u@\h:\w]\$\[\e[0m\] '
    fi
  '';
}
