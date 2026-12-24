# Release verification

Record the commit, Flutter version, OS, device, tester, date and result for each case. Use a disposable backend and fictional people. A blank row means the check is pending.

| Case | Exercise | Expected result | Result |
| --- | --- | --- | --- |
| Missing configuration | Launch without Dart defines | A setup message appears before any login | |
| First owner | Follow setup from a clean checkout and sign in | The owner dashboard opens for the sample business | |
| Session | Restart the app, then sign out and restart again | The session restores only before sign-out | |
| Counter | Add items worth Rs. 1,000 and apply WELCOME10 once | Rs. 100 off before other adjustments | |
| Payment | Record part of the bill, then the balance | The outstanding amount falls to zero and receipts match payments | |
| Order tracking | Move a test order through staff stages and delivery | The right customer sees the updated status | |
| Data separation | Use two unrelated test customers and two businesses | Only permitted orders, reports and files are visible | |
| Lost connection | Disconnect during save and reconnect | The outcome is clear and retry does not create duplicate charges | |
| Navigation | Close the scanner or location screen while a lookup is pending | No stale navigation or disposed-widget error | |
| Devices | Repeat on an Android phone and an iPhone | Keyboard, back navigation and permission prompts remain usable | |

Capture the owner dashboard, checkout and order timeline only after testing. Review each screenshot for names, phone numbers, location, account IDs, embedded codes and financial details before publication.

Before tagging a release, link the passing workflow, record any remaining limitations and verify upgrade and rollback on a disposable copy. Keep this record separate from the release notes.
