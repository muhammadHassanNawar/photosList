# Release checklist

Version 2.0, build 1. Raise `CURRENT_PROJECT_VERSION` for every upload.

## For the owner, in the Apple Developer account and App Store Connect
1. [ ] Join the Apple Developer Program, if you have not.
2. [ ] Put your team ID in `Config/Secrets.xcconfig` (see the README).
3. [ ] Register the bundle identifier `com.m.photosList`, or choose another one if it is taken.
4. [ ] Create the app in App Store Connect, with English (primary) and Arabic.
5. [ ] Add a contact address to `docs/PRIVACY.md`, publish the page and enter its address.
6. [ ] Enter a support address.
7. [ ] Copy the texts, privacy answers and age rating from `APP_STORE.md`.
8. [ ] Upload screenshots for iPhone and iPad, in both languages.
9. [ ] Ask a native speaker to read the Arabic texts.
10. [ ] In Xcode, choose *Any iOS Device*, then *Product > Archive*, then *Validate App*.
11. [ ] After validation passes, choose *Distribute App > TestFlight*.
12. [ ] Test on a real iPhone and iPad before you invite others.

## Before many people use the app
Openverse allows 10 anonymous searches a day for each IP address, and Wikimedia Commons is often busy.
For a public release, put a small server between the app and Openverse that holds a registered key.
A key inside the app could be read by anyone.
