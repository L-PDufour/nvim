{
  inputs,
  pkgsFor,
}: rec {
  mkVimPlugin = {system}: let
    pkgs = pkgsFor system;
  in
    pkgs.vimUtils.buildVimPlugin {
      name = "config";
      src = ../.;
      doCheck = false;
      postInstall = ''
        rm -rf $out/flake.nix $out/flake.lock $out/lib
      '';
    };

  mkNeovim = {
    system,
    # true  → bake the config snapshot from this repo into the store
    #         (fully reproducible, but every edit needs a rebuild)
    # false → load the config live from stdpath("config")
    #         (~/.config/nvim), falling back to the baked snapshot when
    #         no local checkout exists — so `nix run` works anywhere
    embedConfig ? false,
  }: let
    pkgs = pkgsFor system;
    configPlugin = mkVimPlugin {inherit system;};
    # The wrapper starts nvim with -u, which skips the user's init file
    # but leaves stdpath("config") on the runtimepath — so in live mode
    # lua/, after/ and plugin/ resolve natively and only init.lua needs
    # to be loaded by hand.
    liveInit = pkgs.writeText "live-init.lua" ''
      local user_init = vim.fn.stdpath("config") .. "/init.lua"
      if vim.fn.filereadable(user_init) == 1 then
        dofile(user_init)
      else
        vim.opt.rtp:prepend("${configPlugin}")
        vim.opt.rtp:append("${configPlugin}/after")
        dofile("${configPlugin}/init.lua")
      end
    '';
  in
    # neovim-nightly-overlay replaces pkgs.neovim with the (unwrapped) nightly
    # build, so wrap it ourselves instead of pkgs.neovim.override (which would
    # try to pass `configure` to the unwrapped derivation and fail).
    pkgs.wrapNeovim pkgs.neovim-unwrapped {
      configure = {
        customRC =
          if embedConfig
          then ''
            luafile ${configPlugin}/init.lua
          ''
          else ''
            luafile ${liveInit}
          '';
        # Nix only supplies the tree-sitter plugin and prebuilt parsers.
        # All other plugins are installed at runtime by vim.pack.
        packages.main.start =
          [pkgs.vimPlugins.nvim-treesitter.withAllGrammars]
          ++ pkgs.lib.optional embedConfig configPlugin;
      };
      withPython3 = false;
      withNodeJs = false;
      withRuby = false;
    };
}
