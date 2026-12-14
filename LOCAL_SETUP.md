# Local configuration

Run flutterfire configure locally with your Firebase project before building. Keep generated credentials out of Git. Check Firebase Security Rules and restrict API keys in Google Cloud.

## Firestore access tests

Each coach owns one team at teams/{uid} and the app records under users/{uid}.
Other users, unscoped legacy collections and unknown paths are denied by default.
Run from the repository root with Java 21+, Node 22+ and Firebase CLI installed.

```sh
npm ci --prefix rules-tests
firebase emulators:exec --project demo-foot-manager --only firestore --config firebase.rules.json "npm --prefix rules-tests test"
```
