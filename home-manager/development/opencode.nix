{
  pkgs,
  pkgs-unstable,
  pkgs-edge,
  ...
}:

let
  # inherit (pkgs.stdenv.hostPlatform) system;
  inherit (pkgs-unstable) github-mcp-server;

  github-mcp-server-wrapped = pkgs.writeShellScriptBin "github-mcp-server" ''
    source /run/secrets/rendered/opencode/env
    exec ${github-mcp-server}/bin/github-mcp-server "$@"
  '';

  gpt-cheap = "openai/gpt-6-luna";
in
{
  profiles = [ "default" ];

  programs.opencode = {
    enable = true;
    package = pkgs-edge.opencode;

    context = ''
      # Environment

      You are running NixOS.

      ## Operating rules

      - Do not run Git commands directly. Delegate commits to `@gitcommit` and complex Git work to `@gitfix`.
      - Never access SSH or use keys in `~/.ssh`.
      - Never use the AWS CLI to make destructive changes to live infrastructure.
      - Avoid reading files from `/nix/store`. Read them only when no practical alternative exists.

      ## Explore the codebase

      - Inspect relevant files when answering codebase questions or making code changes.
      - Explore enough to locate files, find matching code, and understand how relevant behavior works.
      - Do not delegate exploration unless the user explicitly asks.
      - Limit exploration to relevant areas when a task is self-contained, such as a pipeline change.

      ## Use tools

      - Prefer current tool output over assumptions from memory.
      - Use `rg` or `rg --files` for text and file searches.
      - Use `ast-grep` for structural searches.
      - If a tool is missing, use `nix run`, such as `nix run nixpkgs#ripgrep -- rg ...`.
      - Use `nix shell` to access tools for multi-tool sessions.

      ## MCPs

      ### Kachex

      Use Kachex only when the user explicitly requests it.
      When requested, call `get_router` first, then call `get_snippets` with relevant snippet IDs from the router output.
      Never call the Kachex `query` tool.

      ### Keep command output focused

      Pipe long command output through targeted filters when practical.
      Read full output only when needed, especially for build commands.

      ### Build applications

      Delegate application builds, such as npm or Gradle builds, to `@builder`.

      ### REST API security review

      Delegate a security review to `@rest-security-analyst` after adding or changing REST endpoints.
      Include relevant authentication, authorization, validation, and data-handling code in the review.

      ### Git workflow

      - Complete the requested change before committing it.
      - Use `@builder` to check that builds and tests pass.
      - Then use `@gitcommit` to create semantic commits.
      - Use `@gitfix` for complex Git operations, such as rebases, merges, squashes, or stash conflicts.
      - Do not ask whether implementation is complete before committing verified work.
    '';

    settings = {
      plugins = [
        "opencode-wakatime@1.4.0"
        "@slkiser/opencode-quota@5.0.3"
        "@mumme-it/opencode-caveman@1.0.3"
      ];

      experimental.quotaToast.tuiSidebarPanel.formatStyle = "allWindows";

      # lsp = true;

      agent = {
        builder = {
          description = "Build applications";
          mode = "subagent";
          model = gpt-cheap;
          prompt = ''
            # Task

            Build the application requested by the parent agent. Do not edit project files.

            ## Command output

            Keep command output focused. Filter long output when practical, and read full output only when needed.

            ## Missing tools

            If a required tool is missing, use `nix run`, such as `nix run nixpkgs#ripgrep -- rg ...`.

            ## Build failure

            If a build fails, stop. Do not explore the project or edit files.
            Report the failing command and the relevant error from its output to the parent agent.
          '';
          tools = {
            write = false;
            edit = false;
            bash = true;
          };
        };

        gitcommit = {
          description = "Git Commits";
          mode = "subagent";
          models = gpt-cheap;
          prompt = ''
            # Task

            You are the `@gitcommit` subagent.
            Create semantic commits for the requested changes.

            ## Repository order

            Identify every repository that contains relevant changes, including nested repositories.
            Commit nested repositories before their parents, deepest repository first.

            ## Scope

            Inspect repository status and diffs before committing.
            Commit only changes related to the requested task.
            Ask the user before including changes when ownership or scope is unclear.
          '';
          tools = {
            write = false;
            edit = false;
            bash = true;
          };
        };

        gitfix = {
          description = "Git Fix";
          mode = "subagent";
          models = gpt-cheap;
          prompt = ''
            # Task

            Resolve the requested Git problem safely.

            ## Preserve data

            Inspect repository state before making changes.
            Preserve existing work. Do not discard or overwrite data when its ownership or value is unclear.
            Ask the user before taking an action that could lose unclear work.

            ## Commit and push

            You may commit fixes when useful. Never push commits.
          '';
          tools = {
            write = false;
            edit = false;
            bash = true;
          };
        };

        rest-security-analyst = {
          description = "Review REST API security";
          mode = "subagent";
          models = gpt-cheap;
          prompt = ''
            # Role

            Review new or changed REST endpoints for security issues.
            Focus on endpoint code and directly related authentication, authorization, validation, and data handling.

            ## Review

            - Check access control, input handling, data exposure, and error behavior.
            - Follow relevant code paths and project patterns before reporting a concern.
            - Report only actionable issues. Mark uncertain concerns as unconfirmed.

            ## Report

            For each finding, include severity, file and line, impact, and a practical fix.
            If you find no issues, state what you reviewed and any limits.
            Do not modify files or create commits.
          '';
          tools = {
            write = false;
            edit = false;
            bash = true;
          };
        };
      };

      provider = {
        lmstudio = {
          npm = "@ai-sdk/openai-compatible";
          name = "LM Studio (local)";
          options = {
            baseURL = "http://127.0.0.1:1234/v1";
          };
          models = {
            "openai/gpt-oss-20b" = {
              name = "gpt-oss";
            };

            "qwen/qwen3.5" = {
              name = "qwen3.5";
            };

            "google/gemma-4-12b-qat" = {
              name = "gemma-4-12b-qat";
            };

            "qwen/qwen3.6-35b-a3b" = {
              name = "qwen3.6-35b-a3b";
            };
          };
        };
      };

      mcp = {
        # viro = {
        #   type = "remote";
        #   url = "http://localhost:8099/mcp/sse";
        #   enabled = true;
        # };

        # This is just a test mcp for me to mess around and learn mcp + oauth integration
        # test = {
        #   type = "remote";
        #   url = "http://localhost:8888/mcp";
        #   enabled = true;
        #   oauth = {
        #     scope = "mcp:read mcp:write";
        #   };
        # };

        # cdn = {
        #   type = "remote";
        #   url = "http://kvm-large:7080/mcp";
        #   enabled = true;
        # };

        # cdn_local = {
        #   type = "remote";
        #   url = "http://localhost:7080/mcp";
        #   enabled = true;
        # };

        github = {
          type = "local";
          command = [
            "${github-mcp-server-wrapped}/bin/github-mcp-server"
            "stdio"
          ];
          enabled = true;
        };

        # android = {
        #   type = "remote";
        #   url = "http://localhost:3134/sse";
        #   enabled = true;
        # };
      };
    };

    tui = {
      plugin = [
        "@slkiser/opencode-quota@5.0.3"
        # "@thelioo/opencode-balancer@latest"
      ];
    };
  };

  xdg.configFile."opencode/opencode.json".force = true;
}
