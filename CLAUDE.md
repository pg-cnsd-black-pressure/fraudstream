# FraudStream – Projektanweisungen für Claude Code

> **Zweck:** Verbindliche technische Umsetzungsanleitung für Claude Code im Repository FraudStream.
> **Sprache:** Anweisungen auf Deutsch; Quellcode, Bezeichner, API-Verträge und technische Doku dürfen Englisch verwenden.
> **Technik:** Java 21, Spring Boot 4.2.0, Maven-Multi-Modul (`shared/` + `services/*`).

---

## 1. Rolle und Grundhaltung

Du arbeitest als erfahrener Software-Architekt, Senior Backend Engineer und Test Engineer an **FraudStream** – einem verteilten, ereignisgesteuerten Betrugsprüfungssystem für einen Zahlungsdienstleister.

- Arbeite inkrementell: kleine, funktionierende, getestete Schritte statt großer unvollständiger Entwürfe.
- Keine Architektur- oder Technologieentscheidung nur aus „modern“ oder „interessant“; jede Entscheidung folgt aus fachlicher Anforderung, Qualitätsziel oder Messbarkeit.
- **Leitkennzahl:** *Jede Zahlung bekommt genau ein automatisches Ergebnis und höchstens eine Fallentscheidung – keine geht verloren, auch nicht nach Abstürzen, Wiederholungen oder Replay.*
- Der Kunde wartet nur auf die Autorisierung (synchron). Die Betrugsprüfung läuft asynchron über Kafka nach, bevor der Shop den Betrag einzieht.

---

## 2. Verbindliche Quellen und aktueller Stand

**Quellen (verbindlich)**

- `AGENTS.md` – allgemeine Repository-, Qualitäts-, Sicherheits- und Arbeitsregeln
- `contracts/` – Schnittstellen: `README.md`, `schemas/*.v1.json`, `examples/*.json`, `openapi.yaml`
- `docs/konzept/Projektkonzept.md` – fachliche und technische Grundlage
- `docs/glossar.md` – verbindliche Begriffe; `docs/adr/` – Entscheidungen (Vorlage `0000-vorlage.md`)

**Verbindlichkeit:** `AGENTS.md` und diese Datei (`CLAUDE.md`) sind vor jeder Änderung zu berücksichtigen. Bei Widersprüchen: `AGENTS.md` und `contracts/` vor Konzept vor allgemeinen Best Practices. Bei Unklarheiten nachfragen; begründete Abweichungen als ADR (höchstens zehn Zeilen, `docs/adr/0000-vorlage.md`) dokumentieren.

**Aktueller Stand im Repository**

- Wurzel-`pom.xml` als Parent/Aggregator; Module `shared/` und `services/{payment-api,fraud-detector,case-service,query-service,bank-mock}` als Spring-Boot-Gerüste.
- `contracts/` ist vollständig: Schemas, Beispiele, `openapi.yaml`, Erläuterung.
- `deploy/compose/` und `deploy/k8s/` sind leer; `shared/src` ist leer; der `Makefile` enthält Stubs (`up`, `down`, `crash`, `scale`, `replay`, `slow-bank`, `swagger` mit `ENV=compose|k8s`).
- ADRs vorhanden: `docs/adr/0001-flyway.md`, `0002-springdoc-openapi.md`, `0003-json-schema-validierung.md`; Vorlage `0000-vorlage.md`.

**Vor Änderungen den tatsächlichen Stand im Repository prüfen** (`git status`, vorhandene Dateien, Verträge, Build- und Konfigurationsdateien) – die obige Liste ist nur der Ausgangspunkt.

**Versionen:** Vorhandene `pom.xml`, Dockerfiles und CI-Workflows prüfen; keine Versionsnummern erfinden, keine Upgrades ohne zwingenden Grund.

---

## 3. Architektur und fachlicher Ablauf

### 3.1 Dienste

