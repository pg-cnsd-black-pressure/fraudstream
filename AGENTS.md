# AGENTS.md – Verbindliche Repository-, Qualitäts- und Arbeitsregeln

Allgemeine Regeln für Menschen und KI in FraudStream. Die konkrete Architektur, technischen Umsetzungsdetails und Implementierungsanweisungen stehen in `CLAUDE.md`; die verbindlichen Schnittstellen in `contracts/`.
**Verbindlichkeit:** Vor jeder Änderung sind `AGENTS.md` und `CLAUDE.md` zu berücksichtigen. Begriffe laut `docs/glossar.md` verwenden (Zahlung, Zahlversuch, Detector, Ergebnis, Fallentscheidung, Gedächtnis, Duplikat-Speicher, Rückstau, Projektionsabstand, Idempotenzschlüssel, Karten-Token, Fehler-Topic, Gegendruck).

## Technik und Versionen

- Java 21, Spring Boot 4.2.0 (Parent in Wurzel-`pom.xml`), Maven Wrapper (`./mvnw`)
- Maven-Multi-Modul: `shared/` (Event-Klassen) + `services/{payment-api,fraud-detector,case-service,query-service,bank-mock}`; Package `com.cnsd.b.fraudstream.<dienst>`
- Kafka Streams + Spring for Apache Kafka; PostgreSQL; Kafka im KRaft-Modus, 1 Broker, 6 Partitionen je Fach-Topic (Ausnahmen: `case-events` 3, `payments-dlq` 1)
- Betrieb und Messung: k3d, Traefik, Kustomize, Prometheus + Grafana (nur Compose), kafka-exporter, k6, gitleaks, Trivy, kubeconform
- Nur verbreitete Technik. Neue Bibliotheken nur mit ADR in `docs/adr/`. JSON mit Version, Änderungen nur additiv (kein Avro/Protobuf).

## Architekturregeln (nicht verhandelbar)

- **Kartennummer** erscheint nie in Kafka, Logs oder Datenbank – nur der Karten-Token.
- **payment-api** ist zustandslos: schreibt nur nach Kafka, nie in eine Datenbank. `acks=all`; Producer-Wartezeiten (`max.block.ms`, `request.timeout.ms`, `delivery.timeout.ms`) sind auf ~2 s Budget begrenzt; Bank-Aufruf mit 3 s Timeout gesamt (Connect + Read ≤ 3 s; Fail Fast, 402/503 mit Retry-After). `paymentId` = UUID v3 aus `merchantId:Idempotency-Key`, `cardToken` = `tok_` + erste 16 Byte HMAC-SHA-256(`CARD_TOKEN_SECRET`, PAN-Ziffern), je Karte stabil.
  **Wiederholung mit demselben `Idempotency-Key`:** Die API ist zustandslos und speichert keine Antworten. Sie ruft die Bank-Attrappe erneut auf (deterministische Antwort, keine Reservierung), leitet dieselbe `paymentId` und denselben `cardToken` ab, schreibt ggf. erneut `PaymentAuthorized` mit derselben `paymentId` und antwortet erneut mit `201` (bei Ablehnung `402`, bei Timeout/Kafka-Fehler `503`). Doppelte Wirkung verhindern Detector-Duplikat-Store, deterministische `caseId` und idempotente Projektion – nicht ein Cache in der API. Ein neuer Zahlversuch (z. B. andere Karte nach Ablehnung) nutzt einen neuen Schlüssel.
