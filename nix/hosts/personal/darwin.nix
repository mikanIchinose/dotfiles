{
  # pkgs,
  # username,
  ...
}:
{
  # 個人Mac固有の nix-darwin 設定
  homebrew.brews = [
    "bazel"
  ];
  homebrew.casks = [
    "brave-browser"
    "google-chrome"
    "slack"
    "google-drive"
    "tailscale-app"
  ];
  # homebrew.masApps = {
  #   Keynote = 361285480;
  # };
}