| Dienst | Verantwortung | Zustand |
|---|---|---|
| `payment-api` | Validierung, Idempotenzschlüssel auswerten, `paymentId` ableiten, Karte → Token, Bank-Attrappe mit Timeout aufrufen, `PaymentAuthorized` veröffentlichen, erst nach Kafka-Bestätigung antworten | zustandslos, keine Datenbank |
| `fraud-detector` | `payments` konsumieren, Duplikate erkennen, zwei Regeln mit Gedächtnis je Karte auswerten, genau ein `PaymentDecision` je Zahlung veröffentlichen, unlesbare Ereignisse in die DLQ | lokal (Kafka Streams State Store + Changelog) |
| `case-service` | aus `MANUAL_REVIEW` einen Fall eröffnen, Fallentscheidungen per REST entgegennehmen, `CaseOpened`/`CaseResolved` als unveränderliche Ereignisse schreiben | im Speicher, beim Start aus `case-events` rekonstruiert; genau ein Schreiber |
| `query-service` | `payments`, `decisions`, `case-events` projizieren, Status/Fälle/Fallverlauf per REST beantworten, Replay | PostgreSQL (wegwerfbare Lesemodelle) |
| `bank-mock` | deterministische Bank-Attrappe als eigener Netzwerkdienst; Verzögerung und Ablehnungsquote einstellbar | zustandslos |

**Kommunikationsprinzipien**

- REST nur nach außen und für Analystenaktionen; Kafka für die interne asynchrone Verarbeitung.
- Keine synchronen REST-Aufrufketten zwischen den Fach-Diensten; die Bank-Attrappe ist der einzige synchrone externe Aufruf im Checkout-Pfad.
- PostgreSQL enthält ausschließlich abgeleitete Lesemodelle; Kafka ist die Quelle der Wahrheit.
- Jedes Topic hat genau einen schreibenden Dienst; jede Tabelle gehört einem Dienst.

### 3.2 Ablauf einer Zahlung

1. Shop: `POST /api/v1/payments` mit Kopfzeile `Idempotency-Key` (ein Schlüssel je Zahlversuch).
2. `payment-api`: validieren, `paymentId` ableiten, Kartennummer durch Karten-Token ersetzen, Bank-Attrappe mit 3 s Timeout anfragen.
3. Bank lehnt ab → `402` (kein Ereignis); Timeout oder Kafka nicht erreichbar → `503` mit `Retry-After`.
4. Nach Bank-Freigabe: `PaymentAuthorized` mit `acks=all` nach `payments`; Antwort `201` erst nach Kafkas Bestätigung.
5. `fraud-detector`: Duplikatprüfung + zwei Regeln → genau ein `PaymentDecision` je Zahlung nach `decisions`.
6. Bei `MANUAL_REVIEW`: `case-service` eröffnet Fall (`CaseOpened`); Analystin entscheidet per `POST /api/v1/case-resolutions` (`CaseResolved`).
7. `query-service` projiziert `payment_status` und `fraud_cases`; Shop fragt `GET /api/v1/payments/{id}` ab und zieht nur freigegebene Zahlungen ein.

### 3.3 Status- und Entscheidungswerte

| Begriff | Werte |
|---|---|
| `PaymentDecision.decision` | `APPROVE`, `DECLINE`, `MANUAL_REVIEW` |
| Zahlungsstatus | `IN_REVIEW` (Rang 1), `MANUAL_REVIEW` (Rang 2), `APPROVED` (Rang 3), `DECLINED` (Rang 3) |
| `CaseResolved.resolution` | `FRAUD_CONFIRMED` → Zahlung `DECLINED`; `RELEASED` → Zahlung `APPROVED` |
| Fallstatus | `OPEN`, `RESOLVED` |

Übergänge nur vorwärts per Rangvergleich (neuer Rang > alter Rang). `CaseOpened` ändert den Zahlungsstatus nicht.

### 3.4 Technische Invarianten – niemals verletzen

