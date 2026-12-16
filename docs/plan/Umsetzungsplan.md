# FraudStream – Umsetzungsplan (16.12.2026 – 10.01.2027)

Grundlage: `docs/konzept/Projektkonzept.md`.

## 1. Zwei Grundsatzfragen

### 1.1 Ein Repo oder je Dienst ein eigenes Repo?

**Ein Monorepo.** Ordner `services/<dienst>/` je Dienst mit eigenem Code, Tests und Dockerfile – einzeln deploybar und startbar –, aber ein gemeinsames Repo für `contracts/`, `deploy/`, `load/`, `monitoring/`, `docs/`.

Gründe:

- 5 Personen arbeiten parallel; Vertrag und Dienst werden im selben Pull Request geändert.
- Ein CI-Lauf, CODEOWNERS pro Block, gemeinsames Compose/Manifest/Makefile.
- Ein eigenes Repo pro Dienst kostet nur Synchronisationsaufwand und trennt die Einzelanteile nicht besser als `CODEOWNERS`.

### 1.2 Welcher Dienst läuft mit Spring Boot?

- **`fraud-detector` immer:** Java + Kafka Streams in Spring Boot, unabhängig von der Sprachvariante.
- **Variante B (alles Java/Spring Boot):** `payment-api`, `case-service`, `query-service`, Bank-Attrappe ebenfalls in Spring Boot; ein Maven-Multi-Modul-Projekt mit `shared`-Modul für die Event-Klassen.
- **Variante A (Java-Kern, sonst Python):** nur der Detector in Java/Spring Boot; die übrigen Dienste und die Bank-Attrappe in Python/FastAPI mit `confluent-kafka`.

**Empfehlung:** Variante B, wenn jede Person Java-Pull-Requests des Nachbarblocks prüfen kann – v2 war ohnehin komplett Spring Boot; eine Werkzeugkette, Actuator-Metriken, Swagger und gemeinsame Event-Klassen sparen Zeit. Entscheidungskriterium: Kann jede Person Java-PRs prüfen? Ja → B, nein → A.

**Stand im Repo:** **Variante B ist gesetzt.** Das Maven-Multi-Modul-Projekt ist angelegt: Wurzel-`pom.xml` als Parent mit Modulen `shared/` und `services/*/`.

## 2. Repo-Struktur

```text
fraudstream/
├── contracts/            # JSON Schema + OpenAPI (verbindlich)
├── shared/               # Maven-Modul: gemeinsame Event-Klassen (Variante B)
├── services/
│   ├── payment-api/
│   ├── fraud-detector/
│   ├── case-service/
│   ├── query-service/
│   └── bank-mock/
├── deploy/
│   ├── compose/          # Kafka, PostgreSQL, Bank-Attrappe
│   └── k8s/              # Kustomize: Deployments, Ingress, ConfigMaps, Secrets
├── load/                 # Datensatz-Generator, k6, Abgleichsskript
├── monitoring/           # Prometheus, Grafana-Dashboard
├── docs/                 # ADRs, Nachweisblätter, Glossar, Doku
├── Makefile
├── AGENTS.md
├── CODEOWNERS
└── README.md
```

## 3. Technischer Standard (moderne Umsetzung)

Verbindlich für alle Dienste; die Referenz-Gerüste in Phase 1 setzen ihn um.

**Sprache und Module**

- Java 21 (LTS), Spring Boot 4.2.0, Maven-Multi-Modul mit `./mvnw`; ein Package je Dienst (`com.cnsd.b.fraudstream.<dienst>`).
- `shared/` enthält die Ereignis- und Vertragstypen als Java-`record`s (Ereignisfamilien als `sealed interface`), serialisiert mit Jackson, Feldnamen laut `contracts/`.
- Deterministische Ableitungen stehen im Vertragspaket (`contracts/README.md`, mit Testvektoren): `paymentId` = UUID v3 aus `merchantId:Idempotency-Key`; `cardToken` = `tok_` + erste 16 Byte HMAC-SHA-256(`CARD_TOKEN_SECRET`, PAN-Ziffern) – **je Karte stabil**, sonst stimmt das Gedächtnis nicht; `caseId` = `case-` + `paymentId`.
- Verträge bleiben die Quelle der Wahrheit: Der Smoketest prüft die Ereignisse der Dienste gegen die JSON Schemas.
- Keine Lombok-Annotationen in neuem Code – Records und explizite Konstruktoren.

**Dienste (Spring Boot)**

