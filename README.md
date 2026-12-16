# FraudStream

**Verteilte Betrugsprüfung für Kartenzahlungen** – synchron autorisieren, asynchron prüfen, Fälle nachvollziehbar per Event Sourcing führen.

## Projektziel

Ein Zahlungsdienstleister autorisiert Kartenzahlungen **synchron im Checkout** und prüft sie danach **asynchron auf Betrug**, bevor der Shop den Betrag einzieht. Nur auf die Autorisierung wartet der Kunde; für die Prüfung bleiben Stunden bis wenige Tage bis zum Einzug.

**Leitkennzahl:** Jede Zahlung bekommt genau ein automatisches Ergebnis und höchstens eine Fallentscheidung – und keine geht verloren, auch nach Abstürzen und Wiederholungen.

**Ziele des Systems**

1. **Fachlich lauffähiges System:** Vier eigene Dienste (`payment-api`, `fraud-detector`, `case-service`, `query-service`) und eine Bank-Attrappe bilden den Zahlungs- und Prüfablauf Ende-zu-Ende ab – vom Checkout bis zur Fallentscheidung und Statusabfrage.
2. **Cloud-native-Entscheidungen mit Nachweis:** Jede Entscheidung folgt aus einer fachlichen Anforderung und wird durch ein Experiment belegt. Drei Aspekte werden **tief** umgesetzt – *Resilienz trotz Zustand*, *Skalierbarkeit* und *automatisierter Betrieb* – der Rest (Observability als Messinstrument, CI, Sicherheits-Minimum) ist angekratzt, alles Weitere bewusst weggelassen und begründet.
3. **Korrektheit unter Last und Ausfall:** Das System rechnet auch bei Lastspitzen, Abstürzen, Wiederholungen und Replay richtig – belegt durch Soll-Ist-Abgleich und Experimente.
4. **Nachvollziehbarkeit:** Jeder Schritt ist ein unveränderliches Ereignis; der Status einer Zahlung entsteht nur aus der Ereignisfolge und ist zugleich der Prüfpfad bei Streit oder Rückbuchung.

### Kennzahlen (SLI / SLO)

Alle Zielwerte sind Hypothesen und werden nach den ersten Messungen kalibriert. Lastrahmen: 7 Mio. Zahlungen pro Tag (≈ 81/s), Spitzenfaktor 10 (≈ 810/s); die Bank-Attrappe antwortet normalerweise nach 300–400 ms, das Timeout der API liegt bei 3 s.

| Kennzahl | Gemessene Größe und Ziel (SLO) | Nachweis |
|---|---|---|
| **Korrektheit (Leitkennzahl)** | genau 1 automatisches Ergebnis und höchstens 1 Fallentscheidung je Zahlung, 0 verloren; unlesbare Ereignisse gezählt im Fehler-Topic | N5, N2, N9 |
| Antwortzeit der API | 99. Perzentil von `POST /payments`: < 600 ms bei Normallast, < 1 s bei zehnfacher Last | N1, N6 |
| Antwortzeit bei langsamer Bank | höchstens Timeout (3 s) + 100 ms, danach `503` | N8 |
| Verfügbarkeit des Eingangs | 100 % während Detector-Ausfall, ≥ 99,9 % während Rolling Update | N2, N7 |
| Prüfdauer | 95. Perzentil Ereigniszeit bis Ergebnis in `decisions`: < 1 s | N1 |
| Abbau des Rückstaus | < 5 min nach der Lastspitze | N1 |
| Kapazität je Detector-Instanz | Spitze ≈ 810/s rechnerisch mit höchstens 6 Instanzen erreichbar | N4 |
| Wiederanlauf des Detectors (MTTR) | < 60 s, 0 Ergebnisse verloren, 0 doppelt | N2 |
| Neuaufbau der Lesetabellen | Tabellen nach Replay identisch; Aufbauzeit gemessen | N3 |
| Schutz der Kartendaten | 0 Vorkommen der Kartennummer in Ereignissen, Logs, Tabellen | Smoketest |
| Ressourcen je 1.000 Zahlungen | Messwert bei Normallast und Spitze | N1 |
| Liefergeschwindigkeit | Merge bis grüner ausrollbarer Stand < 1 Tag, mehrmals täglich | CI-Verlauf |

### Nicht-Ziele und bewusste Vereinfachungen

