{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
  inputs.flake-utils.url = "github:numtide/flake-utils";

  outputs = { nixpkgs, flake-utils, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};

        # The Gemfile says `gemspec`, so Gemfile.lock records hey.rb as a path
        # gem at ".". bundlerEnv resolves in a store directory holding only the
        # Gemfile and the lockfile, so the gemspec -- and the version file it
        # reads -- have to be put there too.
        gemspecFiles = pkgs.runCommand "hey-rb-gemspec" { } ''
          mkdir -p $out/lib/hey
          cp ${./hey.rb.gemspec}     $out/hey.rb.gemspec
          cp ${./lib/hey/version.rb} $out/lib/hey/version.rb
        '';

        gems = pkgs.bundlerEnv {
          name = "gem-bundle";
          ruby = pkgs.ruby_3_4;
          gemfile = ./Gemfile;
          lockfile = ./Gemfile.lock;
          gemset = ./gemset.nix;
          extraConfigPaths = [ "${gemspecFiles}/." ];
        };
      in
      {
        devShells.default = pkgs.mkShell {
          nativeBuildInputs = [ pkgs.pkg-config ];

          buildInputs = [
            gems
            gems.wrappedRuby

            pkgs.bundix
            pkgs.libyaml
            pkgs.openssl
          ];

          shellHook = /* bash */ ''
            export BUNDLE_FORCE_RUBY_PLATFORM=false
            export BUNDLE_GEMFILE="$PWD/Gemfile"
            export BUNDLE_FROZEN=false

            export RUBYLIB="$PWD/lib''${RUBYLIB:+:$RUBYLIB}"
          '';
        };
      }
    );
}
