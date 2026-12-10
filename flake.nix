{
  description = "tapipy-tapisservice";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = import nixpkgs { inherit system; };
        python = pkgs.python312;
        tapipyPython = python.withPackages (ps: [
          ps.requests
          ps.pip
          #ps.pyaml
          #ps.openapi-core
          #ps.atomicwrites
        ]);
        commonPackages = [
          tapipyPython
          pkgs.uv
          pkgs.gnugrep
          pkgs.xdg-utils
          pkgs.which
          pkgs.ripgrep
          pkgs.fd
          pkgs.libffi # needed for cffi package which is a dependency of something
        ];

        # welcome script package with an optional version parameter
        tapisWelcome = pkgs.writeScriptBin "welcome" ''
          #!${pkgs.bash}/bin/bash
          echo -e "Entering tapipy-tapisservice development environment..."

          # if input $1 is version or --version, show npm and node version
          if [[ "$1" == "version" || "$1" == "--version" ]]; then
            PYTHON_VERSION=$(python --version)
            UV_VERSION=$(uv --version)
            NIX_VERSION=$(nix --version)
            echo -e "Python: $PYTHON_VERSION"
            echo -e "uv: $UV_VERSION"
            echo -e "Nix: $NIX_VERSION"
          fi

          if ! docker info > /dev/null 2>&1; then
            echo "Docker: Not running. Please start Docker on host. Some commands may not work."
          else
            echo "Docker: $(docker -v)"
          fi


          

          echo -e "\nAvailable Makefile commands:
          ==========================
            - make build: Build the Python package
            - make install: Install the Python package
            - make test: Run tests (in Docker) (must place password in config-dev-develop.json)
          
          Available uv / make commands:
          ============================
            - uv lock / uv sync: resolve + create .venv (python from nix, see UV_PYTHON)
            - make build / make test: uv build / docker tests (tapipy from PyPI)
            - make test-local: docker tests with ../tapipy bind-mounted (TAPIPY_DIR=...)
            - Local editable tapipy in .venv: uncomment [tool.uv.sources] in pyproject.toml
            - UV_PUBLISH_TOKEN=pypi-... make publish-test / make publish
          
          Common commands:
          ==========================
            - welcome: callable from nix shell, shows this help message
            - welcome --version: shows npm and node version + welcome
            - nix develop -i: --ignore-environment to isolate nix shell from user env
            - nix develop .#welcome: runs welcome version in nix shell
            - nix flake show: to view flake outputs
          "
        '';
      in {
        devShells = {
          default = pkgs.mkShell {
            packages = commonPackages ++ [
              tapisWelcome
            ];
            env = {
              UV_PYTHON = "${python}/bin/python3";
              UV_PYTHON_DOWNLOADS = "never";
            };
            shellHook = ''
              welcome version
            '';
          help = pkgs.mkShell {
            packages = commonPackages;
            shellHook = ''
              echo "Entering tapipy-tapisservice nix shell..."
              echo "Available make commands:"
              echo "========================="
              make help
            '';
            };
          };
        };
      }
    );
}