- Keine Risikoprüfung **vor** der Autorisierung; echte Anbieter haben beide Stufen, gebaut wird die nachgelagerte.
- Eine Bank-Attrappe statt der Kette aus Acquirer, Kartennetz und kartenausgebender Bank.
- Idempotenz ohne gespeichertes Ergebnis: Die deterministische Bank-Attrappe liefert bei Wiederholung dasselbe Ergebnis, die API bleibt zustandslos.
- Kein Webhook: Der Shop fragt den Status ab.
- Nur Regeln, kein maschinelles Lernen (Rule Engine als Thema).
- Shop und Analystin sind Attrappen: Lastgenerator (k6) und Swagger-Oberfläche.
- Bewusst nicht gebaut: automatische Skalierung des Detectors, Circuit Breaker (nur beschrieben), Service Mesh, mehrere Kafka-Broker, mehrere Regionen, verteiltes Tracing, eigenes Frontend.

## Cloud-native-Fokus und Aspekt-Ketten

| Aspekt | Fachliche Anforderung | Entscheidung | Nachweis |
|---|---|---|---|
| Resilienz trotz Zustand | Die Prüfung muss Ausfälle ohne Verlust und ohne Doppelzählung überstehen. | Gedächtnis lokal, gesichert im Changelog-Topic; Exactly-once und Duplikat-Erkennung im Detector | N2, N5 |
| Resilienz am Eingang | Der Checkout darf nicht hängen; Wiederholungen dürfen nichts verdoppeln. | Timeout und Fail Fast am Bank-Aufruf; Idempotenzschlüssel je Zahlversuch; Backpressure: Kafka puffert, die API lehnt mit `503` und `Retry-After` ab | N8, N9 |
| Resilienz der Leseseite | Lesetabellen müssen ersetzbar sein; strittige Entscheidungen müssen nachvollziehbar bleiben. | Event Sourcing mit Kafka als Quelle der Wahrheit; Leseseite als wegwerfbare Projektion | N3 |
| Skalierbarkeit und Entkopplung | Der Kunde wartet nur auf die Autorisierung; die Prüfung darf nachlaufen. | REST außen, Kafka innen; Schlüssel Karten-Token, 6 Partitionen; Detector skaliert von Hand bis zur Partitionszahl | N1, N4 |
| Automatisierter Betrieb | Betrieb rund um die Uhr ohne Bereitschaftsdienst; Regeln ändern sich oft. | k3d mit Prüfungen, Selbstheilung, Rolling Update, automatischer Skalierung der API | N2, N6, N7 |

## Architektur

```mermaid
flowchart LR
    Shop["Shop / Lastgenerator (k6)"]
    Analyst["Analystin (Swagger)"]
    API["payment-api"]
    Bank["bank-mock<br/>deterministisch, 300–400 ms"]
    P[("Kafka: payments<br/>Key: Karten-Token · 6 Partitionen")]
    Det["fraud-detector<br/>Kafka Streams · Exactly-once"]
    D[("Kafka: decisions<br/>Key: Karten-Token · 6 Partitionen")]
    DLQ[("payments-dlq<br/>1 Partition")]
    CE[("Kafka: case-events<br/>Key: Fall-ID · 3 Partitionen")]
    Case["case-service<br/>ein Schreiber"]
    Q["query-service<br/>Projektion + Replay"]
    DB[("PostgreSQL<br/>payment_status · fraud_cases")]

    Shop -->|"POST /api/v1/payments"| API
    API -->|"3 s Timeout"| Bank
    API -->|"PaymentAuthorized, acks=all"| P
    P --> Det
    Det -->|"PaymentDecision"| D
    Det -.->|"unlesbare Nachricht"| DLQ
    D --> Case
    Case -->|"CaseOpened / CaseResolved"| CE
    P --> Q
    D --> Q
    CE --> Q
    Q --> DB
    Analyst -->|"POST /api/v1/case-resolutions"| Case
    Shop -->|"GET Status und Fälle"| Q
```

Kafka ist die Quelle der Wahrheit; PostgreSQL hält nur abgeleitete Lesetabellen, die der `query-service` jederzeit per Replay neu aufbauen kann. Jedes Topic hat genau einen schreibenden Dienst. Die Kartennummer erscheint nie in Kafka, Logs oder Datenbank – nur der Karten-Token.

**Dienste**

