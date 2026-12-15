---
name: slack-update
description: Writes a short Polish Slack update about finished work (merged PR, closed issue, research result) in the user's own format. Use when asked to write a Slack message, "napisz na slacka", "wiadomość na slacka", "update na slacka" or similar.
---

# Slack update

Write one Slack message the user pastes into the team channel. Do not post it anywhere yourself.

## Gather first

Collect the facts before writing; do not ask for what you can look up.

- **Linear issue URL(s)**: from the branch name (`ONS-123`), commit messages, PR body or conversation. Use the full `https://linear.app/onside-app/issue/ONS-123/<slug>` form; read the slug from the issue (Linear `get_issue`) if you don't have it.
- **PR URL(s)** and state: `gh pr view <n> --json url,state,mergedAt`. Write `merged` after the link only if it is merged or the user says to write as if it were.
- **Example link** (optional): a production URL that shows the feature, followed by ` przykład`. Add it only if the user gives one or it is obvious from the work.
- **What changed for whom**: read the PR description and the diff summary. The message is about the effect, not the implementation.

## Format

```
<Linear issue URL>
<more Linear issue URLs, one per line>
<PR URL> merged
<example URL> przykład
<one sentence>
```

- Links come first, one per line, with no labels or bullets. Leave out any link that does not exist (no PR for research, no issue for a side fix).
- The sentence goes on the line right after the links, with no blank line between them.
- Several issues closed by one change: list all issue links, and the sentence may end with `merged` instead of a PR line.

## The sentence

- Polish, one sentence (two only when a follow-up action is needed). Roughly 15 to 35 words.
- Past tense or "X mogą teraz Y" for new abilities: name who benefits (admini, audytorzy, auditor admin) and what they can now do.
- Describe the user-visible effect. Add the reason or consequence in a short clause when it matters ("więc upload jest kilkadziesiąt razy mniejszy").
- Purely internal changes start with `DX:`.
- If something still has to happen after merge (data refresh date, a script someone must run), say it plainly in the same message.
- Keep English technical terms as the team uses them: merged, upload, PR, AshAdmin, Dataspace, expo router. Feature and option names as they appear in the UI.
- No period at the end, no bold, no emoji, no bullet lists, no "PR #123" in the text (the links carry that), no greeting, no thanks.
- First letter may be lowercase; match the casual tone.

## Output

Give the message in one ```text block so it copies cleanly, with nothing else around it unless a fact was missing (then say which one in one line below the block).

## Examples (the user's own messages)

```text
https://linear.app/onside-app/issue/ONS-187/wyliczenie-kpi-dla-raportu-sfl
https://github.com/Alergeek-Ventures/onside/pull/572 merged
https://dp-platform.com/dataspace?focus=SUI przykład

nowy ekran Dataspace (tymczasowe wejście z listy federacji), który porównuje ligę z ligami o podobnej wartości składów na KPI z raportu SFL
```

```text
https://linear.app/onside-app/issue/ONS-187/wyliczenie-kpi-dla-raportu-sfl

Co do raportu SFL sprawdziłem na danych SquadAssist i da się policzyć wszystkie 4 wskaźniki dla dowolnego kraju
```

```text
https://github.com/Alergeek-Ventures/onside/pull/551 merged
Nocny agent znalazł błędy i naprawił powiązania z wikipedią dla 18 klubów, które wskazywały złe artykuły. Nowe opisy pojawią się przy comiesięcznym odświeżeniu 15.12, chyba że ktoś z dostępem do konsoli produkcyjnej uruchomi skrypt z PR
```

```text
https://linear.app/onside-app/issue/ONS-164/wydzielic-meetingi-do-osobnej-domeny
https://github.com/Alergeek-Ventures/onside/pull/541 merged
DX: meetingi (live, upload, bot, transkrypcja, podsumowania) zostały wydzielone z Onside.Artifacts do osobnej domeny Onside.Meetings
```

```text
https://linear.app/onside-app/issue/ONS-179/dodac-akcjie-zmiany-roli-usera-w-ash
https://github.com/Alergeek-Ventures/onside/pull/538 merged
Admini mogą teraz zmienić rolę usera w AshAdmin i podejrzeć aplikację jako dowolny użytkownik, z jego uprawnieniami i w trybie tylko do odczytu
```

```text
https://linear.app/onside-app/issue/ONS-183/usuwanie-dokumentowmeetingow-uzytych-w-audycie
https://github.com/Alergeek-Ventures/onside/pull/532 merged
admin i auditor admin mogą teraz usunąć dokument lub meeting użyty w audycie
```

```text
https://linear.app/onside-app/issue/ONS-174/przetwarzanie-filmu-na-audio
https://github.com/Alergeek-Ventures/onside/pull/520 merged
audytorzy mogą teraz wrzucać do importu nagrania wideo a przeglądarka od razu wyciąga z nich dźwięk, więc upload jest kilkadziesiąt razy mniejszy i problem za dużych plików wideo znika
```

```text
https://linear.app/onside-app/issue/ONS-109/meetingi-obsluga-bledow
https://linear.app/onside-app/issue/ONS-110/poprawic-korzystanie-z-expo-router

Obsługa błędów w meetingach mobile, poprawki expo router merged
```
