{ lib, pkgs, ... }:
let
  inherit (pkgs.nur.repos.yakkhini) dingtalk;
  reviewedWarnings = [
    "Bundles OpenSSL 1.1, which reached end of life on 2023-09-11 and no longer receives security updates."
  ];
in
{
  # Baidu's FHS environment and the explicitly enabled fcitx GTK2 immodule
  # still need GTK2. Unstable marks it broken because removal is planned
  # for 27.05, not because these consumers were removed. Keep this one
  # deprecation visible; do not permit unrelated broken packages.
  nixpkgs.config.problems.handlers."gtk+".broken = "warn";
  # The official DingTalk payload still bundles OpenSSL 1.1.1g (EOL).
  # Restrict the exception to the locked NUR build and this one advisory.
  nixpkgs.config.permittedInsecurePackages = lib.optional (
    dingtalk.meta.knownVulnerabilities == reviewedWarnings
  ) dingtalk.name;
}
