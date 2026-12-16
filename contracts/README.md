# Vertragspaket (Vertrags-Freeze 17.12.2026)

Verbindliche Schnittstelle zwischen allen Diensten. Grundlage: `docs/konzept/Projektkonzept.md`. Änderungen nur additiv und nur per Pull Request; Breaking Changes brauchen eine neue Version (neue Datei `*.v2.json`, `eventVersion` erhöhen).

| Datei | Inhalt |
|---|---|
| `schemas/*.v1.json` | JSON Schemas (Draft 2020-12) für die vier Ereignisse und das Fehler-Topic |
| `examples/*.json` | gültige Beispielnachrichten zu jedem Schema |
| `openapi.yaml` | OpenAPI 3.1.0 für alle REST-Endpunkte |

## Topics, Schlüssel, Partitionen

| Topic | Schlüssel | Partitionen | Aufbewahrung | Schreiber | Ereignisse |
|---|---|---|---|---|---|
| `payments` | `cardToken` | 6 | unbegrenzt | payment-api | `PaymentAuthorized` |
| `decisions` | `cardToken` | 6 | unbegrenzt | fraud-detector | `PaymentDecision` |
| `case-events` | `caseId` | 3 | unbegrenzt | case-service | `CaseOpened`, `CaseResolved` |
| Detector-Changelog | `cardToken` | 6 | kompaktiert | Kafka Streams | Gedächtnis- und Duplikat-Speicher |
| `payments-dlq` | unverändert übernommen | 1 | unbegrenzt | fraud-detector | `PaymentDlq` |

Jeder Kafka-Record trägt zusätzlich die Kopfzeile `correlationId`. Topics werden explizit per Skript angelegt; automatisches Anlegen ist aus.

## Ereignis-Umschlag

Alle Ereignisse haben denselben Umschlag:

| Feld | Typ | Bedeutung |
|---|---|---|
| `eventId` | UUID | eindeutige ID des Ereignisses |
| `eventType` | string | Name des Schemas, z. B. `PaymentAuthorized` |
| `eventVersion` | integer | 1; steigt bei Breaking Changes |
| `occurredAt` | date-time (RFC 3339, UTC) | **Ereigniszeit**, gesetzt vom Erzeuger – nie die Uhrzeit beim Verarbeiten |
| `correlationId` | string | Kennung über den ganzen Ablauf, Kopfzeile in HTTP und Kafka |

Unbekannte Felder werden ignoriert; die Schemas verbieten keine zusätzlichen Felder, damit additive Erweiterungen alte Consumer nicht brechen.

## Deterministische Ableitungen

### paymentId

`paymentId = UUID.nameUUIDFromBytes(UTF-8(merchantId + ":" + idempotencyKey))` – eine deterministische UUID v3 (MD5 mit gesetzten Versions-/Variantenbits).

Testvektor: `merchantId = "shop-01"`, `Idempotency-Key = "idem-abc-123"` → `36d4485d-4634-3607-8dc1-671a6bce64b1`.

Eine Wiederholung mit demselben Schlüssel ergibt dieselbe `paymentId`; ein neuer Zahlversuch bekommt einen neuen Schlüssel.

### cardToken

`cardToken = "tok_" + hex_lower(HMAC-SHA-256(secret, panDigits))[0..32)`

- `panDigits`: Kartennummer nur aus Ziffern (Leerzeichen und Bindestriche entfernt)
- `secret`: Umgebungsvariable `CARD_TOKEN_SECRET`
- 16 Byte = 32 Hex-Zeichen; **je Karte stabil**, sonst stimmt das Gedächtnis des Detectors nicht

Testvektor: `secret = "dev-secret"`, PAN `4111111111111111` → `tok_b8de1e259f28c473415763c01e08961a`.

Die Kartennummer erscheint nie in Kafka, Logs oder Datenbank.

### caseId

`caseId = "case-" + paymentId` – doppelte Zustellung derselben Entscheidung erzeugt keinen zweiten Fall.

### correlationId

Aus der HTTP-Kopfzeile `X-Correlation-Id`, sonst neu als UUID erzeugen. Sie steht in jedem Logeintrag (MDC), im Ereignis-Umschlag und als Kafka-Header `correlationId`; Kafka Streams reicht Kopfzeilen weiter, Consumer legen sie wieder ins MDC.

