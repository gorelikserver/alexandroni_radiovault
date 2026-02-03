# Conventional Commits

This project uses [Conventional Commits](https://www.conventionalcommits.org/) for automated semantic versioning.

## Commit Message Format

```
<type>[optional scope]: <description>

[optional body]

[optional footer(s)]
```

### Types

- **feat**: A new feature (triggers MINOR version bump)
- **fix**: A bug fix (triggers PATCH version bump)
- **docs**: Documentation only changes
- **style**: Code style changes (formatting, missing semi-colons, etc)
- **refactor**: Code refactoring (triggers PATCH version bump)
- **perf**: Performance improvements (triggers PATCH version bump)
- **test**: Adding or updating tests
- **build**: Changes to build system or dependencies (triggers PATCH version bump)
- **ci**: Changes to CI/CD configuration
- **chore**: Other changes that don't modify src or test files
- **revert**: Reverts a previous commit (triggers PATCH version bump)

### Breaking Changes

Add `BREAKING CHANGE:` in the footer or append `!` after the type to trigger a MAJOR version bump:

```
feat!: redesign authentication flow

BREAKING CHANGE: The authentication API has changed completely.
```

## Examples

### Feature
```
feat(auth): add two-factor authentication support
```

### Bug Fix
```
fix(devices): resolve crash when scanning QR code without camera permission
```

### Breaking Change
```
feat(api)!: migrate to Supabase v2 authentication

BREAKING CHANGE: Supabase auth methods have new signatures.
Users will need to re-authenticate after this update.
```

### Documentation
```
docs(readme): update setup instructions for Windows
```

### Refactor
```
refactor(transactions): simplify transaction validation logic
```

## Branch Protection

### Main Branch
- Requires pull request reviews (at least 1 approval)
- Requires status checks to pass (CI tests, linting, formatting)
- Enforces linear history (rebase or squash merge)
- No direct pushes allowed

### Develop Branch  
- Requires status checks to pass (CI tests, linting)
- Allows merge commits
- Feature branches merge here first

## Branch Naming Convention

- **Feature branches**: `feature/description` or `feature/issue-number-description`
- **Bug fixes**: `bugfix/description` or `fix/issue-number-description`
- **Hotfixes**: `hotfix/description` (created from main, merged to main and develop)
- **Release branches**: `release/v1.2.3` (for release preparation)

## Workflow

1. Create feature branch from `develop`: `git checkout -b feature/my-new-feature develop`
2. Make changes with conventional commits
3. Push and create PR to `develop`
4. After PR approval and CI passes, merge to `develop`
5. When ready for release, merge `develop` → `main`
6. Semantic-release will automatically:
   - Analyze commits to determine version bump
   - Update `pubspec.yaml` version
   - Generate `CHANGELOG.md`
   - Create GitHub release with git tag
   - Attach build artifacts (APK, AAB)

## Required GitHub Secrets

### For Android Signing
- `KEYSTORE_BASE64`: Base64 encoded upload keystore file
- `KEYSTORE_PASSWORD`: Keystore password
- `KEY_ALIAS`: Key alias name
- `KEY_PASSWORD`: Key password

### For Environment Configuration
- `SUPABASE_URL`: Production Supabase URL
- `SUPABASE_ANON_KEY`: Production Supabase anonymous key

### For Firebase Hosting
- `FIREBASE_SERVICE_ACCOUNT`: Firebase service account JSON
- `FIREBASE_PROJECT_ID`: Firebase project ID

### For Google Play Deployment
- `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`: Google Play service account JSON

### For Code Coverage (Optional)
- `CODECOV_TOKEN`: Codecov integration token

## Initial Setup Commands

```bash
# Push initial commit to main
git push -u origin main

# Push develop branch
git push -u origin develop

# Set up branch protection in GitHub UI:
# Settings → Branches → Add branch protection rule
# - Branch name pattern: main
# - Require pull request reviews before merging (1 approval)
# - Require status checks to pass before merging
#   - Select: analyze-and-test
# - Require conversation resolution before merging
# - Do not allow bypassing the above settings

# Repeat for 'develop' branch with slightly relaxed rules
```

## Generating Android Signing Key

```bash
# Navigate to android/app directory
cd android/app

# Generate upload keystore
keytool -genkey -v -keystore upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias upload

# Convert to base64 for GitHub secret
base64 upload-keystore.jks | tr -d '\n' > upload-keystore.base64.txt

# Add the content of upload-keystore.base64.txt to GitHub secret KEYSTORE_BASE64
# IMPORTANT: Never commit .jks files to git!
```
