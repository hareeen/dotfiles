{ flake, ... }:
let
  inherit (flake.config) opt;
  # Setting language-servers replaces Helix's default list, so each entry restates the defaults before appending typos.
  withTypos = servers: servers ++ [ "typos" ];
  yaziChooser = "/tmp/helix-yazi-chooser";
  # TUIs launched through :insert-output leave the alternate screen on exit, so these restore Helix's terminal state.
  # The escape goes through the blocking :insert-output rather than :sh, which runs as a background job and would clear the screen after :redraw repaints it.
  restoreTerminal = [
    '':insert-output printf "\x1b[?1049h\x1b[?2004h" > /dev/tty''
    ":redraw"
    ":set mouse false"
    ":set mouse true"
  ];
in
{
  programs.helix = {
    enable = true;
    defaultEditor = !opt.enableVim;
    settings = {
      theme = "base16_transparent";
      editor = {
        bufferline = "multiple";
        color-modes = true;
        cursor-shape = {
          insert = "bar";
          select = "underline";
        };
        end-of-line-diagnostics = "hint";
        file-picker.hidden = false;
        indent-guides.render = true;
        inline-diagnostics.cursor-line = "warning";
        lsp.display-inlay-hints = true;
      };
      keys.normal = {
        esc = [
          "collapse_selection"
          "keep_primary_selection"
        ];
        C-y = [
          ":insert-output rm -f ${yaziChooser}"
          '':insert-output yazi "%{buffer_name}" --chooser-file=${yaziChooser}''
        ]
        ++ restoreTerminal
        # Quitting yazi without a pick leaves no chooser file, so fall back to reopening the current buffer instead of erroring.
        ++ [ '':open %sh{[ -s ${yaziChooser} ] && cat ${yaziChooser} || echo "%{buffer_name}"}'' ];
        # Runs in a scratch buffer so nothing lazygit or the terminal restore prints lands in the file, then reloads to pick up checkouts and discarded changes.
        C-g = [
          ":write-all"
          ":new"
          ":insert-output lazygit"
        ]
        ++ restoreTerminal
        ++ [
          ":buffer-close!"
          ":reload-all"
        ];
      };
    };
    languages = {
      language-server.typos.command = "typos-lsp";
      # Passing --query-driver also turns off the nixpkgs clangd wrapper's header injection, so headers come from the compiler in compile_commands.json (or the host's own toolchain) and match the build.
      language-server.clangd.args = [ "--query-driver=/usr/bin/*,/nix/store/*/bin/*" ];
      language = [
        {
          name = "rust";
          auto-format = true;
          formatter.command = "rustfmt";
          language-servers = withTypos [ "rust-analyzer" ];
        }
        {
          name = "nix";
          auto-format = true;
          formatter = {
            command = "nixfmt";
            args = [ "-" ];
          };
          language-servers = withTypos [
            "nil"
            "nixd"
          ];
        }
        {
          name = "c";
          auto-format = true;
          language-servers = withTypos [ "clangd" ];
        }
        {
          name = "cpp";
          auto-format = true;
          language-servers = withTypos [ "clangd" ];
        }
        {
          name = "python";
          auto-format = true;
          formatter = {
            command = "ruff";
            args = [
              "format"
              "--line-length"
              "88"
              "-"
            ];
          };
          language-servers = withTypos [
            "ty"
            "ruff"
          ];
        }
        {
          name = "go";
          language-servers = withTypos [
            "gopls"
            "golangci-lint-lsp"
          ];
        }
        {
          name = "markdown";
          language-servers = withTypos [
            "marksman"
            "markdown-oxide"
          ];
        }
      ];
    };
  };
}
