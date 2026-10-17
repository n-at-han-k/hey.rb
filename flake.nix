{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-26.05";
  inputs.flake-utils.url = "github:numtide/flake-utils";

  outputs = { nixpkgs, flake-utils, ... }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};

        # The Gemfile says `gemspec`, so Gemfile.lock records hey.rb as a path
        # gem at ".". bundlerEnv resolves in a store directory holding only the
        # Gemfile and the lockfile, so the gemspec has to be put there too.
        #
        # Bundler evaluates a path gem's gemspec in the running process, so the
        # store copy must not define Hey::VERSION: the real lib/hey/version.rb
        # on RUBYLIB is a different file, gets required a second time, and Ruby
        # warns that the constant was already initialized. The version is read
        # out at build time and substituted in as a literal instead, which also
        # keeps the `require_relative` from needing a version.rb in the store.
        gemspecFiles = pkgs.runCommand "hey-rb-gemspec" { } ''
          mkdir -p $out/lib
          version=$(sed -n 's/.*VERSION *= *"\([^"]*\)".*/\1/p' ${./lib/hey/version.rb})
          test -n "$version"
          sed -e '/^require_relative "lib\/hey\/version"$/d' \
              -e "s|Hey::VERSION|\"$version\"|" \
              ${./hey.rb.gemspec} > $out/hey.rb.gemspec
          grep -q 'spec.version = "'"$version"'"' $out/hey.rb.gemspec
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
