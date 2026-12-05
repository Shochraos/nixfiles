let
  provider = "strata";
  model = "qwen4-35b-a3b-balanced";
  contextWindow = 262144;
  compactAt = 135000;
in
{
  den.aspects.ai-local.provides.to-users.homeManager =
    { osConfig, pkgs, ... }:
    {
      home.sessionVariables.PI_SKIP_VERSION_CHECK = "1";

      programs.pi-coding-agent = {
        enable = true;
        mutableSettings = true;

        models.providers.${provider} = {
          baseUrl = "http://127.0.0.1:8080/v1";
          api = "openai-completions";
          apiKey = "!${pkgs.coreutils}/bin/cat ${osConfig.sops.secrets."strata/api-key".path}";
          compat = {
            supportsDeveloperRole = false;
            supportsReasoningEffort = false;
          };
          models = [
            {
              id = model;
              name = "Qwen4-35B-A3B (Strata, local)";
              reasoning = true;
              input = [ "text" ];
              inherit contextWindow;
              maxTokens = contextWindow / 8;
              cost = {
                input = 0;
                output = 0;
                cacheRead = 0;
                cacheWrite = 0;
              };
            }
          ];
        };

        settings = {
          defaultProvider = provider;
          defaultModel = model;
          defaultThinkingLevel = "medium";
          compaction = {
            enabled = true;
            reserveTokens = contextWindow - compactAt;
            keepRecentTokens = 4000;
          };
        };
      };
    };
}