## Status- und Entscheidungswerte

**Ergebnis (`PaymentDecision.decision`)**

| Wert | Bedeutung | Zahlungsstatus | Rang |
|---|---|---|---|
| `APPROVE` | freigeben | `APPROVED` | 3 |
| `DECLINE` | ablehnen | `DECLINED` | 3 |
| `MANUAL_REVIEW` | manuell prüfen | `MANUAL_REVIEW` | 2 |

**Zahlungsstatus (`payment_status.status`, `GET /api/v1/payments/{id}`)**

| Status | Rang | Bedeutung |
|---|---|---|
| `IN_REVIEW` | 1 | autorisiert, Prüfung läuft |
| `MANUAL_REVIEW` | 2 | Fall eröffnet, manuelle Prüfung |
| `APPROVED` | 3 | freigegeben, darf eingezogen werden |
| `DECLINED` | 3 | abgelehnt (automatisch oder nach Fallentscheidung) |

**Übergänge (nur vorwärts, Rangvergleich)**

| Ereignis | Zahlungsstatus |
|---|---|
| `PaymentAuthorized` | `IN_REVIEW` |
| `PaymentDecision` mit `APPROVE` / `DECLINE` / `MANUAL_REVIEW` | `APPROVED` / `DECLINED` / `MANUAL_REVIEW` |
| `CaseOpened` | ändert den Zahlungsstatus nicht, setzt den Fall auf `OPEN` |
| `CaseResolved` mit `RELEASED` / `FRAUD_CONFIRMED` | `APPROVED` / `DECLINED` |

Die Projektion schreibt mit einer einzigen Anweisung „einfügen oder aktualisieren“ und Rangvergleich: `INSERT … ON CONFLICT (payment_id) DO UPDATE … WHERE excluded.rank > payment_status.rank`. Ein Ereignis mit gleichem oder niedrigerem Rang lässt den Stand unverändert. Die Verlaufstabelle hat eine Eindeutigkeitsregel je (`payment_id`, `event_type`), damit Wiederholungen in `payments` keine doppelten Einträge erzeugen. Alle Zeitstempel stammen aus `occurredAt`.

**Fallentscheidung (`CaseResolved.resolution`, `POST /api/v1/case-resolutions`)**

| Wert | Bedeutung | Zahlungsstatus |
|---|---|---|
| `FRAUD_CONFIRMED` | Betrug bestätigt | `DECLINED` |
| `RELEASED` | freigegeben | `APPROVED` |

**Regel-IDs:** freie Strings (z. B. `HIGH_AMOUNT`, `CARD_VELOCITY`); die Wahrheit ist die versionierte Regeldatei des Detectors, `ruleVersion` steht in jedem Ergebnis.

## Fehlerverhalten (REST)

Fehler antworten als RFC-9457-`ProblemDetail` mit dem Medientyp `application/problem+json` und der Erweiterung `code`:

| HTTP | `code` | Dienst | Bedeutung |
|---|---|---|---|
| 400 | `VALIDATION_ERROR` | alle | ungültige Syntax oder Kopfzeile |
| 422 | `VALIDATION_ERROR` | payment-api | fachlich ungültig, z. B. `amountMinor <= 0` |
| 402 | `BANK_DECLINED` | payment-api | Bank hat abgelehnt; kein Ereignis |
| 503 | `BANK_TIMEOUT` | payment-api | Bank nicht rechtzeitig; `Retry-After` gesetzt |
| 503 | `KAFKA_UNAVAILABLE` | payment-api | Kafka nicht erreichbar; `Retry-After` gesetzt |
| 404 | `PAYMENT_NOT_FOUND` | query-service | Zahlung unbekannt oder noch nicht projiziert |
| 404 | `CASE_NOT_FOUND` | query-service, case-service | Fall unbekannt |
| 409 | `CASE_ALREADY_RESOLVED` | case-service | Fall bereits entschieden |

`Retry-After` ist eine ganze Zahl in Sekunden. Bei `503` wiederholt der Shop denselben Zahlversuch mit demselben `Idempotency-Key`.

## Gesundheits- und Metrik-Endpunkte

Nicht Teil von `openapi.yaml`, aber Pflicht je Dienst: `GET /health/live`, `GET /health/ready`, `GET /actuator/prometheus` (Micrometer).
