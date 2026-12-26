# Bonbox im App Store veröffentlichen

Texte und Angaben für App Store Connect zum Kopieren, dazu eine Checkliste.

## Checkliste

- [ ] TestFlight eingerichtet ([TESTFLIGHT.md](TESTFLIGHT.md)) und auf dem iPhone geprüft
- [ ] Name geprüft: im App Store frei, keine ältere Marke in der gleichen Branche (z. B. DPMA, EUIPO)
- [ ] GitHub Pages eingeschaltet: *Settings → Pages → Deploy from a branch → `main` / `/docs`*
- [ ] Datenschutz- und Support-Seite erreichbar
- [ ] Store-Texte, Screenshots, Datenschutz-Angaben und Altersfreigabe ausgefüllt
- [ ] Review-Notizen und Bildschirmaufnahme hinterlegt → *Zur Prüfung einreichen*

## App-Informationen

| Feld | Wert |
|---|---|
| Name (max. 30) | `Bonbox – Garantie & Bons` |
| Untertitel DE (max. 30) | `Kassenbons & Fristen im Blick` |
| Subtitle EN (max. 30) | `Receipts & warranty reminders` |
| Sottotitolo IT (max. 30) | `Scontrini e garanzie` |
| Primäre Kategorie | Dienstprogramme |
| Sekundäre Kategorie | Shopping |
| Datenschutzrichtlinie-URL | `https://jerrymittich.github.io/bonbox/privacy.html` |
| Support-URL | `https://jerrymittich.github.io/bonbox/support.html` |
| Copyright | `2026 Jerome Mittich` |

### Keywords DE (max. 100)

```
Kassenbon,Gewährleistung,Beleg,Quittung,Rechnung,Scanner,Reklamation,Erinnerung,Garantieschein
```

### Beschreibung DE

```
Die Waschmaschine streikt, und der Kassenbon ist weg oder verblasst? Mit Bonbox hast du ihn sofort parat und weißt, ob du noch Garantie hast.

BON SCANNEN
• Mit der Kamera, aus deinen Fotos oder als PDF
• Händler, Datum und Produkte werden direkt auf dem iPhone gelesen
• Mehrere Produkte auf einem Bon? Jedes bekommt seinen eigenen Eintrag

FRISTEN IM BLICK
• Gewährleistung des Händlers und Garantie des Herstellers getrennt
• Erinnerung rechtzeitig vor dem Ablauf
• Widgets für Home- und Sperrbildschirm

WENN ETWAS KAPUTTGEHT
• Du siehst, wer zuständig ist und was du beweisen musst
• Fertiges Reklamationsschreiben, das du mit dem Bon verschickst

PRIVAT
Kein Konto, kein Server, keine Werbung, kein Tracking. Alle Daten bleiben auf deinem iPhone.

Die Hinweise gelten für Käufe bei Händlern in der EU und sind keine Rechtsberatung.
```

### Description EN

```
The washing machine has stopped and the receipt is lost or faded? With Bonbox you have it at hand and know whether you are still covered.

SCAN THE RECEIPT
• With the camera, from your photos or as a PDF
• Shop, date and products are read right on your iPhone
• Several products on one receipt? Each gets its own entry

KNOW YOUR PERIODS
• The seller's legal warranty and the manufacturer's guarantee, kept apart
• A reminder in good time before the end
• Widgets for Home Screen and Lock Screen

WHEN SOMETHING BREAKS
• See who is responsible and what you have to prove
• A complaint letter, ready to send with the receipt

PRIVATE
No account, no server, no ads, no tracking. All data stays on your iPhone.

The guidance applies to purchases from shops in the EU and is not legal advice.
```

## Screenshots

*Actions → Screenshots → Run workflow* nimmt sie mit Beispieldaten auf (Deutsch, Englisch, Italienisch,
1206 × 2622 px). Das Ergebnis liegt im Branch `screenshots`. `dark-receipts` ist nur zur Kontrolle.

## Datenschutz-Angaben

*Erheben Sie oder Ihre Drittanbieter Daten von dieser App?* → **Nein.** Alles wird nur auf dem Gerät verarbeitet.

## Altersfreigabe

Alle Fragen „Keine“ bzw. „Nein“ → **4+**.

## Notizen für den App-Review (Englisch)

```
Bonbox stores receipts and shows when the legal warranty or a guarantee ends. No login is needed.
- Choose a language, go through the introduction and tap "Get started". Then tap + and "Scan receipt" (camera), "Choose photo" or "Choose PDF or file".
- Check the suggested details and tap Save. Then allow notifications.
- Open the product and tap "Something broken?" for the guidance and the letter.
- Widget "Bonbox" on the Home Screen and Lock Screen.
The camera is only used to scan receipts. Text recognition runs on the device. There is no server, no analytics, no ads, no AI service and no In-App Purchase. All data stays on the device.
```