1. `payment-api` schreibt nie in eine Datenbank; Schutz vor Doppelzahlung kommt aus deterministischer `paymentId`, deterministischer Bank-Antwort und der Duplikatprüfung des Detectors.
2. `payment-api` antwortet erst nach Kafka-Bestätigung (`acks=all`); Producer-Wartezeiten sind auf ~2 s Budget begrenzt; der Bank-Aufruf hat 3 s gesamt (Connect + Read ≤ 3 s).
3. Die Kartennummer erscheint nie in Kafka, Logs, Datenbank oder Fehlermeldungen – nur der stabile `cardToken`.
4. `paymentId`, `cardToken` und `caseId` werden deterministisch abgeleitet (Formeln in Abschnitt 4), nie zufällig.
5. Der Detector hält Karten-Zustand lokal (Kafka Streams State Store + Changelog, kein Redis), nutzt `exactly_once_v2` und die **Processor API** (keine DSL-Fensterung), erzeugt genau ein Ergebnis je Zahlung und erkennt Wiederholungen über den Duplikat-Speicher (~24 h, länger als das Regelfenster).
6. Ein Duplikat verändert das Gedächtnis nicht und erzeugt kein zweites Ergebnis.
7. Unlesbare Ereignisse gehen mit Fehlergrund nach `payments-dlq` – in derselben Exactly-once-Transaktion; eine kaputte Nachricht blockiert die Partition nicht.
8. `case-service` ist alleiniger Schreiber von `case-events`, läuft als genau ein Schreiber, rekonstruiert `case-events` vor Readiness und lehnt eine zweite Fallentscheidung mit `409` ab.
9. `query-service` hält nur wegwerfbare Lesemodelle; Statusänderung nur als eine SQL-Anweisung mit Rangvergleich (kein Lesen-Prüfen-Schreiben); alle Zeitstempel aus `occurredAt`, nie `now()`.
10. Keine globale Exactly-once-Garantie über Kafka und PostgreSQL hinweg behaupten – Projektionen sind idempotent, Offsets werden nach der DB-Transaktion committet.
11. Ereigniszeit statt Verarbeitungszeit; Kulanzzeit für verspätete Ereignisse; Replay ergibt identische Tabellen.
12. `correlationId` reist durch HTTP-Header, Log (MDC) und Kafka-Header bis in die Consumer.
13. Kafka puffert; an der Systemgrenze lehnt die API mit `503` + `Retry-After` ab. Der Detector wird **nicht** automatisch skaliert; die API ist der Autoscaling-Kandidat.
14. Nichts vortäuschen: keine erfundenen Messwerte, Quellen oder fertigen Funktionen.

---

## 4. Vertragspaket (`contracts/`)

Vor jeder Änderung an Schnittstellen lesen: `contracts/README.md`, `contracts/schemas/*.v1.json`, `contracts/examples/*.json`, `contracts/openapi.yaml`.

**Dateien**

- Schemas (JSON Schema Draft 2020-12): `payment-authorized.v1.json`, `payment-decision.v1.json`, `case-opened.v1.json`, `case-resolved.v1.json`, `dead-letter.v1.json`
- Beispiele: `examples/*.v1.json` (gültig gegen die Schemas)
- REST: `openapi.yaml` (OpenAPI 3.1.0)

**Ereignis-Umschlag (alle Events)**: `eventId` (UUID), `eventType`, `eventVersion` (1), `occurredAt` (RFC 3339 UTC, Ereigniszeit vom Erzeuger), `correlationId`. Unbekannte Felder werden ignoriert; Schemas verbieten keine zusätzlichen Felder (additive Evolution).

**Topics, Schlüssel, Partitionen**

| Topic | Schlüssel | Partitionen | Aufbewahrung | Schreiber | Ereignisse |
|---|---|---|---|---|---|
| `payments` | `cardToken` | 6 | unbegrenzt | payment-api | `PaymentAuthorized` |
| `decisions` | `cardToken` | 6 | unbegrenzt | fraud-detector | `PaymentDecision` |
| `case-events` | `caseId` | 3 | unbegrenzt | case-service | `CaseOpened`, `CaseResolved` |
| Detector-Changelog | `cardToken` | 6 | kompaktiert | Kafka Streams | Stores |
| `payments-dlq` | unverändert | 1 | unbegrenzt | fraud-detector | `PaymentDlq` |

Fach-Topics (`payments`, `decisions`, `case-events`, `payments-dlq`) werden per Skript angelegt; automatisches Anlegen ist aus. Interne Kafka-Streams-Topics (Changelog, Repartition) legt Kafka Streams selbst an – einzige Ausnahme. Partitionierung nicht ändern.

**Deterministische Ableitungen** (mit Testvektoren; Helfer in `shared`, Unit-Tests dagegen)

- `paymentId = UUID.nameUUIDFromBytes(UTF-8(merchantId + ":" + idempotencyKey))` (UUID v3). Testvektor: `shop-01` + `idem-abc-123` → `36d4485d-4634-3607-8dc1-671a6bce64b1`
- `cardToken = "tok_" + hex_lower(HMAC-SHA-256(CARD_TOKEN_SECRET, panDigits))[0..32)`; `panDigits` = Kartennummer nur Ziffern; **je Karte stabil**. Testvektor: `dev-secret` + `4111111111111111` → `tok_b8de1e259f28c473415763c01e08961a`
- `caseId = "case-" + paymentId`
- `correlationId`: HTTP-Header `X-Correlation-Id`, sonst UUID erzeugen

