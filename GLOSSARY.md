# Privacly

Privacly is a free, open-source developer utility for authoring, customizing, and hosting App Store and Google Play legal documents (Privacy Policies and Terms & Conditions).

## Language

### Authoring & Documents

**Policy Configuration**:
The complete set of app identity details, distribution platforms, monetization model, third-party services, device permissions, regional compliance blocks, custom clauses, and template styling for one application.
_Avoid_: Form state, settings, draft blob

**Legal Document**:
A generated Privacy Policy or Terms & Conditions artifact rendered from a Policy Configuration into numbered sections, paragraphs, bullet lists, and official reference links.
_Avoid_: Text output, page, copy

**Template Style**:
The visual presentation applied to a developer's published document (theme mode, brand accent color, font family, card vs. flat layout, optional logo, header tagline, table of contents, and copyright footer), completely separate from the Privacly studio interface.
_Avoid_: Skin, clay theme, branding

**Preset**:
A curated starting Policy Configuration for a common indie app archetype (Zero-Data Utility, Firebase + AdMob, or SaaS / Subscription).
_Avoid_: Template, starter kit

### Hosting & Accounts

**Publisher**:
An indie developer or studio signed in via Google or GitHub to publish and manage hosted legal documents.
_Avoid_: User, client, customer, admin

**Liability Shield**:
The mandatory non-liability, indemnification, and passive-conduit agreement a Publisher must accept before publishing any hosted document.
_Avoid_: TOS popup, waiver, EULA

**Hosting Slot**:
One of the five fixed publication positions (`slot_1` through `slot_5`) allocated to each Publisher on the free plan.
_Avoid_: Project quota, bucket, seat

**Hosted Policy**:
A published legal document bound to a Publisher's Hosting Slot and accessible publicly at a permanent URL.
_Avoid_: Deployment, live draft, site

**Policy Slug**:
The permanent, URL-safe identifier assigned to a Hosted Policy upon first publication (for example, `arcade-dash-s1ab2c`) that stays immutable across subsequent edits so live App Store and Google Play links never break.
_Avoid_: Route ID, permalink key, short code

**Stateless Link**:
A self-contained read-only link (`/view?d=...`) carrying a compressed Policy Configuration directly in the URL with no server storage required.
_Avoid_: Magic link, share token, encoded hash

**Erasure**:
Permanent, irreversible deletion of a Publisher's account along with every Hosting Slot and Hosted Policy they own.
_Avoid_: Deactivation, soft delete, archive