- **fraud-detector:** `exactly_once_v2`, Processor API (nicht DSL), ein Prozessor liest Fenster- und Duplikat-Speicher und gibt je Zahlung genau ein Ergebnis aus; unlesbare Nachrichten nach `payments-dlq` in derselben Exactly-once-Transaktion; „ready“ erst nach geladenem Gedächtnis; `REPLACE_THREAD`; Lebend-Prüfung schlägt nur im Fehlerzustand fehl.
- **case-service:** Event Sourcing in `case-events`, genau ein Schreiber; beim Start `case-events` bis zum Ende lesen (idempotent), erst danach „ready“ melden und den `decisions`-Consumer starten; bis dahin werden keine `decisions`-Offsets committet – während des Starts eintreffende Entscheidungen bleiben in Kafka und werden danach verarbeitet. Fall-ID aus der Zahlungs-ID; 409 bei bereits entschiedenem Fall.
- **query-service:** Leseseite, jederzeit per Replay neu aufbaubar; Status nur vorwärts über eine einzige SQL-Anweisung „einfügen oder aktualisieren“ mit Rangvergleich (kein Lesen-Prüfen-Schreiben); jedes Ereignis legt die Zeile an, falls sie fehlt, und füllt nur seine eigenen Felder; Verlauf mit Eindeutigkeitsregel je Zahlung und Ereignisart; **alle Zeitstempel aus den Ereignissen, nie aus der Uhrzeit beim Schreiben**; konsumiert `payments`, `decisions` und `case-events`.
- **Verträge** (`contracts/`) sind verbindlich; Änderungen nur additiv und rückwärtskompatibel, inkompatible Änderungen sind nicht ohne vorherige Rückfrage zulässig. Topics, Keys, Partitionen, Status- und Entscheidungswerte stehen im Vertragspaket.

## Austauschbarkeit und Betrieb

1. Jede Einstellung kommt aus Umgebungsvariablen, keine festen Adressen im Code.
2. Kein Verlass auf die Startreihenfolge: Jeder Dienst wartet beim Start selbst mit wachsendem Backoff und Obergrenze je Versuch auf Kafka, PostgreSQL und Bank-Attrappe; `/health/ready` bleibt bis dahin false. Kein unbegrenztes Blockieren oder unkontrolliertes Wiederholen; laufende Anfragen antworten bei Nichterreichbarkeit mit dem vereinbarten Fehler (z. B. `503` mit `Retry-After`).
3. Getrennte Endpunkte für „lebt“ und „bereit“ von Anfang an (`/health/live`, `/health/ready`).
4. Logs als JSON auf die Standardausgabe, immer mit `correlationId`; sie reist als Kopfzeile in HTTP und in jedem Kafka-Record mit (Kafka Streams reicht Kopfzeilen weiter). Speicherort des Detector-Gedächtnisses ist konfigurierbar.
5. Sauberes Herunterfahren beim Stopp-Signal und eine kurze Wartezeit vor dem Stopp (preStop), damit ein Rolling Update ohne Fehler gelingt.
6. Keine Compose-Sonderfunktionen: kein `container_name`, keine Host-Ordner für Konfiguration, kein `network_mode: host`.
7. Fach-Topics (`payments`, `decisions`, `case-events`, `payments-dlq`) werden per Skript angelegt; automatisches Anlegen ist aus. Interne Kafka-Streams-Topics (Changelog, Repartition) legt Kafka Streams selbst an – einzige Ausnahme.
8. Ressourcengrenzen auch in Compose, damit Messungen vergleichbar sind.
9. Das Makefile versteckt die Umgebung: `make up`, `make crash`, `make scale`, `make replay`, `make slow-bank`, `make swagger` funktionieren mit `ENV=compose` und `ENV=k8s`.

Metriken: Micrometer über Spring Boot Actuator, Endpunkt `/actuator/prometheus`. Pflichtmetriken: Latenz und Fehler der Endpunkte je Dienst; im Detector verarbeitete Zahlungen, Ergebnisse je Entscheidung, Duplikate, DLQ-Einträge, Rückstau; im query-service der Projektionsabstand.

## Tests und CI

- Tests nur mit Zweck; keine Abdeckungsziele, keine Tests je Endpunkt, keine eigene Sammlung von Vertragstests.
- Jede Detector-Regel hat einen Test; der Ende-zu-Ende-Smoketest ist Pflicht in der CI (Testmittel und Umfang stehen in `CLAUDE.md`).
- Die CI (GitHub Actions pro Pull Request) führt `./mvnw -B verify` mit Maven-Cache aus und prüft Schema-Validierung, Smoketest, `kubeconform`, gitleaks und Trivy; Scans laufen nur als Bericht, der Build stoppt nicht.

## Verbote

