# Security

Handspell runs entirely on the device: no account, no backend, no analytics. The only network call is RevenueCat's
entitlement check to `api.revenuecat.com`, and the network security config bans cleartext traffic.

## Reporting a vulnerability

Please do not open a public issue. Use GitHub's **Report a vulnerability** button on the repository's Security tab
(private advisory). Include what you found, how to reproduce it, and the app version. Expect an acknowledgement within
a few days.

## Keys and secrets

- The only key the app uses is RevenueCat's **public** SDK key, read from `android/local.properties` (gitignored) and
  compiled into the build. It is never written in source.
- The Gradle build **fails** if that key is a secret key (`sk_`) or an Apple key (`appl_`).
- Never commit `local.properties`, keystores (`*.jks`, `*.keystore`), `google-services.json`, or `.env` files. They are
  gitignored and blocked by the secret guard.
- If a secret is ever pushed, treat it as public: rotate it first, then remove it from the code.

## Automated protection

| Layer | What it does |
| --- | --- |
| `scripts/git-hooks/pre-commit` | Blocks a commit that stages a key, keystore or credential. Enable once with `bash scripts/install-git-hooks.sh`. |
| `scripts/security-scan.sh --all` | Runs in CI over every tracked file. |
| Gitleaks (`security.yml`) | Scans the full git history on every push and pull request. |
| CodeQL (`security.yml`) | Static analysis for Python and JavaScript (Kotlin/Java needs a full Android build, so it is not covered). |
| Dependency review + Dependabot | Flags vulnerable dependencies on pull requests and opens weekly update pull requests. |

Also recommended in the repository's GitHub settings: turn on **Secret scanning** and **Push protection**
(Settings, Code security).