- Spring MVC mit virtuellen Threads (`spring.threads.virtual.enabled=true`) – keine reaktive Komplexität; der blockierende Bank-Aufruf ist damit günstig.
- Bank-Aufruf mit `RestClient`; Connect- und Read-Timeout ergeben zusammen höchstens 3 s (nicht je 3 s); einheitliche Fehlerantworten als `ProblemDetail` (RFC 9457, `application/problem+json`) mit Erweiterung `code` für 400/402/409/503.
- Eingaben am Rand mit Bean Validation (`jakarta.validation`); DTOs und Antworten als Records.
- Konfiguration typisiert über `@ConfigurationProperties`-Records aus Umgebungsvariablen; ebenso die versionierte Regeldatei des Detectors.
- payment-api: Kartennummer nur im Speicher verarbeiten und sofort durch den Karten-Token ersetzen (siehe `contracts/README.md`); kein Log, kein Kafka-Record, keine Datenbank enthält die Kartennummer.
- fraud-detector: persistentes Window-Store (`retention = Fenster + Kulanzzeit`), Duplikat-Store (Key-Value) mit TTL-Cleanup per `punctuate` – sonst wächst er unbegrenzt; „ready“ über Restoration-Listener + Health-Indikator; Kafka-Streams-Metriken an Micrometer binden.
- case-service: Befehle serialisieren (Lock oder Single-Thread-Executor) und Zustand erst nach Kafka-`acks=all` aktualisieren – sonst Wettlauf bei gleichzeitigen Fallentscheidungen (`409`).
- query-service: `JdbcClient` statt JPA, Schema-Migrationen mit Flyway; die Status-Änderung bleibt genau eine SQL-Anweisung (`INSERT ... ON CONFLICT ... DO UPDATE` mit Rangvergleich); Consumer committen Offsets manuell **nach** der DB-Transaktion (at-least-once genügt dank idempotentem Upsert); Replay über Startoption `REPLAY=true` (Tabellen leeren, Offsets auf Anfang); ein PostgreSQL-Integrationstest prüft den Rang-Upsert mit Ergebnis vor Zahlung und Duplikat.
- JSON-Logs auf stdout über Spring-Boot-Structured-Logging (oder Logback-Encoder); `correlationId` im MDC, als HTTP-Kopfzeile und als Kafka-Header; im Referenz-Gerüst prüfen, dass sie als Feld im JSON-Log erscheint und über HTTP-Header → Kafka-Header → Consumer-MDC durchgereicht wird.
- `/health/live` und `/health/ready` als Actuator-Health-Indikatoren (Detector: bereit erst nach State-Restore; case-service: bereit erst nach `case-events`-Replay), `/actuator/prometheus` für Micrometer; Swagger über springdoc-openapi (`/swagger-ui.html`).
- Tests: JUnit 5 + AssertJ; Detector-Regeln mit `TopologyTestDriver`; PostgreSQL-Integrationstest für den Rang-Upsert (siehe query-service). JSON-Schema-Validator prüft im Smoketest die Ereignisse gegen `contracts/schemas/`. Neue Bibliotheken sind in `docs/adr/0001-flyway.md`, `0002-springdoc-openapi.md` und `0003-json-schema-validierung.md` begründet.

**Container und CI**

- Dockerfile je Dienst: Multi-Stage (Maven-Build → schlankes JRE-21-Image), Non-Root-Benutzer, `.dockerignore`, Image-Tag = Git-SHA.
- GitHub Actions pro Pull Request: `./mvnw -B verify` mit Maven-Cache, Regeltests, Smoketest, gitleaks, Trivy (nur Bericht), kubeconform.
- Bewusst kein Ballast: keine reaktiven Frameworks, kein ORM, keine zusätzlichen Bibliotheken ohne Bedarf (AGENTS.md).

## 4. Phasen

Die Doku läuft ab Tag 1 mit: Kurzprotokolle, Glossar und Wochennotizen entstehen während der Arbeit, nicht in Phase 4.

### Phase 0 – 16.–17.12.: Entscheidung und Gerüst

Ziel: Grundlage steht, bevor Code beginnt (Block B3 liefert Verträge, B4 Infrastruktur).

**Stand 16.12.:** Maven-Gerüst, fünf Spring-Boot-Dienste, `AGENTS.md`, `README.md`, `Makefile` (Stubs) und Doku-Vorlagen stehen. Offen bis 17.12.: Vertragspaket, minimale Infrastruktur, erstes Treffen, `main`-Schutz und erster Commit.

**Muss bis 17.12. (Ende des Tages):**

