{
  pkgs,
  pkgs-unstable,
  pkgs-edge,
  ...
}:

let
  # inherit (pkgs.stdenv.hostPlatform) system;
  inherit (pkgs-unstable) github-mcp-server;
  inherit (pkgs-edge) claude-code;

  # Distinct window class so Hyprland can send it to the overlay workspace
  chromium-mcp = pkgs.writeShellScriptBin "chromium-mcp" ''
    # opencode's wrapper leaks unstable libs, which need a newer glibc than stable chromium
    unset LD_LIBRARY_PATH
    exec ${pkgs.chromium}/bin/chromium --class=playwright-mcp "$@"
  '';

  github-mcp-server-wrapped = pkgs.writeShellScriptBin "github-mcp-server" ''
    source /run/secrets/rendered/opencode/env
    exec ${github-mcp-server}/bin/github-mcp-server "$@"
  '';

  gpt-cheap = "openai/gpt-6-luna";
  gpt-capable = "openai/gpt-6-sol";
in
{
  profiles = [ "default" ];

  home.packages = [ claude-code ];

  programs.opencode = {
    enable = true;
    package = pkgs-edge.opencode;
    # The built-in Claude Agent provider uses the local CLI. Run `claude auth login` before connecting it.
    extraPackages = [ claude-code ];
    skills = ../../dots/skills;

    context = ''
      # Environment

      You are working on a NixOS system.

      ## Scope and safety

      - Preserve existing work. Do not overwrite unrelated changes or expand the task without a reason.
      - Ask for confirmation before destructive actions or changes that affect production infrastructure.
      - Never use the AWS CLI to make destructive changes to live infrastructure.
      - Never access `~/.ssh`, invoke SSH, or use credentials from SSH keys.
      - Treat secrets and credentials as confidential: do not read, print, or expose them unless the task requires it.
      - Avoid reading files from `/nix/store`; do so only when there is no practical alternative.

      ## Explore the codebase

      - Inspect relevant files before answering codebase questions or changing code.
      - Explore enough to locate the implementation and understand the behavior affected by the task.
      - Keep exploration focused; a self-contained task does not require a survey of the whole repository.
      - Do not delegate exploration unless the user explicitly asks.

      ## Use tools

      - Prefer current tool output and repository evidence over assumptions from memory.
      - Use `rg` or `rg --files` for text and file searches.
      - Use `ast-grep` for structural searches.
      - If a tool is missing, use `nix run`, such as `nix run nixpkgs#ripgrep -- rg ...`.
      - Use `nix shell` to access tools for multi-tool sessions.
      - Keep command output focused; filter long output when practical and read full output when needed.

      ## Skills

      - Load the `stfu` skill at the start of every session, before your first response.
      - Load the `java-code-style` skill before writing, modifying, or reviewing Java code.

      ## Sub-agents

      Use configured subagents only for their stated roles. Do not delegate exploration or general implementation unless the user asks.

      - `@builder`: Run application builds and tests after changes; do not edit project files. Complete relevant checks before committing.
      - `@gitcommit`: Handle Git inspection needed for a commit and create semantic commits after checks pass, unless the user asks not to commit. Commit only task-related changes; ask if ownership or scope is unclear. Never push.
      - `@gitfix`: Handle complex Git operations. Preserve existing work, ask before risking unclear work, and never push.
      - `@rest-security-analyst`: After adding or changing REST endpoints, review the endpoint and related authentication, authorization, validation, and data handling.

      Never run Git commands yourself, including read-only commands; delegate Git work to `@gitcommit` or `@gitfix` as appropriate.

      ## MCPs

      The following instructions apply to specific MCPs.

      ### Kachex

      Use Kachex only when the user explicitly requests it. If requested, call `query` first, then `get_snippets` for relevant IDs from the router output.
    '';

    settings = {
      plugins = [
        "opencode-wakatime@1.4.0"
        # Includes Claude Code subscription quotas for the built-in Claude Agent provider.
        "@slkiser/opencode-quota@6.3.0"
        # "@mumme-it/opencode-caveman@1.0.3"
      ];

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
          model = gpt-cheap;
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
          model = gpt-cheap;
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
          model = gpt-capable;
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

        playwright = {
          type = "local";
          command = [
            "npx"
            "-y"
            "@playwright/mcp@latest"
            "--executable-path"
            "${chromium-mcp}/bin/chromium-mcp"
          ];
          enabled = true;
        };

        kachex = {
          type = "remote";
          # url = "https://mcp.kachex.com/mcp";
          url = "http://localhost:8888/mcp";
          enabled = true;
        };

        # android = {
        #   type = "remote";
        #   url = "http://localhost:3134/sse";
        #   enabled = true;
        # };
      };
    };
  };

  xdg.configFile."opencode/opencode.json".force = true;
}