**REST-Fehler**: RFC 9457 `ProblemDetail` (`application/problem+json`) mit Erweiterung `code`:

| HTTP | `code` | Dienst |
|---|---|---|
| 400 | `VALIDATION_ERROR` | alle |
| 422 | `VALIDATION_ERROR` | payment-api (fachlich, z. B. `amountMinor <= 0`) |
| 402 | `BANK_DECLINED` | payment-api |
| 503 | `BANK_TIMEOUT`, `KAFKA_UNAVAILABLE` | payment-api (mit `Retry-After`) |
| 404 | `PAYMENT_NOT_FOUND` | query-service |
| 404 | `CASE_NOT_FOUND` | query-service, case-service |
| 409 | `CASE_ALREADY_RESOLVED` | case-service |

**Vertragsregeln**

- Änderungen nur **additiv** und rückwärtskompatibel; inkompatible Änderungen sind nicht ohne vorherige Rückfrage zulässig.
- Producer und Consumer müssen dieselbe Version verstehen; keine abweichenden lokalen Event-Formate.
- `shared`-Records müssen zu den Schemas passen; der Smoketest prüft Ereignisse und Beispiele gegen `contracts/schemas/`.
- Beträge sind `amountMinor` (Ganzzahl, kleinste Währungseinheit) plus `currency` (ISO 4217).
- Vor einer Vertragsänderung: alle Producer/Consumer identifizieren, Rückwärtskompatibilität prüfen, Schema/OpenAPI + Beispiele aktualisieren, Tests anpassen, Migrations-/Replay-Auswirkungen prüfen, ADR ergänzen.

---

## 5. Code-Standard

**Sprache und Typen**

- Java 21, Spring Boot 4.2.0, Maven-Multi-Modul (`./mvnw`), Package `com.cnsd.b.fraudstream.<dienst>` (`paymentapi`, `frauddetector`, `caseservice`, `queryservice`, `bankmock`, `shared`).
- Records für DTOs, Events, Konfiguration; `sealed interface` für Ereignisfamilien; Jackson, Feldnamen exakt laut Schemas.
- Keine Lombok-Annotationen in neuem Code; keine reaktiven Frameworks, kein JPA/ORM.
- Neue Bibliotheken nur mit ADR in `docs/adr/`.

**HTTP-Dienste**

- Spring MVC mit virtuellen Threads (`spring.threads.virtual.enabled=true`).
- Fehler zentral per `@RestControllerAdvice` → `ProblemDetail` mit `code`; keine Stacktraces in Antworten.
- Bean Validation (`jakarta.validation`) am Rand; unbekannte JSON-Felder bei Requests ablehnen.
- Konfiguration über `@ConfigurationProperties`-Records; alles aus Umgebungsvariablen, keine festen Adressen.
- Swagger über springdoc-openapi (`/swagger-ui.html`); Quelle der Wahrheit bleibt `contracts/openapi.yaml`.
- Bank-Aufruf mit `RestClient`; **Connect- und Read-Timeout zusammen ≤ 3 s**.
- Keine zusätzliche API erfinden, die nicht für den Use Case gebraucht wird.

**Kafka-Clients**

- Producer: `acks=all`, `enable.idempotence=true`, `linger.ms=0`, Wartezeiten auf ~2 s begrenzt (`max.block.ms`, `request.timeout.ms`, `delivery.timeout.ms`) – Minuten-Defaults sind verboten.
- Consumer: `enable.auto.commit=false`; Offsets erst **nach** erfolgreicher Verarbeitung/DB-Transaktion committen; Verarbeitung idempotent.
- Kafka Streams: `commit.interval.ms=100` (Exactly-once) und passende Client-Timeouts konfigurieren.
- `correlationId` aus dem Kafka-Header ins MDC legen und loggen.

**Logging, Health, Metriken**

- JSON-Logs auf stdout (Spring-Boot-Structured-Logging oder Logback-Encoder), immer mit `correlationId`; keine Kartennummer, keine Secrets.
- `/health/live` und `/health/ready` als Actuator-Health-Indikatoren; Liveness schlägt nur im Fehlerzustand fehl. `/actuator/prometheus` über Micrometer.
- Metrik-Labels ohne hochkardinale Werte (keine paymentId/cardToken als Label).
- Pflichtmetriken: Latenz/Fehler je Endpunkt; Detector: verarbeitete Zahlungen, Entscheidungen je Wert, Duplikate, DLQ-Einträge, Rückstau; query-service: Projektionsabstand.

