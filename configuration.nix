# /etc/nixos/configuration.nix
{ config, pkgs, ... }:

let
  fallout = pkgs.fetchFromGitHub {
    owner = "shvchk";
    repo = "fallout-grub-theme";
    rev = "80734103d0b48d724f0928e8082b6755bd3b2078";
    sha256 = "sha256-7kvLfD6Nz4cEMrmCA9yq4enyqVyqiTkVZV5y4RyUatU=";
  };

  unstable = import <nixpkgs-unstable> {
    config.allowUnfree = true;
    config.android_sdk.accept_license = true;

  };

  ghostc = pkgs.callPackage ./ghostc.nix {};

  markdownlint = pkgs.stdenv.mkDerivation {
    name = "markdownlint-1.0";
    unpackPhase = "true";
    buildInputs = [ unstable.markdownlint-cli2 ];
    installPhase = ''
      mkdir -p $out/bin
      ln -s ${unstable.markdownlint-cli2}/bin/markdownlint-cli2 $out/bin/markdownlint
    '';
  };
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      /home/slowking/Github/workstation/nixos # the web services, a repo of its own
    ];

  boot.loader = {
    efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot/efi";
    };
    grub = {
      efiSupport = true;
      device = "nodev";
      theme = fallout;
      useOSProber = true;
    };
    timeout = 10;
  };

  boot.kernelPackages = pkgs.linuxPackages_latest;

  # Compressed swap in RAM, used before the SSD swap partition (which stays as
  # overflow at its default negative priority). Saves SSD wear when RAM is full.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
    priority = 100;
  };

  # Tuning for zram: swapping to it is far cheaper than re-reading files from
  # the SSD, so prefer it, skip swap readahead, and start reclaiming earlier.
  boot.kernel.sysctl = {
    "vm.swappiness" = 180;
    "vm.page-cluster" = 0;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
  };

  networking.hostName = "nixos";

  networking.networkmanager.enable = true;

  # Allow minikube's docker-driver bridge network to reach the local Vault
  # dev server (127.0.0.1/host.docker.internal are Docker Desktop-only, so
  # pods running with hostNetwork reach the host via this bridge subnet).
  networking.firewall.extraCommands = ''
    iptables -A nixos-fw -p tcp --dport 8200 -s 192.168.49.0/24 -j nixos-fw-accept
  '';
  networking.firewall.extraStopCommands = ''
    iptables -D nixos-fw -p tcp --dport 8200 -s 192.168.49.0/24 -j nixos-fw-accept || true
  '';
  # SSH server: password login from any host that can reach this machine.
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PasswordAuthentication = true;
      KbdInteractiveAuthentication = true;
      PermitRootLogin = "no";
    };
  };

  time.timeZone = "Europe/Tirane";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "sq_AL.UTF-8";
    LC_IDENTIFICATION = "sq_AL.UTF-8";
    LC_MEASUREMENT = "sq_AL.UTF-8";
    LC_MONETARY = "sq_AL.UTF-8";
    LC_NAME = "sq_AL.UTF-8";
    LC_NUMERIC = "sq_AL.UTF-8";
    LC_PAPER = "sq_AL.UTF-8";
    LC_TELEPHONE = "sq_AL.UTF-8";
    LC_TIME = "sq_AL.UTF-8";
  };

  services.xserver.enable = true;
  services.displayManager.sddm.enable = true;
  services.desktopManager.plasma6.enable = true;

  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  services.printing.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  users.users.slowking = {
    isNormalUser = true;
    description = "slowking";
    extraGroups = [ "networkmanager" "wheel" "docker" ];
    packages = with pkgs; [
      kdePackages.kate
    ];
  };

  services.displayManager.autoLogin.enable = true;
  services.displayManager.autoLogin.user = "slowking";
  programs.firefox.package = unstable.firefox;
  programs.firefox.enable = true;
  nixpkgs.config.allowUnfree = true;

  fonts.packages = with pkgs; [
     nerd-fonts.fira-code
     nerd-fonts.droid-sans-mono
     nerd-fonts.noto
     nerd-fonts.hack
     nerd-fonts.ubuntu
  ];

  environment.systemPackages = with pkgs; [
    # LSPs
    unstable.rust-analyzer
    unstable.nil
    unstable.stylua
    unstable.gopls
    unstable.typescript-language-server
    unstable.pyright
    unstable.bash-language-server
    unstable.lua-language-server

    # Docker
    unstable.docker
    unstable.nvidia-container-toolkit

    # Podman
    unstable.podman

    # Kubernetes
    (wrapHelm kubernetes-helm {
      plugins = with pkgs.kubernetes-helmPlugins; [
        helm-secrets
        helm-diff
        helm-s3
        helm-git
      ];
    })
    kubectl
    minikube
    kubebuilder

    # Vault
    pkgs.vault-bin

    # Terraqform
    pkgs.terraform

    # Linter
    markdownlint
    unstable.markdownlint-cli2

    # Formatters
    unstable.prettierd
    unstable.gotools # goimports
    unstable.nixfmt

    killall
    vim
    jq
    ripgrep
    wget
    inetutils
    spotify
    unstable.discord
    obsidian
    unstable.neovim
    unstable.tree-sitter # CLI, builds parsers for nvim-treesitter
    (pkgs.callPackage ./codex-bin.nix {})
    git
    gh
    fastfetch
    sl
    lolcat
    tree

    # C / C++
    valgrind
    gcc
    emscripten
    clang
    unstable.clang-tools
    gnumake
    cmake
    bear
    ninja
    gdb
    pkg-config
    openssl
    sdl3

    # Rust toolchain
    unstable.rustc
    unstable.rustup
    unstable.cargo
    unstable.rustfmt
    unstable.clippy
    unstable.protoc-gen-rust-grpc

    # Go
    unstable.go
    unstable.protoc-gen-go
    unstable.protoc-gen-go-grpc
    unstable.go-swag

    # GRPC
    grpc-tools

    # Nodejs
    nodejs
    unstable.bun

    # Python
    python3

    # Java
    jdk21 

    # Haskell
    # ghc
    # cabal-install
    # haskell-language-server

    # Clipboard Provider
    xclip

    # Zsh extensions
    pkgs.zsh
    pkgs.zsh-completions
    pkgs.zsh-powerlevel10k
    pkgs.zsh-syntax-highlighting
    pkgs.zsh-history-substring-search

    # Ghostty (if available)
    pkgs.ghostty

    # Terminal pretty
    ghostc
    cmatrix
    btop-cuda

    # handy helper to prefetch git repos
    pkgs.nix-prefetch-git

    # CyberSec
    ghidra
    gobuster
    nmap
    nikto
    burpsuite
    sqlmap
    hashcat
    tcpdump
    ethtool

    # ntfs support for USB
    ntfs3g

    # DB and cache
    postgresql
    pgadmin4
    redis
    valkey
    redisinsight

    # gamedev
    unityhub

    # mobile-dev
    # unstable.android-studio

    # MISC
    zip
    unzip
    ant
    age
    sops
    awscli2
    anydesk
    unixODBC
    gpu-screen-recorder-gtk
    ffmpeg
  ];

  system.stateVersion = "25.05";

  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  hardware.graphics = { enable = true; };

  services.xserver.videoDrivers = ["nvidia"];
  hardware.nvidia = {
    modesetting.enable = true;
    powerManagement.enable = true;
    powerManagement.finegrained = false;
    open = true;
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.latest;
  };

  programs.gpu-screen-recorder.enable = true;

  users.defaultUserShell = pkgs.zsh;
  environment.shells = with pkgs; [ zsh ];
  programs.zsh = {
    enable = true;
    promptInit = "source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
    syntaxHighlighting.enable = true;
    autosuggestions.enable = true;
    interactiveShellInit = "source ${pkgs.zsh-history-substring-search}/share/zsh-history-substring-search/zsh-history-substring-search.zsh";
  };

  xdg.terminal-exec = {
    enable = true;
    settings = {
      default = [ "com.mitchellh.ghostty.desktop" ];
    };
  };

  programs.steam.enable = true;
  services.devmon.enable = true;
  services.gvfs.enable = true;
  services.udisks2.enable = true;
  boot.supportedFilesystems = [ "ntfs" ];

  virtualisation.libvirtd.enable = true;
  programs.virt-manager.enable = true;

  # Prevent KVM kernel modules from loading
  # boot.blacklistedKernelModules = [ "kvm" "kvm-amd" ];

  hardware.nvidia-container-toolkit.enable = true;

  # dockerd's own "--gpus" capability probe shells out to nvidia-container-cli
  # directly (not through the nvidia-container-runtime shim below), so it
  # needs to be reachable on the daemon's PATH.
  virtualisation.docker.extraPackages = [ pkgs.libnvidia-container ];

  # Stable channel's dockerd (27.5.1) never registers the builtin nvidia
  # device-driver capability that "--gpus"/compose's capabilities:[gpu]
  # need, even with nvidia-container-cli reachable. Run the same engine
  # version already used for the CLI in environment.systemPackages.
  virtualisation.docker.package = unstable.docker;

  # Force CDI mode: the nixpkgs-pinned nvidia-container-toolkit and
  # libnvidia-container versions disagree on a --cuda-compat-mode flag in
  # legacy mode, which crashes container startup. CDI mode skips that call
  # entirely and reuses the CDI spec hardware.nvidia-container-toolkit
  # already generates on boot.
  environment.etc."nvidia-container-runtime/config.toml".text = ''
    disable-require = true
    supported-driver-capabilities = "compat32,compute,display,graphics,ngx,utility,video"
    [nvidia-container-cli]
    environment = []
    ldconfig = "@${pkgs.glibc}/bin/ldconfig"
    load-kmods = true
    no-cgroups = false
    path = "${pkgs.libnvidia-container}/bin/nvidia-container-cli"
    [nvidia-container-runtime]
    mode = "cdi"
    runtimes = ["docker-runc", "runc", "crun"]
    [nvidia-container-runtime-hook]
    path = "${pkgs.nvidia-container-toolkit.tools}/bin/nvidia-container-runtime-hook"
    skip-mode-detection = false
    [nvidia-ctk]
    path = "${pkgs.nvidia-container-toolkit}/bin/nvidia-ctk"
  '';

  virtualisation.docker = {
    enable = true;

    daemon.settings = {
      insecure-registries = [
        "registry.gentoo.lan"
      ];
      default-runtime = "nvidia";
      runtimes.nvidia = {
        path = "${pkgs.nvidia-container-toolkit.tools}/bin/nvidia-container-runtime";
        runtimeArgs = [];
      };
    };
  };

  virtualisation.podman = {
    enable = true;
    dockerCompat = false;
  };

  virtualisation.virtualbox.host.enable = true;
  users.extraGroups.vboxusers.members = [ "slowking" ];
  virtualisation.virtualbox.host.enableExtensionPack = true;

  # temporary
  networking.hosts = {
    "192.168.1.25" = [
      "gentoo.lan"
      "grafana.gentoo.lan"
      "argocd.gentoo.lan"
      "whoami.gentoo.lan"
      "registry.gentoo.lan"
    ];
    "127.0.0.1" = [
      "shfa.globaleaks.local"
    ];
  };

  services.tailscale = {
    enable = true;
    # Enable tailscale at startup

    # If you would like to use a preauthorized key
    #authKeyFile = "/run/secrets/tailscale_key";

  };

}

