{
  pkgs,
  lib,
  ...
}:
let
  lt = builtins.fromJSON "\"\\u003c\"";
in
{
  plugins = {
    mini-files = {
      enable = true;
      settings = {
        windows = {
          preview = true;
          width_preview = 60;
        };
        options = {
          use_as_default_explorer = true;
        };
      };
    };
  }
  //
    lib.genAttrs
      [
        "mini-ai"
        "mini-align"
        "mini-bracketed"
        "mini-bufremove"
        "mini-comment"
        "mini-completion"
        "mini-cursorword"
        "mini-diff"
        "mini-extra"
        "mini-git"
        "mini-icons"
        "mini-indentscope"
        "mini-jump"
        "mini-jump2d"
        "mini-keymap"
        "mini-move"
        "mini-notify"
        "mini-operators"
        "mini-pairs"
        "mini-pick"
        "mini-snippets"
        "mini-splitjoin"
        "mini-starter"
        "mini-statusline"
        "mini-surround"
        "mini-tabline"
        "mini-trailspace"
      ]
      (name: {
        enable = true;
      })
  // {
    transparent = {
      enable = true;
      settings = {
        # optional: extra highlight groups to clear (e.g. plugin panels)
        extra_groups = [
          "NormalFloat"
          "NvimTreeNormal"
        ];
      };
    };
    neogit = {
      enable = true;
      settings.integrations.diffview = true;
    };
    diffview.enable = true;
    todo-comments.enable = true;
    origami.enable = true;
    rainbow-delimiters.enable = true;
    web-devicons.enable = true;

    render-markdown = {
      enable = true;
      settings = {
        code = {
          width = "block";
          right_pad = 1;
        };
      };
    };

    treesitter = {
      enable = true;
      settings = {
        highlight = {
          enable = true;
          additional_vim_regex_highlighting = true;
        };
        indent.enable = true;
      };
      folding.enable = true;

      grammarPackages = [ pkgs.vimPlugins.nvim-treesitter.withAllGrammars ];
    };

    haskell-tools = {
      enable = true;
      settings = {
        hls = {
          default_settings = {
            haskell = {
              formattingProvider = "fourmolu";
              plugin = {
                hlint = {
                  codeActionsOn = true;
                  diagnosticsOn = true;
                };
                importLens = {
                  codeActionsOn = true;
                  codeLensOn = true;
                  globalOn = true;
                };
              };
            };
          };
        };
      };
    };

    gitignore.enable = true;
    goto-preview.enable = true;
    indent-o-matic.enable = true;
    helpview.enable = true;
    hlchunk.enable = true;
    nix.enable = true;

    ## for LISP
    parinfer-rust.enable = true;
    conjure.enable = true;

    mini-clue = {
      enable = true;
      settings = {
        triggers = [
          { mode = [ "n" "x" ]; keys = "${lt}Leader>"; }
          { mode = "n"; keys = "["; }
          { mode = "n"; keys = "]"; }
          { mode = "i"; keys = "${lt}C-x>"; }
          { mode = [ "n" "x" ]; keys = "g"; }
          { mode = [ "n" "x" ]; keys = "'"; }
          { mode = [ "n" "x" ]; keys = "`"; }
          { mode = [ "n" "x" ]; keys = "\""; }
          { mode = [ "i" "c" ]; keys = "${lt}C-r>"; }
          { mode = "n"; keys = "${lt}C-w>"; }
          { mode = [ "n" "x" ]; keys = "z"; }
        ];
        clues = [
          (lib.nixvim.utils.mkRaw "require('mini.clue').gen_clues.square_brackets()")
          (lib.nixvim.utils.mkRaw "require('mini.clue').gen_clues.builtin_completion()")
          (lib.nixvim.utils.mkRaw "require('mini.clue').gen_clues.g()")
          (lib.nixvim.utils.mkRaw "require('mini.clue').gen_clues.marks()")
          (lib.nixvim.utils.mkRaw "require('mini.clue').gen_clues.registers()")
          (lib.nixvim.utils.mkRaw "require('mini.clue').gen_clues.windows()")
          (lib.nixvim.utils.mkRaw "require('mini.clue').gen_clues.z()")
        ];
      };
    };

    mini-cmdline = {
      enable = true;
      # Autocomplete + autopeek on; autocorrect off (no surprise rewrites).
      settings.autocorrect.enable = false;
    };

    conform-nvim = {
      enable = true;
      settings = {
        format_on_save = {
          lsp_fallback = true;
          timeout_ms = 500;
        };

        # conform's bundled roc formatter calls `roc format --stdin --stdout`;
        # current roc uses `roc fmt --stdin` (no --stdout, format is gone).
        formatters.roc = {
          command = "roc";
          args = [
            "fmt"
            "--stdin"
          ];
          stdin = true;
        };

        formatters_by_ft = {
          lua = [ "stylua" ];
          nix = [ "nixfmt" ];
          haskell = [ "fourmolu" ];
          rust = [ "rustfmt" ];
          cpp = [ "clang-format" ];
          uiua = [ "uiua fmt" ];
          toml = [ "taplo fmt" ];
          roc = [ "roc" ];
        }
        // lib.genAttrs [
          "javascript"
          "typescript"
          "javascriptreact"
          "typescriptreact"
          "html"
          "css"
          "scss"
          "json"
          "jsonc"
          "markdown"
          "yaml"
        ] (_: [ "prettier" ])
        // lib.genAttrs [ "sh" "bash" ] (_: [ "shfmt" ])
        // {

          "_" = [
            "trim_whitespace"
            "squeeze_blanks"
          ];
        };
      };
    };
  };
}