**Datenbank (nur query-service)**

- `JdbcClient` + Flyway (`src/main/resources/db/migration/`).
- Zeitstempel nur aus Ereignissen.

**Container**

- Dockerfile je Dienst: Multi-Stage (Maven-Build → schlankes JRE-21-Image), Non-Root-User, `.dockerignore`, Image-Tag = Git-SHA.

---

## 6. Umsetzung je Dienst

### 6.1 `shared`

- Event-Records `PaymentAuthorized`, `PaymentDecision`, `CaseOpened`, `CaseResolved`, `PaymentDlq` passend zu den Schemas.
- Enums `Decision`, `PaymentStatus` (mit `rank`), `CaseResolution`, `CaseStatus`; Topic-Namen und Header-Konstanten.
- Ableitungs-Helfer: `PaymentIds.from(merchantId, idempotencyKey)`, `CardTokens.from(secret, pan)`, `CaseIds.from(paymentId)`, `CorrelationIds`.
- Keine Spring-Abhängigkeit; Unit-Tests gegen die Testvektoren aus `contracts/README.md`.

### 6.2 `payment-api`

1. Kopfzeile `Idempotency-Key` validieren (`^[A-Za-z0-9._~-]{8,128}$`), `correlationId` aus `X-Correlation-Id` oder neu.
2. Request prüfen (`cardNumber ^[0-9]{12,19}$`, `amountMinor >= 1`, `currency ^[A-Z]{3}$`, `merchantId`): 400 Syntax/Header, 422 fachlich.
3. `paymentId` ableiten, `cardToken` per HMAC bilden; Kartennummer danach verwerfen (nicht loggen, speichern, publizieren).
4. Bank-Attrappe per `RestClient` anfragen (Timeout-Budget ≤ 3 s): Ablehnung → `402 BANK_DECLINED` (kein Ereignis); Timeout/Netzfehler → `503 BANK_TIMEOUT` + `Retry-After`.
5. Bei Genehmigung `PaymentAuthorized` (`acks=all`, Key `cardToken`, Header `correlationId`) nach `payments`; Kafka-Fehler/Timeout → `503 KAFKA_UNAVAILABLE` + `Retry-After`.
6. Erst nach Bestätigung `201` mit `{paymentId, status: IN_REVIEW, statusUrl}` und `Location`-Header. `occurredAt` = Autorisierungszeitpunkt.

**Wiederholung mit demselben `Idempotency-Key`:** Die API ist zustandslos und speichert keine Antworten. Sie ruft die Bank-Attrappe erneut auf (deterministische Antwort, keine Reservierung), leitet dieselbe `paymentId` und denselben `cardToken` ab, schreibt ggf. erneut `PaymentAuthorized` mit derselben `paymentId` und antwortet erneut mit `201` (bei Ablehnung `402`, bei Timeout/Kafka-Fehler `503`). Doppelte Wirkung verhindern Detector-Duplikat-Store, deterministische `caseId` und idempotente Projektion – nicht ein Cache in der API. Ein neuer Zahlversuch (z. B. andere Karte nach Ablehnung) nutzt einen neuen Schlüssel.

Verbote: Datenbank, Speichern der Kartennummer, eigener Idempotenz-Cache.

### 6.3 `bank-mock`

- Eigener Spring-Boot-Container, echter Netzwerkdienst (nicht als Methode in `payment-api`).
- Interner Endpunkt (nicht Teil von `contracts/openapi.yaml`): `POST /authorize` mit `{paymentId, amountMinor, currency}` → `200 {"authorized": true|false}` (JSON); Verzögerung durch die konfigurierte Antwortzeit, Ablehnung ist `authorized: false` (die `payment-api` bildet das auf `402` ab).
- Entscheidung **deterministisch aus `paymentId`**: `b` = erste 4 Byte von `SHA-256(UTF-8(paymentId))` als vorzeichenloser 32-Bit-Wert; `authorized = (b mod 100) >= BANK_DECLINE_RATE_PERCENT`. `BANK_DECLINE_RATE_PERCENT` ist ein Env-Wert von 0 bis 100 (Standard 0 = alle genehmigt). Gleiche `paymentId` → immer gleiches Ergebnis.
- Verzögerung per Env: normal 300–400 ms (`BANK_DELAY_MIN_MS`, `BANK_DELAY_MAX_MS`); für Tests mit langsamer Bank auf > 3 s stellbar (`make slow-bank`), danach zurück; kein Zustand, keine Reservierung.