| Dienst | Form | Aufgabe | Zustand und Skalierung |
|---|---|---|---|
| `payment-api` | zustandslos, synchron | Format prüfen, Token bilden, `paymentId` aus `Idempotency-Key` + Händler-ID berechnen, Bank-Attrappe mit Timeout anfragen, Ereignis schreiben und erst nach Kafkas Bestätigung antworten | keine Datenbank; beliebig viele Instanzen, in k3d automatisch skaliert |
| `fraud-detector` | zustandsbehafteter Stream-Prozessor (Kafka Streams, Exactly-once) | Duplikate erkennen; zwei Regeln: **Häufigkeit je Karte** im Ereigniszeit-Fenster mit Kulanzzeit (mit Gedächtnis) und **hoher Betrag** (ohne); Ergebnis mit ausgelösten Regeln und Regelversion; unlesbare Nachrichten in die DLQ | Gedächtnis und Duplikat-Speicher je Partition, gesichert im Changelog-Topic; von Hand bis höchstens 6 Instanzen (Partitionszahl), bewusst nicht automatisch skaliert |
| `case-service` | Event Sourcing, genau ein Schreiber | aus „manuell prüfen“ einen Fall eröffnen; Fallentscheidungen gegen den Fallzustand prüfen (`404`/`409`) und als Ereignis schreiben; Fall-ID aus Zahlungs-ID | Zustand im Speicher, beim Start aus `case-events` aufgebaut; genau eine Instanz |
| `query-service` | wegwerfbare Projektion (CQRS) | Zahlungsstatus, Fälle und Fallverlauf aus allen drei Fach-Topics bauen; Abfragen beantworten; Replay-Modus | PostgreSQL, jederzeit neu aufbaubar; Abfragen skalieren beliebig |
| `bank-mock` | Bank-Attrappe (externer Dienst) | entscheidet deterministisch aus der `paymentId`; im Normalfall 300–400 ms; Verzögerung und Fehlerquote per Umgebungsvariable | zustandslos |

**Kafka-Topics**

| Topic | Inhalt | Schlüssel | Partitionen | Aufbewahrung |
|---|---|---|---|---|
| `payments` | `PaymentAuthorized`; Wiederholungen können doppelt vorkommen | Karten-Token | 6 | unbegrenzt |
| `decisions` | `PaymentDecision`, genau ein Ergebnis je Zahlung, mit Regeln und Regelversion | Karten-Token | 6 | unbegrenzt |
| `case-events` | `CaseOpened`, `CaseResolved` | Fall-ID | 3 | unbegrenzt |
| Detector-Changelog | Sicherung von Gedächtnis und Duplikat-Speicher (legt Kafka Streams selbst an) | Karten-Token | 6 | kompaktiert |
| `payments-dlq` | unlesbare Zahlungsereignisse mit Fehlergrund; einziger Schreiber ist der Detector | unverändert | 1 | unbegrenzt |

### Plattform: Compose und k3d

| Teil | Docker Compose | k3d |
|---|---|---|
| payment-api, fraud-detector, case-service, query-service | Entwicklung und leichter Startweg | Deployments, Prüfungen, Ressourcengrenzen, ConfigMaps, Secrets, Rolling Update, automatische Skalierung der API |
| Kafka (1 Broker, KRaft), PostgreSQL, Bank-Attrappe | immer hier, als simulierte externe Dienste | nicht im Cluster; erreichbar über das gemeinsame Docker-Netz |
| Weiterleitung | getrennte Ports je Dienst | Traefik-Ingress nach Pfad: `/api/v1/payments` exakt → payment-api; `/api/v1/payments/` und `/api/v1/cases` → query-service; `/api/v1/case-resolutions` exakt → case-service |
| Prometheus, Grafana, kafka-exporter | Messung | kein Prometheus im Cluster; Latenz aus k6, Rückstau und Durchsatz aus kafka-exporter (Compose) |
| Lastgenerator, Abgleichsskript | auf dem Messrechner | auf dem Messrechner |

Kafka braucht zwei Listener (Container-Netz und Rechner/k3d); Plan B, falls Pods die Compose-Namen nicht auflösen, ist `host.k3d.internal`.

## Ablauf einer Zahlung

