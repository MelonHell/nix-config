{ username }:
{ config, ... }:
let
  renderNode = "/dev/dri/renderD128";
  # Select the RX 5700 even if the host assigns it a different DRM minor.
  hostRenderNode = "/dev/dri/by-path/pci-0000:12:00.0-render";
in
{
  containers.avm2 = {
    bindMounts.${renderNode} = {
      hostPath = hostRenderNode;
      isReadOnly = false;
    };

    allowedDevices = [
      {
        node = hostRenderNode;
        modifier = "rw";
      }
    ];

    config = { pkgs, ... }: {
      hardware.graphics.enable = true;
      environment.systemPackages = [ pkgs.blender ];
      users.groups.render.gid = config.users.groups.render.gid;
      users.users.${username}.extraGroups = [ "render" ];
    };
  };
}