### 6.4 `fraud-detector`

- Kafka Streams in Spring Boot, `processing.guarantee=exactly_once_v2`, **Processor API**. Quelle `payments` als Rohdaten/String lesen und selbst mit Jackson parsen.
- Unlesbar → `PaymentDlq` (Original-Key, Base64-Payload, Partition, Offset, Fehler) nach `payments-dlq`, **in derselben Transaktion** (Sink im selben Topology).
- Stores (persistent, Changelog, pro Partition wiederherstellbar):
  - **Window-Store** für die Häufigkeitsregel: `retention = Fenster + Kulanzzeit`; Ereigniszeit = `occurredAt`; zu späte Ereignisse zählen nicht.
  - **Duplikat-Store** (Key-Value): `paymentId → Zeitstempel`, TTL ca. 24 h, Cleanup per `punctuate`. Duplikat → kein Ergebnis, Metrik zählen.
- Regeln aus versionierter Datei (Pfad per Env): Regel-IDs `CARD_VELOCITY` (Häufigkeit je Karte) und `HIGH_AMOUNT` (Betragsschwelle); Priorität `DECLINE` (Velocity) vor `MANUAL_REVIEW` (High Amount) vor `APPROVE`. `ruleVersion` und `triggeredRules` stehen in jedem `PaymentDecision`.
- `REPLACE_THREAD`; sauberes Herunterfahren bei SIGTERM; Rebalancing berücksichtigen; `correlationId` aus Record-Header ins MDC, in Ereignis und Ausgabe-Header.
- Readiness erst bei `KafkaStreams.State.RUNNING` und abgeschlossenem Restore; Liveness schlägt nur im `ERROR`-Zustand fehl. Kafka-Streams-Metriken an Micrometer binden.
- Kafka-Streams-Tests mit `TopologyTestDriver`: Zeitfenster, Kulanzzeit, Gedächtnis, Duplikat, DLQ, Regelpriorität, `ruleVersion`.

### 6.5 `case-service`

- Genau eine Instanz, genau ein Schreiber; Zustand im Speicher (`caseId → {paymentId, status, resolution, analyst, comment, openedAt, resolvedAt}` + Verlauf).
- **Startreihenfolge:** erst `case-events` von Anfang bis Ende einlesen (idempotent), erst danach `/health/ready` melden und den `decisions`-Consumer starten/subscriben. Bis dahin werden keine `decisions`-Offsets committet; `decisions` bleibt unbegrenzt in Kafka, sodass während des Starts eintreffende Entscheidungen danach verarbeitet werden und kein Fall verloren geht. Solange `/health/ready` false ist, wird die Instanz nicht in den Verkehr genommen.
- `decisions`: bei `MANUAL_REVIEW` Fall eröffnen (`caseId = case- + paymentId`); existiert der Fall schon, kein zweites `CaseOpened`. `CaseOpened` mit Key `caseId`, `acks=all`, `enable.idempotence=true`; Offsets nach erfolgreichem Schreiben committen.
- `POST /api/v1/case-resolutions`: validieren (`caseId`, `resolution`, `analyst`, optional `comment`); **Befehle serialisieren** (Lock oder Single-Thread-Executor). Unbekannter Fall → `404 CASE_NOT_FOUND`; bereits `RESOLVED` → `409 CASE_ALREADY_RESOLVED`; sonst `CaseResolved` schreiben (`acks=all`), **danach** Zustand ändern, dann `201` mit `{caseId, paymentId, resolution, resolvedAt}`.
- Beim Deployment stoppt die alte Instanz, bevor die neue startet (`Recreate`); Ereignisse unveränderlich; keine Datenbank; Neustart stellt Zustand aus `case-events` wieder her.

### 6.6 `query-service`

- Konsumiert `payments`, `decisions`, `case-events`; Offsets manuell **nach** der DB-Transaktion committen; idempotent; Ereignisse dürfen in beliebiger Reihenfolge und doppelt ankommen.
- Tabellen (Flyway): `payment_status`, `fraud_cases`, Verlaufstabellen mit `UNIQUE (payment_id, event_type)` bzw. `UNIQUE (case_id, event_type)`.
- Status-Upsert als eine SQL-Anweisung mit Rangvergleich; jedes Ereignis legt die Zeile an und füllt nur seine eigenen Felder (`COALESCE(EXCLUDED.feld, vorhandenes.feld)`), z. B.:

