{
  # omp (oh-my-pi) user config: Nix LSP + persistent `nix repl` tool.
  # Live files under ~/.omp/agent are replaced on switch (force), so
  # edit the copies in home/omp/, not the live ones. omp manages its
  # own config.yml (model roles, lsp.formatOnWrite, ...); only the
  # LSP server table and custom tools are declared here.
  home.file = {
    ".omp/agent/lsp.json" = {
      source = ./omp/lsp.json;
      force = true;
    };
    ".omp/agent/tools/nix.ts" = {
      source = ./omp/nix.ts;
      force = true;
    };
  };
}