```mermaid
sequenceDiagram
    autonumber
    actor Shop
    participant API as payment-api
    participant Bank as bank-mock
    participant K as Kafka
    participant Det as fraud-detector
    participant Case as case-service
    participant Q as query-service
    actor Analystin

    Shop->>API: POST /api/v1/payments (Idempotency-Key)
    API->>API: validieren, Karte → Token, paymentId berechnen
    API->>Bank: Autorisierung anfragen (Timeout 3 s)
    alt Bank lehnt ab
        API-->>Shop: 402 (kein Ereignis)
    else Bank antwortet nicht im Timeout
        API-->>Shop: 503 + Retry-After
    else Bank genehmigt
        Bank-->>API: autorisiert
        API->>K: PaymentAuthorized (acks=all, Key: Karten-Token)
        K-->>API: Bestätigung
        API-->>Shop: 201 + Statusadresse
    end
    K->>Det: PaymentAuthorized
    Det->>Det: Duplikat prüfen, Regeln + Gedächtnis je Karte
    Det->>K: PaymentDecision (genau eins je Zahlung)
    K->>Q: payments, decisions
    K->>Case: PaymentDecision
    alt Ergebnis "manuell prüfen"
        Case->>K: CaseOpened
        K->>Q: case-events
        Analystin->>Case: POST /api/v1/case-resolutions
        alt Fall bereits entschieden
            Case-->>Analystin: 409
        else Fall offen
            Case->>K: CaseResolved
            Case-->>Analystin: 201
            K->>Q: case-events
        end
    end
    Shop->>Q: GET /api/v1/payments/{id}
    Q-->>Shop: 200 Status
```

1. Der Shop sendet `POST /api/v1/payments` mit der Kopfzeile `Idempotency-Key` – einen eigenen Schlüssel je Zahlversuch.
2. Die `payment-api` berechnet die `paymentId` aus Schlüssel und Händler-ID, ersetzt die Kartennummer durch einen Karten-Token und fragt die Bank-Attrappe mit **3 s Timeout** an. Bank lehnt ab → `402` (kein Ereignis); keine Antwort rechtzeitig oder Kafka nicht erreichbar → `503` mit `Retry-After`.
3. Nach Bank-Freigabe schreibt sie `PaymentAuthorized` mit `acks=all` nach `payments` und antwortet erst nach Kafkas Bestätigung (`201` mit Status und Statusadresse).
4. Der `fraud-detector` prüft jede Zahlung mit Regeln und Gedächtnis je Karte: **freigeben**, **ablehnen** oder **manuell prüfen** – genau ein Ergebnis (`PaymentDecision`) je Zahlung.
5. Bei „manuell prüfen“ eröffnet der `case-service` einen Fall (`CaseOpened`). Eine Analystin entscheidet per `POST /api/v1/case-resolutions` (`FRAUD_CONFIRMED` oder `RELEASED`); der `case-service` prüft das gegen den Fallzustand (`409`, wenn schon entschieden) und schreibt `CaseResolved`.
6. Der `query-service` baut aus `payments`, `decisions` und `case-events` die Lesetabellen `payment_status` und `fraud_cases`. Der Shop fragt den Status ab und zieht nur freigegebene Zahlungen ein.

**Wiederholungen:** Nach Timeout oder `503` schickt der Shop denselben Zahlversuch mit demselben `Idempotency-Key`. Es entsteht dieselbe `paymentId`; die Bank-Attrappe entscheidet deterministisch und liefert dasselbe Ergebnis, der Detector erkennt das erneute Ereignis über seinen Duplikat-Speicher als Duplikat. Ein neuer Zahlversuch (z. B. andere Karte) bekommt einen neuen Schlüssel.

**Lebenslauf einer Zahlung (Ereignisfolge):**

```mermaid
stateDiagram-v2
    [*] --> IN_REVIEW: PaymentAuthorized
    IN_REVIEW --> APPROVED: PaymentDecision APPROVE
    IN_REVIEW --> DECLINED: PaymentDecision DECLINE
    IN_REVIEW --> MANUAL_REVIEW: PaymentDecision MANUAL_REVIEW
    MANUAL_REVIEW --> APPROVED: CaseResolved RELEASED
    MANUAL_REVIEW --> DECLINED: CaseResolved FRAUD_CONFIRMED
    APPROVED --> [*]
    DECLINED --> [*]
```

