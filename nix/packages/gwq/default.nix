{
  lib,
  buildGoModule,
  fetchFromGitHub,
}:

buildGoModule rec {
  pname = "gwq";
  version = "0.2.0";

  src = fetchFromGitHub {
    owner = "d-kuro";
    repo = "gwq";
    rev = "v${version}";
    hash = "sha256-d6wr8FvUDfJDE0wsM6bM7AG0KAz9XO5u3dFZYZMFwQ8=";
  };

  vendorHash = "sha256-vohsfS3P15c6RpBPvQQ7y8ulHa5QfBkd9rK7jEtIOis=";

  subPackages = [ "cmd/gwq" ];

  meta = with lib; {
    description = "Git worktree manager with fuzzy finder";
    homepage = "https://github.com/d-kuro/gwq";
    license = licenses.asl20;
    mainProgram = "gwq";
  };
}
