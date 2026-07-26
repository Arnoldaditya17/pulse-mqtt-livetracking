## Summary

<!-- What does this PR change and why? Must link an assigned issue: Fixes #123 -->

**Linked issue:** Fixes #<!-- issue number -->

## Type of change

- [ ] Bug fix (non-breaking change that fixes an issue)
- [ ] New feature (non-breaking change that adds functionality)
- [ ] Breaking change (fix or feature that would cause existing API to change)
- [ ] Documentation only
- [ ] Tests only
- [ ] Example / demo update

## Merge checklist

<!-- Confirm each item that applies. PRs that meet this list are eligible to merge after review. -->

- [ ] I was **assigned** to the linked issue before I started coding
- [ ] This PR links the assigned issue (`Fixes #…`)
- [ ] I searched existing issues and PRs for duplicates
- [ ] Scope is focused (no unrelated drive-by changes)
- [ ] `flutter pub get`, `flutter analyze`, and `flutter test` pass locally
- [ ] Public API / behavior changes are documented (README, example, or dartdoc)
- [ ] User-visible changes have an entry under `## Unreleased` in CHANGELOG.md
- [ ] No secrets, credentials, or private broker URLs in the diff
- [ ] I agree to license this contribution under the project Apache License 2.0

## Test plan

<!-- How did you verify this works? Include commands, platforms, or manual steps. -->

```bash
flutter pub get
flutter analyze
flutter test
```

- [ ] Smoke test / unit tests (above)
- [ ] Example app (`cd example && flutter run`) — if UI or integration behavior changed
- [ ] Manual MQTT test — if connect/subscribe/publish behavior changed

## Screenshots / logs (optional)

<!-- For UI or demo changes -->