Der Status läuft nur vorwärts und wird im `query-service` in einer einzigen SQL-Anweisung „einfügen oder aktualisieren“ mit Rangvergleich geschrieben – nie als Lesen-Prüfen-Schreiben. Alle Zeitstempel stammen aus den Ereignissen, nie aus der Uhrzeit beim Schreiben; deshalb ergibt ein Replay identische Tabellen.

## Fachlogik: Regeln und Fälle

- **Regeln:** (1) *Häufigkeit je Karte* im Ereigniszeit-Fenster mit Kulanzzeit für verspätete Ereignisse – braucht das Gedächtnis je Karte; (2) *hoher Betrag* – ohne Gedächtnis. Regeln und Schwellen stehen in einer versionierten Konfigurationsdatei außerhalb des Codes; die Regelversion steht in jedem Ergebnis.
- **Ergebnisse:** `APPROVE` (freigeben), `DECLINE` (ablehnen) oder `MANUAL_REVIEW` (manuell prüfen). Der Duplikat-Speicher merkt sich Zahlungs-IDs etwa 24 Stunden (deutlich länger als das Regelfenster); für ein Duplikat entsteht kein zweites Ergebnis.
- **Fälle:** Fall-ID wird aus der Zahlungs-ID berechnet (`case-` + `paymentId`) – eine doppelt zugestellte Entscheidung erzeugt keinen zweiten Fall. Der `case-service` liest beim Start `case-events` bis zum Ende, meldet erst danach „bereit“ und konsumiert dann `decisions`.
- **Verträge:** JSON mit Versionsfeld, Änderungen nur additiv. JSON Schemas, Beispiele und `openapi.yaml` in `contracts/` sind verbindlich; Ableitungen (`paymentId`, `cardToken`, `correlationId`), Topics, Schlüssel, Partitionen und Statuswerte stehen in `contracts/README.md`.

## Resilienz, Betrieb und Beobachtbarkeit

- **Genau ein Ergebnis je Zahlung:** `exactly_once_v2` im Detector plus Duplikat-Speicher; Processor API statt DSL, weil die DSL bei jeder Zahlung Zwischenstände ausgibt und die einzelne Zahlung verliert.
- **Absturz:** Gedächtnis und Leseposition liegen im Changelog-Topic; „bereit“ meldet der Detector erst nach geladenem Gedächtnis. `REPLACE_THREAD` fängt abgebrochene Verarbeitungs-Threads ab; die Lebend-Prüfung schlägt nur im Fehlerzustand fehl.
- **Fehler-Topic:** Unlesbare Ereignisse gehen mit Fehlergrund nach `payments-dlq` – in derselben Exactly-once-Transaktion wie die Verarbeitung. Eine kaputte Nachricht stoppt nicht die Partition.
- **Gegendruck:** Kafka puffert zwischen API und Detector; an der Systemgrenze lehnt die API mit `503` und `Retry-After` ab, damit der Shop wiederholen kann.
- **Betrieb:** getrennte Endpunkte `/health/live` und `/health/ready`, sauberes Herunterfahren mit preStop für Rolling Updates, Ressourcengrenzen auch in Compose, alle Einstellungen aus Umgebungsvariablen.
- **Beobachtung:** Micrometer/Actuator unter `/actuator/prometheus`; Pflichtmetriken sind Latenz und Fehler je Endpunkt, im Detector verarbeitete Zahlungen, Ergebnisse je Entscheidung, Duplikate, DLQ-Einträge und Rückstau, im `query-service` der Projektionsabstand. Prometheus, Grafana und kafka-exporter laufen nur in Compose.
- **Sicherheit (Minimum):** Karten-Token statt Kartennummer, Geheimnisse nur von außen, Container ohne Root, gitleaks und Trivy als Bericht in der CI.

## Technologie-Stack