- **Erstes Treffen (spätestens 17.12., 60 Min):** Variante B bestätigen, Blockverteilung B1–B5, verfügbare Tage, Doku-Format (Vorschlag: Markdown im Repo), fester Messrechner, Vertragspaket annehmen, GitHub-Benutzernamen in `CODEOWNERS` eintragen. Detailvorschläge gelten ohne begründeten Einwand nach 48 Stunden als angenommen; Grundsatzfragen entscheidet die Gruppe gemeinsam.
- **Repo anlegen** (GitHub): Branch heißt `main` (nicht `master`), `main` geschützt, erster Commit mit dem Gerüst, `CODEOWNERS`, `AGENTS.md` (inkl. Definition von „fertig“ und Arbeitsregeln, siehe Abschnitt 7), `README.md`, `Makefile`.
- **Vertragspaket zuerst** (`contracts/`): JSON Schemas für `PaymentAuthorized`, `PaymentDecision`, `CaseOpened`, `CaseResolved` (+ DLQ-Format), OpenAPI für alle Endpunkte inkl. `Idempotency-Key`, `402`, `503`, `409`. Topics, Keys, Partitionen, Statuswerte festhalten. **Vertrags-Freeze:** diese Liste steht am 17.12.; spätere Änderungen nur additiv und per Pull Request.
- **Minimale Infrastruktur:** `docker-compose.yml` mit Kafka (KRaft, 1 Broker, 2 Listener für k3d), PostgreSQL, Bank-Attrappe; Topic-Anlege-Skript.
- **Doku-Vorlage:** Glossar (Startliste aus dem Konzept), Abbildungsliste A1–A13, Seitenplan; Kurzprotokolle (ADR, höchstens zehn Zeilen) ab jetzt bei jeder Entscheidung – D1–D31 aus dem Konzept sind die Vorlage.

**Bis 20.12. nachziehen (Phase 1):** CI-Skeleton, Referenz-Gerüste, Detector-Gerüst.

### Phase 1 – 17.–20.12.: Walking Skeleton

Ziel 20.12.: Zahlung → Bank-Attrappe → `payments` → Detector → `decisions` → query-service → Statusabfrage, Smoketest grün; Doku Kap. 1–3 im Entwurf.

0. **Referenz-Gerüste + CI zuerst:** ein Dienst als Vorlage nach Abschnitt 3 (Gesundheitsendpunkte, JSON-Logs mit `correlationId`, Metriken, `ProblemDetail`, Autorenkopf) + Detector-Gerüst; CI-Skeleton (Build, Regeltests, Smoketest, gitleaks, Trivy, kubeconform – gitleaks und Trivy nur als Bericht, der Build läuft weiter). **Minimaler Seed:** Generator/Skript für ~20 gültige Ereignisse direkt in die Topics, inkl. Wiederholung und Bank-Ablehnung – „Platzhalter ohne Wegwerfarbeit“ für alle Blöcke.
1. **payment-api:** validieren, Karte → Token, `paymentId` aus `Idempotency-Key` + Händler-ID, Bank-Aufruf mit 3 s Timeout (Fail Fast, `402`/`503`), `PaymentAuthorized` mit `acks=all` nach `payments`, Kafka-Wartezeiten ~2 s.
2. **bank-mock:** eigener Container, deterministisch aus `paymentId`, Verzögerung/Fehlerquote per Env.
3. **fraud-detector:** Kafka Streams Hülle mit `exactly_once_v2`, Processor-API-Skelett, einfache Entscheidung, `payments-dlq` für Unlesbares (in derselben Transaktion), „ready“ erst nach State-Restore.
4. **query-service:** `payments`, `decisions` **und `case-events`** konsumieren, Tabellen `payment_status`/`fraud_cases` anlegen, Status-Endpunkt.
5. **case-service:** `decisions` konsumieren, bei „manuell prüfen“ `CaseOpened`, `POST /api/v1/case-resolutions`, Zustand beim Start aus `case-events` rekonstruieren.
6. **Smoketest + Makefile:** `make up`, ~20 Zahlungen inkl. Wiederholung und Bank-Ablehnung, Schemas prüfen, Kartennummer-Suche in Logs/Tabellen, kaputte Nachricht → DLQ. Makefile-Oberfläche: `make up`, `make crash`, `make scale`, `make replay`, `make slow-bank`, `make swagger` mit `ENV=compose|k8s`. Gleichzeitig die 5-Minuten-Anleitung für den Professor (inkl. erwarteter Ergebnisse).
7. **k3d-Verbindungstest (B4):** Pod → Kafka/Bank-Attrappe, sobald Compose steht – spätestens am 20.12., das ist das Hauptrisiko. Fertig, wenn ein Pod Kafka und die Bank-Attrappe erreicht.

