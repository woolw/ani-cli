{
  description = "ani-cli (woolw's patches) - standalone build/dev flake";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" "x86_64-darwin" "aarch64-darwin" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;

      mkAniCli = pkgs:
        pkgs.stdenvNoCC.mkDerivation (finalAttrs: {
          pname = "ani-cli";
          version = "2026-10-24T173436";

          src = ./.;

          nativeBuildInputs = [ pkgs.makeWrapper ];

          # tools the script shells out to directly (curl/curl-impersonate for
          # the anidb.app + Cloudflare fallback chain, ffmpeg/aria2 for
          # downloads)
          runtimeInputs = with pkgs; [
            gnugrep
            gnused
            curl
            curl-impersonate
            fzf
            ffmpeg
            aria2
          ];

          # players: prefer whatever's already on the system PATH, only fall
          # back to the nixpkgs mpv if none is found (--suffix, not --prefix)
          players = [ pkgs.mpv ];

          installPhase = ''
            runHook preInstall

            install -Dm755 ani-cli $out/bin/ani-cli
            wrapProgram $out/bin/ani-cli \
              --prefix PATH : ${pkgs.lib.makeBinPath finalAttrs.runtimeInputs} \
              --suffix PATH : ${pkgs.lib.makeBinPath finalAttrs.players}

            runHook postInstall
          '';

          meta = {
            description = "Cli tool to browse and play anime (woolw's patched fork)";
            homepage = "https://git.woolw.dev/woolw/ani-cli";
            license = pkgs.lib.licenses.gpl3Plus;
            platforms = pkgs.lib.platforms.unix;
            mainProgram = "ani-cli";
          };
        });
    in {
      packages = forAllSystems (system: {
        default = mkAniCli (import nixpkgs { inherit system; });
      });

      devShells = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in {
          default = pkgs.mkShell {
            packages = (mkAniCli pkgs).runtimeInputs ++ [ pkgs.mpv pkgs.git ];
          };
        });
    };
}