| Bereich | Wahl |
|---|---|
| Sprache, Framework, Build | Java 21, Spring Boot 4.2.0, Maven-Multi-Modul (`shared/` + `services/*`) |
| Stream Processing | Kafka Streams mit Processor API, Spring for Apache Kafka, `exactly_once_v2` |
| Messaging | Apache Kafka im KRaft-Modus, 1 Broker; 6 Partitionen je Fach-Topic (Ausnahmen: `case-events` 3, `payments-dlq` 1) |
| Datenhaltung | PostgreSQL nur als Leseseite (`payment_status`, `fraud_cases`), Schema-Migrationen mit Flyway; Kafka ist Quelle der Wahrheit |
| Orchestrierung | Docker Compose für Kafka, PostgreSQL, Bank-Attrappe und Entwicklung; k3d für die eigenen Dienste, Traefik-Ingress, Kustomize |
| Skalierung | API automatisch (erst CPU, sonst KEDA/dokumentierte Erkenntnis); Detector von Hand bis 6 Instanzen; `case-service` genau eine Instanz |
| Observability | Micrometer/Actuator, Prometheus, Grafana, kafka-exporter (Compose) |
| Last und Abgleich | k6, Datensatz-Generator mit festem Startwert und Soll-Ergebnis, Abgleichsskript |
| CI und Qualität | GitHub Actions: Build, Regeltests, Smoketest, gitleaks, Trivy (nur Bericht), kubeconform |
| API-Doku | OpenAPI in `contracts/openapi.yaml`, Swagger unter `/swagger-ui.html` |

## Schnittstellen nach außen

| Methode und Pfad | Dienst | Zweck | Antworten |
|---|---|---|---|
| `POST /api/v1/payments` mit `Idempotency-Key` | payment-api | Zahlung im Checkout autorisieren | `201` mit `paymentId`, `status: IN_REVIEW`, `statusUrl`; `400`/`422` ungültig; `402` von der Bank abgelehnt, kein Ereignis; `503` mit `Retry-After`, Bank oder Kafka nicht rechtzeitig erreichbar |
| `GET /api/v1/payments/{id}` | query-service | Status für den Shop | `200`; `404` noch nicht sichtbar oder unbekannt |
| `GET /api/v1/cases?status=open` | query-service | Fallliste | `200` |
| `GET /api/v1/cases/{id}` | query-service | Fall mit Verlauf | `200`; `404` |
| `POST /api/v1/case-resolutions` | case-service | Fallentscheidung anlegen (Fall-ID, Ergebnis, Analystin, Kommentar) | `201`; `404` Fall unbekannt; `409` bereits entschieden |

Fehler antworten als RFC-9457-`ProblemDetail` (`application/problem+json`) mit der Erweiterung `code`. Jeder Dienst hat zusätzlich `/health/live`, `/health/ready` und `/actuator/prometheus`. Details: `contracts/openapi.yaml` und `contracts/README.md`.

## Experimente und Tests

Jedes Experiment ist ein Make-Befehl, läuft auf dem festen Messrechner und ergibt ein Nachweisblatt (Hypothese, Aufbau, Durchführung, Messgröße, Ergebnis, Deutung, Grenzen). Nach jedem Lauf prüft N5 den Soll-Ist-Abgleich: genau ein Ergebnis je Zahlung, höchstens eine Fallentscheidung, Wiederholungen zählen nicht doppelt.

| Nr. | Experiment | Hypothese und Messgröße | Plattform |
|---|---|---|---|
| N1 | Lastprofil normal → Spitze → zehnfach → normal | API bleibt stabil, in Kafka baut sich ein Rückstau auf und wieder ab; Antwortzeit (99 %), Rückstau, Abbauzeit | Compose |
| N2 | Detector-Instanz hart beenden / Pod löschen | nichts geht verloren, nichts wird doppelt gezählt, Gedächtnis kommt aus Kafka zurück; Wiederanlaufzeit, Fehlerquote der API | k3d, sonst Compose |
| N3 | Lesetabellen löschen, alles neu abspielen | Tabellen entstehen identisch neu; Tabellenvergleich, Aufbauzeit | Compose |
| N4 | 1 → 2 → 3 Detector-Instanzen | Durchsatz steigt, Rückstau baut sich schneller ab; jede Umverteilung kostet eine messbare Pause | k3d, sonst Compose |
| N5 | kein eigener Lauf: Abgleichsskript | Soll gegen Ist nach jedem Experiment | beide |
| N6 | Lastspitze mit automatischer Skalierung der API | Antwortzeit steigt kurz und sinkt wieder, sobald hochskaliert ist | nur k3d |
| N7 | Rolling Update unter Last (API, neue Regelversion im Detector) | API antwortet ohne Fehler; Detector zahlt Umverteilungspause | nur k3d |
| N8 | Bank-Attrappe langsamer als das Timeout, danach zurück | API antwortet nach dem Timeout mit `503` statt zu hängen; danach Normalisierung | beide |
| N9 | Kafka unter Last ~30 s stoppen | API antwortet mit `503`, Wiederholungen mit demselben Schlüssel, danach genau einmal entschieden | beide |