### Phase 2 – 21.–23.12.: Kernfunktionen + k3d

- **Detector vollständig (B1):** 2 Regeln (Häufigkeit je Karte im Ereigniszeit-Fenster mit Kulanzzeit, hoher Betrag), Duplikat-Speicher (~24 h), Regelversion aus versionierter Datei, Processor API mit genau einem Ergebnis je Zahlung, `REPLACE_THREAD`, Metriken. **Kleiner Absturztest mit Exactly-once noch vor den Feiertagen** (Kernrisiko, harter Meilenstein am 23.12.).
- **case-service:** `409` bei bereits entschiedenem Fall, Fall-ID aus `paymentId`, Startreihenfolge.
- **query-service:** Upsert mit Rangvergleich in einer SQL-Anweisung (Status nur vorwärts), Unique-Constraint Verlauf, Zeitstempel aus Events, Replay-Modus, Projektionsabstand-Metrik; konsumiert alle drei Topics (`payments`, `decisions`, `case-events`).
- **k3d (B4):** Skript zum Cluster-Anlegen, Dockerfiles je Dienst (Multi-Stage, JRE 21, Non-Root, `.dockerignore`), Kustomize-Manifeste, Traefik-Ingress-Pfadregeln, Probes, Ressourcengrenzen, ConfigMaps/Secrets. Verbindungstest aus Phase 1 wiederholen, sobald die Dienste im Cluster laufen.
- **N8 (B3) vorziehen:** sobald payment-api, Bank-Attrappe und Seed laufen – entlastet Phase 3.
- **Doku:** Kap. 4–5 im Entwurf bis 27.12. (Rohmaterial: Kurzprotokolle).

### Phase 3 – 24.–30.12.: Experimente und Plattform (Feiertage: nur verfügbare Tage)

- **Messwerkzeuge (B5):** Datensatz-Generator vollständig mit festem Startwert, Soll-Ergebnis und Wiederholungen; k6-Lastprofile; Prometheus + Grafana + kafka-exporter (nur Compose); Abgleichsskript (N5).
- **k3d-Ausbau (B4):** Rolling Update (preStop + sauberes Shutdown), HPA der API (erst CPU, sonst KEDA/Doku), Selbstheilung.
- **Experimente:** N1 Lastprofil, N2 Detector-Kill/Pod-Delete, N3 Replay, N4 1 → 2 → 3 Instanzen, N8 langsame Bank (falls nicht schon Phase 2); k3d-abhängig N6 Auto-Scaling, N7 Rolling Update; N9 Kafka-Stopp als Reserve (Pflicht, falls k3d wegfällt).
- **Entscheidungspunkt 27.12. (Sonntag):** vorher schriftlich vorbereiten (k3d-Status, Kernfunktionen, Restaufwand), Entscheidung bis 28.12. dokumentieren. Läuft k3d stabil? Sonst N2/N4 in Compose, N6/N7 entfallen, N9 wird Pflicht, Manifeste geprüft in den Anhang.
- **Funktionsstopp 30.12.**, Nachweisblatt je Experiment am selben Tag (höchstens eine Drittelseite mit Grafik).
- **Doku:** Kap. 7 im Entwurf bis 02.01.; Wochennotizen (5 Stichpunkte pro Woche: Was lief? Was hat sich an der Architektur geändert, und warum?) laufend als Rohmaterial für Kap. 6.

### Phase 4 – 03.–10.01.: Doku und Abgabe (03.01. ist Sonntag, real 04.–08.01.)

- Doku-Kap. 1–9 + Anhang nach Seitenplan (~38 Seiten; bei Überlänge kürzen und Seitenzahlen nachtragen), Abbildungen A1–A13, Glossar, Kostenrechnung (Kap. 9), Aspekt-Landkarte (README + Anhang), Autorenname an jedem Doku-Abschnitt, Gegenlesen im Ring, Abgleich Doku ↔ Code.
- Offene Entwürfe abschließen: Kap. 6 und 8 bis 05.01., Kap. 9 bis 06.01., Anhang bis 07.01.
- **Interne Abgabe 08.01.**, Puffer 09.–10.01., **Abgabe 10.01.2027** mit Vortragsfolien als PDF.
- Prüfen: CI grün, Demo reproduzierbar ohne Handarbeit, `make`-Befehle funktionieren.

## 5. Parallelisierung nach Blöcken

