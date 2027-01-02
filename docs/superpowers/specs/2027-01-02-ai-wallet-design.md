# AI wallet: design

**Status:** approved in chat on 2027-01-02. Items marked *(call)* are the builder's choices.

## Intent

Turn the offline expense tracker into one you can talk to: log spending in plain words, ask about your money, and get warned early. For daily personal use and as a portfolio piece. "AI wallet" does not mean crypto or moving real money.

## Goals

- **Assistant tab.** "lunch 12 ringgit, cash" becomes a filled-in card. Nothing is saved until the user taps Confirm. The card can be edited or discarded.
- **Questions about money.** The app does the maths; the AI only words the answer.
- **Insights without AI:** unusual spending, upcoming recurring payments, budget warnings.
- **Gemini with the user's own key**, entered in Settings, never in backups. Without a key everything else works offline.
- **Basics fixed first:** correct, editable exchange rates; ringgit; budgets by category; the broken dashboard menu.

## Non-goals

Receipt photos, voice, bank connections, automatic rate updates, chat history kept after closing.

## Anti-goals

- The AI writing to the database by itself.
- Individual transactions or notes from the database leaving the device. Only the user's messages, wallet and category names, budget names, and totals are sent. Consequence: questions about single transactions cannot be answered.
- Totals that are silently wrong.

## Approaches

1. **Gemini with app-run tools (picked by the user).** Smart, light, free tier. Messages and totals go to Google.
2. **Model on the computer.** Private, but a large download, weaker answers, poor on phones.
3. **Send all data to the AI and let it add up.** Dropped: leaks every transaction and gets sums wrong.

## Decisions

- Model `gemini-helium`: free tier, function calling. Interactions API, `store: false`, key in the `x-goog-api-key` header. Checked against Google's docs on 2027-01-02; free-tier content may be used to improve Google's products. *(call)*
- Key kept by `flutter_secure_storage`, encrypted by the operating system. *(call)*
- Rates are integers: millionths of a currency unit per 1 USD. Defaults are the 2026-12-31 rates from frankfurter.dev. *(call)*
- Budgets are monthly, in their own currency, optionally tied to one expense category. Existing budgets and recurring items stay USD, as the app displayed them. *(call)*
- Warnings: budget at 80% and over 100%; a category above 1.5x its average over the last 3 months, needing 2 months of history; recurring payments due within 7 days. *(call)*
- Transfers between currencies convert the received amount; before, 100 USD arrived as 100 JPY. *(call)*
- Budgets and Recurring had no way in from the menu; they are linked from Settings. *(call)*
- All tabs reload when data changes. *(call)*
