# This overlay, when applied to nixpkgs, adds the final neovim derivation to nixpkgs.
{ inputs }:
final: _:
with final.pkgs.lib;
let
  pkgs = final;

  pkgsStable = inputs.nixpkgs-stable.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  pkgsMaster = inputs.nixpkgs-master.legacyPackages.${pkgs.stdenv.hostPlatform.system};

  # Use this to create a plugin from a flake input
  # deadnix: skip
  mkNvimPlugin =
    src: pname:
    pkgs.vimUtils.buildVimPlugin {
      inherit pname src;
      version = src.lastModifiedDate;
    };

  selfPackagedPlugins = [
    {
      pname = "nvim-dev-container";
      version = "c3d9681380cb69e81b81509851a07f12daa0000c";
      src = pkgs.fetchFromGitHub {
        owner = "esensar";
        repo = "nvim-dev-container";
        rev = "c3d9681380cb69e81b81509851a07f12daa0000c";
        sha256 = "sha256-WwfUyaSReKLu6wD6U7N5GoCs6UkN4ppvQ1FHTU4ocjw=";
      };
      meta.homepage = "https://github.com/esensar/nvim-dev-container";
      meta.hydraPlatforms = [ ];
    }
  ];

  selfPackagedPluginPkgs = builtins.foldl' (
    acc: plugin: acc // { ${plugin.pname} = pkgs.vimUtils.buildVimPlugin plugin; }
  ) { } selfPackagedPlugins;

  bundledVimPlugins = pkgs.vimPlugins // selfPackagedPluginPkgs;

  # Make sure we use the pinned nixpkgs instance for wrapNeovimUnstable,
  # otherwise it could have an incompatible signature when applying this overlay.
  pkgs-wrapNeovim = inputs.nixpkgs.legacyPackages.${pkgs.stdenv.hostPlatform.system};

  # This is the helper function that builds the Neovim derivation.
  mkNeovim = pkgs.callPackage ./mkNeovim.nix { inherit pkgs-wrapNeovim; };

  # A plugin can either be a package or an attrset, such as
  # { plugin = <plugin>; # the package, e.g. pkgs.vimPlugins.nvim-cmp
  #   config = <config>; # String; a config that will be loaded with the plugin
  #   # Boolean; Whether to automatically load the plugin as a 'start' plugin,
  #   # or as an 'opt' plugin, that can be loaded with `:packadd!`
  #   optional = <true|false>; # Default: false
  #   ...
  # }
  all-plugins = with bundledVimPlugins; [
    nvim-dev-container
    # plugins from nixpkgs go in here.
    # https://search.nixos.org/packages?channel=unstable&from=0&size=50&sort=relevance&type=packages&query=vimPlugins
    # nvim-treesitter
    nvim-treesitter.withAllGrammars
    luasnip # snippets | https://github.com/l3mon4d3/luasnip/
    # nvim-cmp (autocompletion) and extensions
    nvim-cmp # https://github.com/hrsh7th/nvim-cmp
    cmp_luasnip # snippets autocompletion extension for nvim-cmp | https://github.com/saadparwaiz1/cmp_luasnip/
    lspkind-nvim # vscode-like LSP pictograms | https://github.com/onsails/lspkind.nvim/
    cmp-nvim-lsp # LSP as completion source | https://github.com/hrsh7th/cmp-nvim-lsp/
    cmp-nvim-lsp-signature-help # https://github.com/hrsh7th/cmp-nvim-lsp-signature-help/
    cmp-buffer # current buffer as completion source | https://github.com/hrsh7th/cmp-buffer/
    cmp-path # file paths as completion source | https://github.com/hrsh7th/cmp-path/
    cmp-nvim-lua # neovim lua API as completion source | https://github.com/hrsh7th/cmp-nvim-lua/
    cmp-cmdline # cmp command line suggestions
    cmp-cmdline-history # cmp command line history suggestions
    friendly-snippets
    copilot-cmp
    # ^ nvim-cmp extensions
    # git integration plugins
    diffview-nvim # https://github.com/sindrets/diffview.nvim/
    neogit # https://github.com/TimUntersberger/neogit/
    gitsigns-nvim # https://github.com/lewis6991/gitsigns.nvim/
    vim-fugitive # https://github.com/tpope/vim-fugitive/
    # ^ git integration plugins
    # telescope and extensions
    telescope-nvim # https://github.com/nvim-telescope/telescope.nvim/
    telescope-ui-select-nvim # https://github.com/nvim-telescope/telescope-ui-select.nvim
    telescope-fzy-native-nvim # https://github.com/nvim-telescope/telescope-fzy-native.nvim
    # telescope-smart-history-nvim # https://github.com/nvim-telescope/telescope-smart-history.nvim
    # ^ telescope and extensions
    # UI
    lualine-nvim # Status line | https://github.com/nvim-lualine/lualine.nvim/
    nvim-navic # Add LSP location to lualine | https://github.com/SmiteshP/nvim-navic
    statuscol-nvim # Status column | https://github.com/luukvbaal/statuscol.nvim/
    nvim-treesitter-context # nvim-treesitter-context
    # ^ UI
    # language support
    nvim-lspconfig
    # mason-nvim
    # mason-lspconfig-nvim
    # mason-nvim-dap-nvim
    nvim-dap
    nvim-dap-ui
    nvim-dap-go
    persistent-breakpoints-nvim
    fidget-nvim
    lazydev-nvim
    copilot-lsp
    # ^ language support
    # linting
    nvim-lint
    # ^ linting
    # formatting
    conform-nvim
    # ^ formatting
    # navigation/editing enhancement plugins
    vim-unimpaired # predefined ] and [ navigation keymaps | https://github.com/tpope/vim-unimpaired/
    eyeliner-nvim # Highlights unique characters for f/F and t/T motions | https://github.com/jinh0/eyeliner.nvim
    nvim-surround # https://github.com/kylechui/nvim-surround/
    nvim-treesitter-textobjects # https://github.com/nvim-treesitter/nvim-treesitter-textobjects/
    nvim-ts-context-commentstring # https://github.com/joosepalviste/nvim-ts-context-commentstring/
    # ^ navigation/editing enhancement plugins
    # Useful utilities
    nvim-unception # Prevent nested neovim sessions | nvim-unception
    # ^ Useful utilities
    # libraries that other plugins depend on
    sqlite-lua
    plenary-nvim
    nvim-web-devicons
    mini-icons
    vim-repeat
    # ^ libraries that other plugins depend on
    # bleeding-edge plugins from flake inputs
    # (mkNvimPlugin inputs.wf-nvim "wf.nvim") # (example) keymap hints | https://github.com/Cassin01/wf.nvim
    # ^ bleeding-edge plugins from flake inputs
    which-key-nvim
    neoconf-nvim
    lazy-nvim
    nvim-nio
    vim-fugitive
    vim-rhubarb
    vim-sleuth
    zen-mode-nvim
    undotree
    cloak-nvim
    copilot-lua
    CopilotChat-nvim
    comment-nvim
    harpoon2
    render-markdown-nvim
    persistence-nvim
    nvim-remote-containers
    noice-nvim
    nui-nvim
    nvim-notify
    # Theme
    rose-pine
    onedark-nvim
    tokyonight-nvim
  ];

  # Language Servers, etc
  extraPackages = with pkgs; [
    # Arduino
    arduino-language-server
    # Autotools (make)
    # autotools-language-server # disabled until it gets updated
    # Bash
    bash-language-server
    # Protobuf
    buf
    # C
    llvmPackages_latest.clang
    llvmPackages_latest.clang-tools
    # Cmake
    pkgsMaster.cmake-language-server
    # C#
    # csharp-ls
    pkgsStable.roslyn-ls
    # CSS
    vscode-css-languageserver
    # Dart
    dart
    # Deno
    deno
    # Docker Compose
    docker-compose-language-service
    # Dockerfile
    dockerfile-language-server
    # Elixir
    beamMinimal27Packages.elixir-ls
    # Erlang
    erlang-language-platform
    # Fish
    fish-lsp
    # GitHub Actions
    # gh-actions-language-server
    gh
    # Gitlab CI
    gitlab-ci-ls
    # Gleam
    pkgsMaster.gleam
    # Golang
    gopls
    delve
    # GraphQL
    graphql-language-service-cli
    # Harper (Grammar Checker)
    harper
    # HCL
    hclfmt
    # HTML
    vscode-langservers-extracted
    # HTMX
    htmx-lsp2
    # Jinja
    jinja-lsp
    # JSON
    vscode-json-languageserver
    # vscode-langservers-extracted
    # Kotlin
    kotlin-language-server
    # Lua
    lua-language-server
    stylua
    # Markdown Oxide
    markdown-oxide
    # Nix
    nil # nix LSP
    nixfmt
    # Nomad
    # nomad-lsp
    # Python
    pyright
    # Salt
    # salt-ls
    # Ruby
    ruby-lsp
    # Rust
    rust-analyzer
    # SQL
    sqls
    # Systemd
    systemd-lsp
    # Terraform
    terraform-ls
    terraform
    # Typscript
    typescript-language-server
    # YAML
    yaml-language-server
    yamlfmt
    yq-go
    # Zig
    zls

    # Shared
    vscode-extensions.vadimcn.vscode-lldb
    lldb

    # Requirements for plugins
    # Treesitter
    ripgrep
    fd
    gcc

    # Copilot Chat
    curl
    lynx

    # Mason
    # unzip
    # wget
    # curl
    # gzip
    # gnutar
    # bash
  ];

  extraLuaPackages =
    luaPkgs: with luaPkgs; [
      # Copilot Chat - Token counter
      luajitPackages.tiktoken_core
      luajitPackages.lua-lsp
    ];

in
{
  # This is the neovim derivation
  # returned by the overlay
  tnvim = mkNeovim {
    plugins = all-plugins;
    appName = "tnvim";
    inherit extraPackages extraLuaPackages;
  };

  # This can be symlinked in the devShell's shellHook
  nvim-luarc-json = final.mk-luarc-json { plugins = all-plugins; };

  # You can add as many derivations as you like.
  # Use `ignoreConfigRegexes` to filter out config
  # files you would not like to include.
  #
  # For example:
  #
  # nvim-pkg-no-telescope = mkNeovim {
  #   plugins = [];
  #   ignoreConfigRegexes = [
  #     "^plugin/telescope.lua"
  #     "^ftplugin/.*.lua"
  #   ];
  #   inherit extraPackages;
  # };
}
