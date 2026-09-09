import json
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
CLOUDFLARE = ROOT / "Cloudflare"


class CloudflareConfigurationTests(unittest.TestCase):
    def test_every_environment_is_provider_disabled_and_privacy_safe(self) -> None:
        config = json.loads((CLOUDFLARE / "wrangler.jsonc").read_text(encoding="utf-8"))

        self.assertNotIn("vars", config)
        self.assertFalse(config["observability"]["enabled"])
        self.assertFalse(config["workers_dev"])
        for environment in ("preview", "production"):
            values = config["env"][environment]
            self.assertNotIn("vars", values)
            self.assertFalse(values["observability"]["enabled"])
            self.assertFalse(values["workers_dev"])
            self.assertNotIn("ai", values)

    def test_configuration_has_no_secret_placeholder_or_provider_binding(self) -> None:
        text = (CLOUDFLARE / "wrangler.jsonc").read_text(encoding="utf-8").lower()

        for forbidden in ("changeme", "replace-me", "api_key", "api-key", '"ai"'):
            self.assertNotIn(forbidden, text)

    def test_locked_scripts_validate_each_environment_without_deploying(self) -> None:
        package = json.loads((CLOUDFLARE / "package.json").read_text(encoding="utf-8"))
        scripts = package["scripts"]

        self.assertIn("--dry-run", scripts["deploy:dry"])
        self.assertIn("--env preview", scripts["deploy:dry:preview"])
        self.assertIn("--env production", scripts["deploy:dry:production"])

    def test_deployment_runbook_requires_version_record_and_explicit_authorization(self) -> None:
        runbook = (CLOUDFLARE / "DEPLOYMENT.md").read_text(encoding="utf-8").lower()

        for required in ("version id", "rollback", "explicit authorization", "provider-disabled"):
            self.assertIn(required, runbook)


if __name__ == "__main__":
    unittest.main()
