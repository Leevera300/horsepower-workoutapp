# Admin page plan

**English** | [한국어](admin.ko.md)

A small private web page for running Horsepower once other people use it. Planning only; nothing is built yet.
Part of the [overall plan](plan.md). Details per issue: [issues.md](issues.md).

## Why not now

Everything lives on the user's own phone until step 4, so there are no accounts or data to manage yet. Until the page exists, Supabase's own dashboard covers basic lookups for the few test accounts.

The permissions and the change history (#59) come early, together with the server schema. Adding them later means reworking every access rule.

## What it does

| Area | What you can do | Issue |
|---|---|---|
| Users | Find an account, correct its medal balance, reset an offensive name, suspend, delete | #60 |
| Records | Approve or reject the suspicious records that #33 hides from the leaderboards | #61 |
| Shop and exercises | Add, change and retire items, prices and exercises without an app update | #62 |
| Overview | Sign-ups, active users, workouts logged, popular items, records waiting for review | #63 |
| Change history | See who changed what, when and why | #59 #60 |

## When

| Step | Issue | Size | After | Why there |
|---|---|---|---|---|
| 4 Accounts and sync | #59 Admin permissions and change history | S | #28 | The access rules are being written then |
| 5 Leaderboards | #60 Sign-in and user management | L | #59 #29 #30 #32 | Real users become visible to each other |
| 5 Leaderboards | #61 Review flagged records | S | #60 #33 | #33 hides records "until resolved", and nothing else resolves them |
| Later | #62 Shop items and exercises from the server | L | #60 | Changes the app itself; app updates are enough until then |
| Later | #63 Overview numbers | S | #60 | Only worth reading once there are users |

No dates are set yet. #59, #60 and #61 fall before the store release, so steps 5 and 6 move back when they are scheduled.

## Rules

- **Workouts are never edited by an admin.** Rejecting a record hides it from the leaderboards; the user's own workouts and stats stay as they are
- **Medals are corrected by adding an entry**, never by changing the balance. The user sees the correction in their medal history
- **Nothing in the shop or exercise list is deleted**, only retired, so owned items and old workouts stay intact
- **Every change needs a reason** and is saved together with its line in the change history. That history can't be edited
- **An admin can't create or improve a record.** They can only show or hide one that came from a workout, and medals stay cosmetic

## Security

- Admins sign in with Google or Apple plus a code from an authenticator app. The database checks both, not only the page
- The admin list is changed only by a migration or in the Supabase dashboard, never from the page or the app
- The page holds no secret key. Suspending and deleting accounts run in a server function
- A Supabase ban stops new sign-ins but [leaves open sessions running](https://supabase.com/docs/guides/auth/auth-user-management), so the access rules check for suspension too
- Admins can see body weight, age and workouts. The privacy policy (#40) has to say so

## Left out

- Sending messages or notifications to users
- Editing a user's workouts or profile
- Several admin roles; one is enough while one person runs the app
- Refunds and subscriptions, which stay in RevenueCat and the stores

## Still to decide

| Question | Suggestion | Needed by |
|---|---|---|
| What is the page built with? | Flutter web, in an `admin/` folder of this repository: same language, same rules and exercise list as the app | #60 |
| Where does it run? | A static host on its own address, not linked from the app | #60 |
| Who is an admin? | Only Michael at first | #59 |
| Can users report a display name in the app? | Yes. Apple asks apps with user content for [reporting and blocking](https://developer.apple.com/app-store/review/guidelines/) (guideline 1.2), and public names may count. It would need its own issue | #40 |
