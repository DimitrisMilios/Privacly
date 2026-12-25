# Fixed Five-Slot Firestore Quota Without Cloud Functions

Status: accepted

Privacly must stay 100% free on the Firebase Spark plan, which excludes Cloud Functions and custom server code. To cap each Publisher at five Hosted Policies without trusting the client, we allocate five fixed document IDs (`slot_1` through `slot_5`) under `/users/{uid}/slots/` and enforce in `firestore.rules` that every `/policies/{slugId}` write references a matching slot owned by `request.auth.uid` and an existing or newly verified `legalConsentAccepted == true` user record.

## Considered Options

- **Cloud Functions counter**: Rejected because it requires upgrading to the Firebase Blaze billing plan.
- **Unbounded subcollection with client check**: Rejected because a malicious client could bypass UI limits and exhaust Spark storage quotas.

## Consequences

- `PolicySlug` ownership and updates are protected server-side by splitting `allow create` and `allow update` so only `resource.data.ownerUid` can modify an existing slug.
- Changing the free-plan cap later requires updating the fixed slot list in `firestore.rules` and the client slot constant together.
