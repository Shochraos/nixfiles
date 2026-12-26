{ config, inputs, ... }:
let
  keepassxcClassicThemeOverlay = _final: prev: {
    keepassxc = prev.keepassxc.overrideAttrs (old: {
      patches = (old.patches or [ ]) ++ [ config.assets.keepassxcClassicThemePatch ];
    });
  };
in
{
  den.aspects.browser =
    { host, ... }:
    {
      nixos =
        { lib, pkgs, ... }:
        let
          installedExtensions = {
            "uBlock0@raymondhill.net" = "ublock-origin";
            "sponsorBlocker@ajay.app" = "sponsorblock";
            "firefox@tampermonkey.net" = "tampermonkey";
            "keepassxc-browser@keepassxc.org" = "keepassxc-browser";
          };

          removedExtensions = [
            "CanvasBlocker@kkapsner.de"
            "@testpilot-containers"
          ];

          policies = {
            ExtensionSettings =
              builtins.mapAttrs (_: pluginId: {
                install_url = "https://addons.mozilla.org/firefox/downloads/latest/${pluginId}/latest.xpi";
                installation_mode = "force_installed";
              }) installedExtensions
              // lib.genAttrs removedExtensions (_: {
                installation_mode = "blocked";
              });

            SearchEngines = {
              Default = "DuckDuckGo";
              PreventInstalls = false;
              Remove = [
                "Google"
                "Bing"
                "Amazon.com"
                "eBay"
                "Twitter"
                "Wikipedia"
                "Perplexity"
                "Youtube"
              ];
              Add = [
                {
                  Name = "NixPkgs";
                  URLTemplate = "https://search.nixos.org/packages?channel=unstable&query={searchTerms}";
                  Method = "GET";
                  IconURL = "https://nixos.org/favicon.ico";
                  Alias = "@np";
                }
              ];
            };

            Cookies = {
              Behavior = "partition-foreign";
              Locked = true;
            };

            DNSOverHTTPS = {
              Enabled = false;
              Locked = true;
            };

            EnableTrackingProtection = {
              BaselineExceptions = false;
              Cryptomining = true;
              EmailTracking = true;
              Fingerprinting = true;
              Locked = true;
              SuspectedFingerprinting = true;
              Value = true;
            };

            FirefoxHome = {
              Highlights = false;
              Locked = true;
              Pocket = false;
              Search = true;
              Snippets = false;
              SponsoredPocket = false;
              SponsoredTopSites = false;
              TopSites = true;
            };

            FirefoxSuggest = {
              ImprovementVideo = false;
              Locked = true;
              SponsoredSuggestions = false;
              WebSuggestions = false;
            };

            GenerativeAI = {
              Enabled = false;
              Locked = true;
            };

            InstallAddonsPermission = {
              Default = false;
            };

            UserMessaging = {
              ExtensionRecommendations = false;
              FeatureRecommendations = false;
              Locked = true;
              SkipOnboarding = true;
              UrlbarInterventions = false;
              WhatsNew = false;
            };

            AutofillAddressEnabled = true;
            AutofillCreditCardEnabled = false;
            BlockAboutAddons = true;
            DisableAppUpdate = true;
            DisableFeedbackCommands = true;
            DisableFirefoxAccounts = true;
            DisableFirefoxScreenshots = true;
            DisableFirefoxStudies = true;
            DisablePocket = true;
            DisableSetDesktopBackground = true;
            DisableTelemetry = true;
            DontCheckDefaultBrowser = true;
            HttpsOnlyMode = "force_enabled";
            NetworkPrediction = false;
            NoDefaultBookmarks = true;
            OfferToSaveLogins = false;
            OverrideFirstRunPage = "";
            OverridePostUpdatePage = "";
            PasswordManagerEnabled = false;
            PostQuantumKeyAgreementEnabled = true;
          };
        in
        {
          nixpkgs.overlays = [ keepassxcClassicThemeOverlay ];

          environment.systemPackages = [ pkgs.keepassxc ];

          sops.secrets."keepassxc/master-password" = {
            owner = "shochraos";
          };

          environment.etc."zen/policies/policies.json".text = builtins.toJSON { inherit policies; };
        };

      provides.to-users.homeManager =
        {
          config,
          lib,
          osConfig,
          pkgs,
          ...
        }:
        let
          database = if config.home.username == "shochraos" then osConfig.host.keepassxc.database else null;
          keepassxcUnlock = pkgs.writeShellApplication {
            name = "keepassxc-unlock";
            runtimeInputs = [ pkgs.keepassxc ];
            text = ''
              exec keepassxc --pw-stdin ${lib.escapeShellArg database} < ${
                lib.escapeShellArg osConfig.sops.secrets."keepassxc/master-password".path
              }
            '';
          };
        in
        {
          imports = [ inputs.zen-browser.homeModules.beta ];

          xdg.autostart = {
            entries = [
              "${config.programs.zen-browser.package}/share/applications/zen-beta.desktop"
            ];
          };

          programs.zen-browser = {
            enable = true;
            nativeMessagingHosts = [ pkgs.keepassxc ];
            env.MOZ_APP_DATA = "${config.xdg.configHome}/zen";

            profiles."Nix-Zen" = {
              isDefault = true;

              settings = {
                "app.normandy.api_url" = "";
                "app.normandy.enabled" = false;
                "browser.aboutConfig.showWarning" = false;
                "browser.download.panel.shown" = false;
                "browser.search.suggest.enabled" = false;
                "browser.tabs.warnOnClose" = false;
                "browser.tabs.warnOnCloseOther" = false;
                "browser.uitour.enabled" = false;
                "findbar.highlightAll" = true;
                "full-screen-api.warning.timeout" = 0;
                "gfx.webrender.all" = true;
                "media.autoplay.default" = 5;
                "media.ffmpeg.vaapi.enabled" = true;
                "media.peerconnection.ice.default_address_only" = true;
                "network.prefetch-next" = false;
                "privacy.donottrackheader.enabled" = true;
                "widget.use-xdg-desktop-portal.file-picker" = 1;

                "privacy.sanitize.sanitizeOnShutdown" = false;

                "widget.wayland.fractional-scale.enabled" = true;
                "apz.overscroll.enabled" = true;

                "browser.tabs.closeWindowWithLastTab" = false;
                "browser.compactmode.show" = true;
                "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
              };
            };
          };

          programs.keepassxc = {
            enable = true;
            autostart = database == null;
            settings = lib.recursiveUpdate {
              General = {
                ConfigVersion = 2;
              };
              Browser = {
                Enabled = true;
                UpdateBinaryPath = false;
              };
              GUI = {
                ApplicationTheme = "classic";
                ShowTrayIcon = true;
                MinimizeOnStartup = true;
                MinimizeOnClose = true;
                ShowExpiredEntriesOnDatabaseUnlock = false;
              };
              Security = {
                IconDownloadFallback = true;
              };
            } osConfig.host.keepassxc.settings;
          };
          xdg.configFile."autostart/org.keepassxc.KeePassXC.desktop" = lib.mkIf (database != null) {
            text = ''
              [Desktop Entry]
              Type=Application
              Name=KeePassXC
              Exec=${lib.getExe keepassxcUnlock}
              Icon=keepassxc
              Terminal=false
            '';
          };
        };
    };
}