| Block | Verantwortung | Experimente | Doku-Kapitel | PT |
|---|---|---|---|---|
| **B1** | Detector: Regeln, Gedächtnis, Exactly-once, DLQ, Regeltests | N2, N4 | 4.3, 5, 9.2–9.3, Nachweisblätter | 7–9 |
| **B2** | case-service + query-service: Event Sourcing, Projektion, Replay | N3 | 4.1, 4.4, 5, 8.2, Nachweisblatt | 6,5–8 |
| **B3** | Verträge, `AGENTS.md`, payment-api, Bank-Attrappe, Doku Kap. 1, 2, 6, Anhang Aspekt-Landkarte, Koordination | N8 | 1, 2, 4.2, 6, Aspekt-Landkarte | 8–8,5 |
| **B4** | Compose, CI, k3d, Ingress, Secrets, HPA, Scans | N6, N7, N9 | 5, 7 | 7–8 |
| **B5** | Metriken, Dashboard, Datensatz, k6, Abgleich, Grafiken, Doku Kap. 3, 8, 9, Anhang Glossar | N1, N5 | 3, 5, 8.1, 9.1, Glossar | 7–8 |

**B3 ist der vollste Block** (8–8,5 PT, ~10 Seiten Doku). Entlastung im ersten Treffen klären; falls nötig, die Aspekt-Landkarte (Anhang, 1 Seite) an B5 abgeben.

**Kritischer Pfad:** Verträge (B3) und Detector (B1).
**Gegenlesen im Ring:** B1 → B2 → B3 → B4 → B5 → B1.
**Einzelanteile sichtbar machen:** CODEOWNERS, Autorenkopf in jeder Datei, Name an jedem Doku-Abschnitt.

## 6. Bei Verzug streichen (Reihenfolge)

N9 (wenn B4 N6/N7 hat) → N7 → N6 → N4 nur 1–2 Instanzen → k3d nur Manifeste im Anhang (N2/N4 in Compose, N9 Pflicht) → zweite Regel.

**Nie streichen:** Doku, N1–N3, Soll-Ist-Abgleich, N8, Schutz vor doppelten Zahlungen.

## 7. Meilensteine, Definition von „fertig“, Arbeitsregeln

| Datum | Meilenstein | Fertig, wenn |
|---|---|---|
| 17.12. | Verträge + Gerüst | Vertrags-Freeze, `AGENTS.md`, Compose mit Kafka/Postgres/Bank, erstes Treffen, `main` geschützt und erster Commit |
| 20.12. | Walking Skeleton | Smoketest grün in Compose, k3d-Verbindungstest Pod → Kafka/Bank bestanden, Doku Kap. 1–3 im Entwurf |
| 23.12. | Kernfunktionen + k3d | Absturztest mit Exactly-once bestanden, Kernfunktionen in Detector, case-service und query-service stehen |
| 27.12. | Entscheidungspunkt | schriftlich dokumentiert: läuft k3d stabil? (sonst N2/N4 in Compose, N6/N7 entfallen, N9 Pflicht) |
| 30.12. | Funktionsstopp | Experimente gelaufen (N1–N4, N8; N6/N7/N9 je nach k3d), Nachweisblatt je Experiment am selben Tag |
| 08.01. | Interne Abgabe | Doku vollständig, Gegenlesen im Ring, Doku ↔ Code abgeglichen |
| 10.01. | Abgabe | Doku + Vortragsfolien als PDF, CI grün, Demo ohne Handarbeit |

**Definition von „fertig“** (steht in `AGENTS.md`, gilt pro Pull Request):

- läuft im Smoketest, CI ist grün
- im Detector hat jede Regel einen Test
- das Manifest des Dienstes ist aktuell und besteht `kubeconform`
- Autorenkopf (Autor, Block) in jeder neuen Datei
- bei einer Entscheidung: Kurzprotokoll von höchstens zehn Zeilen (Frage, Entscheidung, Grund, Alternativen und Preis, Status)
- 2 bis 5 Sätze für die Doku liegen im `docs/`-Ordner

**Arbeitsregeln** (stehen in `AGENTS.md`):

- Kurzlebige Zweige, mindestens täglich in `main` mergen, kleine Pull Requests mit Gegenlesen im Ring. `main` ist immer grün.
- Verträge ändern sich nur additiv und nur per Pull Request.
- Ein Wochentermin (30–45 Min), Doku-Stand ist fester Tagesordnungspunkt.
- Detailvorschläge gelten ohne begründeten Einwand nach 48 Stunden als angenommen; Grundsatzfragen entscheidet die Gruppe gemeinsam.
