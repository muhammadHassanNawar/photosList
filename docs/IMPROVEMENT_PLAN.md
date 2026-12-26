# Improvement plan

Work in progress. Ticked items are finished and tested. This file is deleted at the very end.

Baseline at `bb69421`: 32 unit tests, 0 failures, 1 project warning (Xcode, iPhone 17 simulator, iOS 27.2, 26 December 2026).

## Phase 1: bugs
- [x] 1. Saved photos for every temporary failure
- [x] 2. Error view with "Try again"
- [x] 3. Last row with "Try again" for a failed page
- [x] 4. Separate offline texts
- [x] 5. Keep paging past repeated or empty pages
- [x] 6. Return photos before saving them
- [ ] 7. Owner: cancel the old Flickr key on the Flickr website

## Phase 2: missing cases and features
- [x] 1. URLSession adapter, Alamofire removed
- [x] 2. Swift 6 language mode
- [x] 3. Small pictures in the list, memory limit
- [x] 4. Credit and licence
- [x] 5. Zoom, swipe, share and save
- [x] 6. Refresh when the connection returns
- [x] 7. Recent searches
- [x] 8. Filters
- [x] 9. Favorites
- [x] 10. Light and dark mode
- [x] 11. Sample banner removed
- [x] 12. Flickr for developers only
- [x] 13. Wikimedia Commons backup, because Openverse allows 10 anonymous searches a day

## Phase 3: what reviewers expect
- [ ] 1. GitHub Actions
- [ ] 2. SwiftLint
- [ ] 3. UI tests with recorded answers
- [ ] 4. English and Arabic
- [ ] 5. Accessibility
- [ ] 6. Privacy manifest
- [ ] 7. iPad and landscape
- [ ] 8. Versioned saved data
- [ ] 9. Crash reports and events
- [ ] 10. Speed numbers

## Phase 4: README and repository
- [ ] README, screenshots, recording
- [x] Personal team ID removed from the project file
- [ ] MIT licence
- [ ] Repository description, topics and old branches

## Phase 5: release
- [ ] Store texts, privacy policy, owner's checklist, archive