- Keine Datenbankzugriffe in der payment-api.
- Keine aktuelle Uhrzeit in Projektionen.
- Kein Lesen-Prüfen-Schreiben für Statusänderungen.
- Keine Kartennummer in Kafka, Logs, Datenbank.
- Keine festen Adressen, keine Geheimnisse im Repository oder in Logs.
- Kein `container_name`, kein Host-Volume für Konfiguration, kein `network_mode: host` in Compose.

## Arbeitsweise und Qualität

- Vor Änderungen den tatsächlichen Stand prüfen (`git status`, betroffene Dateien und Verträge lesen); fremde oder uncommittete Änderungen nicht überschreiben.
- Änderungen klein und fokussiert halten; Contracts und Code synchron halten; Tests mitliefern und ausführen; Auswirkungen auf Producer, Consumer, Tests und Infrastruktur berücksichtigen.
- Nach Änderungen knapp berichten: was und warum geändert, betroffene Dateien, ausgeführte Tests und Ergebnis, offene Punkte/Risiken. Nie behaupten, Tests seien gelaufen, wenn sie es nicht sind.
- Fehlerursache zuerst analysieren (Code/Konfiguration/Infrastruktur/Test), nicht blind mehrere Komponenten gleichzeitig ändern, keine Workarounds gegen die fachlichen Invarianten.
- Code-Qualität: klare Namen, kleine Einheiten, keine Fachlogik in Controllern, keine duplizierten Event-Definitionen, keine magischen Zahlen, keine stillen Fallbacks, kein `catch (Exception)` ohne begründete Behandlung, keine leeren Implementierungen oder `TODO`-Platzhalter als fertige Funktion, keine unkontrollierten Retries ohne Idempotenz.
- `main` bleibt grün; bricht der Smoketest, hat die Reparatur Vorrang.
- Verträge nur additiv und nur per Pull Request; Schemas, OpenAPI, Beispiele und `shared`-Records synchron halten.
- Architekturentscheidungen als ADR (höchstens zehn Zeilen, Vorlage `docs/adr/0000-vorlage.md`).
- Dokumentation entsteht mit dem Code; keine erfundenen Messwerte oder Quellen. Quellenregel: begutachtete Paper/Fachbücher, Standards und offizielle Dokumentation, Texte namhafter Praktiker; kein Anbieter-Marketing, keine Wikipedia, keine unbelegten Blogs.
- Begriffe aus `docs/glossar.md` verwenden.

## Definition von „fertig“ (pro Pull Request)

- baut und alle relevanten Tests laufen grün, CI ist grün
- im Detector hat jede Regel einen Test
- das Manifest des Dienstes ist aktuell und besteht `kubeconform`
- bei einer Entscheidung: Kurzprotokoll von höchstens zehn Zeilen
- 2 bis 5 Sätze für die Doku liegen im `docs/`-Ordner
- betroffene Verträge und Konfiguration sind aktualisiert

## Fallstricke

- **Detector:** Die Fenster-Zählung der DSL gibt bei jeder Zahlung einen Zwischenstand aus und verliert die einzelne Zahlung – deshalb Processor API. Duplikat-Prüfung und Zählung im selben Schritt. Das Changelog-Topic legt Kafka Streams als internes Topic selbst an.
- **Kafka-Clients:** Standard-Wartezeiten sind Minuten lang – Producer-Wartezeiten auf ~2 s Budget setzen; Consumer committen Offsets manuell nach der Verarbeitung; Kafka Streams nutzt `commit.interval.ms=100` (Exactly-once) und passende Client-Timeouts. Ob Kafka Streams unter Exactly-once nach einem harten Absturz den lokalen Stand verwirft, muss ein Absturztest belegen.
- **case-service:** Startreihenfolge beachten (erst Replay von `case-events`, dann „ready“, dann `decisions`; keine `decisions`-Offsets vor Abschluss des Replays), sonst 404 auf bestehende Fälle oder doppelte Fallentscheidungen.
- **query-service:** Ereignisse kommen ohne Reihenfolge über drei Topics an – jedes Ereignis legt die Zeile an und füllt nur seine Felder; „einfügen oder aktualisieren“ mit Rangvergleich; ein Test spielt Ergebnisse vor ihren Zahlungen ein.
- **Replay:** Zufällige Startwerte, Uhrzeit oder nicht-idempotente Verarbeitung machen den Tabellenvergleich ungültig.
