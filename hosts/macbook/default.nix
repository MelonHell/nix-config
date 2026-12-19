{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:

let
  system = pkgs.stdenv.hostPlatform.system;
  kait2enPkgs = inputs.kait2en.packages.${system};
  kait2enBasePkgs = inputs.kait2en.inputs.nixpkgs.legacyPackages.${system};
  kait2enKernel = kait2enPkgs.kernel;
  kait2enModules = lib.filter lib.isDerivation (
    lib.attrValues (inputs.kait2en.lib.${system}.kernelModulesFor kait2enKernel)
  );
in
{
  imports = [
    ./hardware-configuration.nix
    ../../system
    ../../system/btrfs-compression.nix
    ../../home/nixos.nix
    inputs.kait2en.nixosProfiles.macbookpro16-1
    inputs.nix-sequoia.nixosModules.sequoia
    inputs.nix-index-database.nixosModules.default
    inputs.nix-obtainium.nixosModules.default
    inputs.home-manager.nixosModules.home-manager
  ];

  # Pull the KaiT2en kernel, out-of-tree modules, and apps from KaiT2en's pinned
  # nixpkgs so they hit https://nix.channings.me instead of recompiling on every
  # main nixpkgs bump, while keeping all desktop/userspace packages on the shared nixpkgs.
  hardware.kait2en = {
    kernelPackages = kait2enBasePkgs.linuxPackagesFor kait2enKernel;
    modulePackages = kait2enModules;
    gpuRuntimePm.package = kait2enPkgs.gpu-runtime-pm;
    wireless.package = kait2enPkgs.wireless;
    thunderbolt.package = kait2enPkgs.thunderbolt;
    i915.package = kait2enPkgs.i915;
    gpuControl.hybridPackage = kait2enPkgs.t2-hybrid-gpu-control;
    # Apple proprietary Broadcom Wi-Fi firmware lives in /lib/firmware/brcm/ (outside this public repo).
  };

  boot.loader.systemd-boot = {
    enable = true;
    configurationLimit = 5;
    editor = true;
  };
  boot.loader.efi.canTouchEfiVariables = true;

  # PC-style bottom row: [Ctrl] [Fn] [Super] [Alt] [Space] [RightAlt] [RightSuper].
  boot.extraModprobeConfig = ''
    options t2hid swap_fn_leftctrl=1 swap_opt_cmd=1
  '';

  # Turn on the keyboard backlight in initrd so keys are visible during LUKS passphrase entry (max_brightness = 14660).
  boot.initrd.services.udev.rules = ''
    ACTION=="add", SUBSYSTEM=="leds", KERNEL==":white:kbd_backlight", ATTR{brightness}="6000"
  '';

  # Skip continuous background screen replay on laptop hardware (saves battery and keeps dGPU asleep).
  programs.gpu-screen-recorder.ui.enable = false;

  zramSwap.enable = true;

  nixpkgs.overlays = [ inputs.self.overlays.default ];

  programs.nh.flake = "/home/melonhell/config";
  services.btrfs.autoScrub = {
    enable = true;
    fileSystems = [ "/" ];
  };

  services = {
    t2-touchbar = {
      users = [ "melonhell" ];
      package = kait2enPkgs.t2-touchbar;
    };
    t2-touchid = {
      bindUser = "melonhell";
      package = kait2enPkgs.t2-touchid;
    };
    t2-ave.package = kait2enPkgs.t2-ave;
    t2-airshare.package = kait2enPkgs.t2-airshare;
    t2-debug.package = kait2enPkgs.t2-debug;
    t2-dfr-creator.package = kait2enPkgs.t2-dfr-creator;
    t2-drop.package = kait2enPkgs.t2-drop;
    t2-fan-control.package = kait2enPkgs.t2-fan-control;
    t2-force-click.package = kait2enPkgs.t2-force-click;
    t2-journal.package = kait2enPkgs.t2-journal;
    t2-kbd-backlight.package = kait2enPkgs.t2-kbd-backlight;
    t2-power-explorer.package = kait2enPkgs.t2-power-explorer;
    t2-power-tune.package = kait2enPkgs.t2-power-tune;
    t2-smc-control.package = kait2enPkgs.t2-smc-control;
    t2-zone-power.package = kait2enPkgs.t2-zone-power;
    t2bce-audio-dsp.package = kait2enPkgs.t2-dsp;
  };

  networking = {
    hostName = "macbook";
    networkmanager.wifi.scanRandMacAddress = false;
  };
  time.hardwareClockInLocalTime = false;

  services.openssh = {
    enable = true;
    ports = [ 22 ];
    settings = {
      AllowUsers = [ "melonhell" ];
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  users.users.melonhell = {
    isNormalUser = true;
    extraGroups = [
      "wheel"
      "uinput"
      "networkmanager"
      "video"
      "audio"
      config.programs.ydotool.group
    ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [
      "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQCIp/ebczwd39uH2zuAQPkBKnws6piaojxGDs6D4176jpIbrtBHtUQDOBc47HLawk+nkvCJbtSRn7qkCRVCaxr+a7KbCzMBkPx5pvoU9WFzyOi2jQtD9zHP8XD26qPyWvs0SwZmP5NyOcz3EghUs1hEXCPwSsN4qBW+qOzq5Pu5lLsAvEZPQQiSIFOSHpfTpydSvT7LYuh0WeirEA6fQM2A4hjaJ6WQ3baG2kB2G7+od32x0N7kdM37u6WHo3QwX5MWEFOJt/qocmSbHdmj7HqZDWhDfOX97hG3J69w+PRJIhgswdiIUdFhQmKPmcaF4TJ3nJtKFKzSnswCYuNOuIfN MelonHell Main SSH"
    ];
  };

  nix.settings = {
    trusted-users = [
      "root"
      "@wheel"
    ];
    substituters = lib.mkForce [
      "https://mirror.yandex.ru/nixos/"
      "https://cache.nixos.org/"
      "https://cache.numtide.com"
      "https://nix.channings.me"
    ];
    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      "garage:JZet/fsItH8cJ6SKLci1+BuMIQGDfZSa/8GxGpKcxss="
    ];
  };

  nix.obtainium = {
    enable = true;
    flake = inputs.self;
  };

  home-manager.users.melonhell = {
    imports = [ ../../home ];

    programs.plasma = {
      kscreenlocker = {
        autoLock = true;
        timeout = 10;
        lockOnResume = true;
      };
      powerdevil = {
        AC = {
          autoSuspend.action = "nothing";
          turnOffDisplay = {
            idleTimeout = 600;
            idleTimeoutWhenLocked = "immediately";
          };
          whenLaptopLidClosed = "sleep";
          inhibitLidActionWhenExternalMonitorConnected = true;
        };
        battery = {
          autoSuspend = {
            action = "sleep";
            idleTimeout = 900;
          };
          turnOffDisplay = {
            idleTimeout = 300;
            idleTimeoutWhenLocked = "immediately";
          };
          dimDisplay = {
            enable = true;
            idleTimeout = 120;
          };
          whenLaptopLidClosed = "sleep";
          powerProfile = "balanced";
        };
        lowBattery = {
          autoSuspend = {
            action = "sleep";
            idleTimeout = 300;
          };
          turnOffDisplay = {
            idleTimeout = 120;
            idleTimeoutWhenLocked = "immediately";
          };
          dimDisplay = {
            enable = true;
            idleTimeout = 60;
          };
          whenLaptopLidClosed = "sleep";
          powerProfile = "powerSaving";
        };
      };
    };
  };

  system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;
  system.stateVersion = "26.11";
}
