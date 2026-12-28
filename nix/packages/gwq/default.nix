{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:

buildGoModule rec {
  pname = "gwq";
  version = "0.2.2";

  src = fetchFromGitHub {
    owner = "d-kuro";
    repo = "gwq";
    rev = "v${version}";
    hash = "sha256-kajCqyIBcAjE7H0w9wAfN0iBZwReI+v5RmCBzxYn06A=";
  };

  vendorHash = "sha256-m4mS8bJ0QH0efEncd1Nzqtm5+1k/84ZQogJkaqU+b4A=";

  subPackages = [ "cmd/gwq" ];

  meta = with lib; {
    description = "Git worktree manager with fuzzy finder";
    homepage = "https://github.com/d-kuro/gwq";
    license = licenses.asl20;
    mainProgram = "gwq";
  };
}
