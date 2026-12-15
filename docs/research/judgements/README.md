# Judging guide

Thank you for helping evaluate the mechanic search. It takes about 30–45 minutes.

## Before you start

- **What this is:** a student course project (Nkenten AutoCare). You'll grade how suitable some fictional mechanics are for some fictional driver requests. Your grades help us compare two ways of ranking mechanics, and may be reported in the project's paper.
- **Taking part is voluntary.** You can stop at any time without giving a reason. If you stop, any grades you've already given won't be used.
- **No personal data:** don't put your name or contact details in the sheet. We record only your role, such as "mechanic" or "driver".
- **Where your sheet goes:** it's saved in this folder of the project's repository. If you send it by email or on paper, that copy is deleted or destroyed once it's saved here.
- If you're happy with this, tell the person who gave you the sheet, then carry on below.

## How to grade

1. Copy `judge-sheet.csv` to `judge-<your role>.csv`, for example `judge-mechanic.csv` or `judge-driver.csv`. Don't put your name in it.
2. Each row is one mechanic who could answer one driver's request. Read the `situation`, `service` and `urgency`, then look at that mechanic's distance, availability, how old the availability report is (`report_age_h`), and whether they're assessed for this service.
3. In the `grade` column, enter:

   | Grade | Meaning |
   |---|---|
   | 3 | Best choice: I'd send this driver here first |
   | 2 | Good choice: sensible to recommend |
   | 1 | Acceptable only if better options aren't possible |
   | 0 | Not suitable for this request |

4. Grade each row on its own merits; several mechanics can get the same grade. Rows are in ID order, not in any ranking. Add a short `judge_note` if something drove your grade.
5. Don't discuss your grades with other judges until everyone has finished.

All mechanics in the sheet are fictional.
