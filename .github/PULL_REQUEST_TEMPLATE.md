## Summary
<!-- What changed and why? -->

## Verification
- [ ] `xcodegen generate` run cleanly (if `project.yml` or file layout changed)
- [ ] `xcodebuild test -project FolderMint.xcodeproj -scheme FolderMint -destination 'platform=macOS'` passed
- [ ] Any new bundled icon assets use transparent `1024×1024` lossless WebP
- [ ] Tested in Light and Dark mode (if UI changed)
