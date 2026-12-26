# Improvement plan

Work in progress. Ticked items are finished and tested. Items marked "written" are in the code but have not been run yet. This file is deleted when none is open.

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
- [ ] 1. GitHub Actions: written, runs for the first time after the push
- [x] 2. SwiftLint in strict mode
- [ ] 3. UI tests with recorded answers: written, never run
- [ ] 4. English and Arabic: translated, the owner still has to review the Arabic
- [ ] 5. Accessibility: labels and sizes are in the code, the audit is written but never run
- [x] 6. Privacy manifest
- [ ] 7. iPad and landscape: written, never seen on a device or simulator
- [x] 8. Versioned saved data
- [x] 9. Crash reports and events
- [ ] 10. Speed numbers: tests written, never run

## Phase 4: README and repository
- [x] README
- [ ] Screenshots, recording and speed numbers
- [x] Personal team ID removed from the project file
- [x] MIT licence
- [ ] Repository description and topics, on GitHub

## Phase 5: release
- [x] Store texts, privacy policy and the owner's checklist
- [ ] Archive that passes validation: needs the owner's Apple Developer account