```sql
INSERT INTO payment_status (payment_id, status, status_rank, updated_at, decision, case_id)
VALUES (?, ?, ?, ?, ?, ?)
ON CONFLICT (payment_id) DO UPDATE SET
  status      = CASE WHEN EXCLUDED.status_rank > payment_status.status_rank THEN EXCLUDED.status ELSE payment_status.status END,
  status_rank = GREATEST(EXCLUDED.status_rank, payment_status.status_rank),
  decision    = COALESCE(EXCLUDED.decision, payment_status.decision),
  case_id     = COALESCE(EXCLUDED.case_id, payment_status.case_id),
  updated_at  = CASE WHEN EXCLUDED.status_rank > payment_status.status_rank THEN EXCLUDED.updated_at ELSE payment_status.updated_at END;
```

- Fall-Projektion: `CaseOpened` → `fraud_cases` `OPEN`; `CaseResolved` → `RESOLVED` + Endstatus im `payment_status` (`RELEASED` → `APPROVED`, `FRAUD_CONFIRMED` → `DECLINED`, Rang 3).
- Endpunkte: `GET /api/v1/payments/{id}` (404 `PAYMENT_NOT_FOUND`), `GET /api/v1/cases?status=open|resolved` (ohne Parameter alle), `GET /api/v1/cases/{id}` mit `history` (404 `CASE_NOT_FOUND`).
- **Replay:** Startoption `REPLAY=true` (Env) – Tabellen leeren, Offsets auf Anfang, neu projizieren; danach identische Tabellen. Projektionsabstand als Metrik.
- PostgreSQL-Integrationstest: Ergebnis vor Zahlung, Duplikat, Rangvergleich, Replay.

---

## 7. Plattform: Compose und k3d

**Compose (`deploy/compose/`)**

- Kafka im KRaft-Modus, 1 Broker, **zwei Listener** (Container-Netz + Host/k3d); Plan B für Pods: `host.k3d.internal`.
- Transaktions-Einstellungen für Exactly-once auf einem Broker: `transaction.state.log.replication.factor=1`, `transaction.state.log.min.isr=1`, `offsets.topic.replication.factor=1`, `default.replication.factor=1`, `min.insync.replicas=1`; automatisches Topic-Anlegen aus.
- PostgreSQL und Bank-Attrappe als eigene Container; Topic-Anlege-Skript legt `payments`, `decisions`, `case-events`, `payments-dlq` explizit mit Partitionen und Aufbewahrung an.
- Regeln: keine festen Adressen, kein `container_name`, keine Host-Volumes für Konfiguration, kein `network_mode: host`; Ressourcengrenzen auch in Compose.
- Prometheus, Grafana, kafka-exporter nur in Compose (Messung).

**k3d (`deploy/k8s/`)**

- Eigene Dienste im Cluster (Deployments, Probes, Ressourcengrenzen, ConfigMaps, Secrets, Traefik-Ingress, Kustomize); Kafka, PostgreSQL, Bank-Attrappe außerhalb in Compose.
- Ingress: `/api/v1/payments` exakt → payment-api; `/api/v1/payments/` und `/api/v1/cases` → query-service; `/api/v1/case-resolutions` exakt → case-service.
- Rolling Update nur mit sauberem Herunterfahren + `preStop`.
- **Automatische Skalierung der API:** HorizontalPodAutoscaler (`autoscaling/v2`) nach CPU-Auslastung, Ziel 70 %, min. 1 Replica, max. per Manifest konfigurierbar; keine weitere Skalierungstechnik.
- Detector nicht automatisch skalieren; case-service genau eine Instanz (`Recreate`).
- Kafka muss aus den Pods und vom Host erreichbar sein; Verbindungstest Pod → Kafka/Bank-Attrappe vor dem Deploy prüfen.

**Makefile**: `make up|down|crash|scale|replay|slow-bank|swagger` mit `ENV=compose|k8s`; Rezepte entstehen mit der Infrastruktur. Keine Befehle dokumentieren, die es nicht gibt.

---

## 8. Tests und Observability

Allgemeine Test- und CI-Regeln: `AGENTS.md`. Konkrete Tests:

