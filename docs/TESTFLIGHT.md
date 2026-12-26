# Bonbox über TestFlight aufs iPhone – ohne Mac

Es läuft wie bei Timaro: `.github/workflows/testflight.yml` baut die App bei jedem Push auf `main`,
signiert sie in der Cloud und lädt sie zu TestFlight hoch. Solange die Secrets fehlen, wird der
Upload übersprungen (grüner Lauf mit Hinweis).

## 1. App Group registrieren

https://developer.apple.com/account/resources/identifiers/list/applicationGroup → **+** → *App Groups*

- Description: `Bonbox` · Identifier: `group.app.ivelo.bonbox`

## 2. Zwei App-IDs registrieren

https://developer.apple.com/account/resources/identifiers/list → **+** → *App IDs* → *App*

| Description | Bundle ID (Explicit) | Capability |
|---|---|---|
| `Bonbox` | `app.ivelo.bonbox` | App Groups → `group.app.ivelo.bonbox` |
| `Bonbox Widget` | `app.ivelo.bonbox.widget` | App Groups → `group.app.ivelo.bonbox` |

## 3. App in App Store Connect anlegen

https://appstoreconnect.apple.com/apps → **+** → *Neue App*

- Plattform: iOS · Name: `Bonbox` (falls vergeben z. B. „Bonbox – Garantie & Bons“)
- Primäre Sprache: Deutsch · Bundle-ID: `app.ivelo.bonbox` · SKU: `bonbox`

## 4. Secrets in GitHub eintragen

https://github.com/jerryMittich/bonbox/settings/secrets/actions → *New repository secret*

Es sind dieselben vier Werte wie bei Timaro, der API-Schlüssel gilt für das ganze Team:

| Name | Inhalt |
|---|---|
| `ASC_KEY_ID` | Schlüssel-ID |
| `ASC_ISSUER_ID` | Issuer-ID (UUID) |
| `ASC_KEY_P8` | kompletter Inhalt der `.p8`-Datei inkl. `-----BEGIN PRIVATE KEY-----` / `-----END PRIVATE KEY-----` |
| `APPLE_TEAM_ID` | Team-ID (10 Zeichen) |

GitHub zeigt gespeicherte Secrets nicht mehr an. Wenn du die `.p8`-Datei von Timaro nicht mehr hast:
App Store Connect → *Benutzer und Zugriff* → *Integrationen* → *Team-Schlüssel* → **+**, Zugriff **Admin**.

## 5. Build starten und installieren

1. GitHub → *Actions* → *TestFlight* → *Run workflow*. Apple verarbeitet den Build danach noch 10–30 Minuten.
2. App Store Connect → Bonbox → *TestFlight* → *Interne Tests* → Gruppe anlegen, dich selbst hinzufügen.
3. In der **TestFlight**-App auf dem iPhone installieren.

## Auf dem iPhone prüfen

Das geht nur auf einem echten Gerät, nicht im Simulator:

- [ ] Bon mit der Kamera scannen: Händler, Datum und Produkte werden erkannt
- [ ] Mitteilungen erlauben, nachdem das erste Produkt gesichert ist
- [ ] Widget auf Home- und Sperrbildschirm, Antippen öffnet das Produkt
- [ ] „Etwas ist kaputt?“ → Schreiben mit Bon per Mail verschicken: Betreff, Text und Bild sind dabei

Nach einer Freigabe im App Store `MARKETING_VERSION` in `project.yml` erhöhen.