**Tests:** Ende-zu-Ende-Smoketest (rund 20 Zahlungen inkl. Wiederholung und Bank-Ablehnung, Schemas, DLQ, Kartennummer-Suche in Logs und Tabellen) in der CI; Regeltests im Detector mit dem `TopologyTestDriver` (Zeitfenster, Kulanzzeit, Gedächtnis, Duplikat-Erkennung); PostgreSQL-Integrationstest für den Rang-Upsert; Manifeste gegen `kubeconform`; gitleaks und Trivy als Bericht.

## Repository-Struktur

```text
fraudstream/
├── contracts/            # Vertragspaket: schemas/, examples/, openapi.yaml, README.md
├── shared/               # Maven-Modul: gemeinsame Event-Klassen (records, sealed interfaces)
├── services/
│   ├── payment-api/      # synchroner Eingang: Idempotenz, Token, Bank-Aufruf mit Timeout
│   ├── fraud-detector/   # Kafka Streams + Processor API: Regeln, Gedächtnis, Exactly-once, DLQ
│   ├── case-service/     # Event Sourcing der Fälle, Fallentscheidungen per REST
│   ├── query-service/    # Leseprojektionen payment_status und fraud_cases, Replay
│   └── bank-mock/        # deterministische Bank-Attrappe
├── deploy/
│   ├── compose/          # Kafka (KRaft, 1 Broker), PostgreSQL, Bank-Attrappe
│   └── k8s/              # Kustomize: Deployments, Ingress, ConfigMaps, Secrets
├── load/                 # Datensatz-Generator, k6-Lastprofile, Abgleichsskript
├── monitoring/           # Prometheus-Konfiguration, Grafana-Dashboard
├── docs/                 # Glossar, Abbildungen, Seitenplan, ADRs, Nachweisblätter, Doku
├── Makefile              # make up|down|crash|scale|replay|slow-bank|swagger (ENV=compose|k8s)
├── AGENTS.md             # verbindliche Regeln für Menschen und KI
├── CODEOWNERS            # Verantwortliche je Pfad
└── README.md
```

| Pfad | Inhalt |
|---|---|
| `contracts/` | verbindliche Verträge: JSON Schemas (`schemas/*.v1.json`), Beispiele (`examples/`), OpenAPI (`openapi.yaml`), Erläuterung der Ableitungen, Statuswerte und Fehlercodes (`README.md`) |
| `shared/` | Maven-Modul mit den gemeinsamen Ereignis- und Vertragstypen; von allen Diensten eingebunden |
| `services/<dienst>/` | je Dienst ein Spring-Boot-Modul: `pom.xml`, `src/main`, `src/test`, später Dockerfile |
| `deploy/compose/` | Compose-Umgebung für Kafka, PostgreSQL und Bank-Attrappe sowie Topic-Anlege-Skript |
| `deploy/k8s/` | Kustomize-Manifeste für die eigenen Dienste im k3d-Cluster |
| `load/` | Datensatz-Generator mit festem Startwert und Soll-Ergebnis, k6-Lastprofile, Abgleichsskript |
| `monitoring/` | Prometheus-Konfiguration und Grafana-Dashboard |
| `docs/` | `glossar.md`, `abbildungen.md`, `seitenplan.md`, Kurzprotokolle in `adr/`, Nachweisblätter und Doku |

## Voraussetzungen und Start

- JDK 21, Docker mit Compose v2
- optional: k3d, kubectl, kustomize

```bash
./mvnw package                                   # alle Module bauen, Tests laufen mit
./mvnw -pl services/payment-api spring-boot:run  # einen Dienst starten
```

Die Make-Ziele `up`, `down`, `crash`, `scale`, `replay`, `slow-bank` und `swagger` funktionieren mit `ENV=compose` und `ENV=k8s`; die Rezepte entstehen mit der Infrastruktur. Die 5-Minuten-Anleitung (Beispielzahlung, Status abfragen, Fall per Swagger entscheiden, erwartete Ergebnisse) ergänzt diese Anleitung, sobald die Umgebung steht.

Weitere Dokumente: `AGENTS.md` (Regeln), `contracts/README.md` (Verträge), `docs/glossar.md` (Begriffe).
