{ lib, ... }:
{
  # Imported by every module that reads it; the module system deduplicates the import.
  options.sequoia.enable = lib.mkEnableOption "the Sequoia desktop" // {
    default = true;
  };
}