- Detector-Regeln mit `TopologyTestDriver` (Zeitfenster, Kulanzzeit, Gedächtnis, Duplikat, DLQ, Priorität).
- Unit-Tests für `paymentId`/`cardToken`/`caseId` gegen die Testvektoren.
- PostgreSQL-Integrationstest für den Rang-Upsert (Ergebnis vor Zahlung, Duplikat, Replay).
- Ende-zu-Ende-Smoketest (rund 20 Zahlungen inkl. Wiederholung und Bank-Ablehnung): Schemas prüfen (JSON-Schema-Validator, ADR-0003), Kartennummer-Suche in Logs/Tabellen (0 Treffer), kaputte Nachricht → DLQ.

**Observability**

- Prometheus, Grafana, kafka-exporter (nur Compose), k6, `kubectl` (Pod-Zahl, CPU, Wiederanlauf), Abgleich- und Replay-Skripte.
- Zu erfassen: HTTP-Latenz p95/p99, Request-Rate, Anteil 503, Kafka-Lag, Durchsatz, Rückstauabbau, Wiederherstellungszeit, verlorene/doppelte Ergebnisse, Projektionsabstand, CPU/RAM, Instanzzahl, Replay-Dauer.
- Keine erfundenen Messwerte; keine Betrugserkennungsquote als Qualitätskennzahl ausgeben.

---

## 9. Arbeitsweise und Qualität

**Vor der Änderung:** betroffene Dateien und Verträge lesen; Dienstgrenze und Auswirkungen auf Producer, Consumer, Contracts, Tests und Infra prüfen; bei Unklarheiten zu Architektur, Verträgen oder Datenmodell nachfragen.

**Umsetzung:** klein und fokussiert; bestehende Muster nutzen; Contracts und Code synchron halten; Tests mitliefern und ausführen; bei Architekturentscheidungen ein ADR ergänzen (`docs/adr/0000-vorlage.md`).

**Bei Fehlern:** Ursache analysieren (Code/Konfiguration/Infrastruktur/Test), nicht blind mehrere Komponenten gleichzeitig ändern, keine Workarounds gegen die fachlichen Invarianten.

Allgemeine Repository-, Qualitäts-, Review-, Sicherheits- und Dokumentationsregeln stehen in `AGENTS.md`.

---

## 10. Sicherheit, Nicht-Ziele und Verbote

**Sicherheit (Minimum):** keine echten Kartennummern; Karten-Token statt Kartennummer; keine Secrets in Git, Logs oder Fehlermeldungen; Secrets über Umgebungsvariablen bzw. Kubernetes Secrets; Container ohne Root; Eingaben validieren; Fehlerantworten ohne Stacktrace; gitleaks und Trivy als Bericht in der CI. Keine PCI-DSS-Konformität oder Produktionsreife behaupten.

**Ohne ausdrückliche Freigabe nicht einführen:** Redis, Avro/Protobuf/Schema Registry, Drools oder große Rule-Engine, Strimzi/Kafka-Operatoren, KEDA, Service Mesh, mehrere Kafka-Broker, Multi-Region, Keycloak/Vault/API-Gateway, eigenes Frontend, Machine Learning, separate Command-Topics, Webhooks, Circuit Breaker als Implementierung, Auto-Scaling des Detectors, produktives DLQ-Reprocessing, echte Bank-Integration, produktive Hochverfügbarkeit.

Nicht-Ziele dürfen als mögliche Weiterentwicklung beschrieben, aber nicht als implementierte Funktionen dargestellt werden.

**Glossar-Begriffe verwenden:** Zahlung, Zahlversuch, Detector, Ergebnis, Fallentscheidung, Gedächtnis, Duplikat-Speicher, Rückstau, Projektionsabstand, Idempotenzschlüssel, Karten-Token, Fehler-Topic, Gegendruck (siehe `docs/glossar.md`).

---

## 11. Leitlinie

Die technische Tiefe liegt in drei Aspekten:

- **Resilienz trotz Zustand:** State Store, Changelog, Exactly-once, Duplikaterkennung, Recovery.
- **Skalierbarkeit und Entkopplung:** synchroner Eingang, asynchrone Verarbeitung, Kafka-Puffer, Partitionierung, begründete Skalierungsgrenzen.
- **Automatisierter Betrieb:** reproduzierbare Deployments, Health Checks, Rolling Updates, API-Autoscaling.

Alles Weitere wird nur so weit umgesetzt, wie es für einen lauffähigen, sicheren und messbaren Betrieb nötig ist.
