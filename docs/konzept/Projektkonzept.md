# FraudStream – Projektkonzept (Vorschlag zur Abstimmung)

Dec 14, 2026 · @Kristina Marquardt

## Zweck und Bezug zu v1 und v2

Dieses Konzept ist ein Vorschlag als gemeinsame Arbeitsgrundlage. Es führt v2 fort (klarer Fokus, Java mit Kafka Streams für den zustandsbehafteten Kern, Abnahmekriterien je Woche) und richtet es auf das aus, was Reader, Doku-Anleitung und Professor bewerten. Sprache, Blockverteilung und Doku-Format entscheiden wir gemeinsam im ersten Treffen.

Für das Treffen gibt es eine Kurzfassung auf zwei Seiten im zweiten Reiter: Kurzfassung erstes Treffen

| Version | Stand | Kern |
| --- | --- | --- |
| v1 Projektskizze | Okt. 2026 | breiter Erstvorschlag: Use Case, Entscheidungstabelle, Kubernetes als Ziel |
| v2 Vereinfachtes Projektkonzept | Dez. 2026 | Kürzung auf drei Spring-Boot-Anwendungen, Java mit Kafka Streams, klare Nicht-Ziele, Definition of Done |
| dieser Vorschlag | 14.12.2026 | v2 fortgeführt und am Prüfungsrahmen ausgerichtet: Cloud-native-Nachweise, Doku ab Tag 1, zwei Sprachvarianten |

**Aus v2 übernommen**

- Java mit Kafka Streams im Detector, die Karten-ID als Kafka-Schlüssel, das Gedächtnis im State Store mit Changelog statt Redis
- Event Sourcing für die Fälle in `case-events`, Analystenaktionen per REST statt eigenem Befehls-Topic
- JSON mit Versionsfeld statt Avro, Regeln und Schwellen in einer Konfigurationsdatei
- Swagger statt Frontend, ein gemeinsames Repository, verbindliche Verträge in der ersten Woche
- Definition of Done und jede Woche ein lauffähiger Ende-zu-Ende-Stand
- Spring Boot: im Detector immer, in Variante B für alle Dienste

**Was sich gegenüber v2 ändert**

| Thema | v2 | Vorschlag | Grund |
| --- | --- | --- | --- |
| Doku | Doku und Präsentation zusammen 2 bis 3 Personentage | Doku etwa 15 Personentage, ab Tag 1, etwa 38 Seiten; der Vortrag ist bereits gehalten | Die Doku zählt 50 % der Note und hat neun Pflichtkapitel (Reader Kap. 2, Doku-Anleitung). |
| Dienste | drei Spring-Boot-Anwendungen, Fälle und Lesetabellen in einer | vier Dienste: Eingang, Prüfung, Fälle, Abfragen; Sprache nach Variante A oder B | Jede Tabelle und jedes Topic hat genau einen schreibenden Dienst; Zustand, Skalierung und Ausfall unterscheiden sich je Dienst. |
| Eingang | Payment Service speichert die Zahlung in PostgreSQL und veröffentlicht nach Kafka | payment-api schreibt nur nach Kafka; der Status entsteht in den Lesetabellen | Stürzt ein Dienst zwischen zwei Schreibvorgängen ab, hängt sonst die Zahlung. |
| Bank | Zahlung kommt bereits autorisiert an | Bank-Attrappe als eigener Container mit Timeout | Der einzige synchrone Aufruf liefert Timeout und Fail Fast als Nachweis. |
| Wiederholungen | Fehlerverhalten in Woche 1 abzustimmen | Idempotenzschlüssel je Zahlversuch, Exactly-once und Duplikat-Erkennung im Detector | Leitkennzahl: keine Zahlung verloren, keine doppelt gezählt |
| Fachlogik | drei Regeln (u. a. Länderwechsel), Fallzuweisung | zwei Regeln, Fall eröffnen und entscheiden | Die Zeit geht in Cloud-native-Aspekte und Doku. |
| Orchestrierung | Docker Compose, Anwendungen aus der IDE; Kubernetes entfällt | Kafka, PostgreSQL und Bank-Attrappe in Compose; die eigenen Dienste in k3d ab der ersten Woche | Der Reader verlangt eine „passende, automatisierte Orchestrierung“; Selbstheilung, Rolling Update und automatische Skalierung sind nur so nachweisbar. |
| Messen | Prometheus und Grafana entfallen, k6 falls Zeit | Prometheus, Grafana und k6 fest, als Messinstrument | Ein Lasttest mit Graph ist das Beispiel des Professors (Vorlesungen 1 und 4). |
| Nachweise | Szenarien A bis E für die Präsentation | sieben Experimente mit Hypothese, ein Soll-Ist-Abgleich nach jedem Lauf, ein Reserve-Experiment | Die Doku-Anleitung verlangt ein Prüfkonzept mit Lasttests und Chaos Engineering. |
| CI | GitHub Actions optional | GitHub Actions bei jedem Pull Request, mit Smoketest | Fünf Personen mergen parallel. |
| Einzelanteile | eine Person je Anwendung | fünf Blöcke mit Code, Betrieb, Doku-Kapiteln und Experimenten; Autorenkopf und CODEOWNERS | Ohne erkennbare Anteile gibt es nur eine Gruppennote (Reader Kap. 2). |

Kursbelege stehen mit Werk und Kapitel oder Vorlesung; Seitenzahlen werden beim Ausformulieren von Hand nachgetragen. Die Transkripte sind automatisch erzeugt, Hörfehler sind möglich. „Folie T3“ meint die Folien zu Termin 3, „Doku-Anleitung“ die Projektdokumentationsanleitung aus Moodle.

## Prüfungsrahmen und Annahmen

Bewertet werden begründete Cloud-native-Entscheidungen an einem bewusst überschaubaren Use Case. Das System muss lauffähig sein, ein bis drei Aspekte werden tief umgesetzt, und die Dokumentation zählt mit 50 % am meisten. Abgabe ist am 10.01.2027.

| Vorgabe | Inhalt | Quelle |
| --- | --- | --- |
| Gewichtung | Programmierung 30 %, Dokumentation 50 %, Vortrag 20 %. Der Vortrag ist ein eigenes Thema und bereits gehalten. | Reader Kap. 2 |
| Schwerpunkt | Architekturentscheidungen, Skalierbarkeit, Resilienz, Observability, Automatisierung und Betrieb; der fachliche Rahmen ist „bewusst überschaubar“. | Reader Kap. 2 |
| Lauffähigkeit | Das System soll lauffähig sein; eine „passende, automatisierte Orchestrierung“ ist zu berücksichtigen, ein Cloud-Anbieter ist nicht nötig. | Reader Kap. 2 |
| Einzelanteile | Wer was gemacht hat, muss erkennbar sein, z. B. durch Kommentare im Code; sonst gibt es nur eine Gruppennote. | Reader Kap. 2 |
| Umfang der Doku | ca. 20 bis höchstens 50 Seiten für die Gruppe, Abbildungen statt langer Texte | Reader Kap. 2 |
| Gliederung der Doku | neun Pflichtkapitel, u. a. messbare KPIs, Prüfkonzept mit Lasttests und Chaos Engineering, Backlog und iterative Verfeinerung, CI/CD, Konfiguration und Secrets, Kosten | Projektdokumentationsanleitung |
| Ein bis drei Aspekte | Ein bis drei passende Aspekte implementieren, den Rest „nur ankratzen“; kein „full-fledged Cloud-System“ | Vorlesung 6 |
| Begründen statt alles bauen | „wo brauche ich eine Skalierbarkeit, wo brauche ich das nicht“; einmal zeigen reicht; die Doku ist wichtiger als die Applikation; es soll ein verteiltes System sein, kein Monolith | Vorlesung 4 |
| Gute Beispiele des Professors | ein Lasttest mit Graph, der stabiles Verhalten zeigt; ein System, das unter Last automatisch skaliert; eine Datenbank, die aus Events neu aufgebaut wird | Vorlesung 1, Vorlesung 4 |
| Bewertung mit KI | Der Professor sucht die behaupteten Aspekte nach eigener Aussage auch mit KI im Projekt. | Vorlesung 4 |
| Abgabe | 10.01.2027, mit den Vortragsfolien als PDF | Vorlesung 7 |

**Annahmen der Gruppe** (gelten, bis etwas anderes bekannt wird)

- Docker Compose plus k3d für die eigenen Dienste erfüllt die „passende, automatisierte Orchestrierung“.
- Anhänge zählen zu den 50 Seiten. Ob die Vortragsfolien mitzählen, ist offen; deshalb zielt die Doku auf etwa 38 Seiten.
- Eine schlanke Rule Engine reicht: Regeln und Schwellen stehen versioniert in einer Konfigurationsdatei außerhalb des Codes (D28).
- KI hilft beim Code und beim Formulieren; jede Person verantwortet und erklärt ihren Text und Code selbst.

## Leitprinzipien

Jede Cloud-native-Entscheidung folgt aus einer fachlichen Anforderung und endet in einem Nachweis. Bewertet wird die Qualität der Entscheidungen, nicht die Menge an Technik.

| Nr. | Prinzip | Was es praktisch heißt | Herleitung |
| --- | --- | --- | --- |
| P1 | Der Use Case begründet die Technik | Lastform, Wartetoleranz, Korrektheit und Nachvollziehbarkeit bestimmen, was gebaut wird. Nichts kommt hinein, nur weil es Cloud-native ist. | Reader Kap. 2 („sinnvoll bzw. notwendig“); Vorlesung 4 |
| P2 | Fachlich schlank, technisch tief | Zwei Regeln, ein schlanker Fallablauf. Die Zeit geht in Cloud-native-Aspekte und Doku. | Reader Kap. 2 („bewusst überschaubar“) |
| P3 | Jedes Element bekommt eine Entscheidung | gebaut, angekratzt oder bewusst nicht, jeweils mit Grund. Ein begründetes „brauchen wir hier nicht“ zählt genauso. | Vorlesung 4 („wo brauche ich das nicht“) |
| P4 | Wenige Aspekte tief, der Rest angekratzt | tief: Resilienz trotz Zustand, Skalierbarkeit, automatisierter Betrieb. Angekratzt: Observability als Messinstrument, CI, Sicherheits-Minimum. | Vorlesung 6 |
| P5 | Rückwärts planen vom Nachweis | Für jeden tiefen Aspekt und jede tragende Entscheidung steht eine Kette: Anforderung → Entscheidung → Experiment → Doku-Kapitel. Was in keiner Kette hängt, wird gestrichen oder nur beschrieben. | Vorlesung 4 (Prüfung mit KI); Doku-Anleitung Kap. 1–3 |
| P6 | Die Doku entsteht mit dem Code | Kurzprotokolle, Nachweisblätter und Doku-Sätze gehören zur Definition von „fertig“. Die Doku bekommt etwa die Hälfte der Zeit. | Reader Kap. 2 (50 %); Vorlesung 4 |
| P7 | Lauffähig und leicht auszuprobieren | Start mit einem Befehl, Swagger statt Oberfläche, Lasttest statt Shop. | Reader Kap. 2; Vorlesung 1 |
| P8 | Der Weg wird sichtbar | Entscheidungen, Planänderungen und verworfene Optionen bleiben mit Grund stehen; das Architekturbild gibt es in Versionen. | Reader Kap. 2 („Projektverlauf“); Vorlesung 1 („wie der Weg da ist“) |
| P9 | Realitätsnah, aber vereinfacht | Der Ablauf folgt echten Zahlungsdienstleistern; jede Vereinfachung wird benannt. | Vorlesung 1 |

## Use Case

Ein Zahlungsdienstleister autorisiert Kartenzahlungen synchron im Checkout und prüft sie danach asynchron auf Betrug, bevor der Shop den Betrag einzieht. Nur auf die Autorisierung wartet der Kunde; für die Prüfung bleiben Stunden bis wenige Tage bis zum Einzug.

**Ablauf einer Zahlung**

1. Ein Kunde bezahlt im Webshop. Der Shop sendet die Zahlung an die payment-api und vergibt für jeden Zahlversuch einen eigenen Idempotenzschlüssel.
2. Die payment-api berechnet aus Schlüssel und Händler-ID die Zahlungs-ID und fragt die Bank-Attrappe mit Timeout an.
3. Der fraud-detector prüft jede Zahlung mit Regeln und dem Gedächtnis je Karte. Ergebnis: freigeben, ablehnen oder manuell prüfen.
4. Bei „manuell prüfen“ entsteht ein Fall. Eine Analystin entscheidet ihn: Betrug bestätigt oder freigegeben.
5. Der Shop fragt den Status ab und zieht nur freigegebene Zahlungen ein.

**Wiederholungen:** Bekommt der Shop ein Timeout oder eine 503, schickt er denselben Zahlversuch mit demselben Schlüssel erneut. Daraus entsteht dieselbe Zahlungs-ID. Die Bank-Attrappe entscheidet fest anhand dieser ID, liefert also dasselbe Ergebnis und keine zweite Reservierung. Ein erneut geschriebenes „Zahlung autorisiert“ erkennt der Detector als Duplikat. Ein neuer Zahlversuch, etwa mit einer anderen Karte nach einer Ablehnung, bekommt einen neuen Schlüssel.

Jeder Schritt ist ein unveränderliches Ereignis. Der Status einer Zahlung entsteht nur aus dieser Ereignisfolge; sie ist zugleich der Prüfpfad, wenn eine automatische Ablehnung oder eine Rückbuchung später strittig wird.

**Belege aus der Praxis** (Wortlaut vor dem Zitieren an der Quelle prüfen)

| Element | So machen es echte Anbieter | Quelle |
| --- | --- | --- |
| Prüfung nach der Autorisierung | Adyen kennt Risikoregeln, die erst nach der Autorisierung greifen und eine frühere Entscheidung überstimmen können. | Adyen: Configure your risk profile |
| Drei Ergebnisse | Adyen unterscheidet zulassen, blockieren und „Review“ mit Übergabe an ein Fallmanagement. | Adyen: Configure your risk profile |
| Prüfung vor dem Einzug | Zahlungen werden autorisiert, aber nicht automatisch eingezogen, solange sie in manueller Prüfung sind. | Adyen: Case management |
| Einzug erst nach Freigabe | Stripe empfiehlt, Zahlungen in Prüfung nicht einzuziehen und erst nach Freigabe zu buchen; Ablehnen gibt die Autorisierung frei. | Stripe: Review uncaptured payments |
| Idempotente Wiederholung | Zahlungs-APIs akzeptieren einen Idempotenzschlüssel je Anfrage und speichern das Ergebnis dazu, damit eine Wiederholung keine zweite Zahlung erzeugt. | Stripe API-Doku (Idempotent requests), vor dem Zitieren nachschlagen |

Offen: ein Praxisbeleg für Häufigkeitsregeln je Karte (Velocity) nach der Autorisierung.

**Bewusste Vereinfachungen** (stehen in Doku-Kap. 1 als Abgrenzung)

1. Keine Risikoprüfung vor der Autorisierung; echte Anbieter haben beide Stufen, wir bauen die nachgelagerte.
2. Eine Bank-Attrappe statt der Kette aus Acquirer, Kartennetz und kartenausgebender Bank.
3. Idempotenz ohne gespeichertes Ergebnis: Echte APIs speichern die Antwort zum Schlüssel; bei uns liefert die deterministische Bank-Attrappe dasselbe Ergebnis, und die API bleibt zustandslos.
4. Die Kartennummer kommt direkt an der API an; die Tokenisierung am Eingang bildet den Kern der echten Lösung ab.
5. Der Shop fragt den Status ab; eine aktive Benachrichtigung per Webhook wird beschrieben, nicht gebaut.
6. „Ablehnen“ heißt fachlich: Autorisierung stornieren. Das wird beschrieben, nicht gebaut.
7. Nur Regeln, kein maschinelles Lernen; das folgt aus der Themenstellung „Rule Engine“.
8. Shop und Analystin sind Attrappen: Lastgenerator und Swagger-Oberfläche.

## Kennzahlen

Die Leitkennzahl lautet: Jede Zahlung bekommt genau ein automatisches Ergebnis und höchstens eine Fallentscheidung, und keine geht verloren, auch nach Abstürzen und Wiederholungen. Jede Kennzahl ist als gemessene Größe (SLI) und Ziel (SLO) formuliert, wie Folie T6 es vorschlägt, und wird eingeordnet: im fachlichen Zeitrahmen, im Lastrahmen, gegen eine Vergleichsbasis und, wo es eine gibt, an einer allgemeinen Referenzskala.

**Zwei Seiten des Systems.** Der Professor unterscheidet in Vorlesung 4 zwei Systemarten: Bei einem Banking-System zählt, dass keine Transaktion verloren geht und alle korrekt sind, mehr als Verfügbarkeit am Wochenende. Bei einem Shop-System, in dem Kunden rund um die Uhr bestellen, ist Verfügbarkeit die wichtigere Kennzahl. Unser System hat beide Seiten: Der Eingang (payment-api) ist die Shop-Seite und muss in Lastspitzen annehmen; die Prüfung (fraud-detector) ist die Bank-Seite und darf nachlaufen, muss aber vollständig und richtig entscheiden. Die Leseseite darf kurz hinterherhinken.

**Bezugsrahmen**

- **Fachlicher Zeitrahmen:** Der Kunde wartet im Checkout Sekunden; der Shop zieht nach Stunden bis wenigen Tagen ein (bei Adyen bis zu sieben Tage bei verzögertem Einzug). Schwellen werden als Anteil dieses Budgets begründet.
- **Lastrahmen:** 7 Mio. Zahlungen pro Tag, rund 81 pro Sekunde, Spitzenfaktor 10 als eigene Annahme, also rund 810 pro Sekunde. Laptop-Werte werden darauf hochgerechnet, etwa „Kapazität je Instanz → nötige Instanzen für die Spitze“.
- **Vergleichsrahmen:** Der Professor fragt, was man messen würde, um zu zeigen, dass das System als Cloud-native-System besser ist als „den Monolithen, den ich gestern hatte“, obwohl beide funktional gleich sein können (Vorlesung 4). Die Vergleichsbasis entsteht ohne zweites System: Der Rückstau in Sekunden aus N1 ist genau die Wartezeit, die ein Kunde hätte, wenn die Prüfung synchron im Aufruf läge; während eines Detector-Ausfalls hätte ein gekoppelter Entwurf 100 % Fehler am Eingang.
- **Referenzskalen:** Antwortzeit-Grenzen nach Miller, Nielsen und Shneiderman (0,1 s / 1 s / 10 s), Ziele über Perzentile nach Kleppmann (Kap. 1), Verfügbarkeitstabelle der „Neunen“ mit Error Budget, DORA-Stufen für Lieferung und Wiederherstellung (Reader 3.4 nennt Deployment-Frequenz, Change-Lead-Time und MTTR), Zeitvorgaben im Kartennetz laut einer Patentschrift von Visa (nur als Größenordnung).

**Kennzahlen mit Einordnung** (alle Zielwerte sind Hypothesen und werden nach Iteration 0 kalibriert)

| Kennzahl | Gemessene Größe (SLI) und Messung | Ziel (SLO) | Einordnung | Vergleichsbasis | Nachweis |
| --- | --- | --- | --- | --- | --- |
| **Korrektheit (Leitkennzahl)** | automatische Ergebnisse und Fallentscheidungen je Zahlung gegen das Soll des Datensatzes; Abgleichsskript | genau 1 bzw. höchstens 1 je Zahlung, 0 verloren; unlesbare Ereignisse liegen gezählt im Fehler-Topic | Bankbeispiel des Professors: keine Transaktion darf verloren gehen | Datensatz mit Wiederholungen, einmal ohne Duplikat-Erkennung gerechnet | N5, N2, N9 |
| Antwortzeit der API | 99. Perzentil von `POST /payments`; k6 auf Client-Seite, feste Ankunftsrate, Messrechner | unter 600 ms bei Normallast, unter 1 s bei zehnfacher Last | Miller (1968) und Nielsen (1993): 1 s hält den Ablauf flüssig, die API ist nur ein Teil des Checkout-Schritts; Shneiderman (1984): Nutzer bevorzugen Antworten unter 1 s; Kleppmann Kap. 1: Ziele über Perzentile | gekoppelter Entwurf: Antwortzeit plus Rückstau in Sekunden aus N1 | N1, N6 |
| Antwortzeit bei langsamer Bank | höchste Antwortzeit, solange die Bank-Attrappe langsamer als das Timeout ist; k6 | höchstens Timeout (3 s) plus 100 ms, danach 503 | laut einer Patentschrift von Visa erwartet das Kartennetz die Antwort der Bank typischerweise in 5 bis 10 s; Nielsen: 10 s ist die Grenze der Aufmerksamkeit, 3 s liegen deutlich darunter | ohne Timeout: Antwort hängt so lange wie die Bank | N8 |
| Verfügbarkeit des Eingangs | Anteil fachlich beantworteter Anfragen (201 oder 402) während Detector-Ausfall und Rolling Update; k6 | 100 % während eines Detector-Ausfalls; mindestens 99,9 % während eines Rolling Updates | Shopbeispiel des Professors; Verfügbarkeitstabelle im SRE Book: 99,9 % entsprechen rund 8 Stunden 45 Minuten Ausfall pro Jahr. Über ein Jahr ist das lokal nicht messbar, eingeordnet wird, welches Ziel ein Anbieter setzen würde | gekoppelter Entwurf: 0 % während eines Detector-Ausfalls | N2, N7 |
| Prüfdauer | 95. Perzentil von Ereigniszeit bis Ergebnis in `decisions`, Normallast; Metrik im Detector | unter 1 s | Bruchteil des Zeitfensters bis zum Einzug | Zeitfenster bis zum Einzug (Stunden bis Tage) | N1 |
| Abbau des Rückstaus | Zeit, bis der Rückstau nach der Spitze wieder auf Normalniveau ist; Prometheus | unter 5 min | Bruchteil des Zeitfensters bis zum Einzug | vorher berechnet: Rückstau ÷ (Kapazität − Normallast) | N1 |
| Kapazität je Detector-Instanz | Zahlungen pro Sekunde je Instanz bei 1, 2 und 3 Instanzen | Spitze von rund 810 pro Sekunde rechnerisch mit höchstens 6 Instanzen erreichbar | Lastrahmen; 6 Partitionen begrenzen die Instanzzahl | 1 gegen 2 gegen 3 Instanzen | N4 |
| Wiederanlauf des Detectors (MTTR) | Zeit vom Absturz bis „bereit“; verlorene und doppelte Ergebnisse | unter 60 s, 0 verloren, 0 doppelt | Folie T6 (MTTR); DORA: Elite-Teams stellen in unter einer Stunde wieder her; ein Ausfall verzögert nur Ergebnisse, nicht den Checkout | Abgleich Soll gegen Ist | N2 |
| Neuaufbau der Lesetabellen | Tabellen vor und nach Replay; Aufbauzeit | identisch; Aufbauzeit gemessen | Folien T3 (End-to-End-Replay-Tests) | Tabellenstand vor dem Löschen | N3 |
| Schutz der Kartendaten | Vorkommen der Kartennummer in Ereignissen, Logs und Tabellen; Textsuche im Smoketest | 0 | Folie T4 (Secure by Design) | – | Smoketest |
| Ressourcen je 1.000 Zahlungen | CPU und Arbeitsspeicher bei Normallast und Spitze; Prometheus | Messwert, Grundlage für Doku-Kap. 9 | Rechnung: feste Auslegung auf die Spitze gegen elastische Auslegung | feste Auslegung auf die Spitze | N1 |
| Liefergeschwindigkeit | Zeit vom Merge bis zum grünen, ausrollbaren Stand; Zahl der Merges pro Tag; CI-Verlauf | unter 1 Tag, mehrmals täglich | DORA-Stufen; Reader 3.4 | – | CI-Verlauf |

Die Bank-Attrappe antwortet im Normalfall nach 300 bis 400 ms, als eigene Annahme, damit die API deutlich unter der 1-Sekunden-Grenze bleibt; die Verzögerung wird in N1 und N8 als Parameter variiert. Das Timeout der payment-api liegt bei 3 s. Verfehlt ein Wert sein Ziel, ordnet die Doku ein, ob er fachlich trotzdem reicht (etwa 8 statt 5 Minuten Abbauzeit bei mehreren Stunden bis zum Einzug) und was geändert würde. Die Referenzskalen beschreiben Produktionssysteme; Laptop-Werte werden daran eingeordnet, nicht gleichgesetzt.

Absichtlich keine Kennzahl zur Güte der Betrugserkennung: Regeln und Testdaten stammen von uns selbst, eine Trefferquote wäre deshalb nicht aussagekräftig. Belegbar ist, dass das System unter Last und nach Ausfällen richtig rechnet.

## Cloud-native-Fokus und Aspekt-Ketten

Tief umgesetzt werden drei Aspekte: Resilienz trotz Zustand, Skalierbarkeit und automatisierter Betrieb. Die ersten beiden sind schon mit Docker Compose nachweisbar, der dritte kommt mit k3d. Alles Übrige ist angekratzt oder mit Grund bewusst weggelassen.

**Warum Cloud?** Die Antwort folgt aus der Lastform (Frage des Professors: „Warum mache ich das nicht auf meinem Raspberry Pi“, Vorlesung 1). Der synchrone Eingang trifft seltene, hohe Spitzen; eine feste Auslegung auf die Spitze wäre teuer, also soll er elastisch wachsen. Die Prüfung läuft rund um die Uhr ohne Bereitschaftsdienst, also müssen ausgefallene Teile sich selbst ersetzen. Regeln ändern sich häufig, also muss das Ausrollen ohne Ausfall gehen. Der asynchrone Teil braucht dagegen nur einen Puffer.

**Aspekt-Ketten** (jede Zeile ist ein Pfad, den der Professor und seine KI im Projekt finden sollen)

| Aspekt | Fachliche Anforderung | Entscheidung | Nachweis | Doku-Kapitel |
| --- | --- | --- | --- | --- |
| Resilienz trotz Zustand | Die Prüfung muss Ausfälle ohne Verlust und ohne Doppelzählung überstehen. | Gedächtnis lokal, gesichert im Changelog-Topic; Exactly-once und Duplikat-Erkennung im Detector | N2, N5 | 4, 8 |
| Resilienz am Eingang | Der Checkout darf nicht hängen; Wiederholungen dürfen nichts verdoppeln. | Timeout und Fail Fast am Bank-Aufruf; Idempotenzschlüssel je Zahlversuch; Backpressure: Kafka puffert, die API lehnt mit 503 und Retry-After ab | N8, N9 | 4, 8 |
| Resilienz der Leseseite | Lesetabellen müssen ersetzbar sein; strittige Entscheidungen müssen nachvollziehbar bleiben. | Event Sourcing mit Kafka als Quelle der Wahrheit; Leseseite als wegwerfbare Projektion | N3 | 4, 8 |
| Skalierbarkeit und Entkopplung | Der Kunde wartet nur auf die Autorisierung; die Prüfung darf nachlaufen. | REST außen, Kafka innen; Schlüssel Karten-Token, 6 Partitionen; Detector skaliert von Hand bis zur Partitionszahl | N1, N4 | 2, 3, 8 |
| Automatisierter Betrieb | Betrieb rund um die Uhr ohne Bereitschaftsdienst; Regeln ändern sich oft. | k3d mit Prüfungen, Selbstheilung, Rolling Update, automatischer Skalierung der API | N2, N6, N7 | 7, 8 |

**Entscheidung je weiterem Element**

| Element | Entscheidung | Grund |
| --- | --- | --- |
| Automatische Skalierung am Detector | bewusst nicht | Folie T5 empfiehlt, nach Warteschlangentiefe zu skalieren. Hier ist das nicht nötig: Kafka puffert, der Einzug folgt erst nach Stunden, mehr als 6 Instanzen sind wegen der Partitionen ohnehin nicht möglich, und jede neue Instanz kostet eine Umverteilungspause. |
| Circuit Breaker | beschrieben | keine Kette synchroner Aufrufe zwischen Diensten; am einzigen Außenaufruf reichen Timeout und Fail Fast |
| Backpressure | gebaut, ohne eigenen Code: Kafka puffert, die API lehnt an der Grenze mit 503 und Retry-After ab (D29) | Folie T6 nennt die Strategien Control, Buffer und Drop; der Shop liegt außerhalb unserer Kontrolle und braucht ein Signal |
| Rule Engine | schlank: versionierte Regeldatei, ausgewertet im Detector (D28) | zwei Regeln brauchen keine eigene Regelsprache; eine fertige Rule Engine wie Drools ist bewusst verworfen |
| Beobachtbarkeit | angekratzt, als Messinstrument | Rückstau, Latenz und Projektionsabstand müssen für die Nachweise sichtbar sein; Prometheus läuft nur in Compose |
| CI | angekratzt, gebaut | fünf Personen mergen parallel; ein automatischer Ende-zu-Ende-Lauf ist die billigste Absicherung |
| Sicherheit | angekratzt: Token statt Kartennummer, Geheimnisse von außen, Container ohne Root, Secret- und Abhängigkeits-Scan in der CI | Zahlungsdaten; „Security bis zum Anschlag“ ist nicht verlangt (Vorlesung 6) |
| Service Mesh, mehrere Broker, mehrere Regionen, grafisches Tracing | bewusst nicht | kein Bedarf bei vier internen Diensten; die Correlation-ID in HTTP- und Kafka-Kopfzeilen reicht zur Verfolgung |

**Bezug zu den Fokuswörtern der Themenstellung:** Stateful Stream Processing ist der Weg zu „ersetzbar trotz Zustand“; Reader 3.5 nennt „Event-Stores“ ausdrücklich als spezialisierte Speicher für Zustand. Event Sourcing macht die Leseseite wegwerfbar und automatische Entscheidungen nachvollziehbar (Folien T3: Projektion, Replay-Tests, Versionierung). Rule Engine heißt: Regeln und Schwellen stehen versioniert in einer Konfigurationsdatei außerhalb des Codes (D28). Kafka ist zugleich Puffer, Quelle der Wahrheit und Verteilmechanismus über Partitionen.

## Architektur

Vier eigene Dienste sind über drei Fach-Topics in Kafka verbunden; ein weiteres Topic sichert das Gedächtnis des Detectors, und ein Fehler-Topic nimmt unlesbare Zahlungsereignisse auf. Jedes Topic hat genau einen schreibenden Dienst, PostgreSQL enthält nur abgeleitete Lesetabellen, und die Bank-Attrappe ist ein externer Dienst mit echtem Netzaufruf.

*Diagram: Nur die Autorisierung ist synchron, alles Weitere läuft über Kafka (Architektur · vier Dienste in k3d hinter dem Ingress, Kafka, PostgreSQL und Bank-Attrappe extern)*

Der Kunde wartet nur auf die payment-api und deren Aufruf an die Bank-Attrappe; alles Weitere liest und schreibt über Kafka. Hervorgehoben ist der Detector, der als einziger Dienst Zustand je Karte hält.

**Dienste**

| Dienst | Form | Aufgabe | Zustand | Skalierung | Sprache |
| --- | --- | --- | --- | --- | --- |
| payment-api | zustandslos, synchron | Format prüfen; Zahlungs-ID aus Idempotenzschlüssel und Händler-ID berechnen; Bank-Attrappe mit Timeout anfragen; Karte durch Token ersetzen; Ereignis schreiben und erst nach Kafkas Bestätigung antworten | keiner | beliebig viele Instanzen; in k3d automatisch | A: Python, FastAPI; B: Java, Spring Boot |
| fraud-detector | zustandsbehafteter Stream-Prozessor | Duplikate erkennen; zwei Regeln: Häufigkeit je Karte im Zeitfenster (mit Gedächtnis), hoher Betrag (ohne); Ergebnis mit ausgelösten Regeln und Regelversion | Gedächtnis und Duplikat-Speicher je Partition, gesichert im Changelog-Topic | von Hand bis zur Partitionszahl; bewusst nicht automatisch | Java, Kafka Streams in Spring Boot (beide Varianten) |
| case-service | Event Sourcing, ein Schreiber | aus „manuell prüfen“ einen Fall eröffnen; Fallentscheidungen gegen den Fallzustand prüfen und als Ereignis schreiben | im Speicher, beim Start aus `case-events` aufgebaut | bewusst eine Instanz | A: Python; B: Java, Spring Boot |
| query-service | wegwerfbare Projektion (CQRS) | Zahlungsstatus, Fälle und Fallverlauf aus allen drei Fach-Topics bauen; Abfragen beantworten; Replay-Modus | PostgreSQL, jederzeit neu aufbaubar | Abfragen beliebig, Projektion über Partitionen | A: Python, FastAPI; B: Java, Spring Boot |

Außerhalb des Systems: Bank-Attrappe als eigener kleiner Container (entscheidet fest anhand der Zahlungs-ID, Verzögerung und Fehlerquote einstellbar, im Normalfall 300 bis 400 ms), Lastgenerator mit Datensatz und Soll-Ergebnis (k6 und Python), Abgleichsskript. Die Sprachvariante wählt die Gruppe im ersten Treffen.

**Sprachvarianten** (Wahl im ersten Treffen)

Der Detector ist in beiden Varianten Java mit Kafka Streams, eingebettet in Spring Boot; Spring Boot liefert die Endpunkte für „lebt“, „bereit“ und Metriken. Die Wahl betrifft die payment-api, den case-service, den query-service und die Bank-Attrappe. Variante B übernimmt den Spring-Boot-Ansatz aus v2.

|  | Variante A: Java-Kern, sonst Python | Variante B: alles Java mit Spring Boot |
| --- | --- | --- |
| Voraussetzung | Mindestens eine Person außer dem Java-Entwickler kann den Detector prüfen und erklären. | Jede Person kann Java-Pull-Requests des Nachbarblocks prüfen (Gegenlesen im Ring). |
| Übrige Dienste | Python, FastAPI, confluent-kafka | Java, Spring Boot, Spring for Apache Kafka; ein Maven-Projekt mit einem Modul je Dienst und einem Modul shared für die Ereignisklassen |
| Vorteile | niedrige Einstiegshürde für Python-Erfahrene; die kleinen Dienste sind schnell gebaut | eine Werkzeugkette; Gesundheitsendpunkte, Prometheus-Metriken und Swagger fast ohne Aufwand; gemeinsame Ereignisklassen halten die Verträge einheitlich |
| Preis | Die Prüfung des Detectors hängt an wenigen Personen; zwei Werkzeugketten in der CI; Verträge nur über JSON Schema abgesichert | schwererer Einstieg für Python-Erfahrene; mehr Arbeitsspeicher je Dienst, fünf JVMs neben Kafka auf einem Laptop |
| Swagger | /docs | /swagger-ui.html |
| Wartezeit auf Kafkas Bestätigung | message.timeout.ms | `delivery.timeout.ms` mit passendem `request.timeout.ms` und `max.block.ms` |

In beiden Varianten bleiben JSON Schema und OpenAPI im Ordner contracts/ die verbindliche Quelle. In Variante B prüft der Smoketest die Ereignisklassen gegen die Schemas. Schnittstellen, Topics, Experimente und Blöcke sind in beiden Varianten gleich.

**Kafka-Topics**

| Topic | Inhalt | Schlüssel | Partitionen | Aufbewahrung |
| --- | --- | --- | --- | --- |
| payments | „Zahlung autorisiert“; Wiederholungen können doppelt vorkommen | Karten-Token | 6 | unbegrenzt |
| decisions | genau ein Ergebnis je Zahlung, mit ausgelösten Regeln und Regelversion | Karten-Token | 6 | unbegrenzt |
| case-events | „Fall eröffnet“, „Fall entschieden“ | Fall-ID | 3 | unbegrenzt |
| Changelog des Detectors | Sicherung von Gedächtnis und Duplikat-Speicher; legt Kafka Streams selbst an | Karten-Token | 6 | kompaktiert, nur neuester Stand |
| payments-dlq | Zahlungsereignisse, die der Detector nicht lesen kann, mit Fehlergrund; einziger Schreiber ist der Detector | unverändert übernommen | 1 | unbegrenzt |

Ein Broker im KRaft-Modus; die Transaktions-Einstellungen stehen auf 1, damit Exactly-once auf einem Broker läuft. Topics legt ein Skript an, automatisches Anlegen ist aus. Sechs Partitionen sind durch 1, 2, 3 und 6 teilbar und passen zur Skalierungsmessung; eine spätere Änderung würde die Zuordnung Karte → Partition brechen.

**Lebenslauf einer Zahlung als Ereignisfolge**

`Zahlung autorisiert` → `Zahlung entschieden` → bei „manuell prüfen“: `Fall eröffnet` → `Fall entschieden`. Der query-service leitet den Status nur aus dieser Folge ab: in Prüfung → freigegeben, abgelehnt oder manuell prüfen → nach der Fallentscheidung freigegeben oder abgelehnt. Kafka ist damit Ereignisspeicher und Quelle der Wahrheit (Folien T3; Reader 3.5 „Event-Stores“).

**Wichtige Eigenschaften**

- **payment-api:** schreibt nur nach Kafka, nie in eine Datenbank. Idempotentes Senden mit `acks=all`; ist Kafka nicht erreichbar, folgt 503 mit Retry-After, und der Shop wiederholt mit demselben Schlüssel. Alle Kafka-Wartezeiten sind ausdrücklich auf etwa 2 s gesetzt, denn die Standardwerte der Clients warten Minuten, und die API würde hängen statt 503 zu melden. Antwortet die Bank nicht im Timeout, folgt ebenfalls 503 statt eines hängenden Checkouts. Die Kartennummer erscheint nie in Kafka, Logs oder Datenbank.
- **Randfall payment-api:** Autorisiert die Bank und Kafka ist danach nicht erreichbar, antwortet die API 503. Wiederholt der Shop, entsteht dank deterministischer Bank-Attrappe nichts doppelt; bleibt die Wiederholung aus, verfällt die Reservierung bei der Bank. Das wird beschrieben, nicht gebaut.
- **fraud-detector:** `exactly_once_v2`; ein Duplikat-Speicher hält jede Zahlungs-ID etwa 24 Stunden, also deutlich länger als das Regelfenster, und für ein Duplikat entsteht kein zweites Ergebnis. Gebaut mit der Processor API: Ein Prozessor liest Fenster-Speicher und Duplikat-Speicher und gibt je Zahlung genau ein Ergebnis aus (D31). Zeitfenster nach Ereigniszeit (gesetzt von der API) mit Kulanzzeit für verspätete Ereignisse; „bereit“ erst nach geladenem Gedächtnis; sauberes Abmelden beim Stopp-Signal; Regeln und Schwellen aus einer Konfigurationsdatei mit Version.
- **fraud-detector, Fehlerfälle:** Er liest Werte als Text und wertet sie selbst aus; unlesbare Nachrichten gehen samt Fehlergrund nach `payments-dlq`, in derselben Exactly-once-Transaktion (D30). Bricht ein Verarbeitungs-Thread ab, ersetzt Kafka Streams ihn (Fehlerbehandlung REPLACE\_THREAD). Die Lebend-Prüfung schlägt nur fehl, wenn Kafka Streams im Fehlerzustand ist; dann startet Kubernetes den Pod neu.
- **case-service:** Die Fall-ID wird aus der Zahlungs-ID berechnet, eine doppelt zugestellte Entscheidung erzeugt deshalb keinen zweiten Fall. Beim Start liest er `case-events` über alle drei Partitionen bis zum aktuellen Ende; erst danach meldet er „bereit“ und beginnt, `decisions` zu lesen. Sonst antwortet er für bestehende Fälle mit 404 oder lässt eine zweite Entscheidung zu. Eine Entscheidung für einen bereits entschiedenen Fall ergibt 409. Beim Ausrollen stoppt die alte Instanz, bevor die neue startet.
- **query-service:** Der Status läuft nur vorwärts, umgesetzt als eine einzige SQL-Anweisung „einfügen oder aktualisieren“ mit Rangvergleich der Status statt Lesen, Prüfen und Schreiben, damit sich mehrere Instanzen nicht stören. Die drei Topics haben untereinander keine Reihenfolge, beim Replay kommt ein Ergebnis oft vor seiner Zahlung an. Deshalb legt jedes Ereignis die Zeile an, falls sie fehlt, und füllt nur seine eigenen Felder. Der Verlauf hat eine Eindeutigkeitsregel je Zahlung und Ereignisart, weil `payments` Wiederholungen doppelt enthält. Alle Zeitstempel stammen aus den Ereignissen, nie aus der Uhrzeit beim Schreiben, damit ein Replay identische Tabellen ergibt. Der Projektionsabstand ist eine Metrik.

**Schnittstellen nach außen**

| Methode und Pfad | Dienst | Zweck | Antworten |
| --- | --- | --- | --- |
| `POST /api/v1/payments` mit Kopfzeile `Idempotency-Key` | payment-api | Zahlung im Checkout autorisieren | 201 mit Status und Statusadresse; 400/422 ungültig; 402 von der Bank abgelehnt, kein Ereignis; 503 mit Retry-After, Bank oder Kafka nicht rechtzeitig erreichbar |
| GET /api/v1/payments/{id} | query-service | Status für den Shop | 200; 404 noch nicht sichtbar oder unbekannt |
| GET /api/v1/cases?status=open | query-service | Fallliste | 200 |
| GET /api/v1/cases/{id} | query-service | Fall mit Verlauf | 200; 404 |
| POST /api/v1/case-resolutions | case-service | Fallentscheidung anlegen (Fall-ID, Ergebnis, Analystin, Kommentar im Inhalt) | 201; 404 Fall unbekannt; 409 bereits entschieden |

Die Fallentscheidung ist eine eigene Ressource: Befehle gehen an die Schreibdienste, Abfragen an den query-service, und jede Pfadgruppe gehört genau einem Dienst. Alle Dienste haben getrennte Endpunkte für „lebt“ und „bereit“ sowie einen Metrik-Endpunkt, der Detector über Spring Boot. Genaue Felder, Ereignisformate und Statuswerte stehen im Vertragspaket (JSON Schema und OpenAPI), das vor dem ersten Code festgelegt wird.

## Plattform: Compose, k3d und Weiterleitung

Die vier eigenen Dienste laufen in k3d; Kafka, PostgreSQL und die Bank-Attrappe laufen als externe Dienste daneben in Docker Compose. Compose bleibt zusätzlich der schnelle Entwicklungsweg und der leichte Startweg für den Professor, dessen Rechnerausstattung unbekannt ist.

**Warum diese Aufteilung**

- Kubernetes bringt genau das, was die Nachweise für den automatisierten Betrieb brauchen: Prüfungen auf „lebt“ und „bereit“, Selbstheilung, Rolling Update, automatische Skalierung, ConfigMaps und Secrets. Doku-Kap. 7 fragt ausdrücklich nach Secrets und ConfigMaps; Reader 3.2 nennt Kubernetes den Standard für produktive Systeme, Compose stößt „bei Skalierung und Multi-Host-Betrieb an Grenzen“.
- Fast das ganze Risiko eines Clusters liegt bei Kafka: Erreichbarkeit unter der richtigen Adresse, Speicher über Neustarts, Arbeitsspeicher, dazu ein eigener Operator (Strimzi). Reader 3.5: Bei zustandsbehafteten Komponenten „steigen Komplexität und Kosten“.
- Beide Wege gibt es: Kubernetes bietet mit StatefulSets eigene Mechanismen für zustandsbehaftete Dienste (Kratzke Kap. 9), und große Plattformen bieten Kafka und Datenbanken als verwaltete Dienste an (etwa Amazon MSK und Amazon RDS). Für ein kleines Team ohne eigenen Plattformbetrieb ist der verwaltete Dienst die naheliegende Wahl. Die Dienste kennen Kafka, PostgreSQL und Bank nur über Konfiguration (Twelve-Factor-Prinzip „Backing Services“); lokal simulieren Container die externen Dienste.

**Was wo läuft**

| Teil | Docker Compose | k3d |
| --- | --- | --- |
| payment-api, fraud-detector, case-service, query-service | Entwicklung und leichter Startweg | Zielplattform: Deployments, Prüfungen, Ressourcengrenzen, ConfigMaps, Secrets, Rolling Update, automatische Skalierung der API |
| Kafka (ein Broker), PostgreSQL, Bank-Attrappe | immer hier, als simulierte externe Dienste | nicht im Cluster; erreichbar über das gemeinsame Docker-Netz |
| Weiterleitung der Anfragen | getrennte Ports je Dienst | Traefik-Ingress (in k3d enthalten) |
| Prometheus, Grafana, kafka-exporter | Messung in Compose | kein Prometheus im Cluster: Antwortzeiten aus k6, Rückstau und Durchsatz aus dem kafka-exporter in Compose (Kafka liegt außerhalb), Instanzzahl und CPU über kubectl, Wiederanlauf und Abgleich per Skript. Eine Abfrage über Ingress oder NodePort träfe jedes Mal einen zufälligen Pod. |
| Lastgenerator, Abgleichsskript | auf dem Messrechner | auf dem Messrechner |

**Weiterleitung:** Der Ingress verteilt nach Pfad: `/api/v1/payments` exakt an die payment-api, `/api/v1/payments/` und `/api/v1/cases` als Präfix an den query-service, `/api/v1/case-resolutions` exakt an den case-service. Weil die Fallentscheidung eine eigene Ressource ist, reichen gewöhnliche Pfadregeln; Reader 3.2 nennt die Ingress-Steuerung als Teil der Orchestrierung. Swagger liegt außerhalb dieser Pfade; im k3d-Weg öffnet make swagger ENV=k8s es per Port-Weiterleitung je Dienst.

**Die heikle Einstellung:** Kafka muss für zwei Seiten erreichbar sein, für die Pods im Cluster und für Lasttest und Skripte auf dem Rechner. Das braucht zwei Listener-Einträge mit je eigener Adresse. Können Pods die Namen der Compose-Container nicht auflösen, ist `host.k3d.internal` der Plan B. Ein Verbindungstest (k3d-Cluster per Skript anlegen, ein Test-Pod schreibt nach Kafka und ruft die Bank-Attrappe auf) läuft deshalb schon in Iteration 0.

**Automatische Skalierung der API:** zuerst nach CPU, weil k3d den nötigen Metrik-Dienst schon mitbringt. Wartet die API vor allem auf Bank und Kafka, steigt die CPU womöglich kaum; dann wird nach Anfragen pro Sekunde skaliert (KEDA; die Zahl liest Prometheus in Compose am Traefik-Ingress ab, der als einzelne Quelle alle Anfragen sieht; vor Einsatz zu prüfen) oder die Erkenntnis selbst wird dokumentiert.

**Entscheidungspunkt am 27.12.:** Melden in k3d alle Dienste „bereit“ und läuft ein Lasttest durch, finden N2, N4, N6 und N7 in k3d statt. Sonst laufen N2 und N4 in Compose, und N6 und N7 entfallen: Compose skaliert nicht automatisch, ersetzt keinen hängenden Container (die Neustart-Regel greift nur, wenn er sich beendet) und kennt kein Rolling Update. Die Manifeste liegen dann geprüft im Anhang, und Doku-Kap. 6 beschreibt Kriterien, Problem und Abwägung als Projektentscheidung. Jeder Block behält in diesem Fall mindestens ein Experiment; dafür wird N9 Pflicht.

## Entscheidungen

Jede Entscheidung folgt aus einer Anforderung des Use Case oder aus einer Vorgabe; daneben stehen die verworfene Alternative und ihr Preis. Die Tabelle ist die Vorlage für die Kurzprotokolle im Repository und für Doku-Kap. 4 und 5.

| Nr. | Entscheidung | Grund | Verworfen, weil | Beleg |
| --- | --- | --- | --- | --- |
| D1 | Synchrone Autorisierung, asynchrone Betrugsprüfung bis zum Einzug | trennt sauber, wo der Kunde wartet; bringt den einzigen synchronen Aufruf nach außen und damit Timeout und Fail Fast | Prüfung vor der Autorisierung: blockiert den Checkout. Bereits autorisierte Zahlungen (v1, v2): kein synchroner Außenaufruf, weniger Material für Resilienz | Vorlesung 4 („wo brauche ich Synchronität“); Adyen, Stripe |
| D2 | Fachlogik minimal: zwei Regeln, zwei Fall-Ereignisse | Zeit geht in Cloud-native-Aspekte und Doku | weitere Regeln, Fallzuweisung: kein neuer Cloud-native-Aspekt | Reader Kap. 2 |
| D3 | Vier eigene Dienste, je einer pro Form | unterschiedliche Profile für Zustand, Skalierung und Ausfall | drei Anwendungen (v2): Schreib- und Leseseite in einem Dienst, zwei Dienste schreiben dieselbe Tabelle | Reader 3.2, 3.5; Folie T2 (stateful gegen stateless) |
| D4 | Java mit Kafka Streams in Spring Boot im Detector; die übrigen Dienste nach Variante A (Python) oder B (Spring Boot), Wahl im ersten Treffen | ausgereifte Bibliothek für Zustand, Exactly-once und Standby-Kopien; Container kapseln die Sprache; Variante B übernimmt den Ansatz aus v2 | Alles Python mit Quix Streams (v1): jüngere Bibliothek im Kern. Alles Java ist nicht verworfen, sondern Variante B | Kafka-Streams-Doku |
| D5 | payment-api ohne Zustand, schreibt nur nach Kafka, antwortet nach Bestätigung | kein doppeltes Schreiben, kein Datenverlust, beliebig skalierbar | API schreibt Datenbank und Kafka (v2): Stürzt sie dazwischen ab, hängt die Zahlung | Reader 3.5 („Stateless-Dienste lassen sich horizontal skalieren“) |
| D6 | Idempotenzschlüssel je Zahlversuch, Zahlungs-ID daraus berechnet, deterministische Bank-Attrappe | Wiederholungen nach Timeout oder 503 erzeugen weder eine zweite Reservierung noch eine Doppelzählung; die API bleibt zustandslos | Schlüssel je Bestellung: ein neuer Zahlversuch bekäme die alte Antwort. Ergebnis zum Schlüssel speichern (wie Stripe): API bräuchte einen gemeinsamen Speicher | Reader 3.5, 3.6 (idempotente Operationen, Retries) |
| D7 | Schlüssel Karten-Token, feste 6 Partitionen | Reihenfolge je Karte, Parallelität, Gedächtnis stimmt | zufällige Verteilung: Gedächtnis falsch. Spätere Änderung: bricht die Zuordnung | Reader 3.5 („Partitionierung zentral“); Folie T5 |
| D8 | Gedächtnis lokal, gesichert im Changelog-Topic | kein Netzaufruf je Zahlung; Gedächtnis und Leseposition bleiben konsistent | Redis: Netzaufruf, Gedächtnis und Position laufen auseinander. StatefulSet mit Platte: schnellerer Neustart, deutlich mehr Aufwand | Reader 3.5 („Event-Stores“); Kratzke Kap. 9 (StatefulSet) |
| D9 | Exactly-once im Detector plus Duplikat-Speicher für etwa 24 Stunden | Exactly-once schützt vor doppelter Verarbeitung, der Duplikat-Speicher vor doppelten Eingängen; beides zusammen verhindert falsche Ablehnungen | mindestens einmal: verfälscht das Gedächtnis nach einem Absturz. Nur Exactly-once: Wiederholungen des Shops zählen doppelt. Preis: Commit-Takt 100 ms statt 30 s | Kafka-Streams-Konfiguration; Folien T3 |
| D10 | Zeitfenster nach Ereigniszeit, mit Kulanzzeit für verspätete Ereignisse | Rückstau und Replay verfälschen die Zählung nicht | Verarbeitungszeit: Ergebnis hängt vom Zeitpunkt der Verarbeitung ab | Folien T3 (offene Frage verspätete Daten) |
| D11 | Event Sourcing für den Lebenslauf der Zahlung und die Fälle; Kafka ist Quelle der Wahrheit | automatische Ablehnungen müssen bei Streit und Rückbuchung nachvollziehbar sein | Tabelle mit Überschreiben: kein Prüfpfad. Ereignistabelle in PostgreSQL mit Outbox: robust, aber zweiter Speicherort | Folien T3; Reader 3.3 |
| D12 | case-service mit genau einem Schreiber, Zustand beim Start aus dem Log | wenige Analystinnen, keine Gleichzeitigkeitskonflikte | eigenes Befehls-Topic (v1): mehr Teile. Mehrere Instanzen: zwei Entscheidungen könnten beide durchkommen | Vorlesung 4 („wo brauche ich das nicht“) |
| D13 | Leseseite als wegwerfbare Projektion; „Status nur vorwärts“ als eine Anweisung „einfügen oder aktualisieren“ mit Rangvergleich | per Replay neu aufbaubar; mehrere Instanzen stören sich nicht; Ereignisse dürfen in beliebiger Reihenfolge ankommen | Status bei jeder Anfrage aus dem Log berechnen: langsam, schwächerer Nachweis. Lesen, Prüfen, Schreiben: Wettlauf zwischen Instanzen | Folien T3 (Replay-Tests, CQRS); Vorlesung 4 |
| D14 | Fall-ID aus der Zahlungs-ID berechnet | doppelte Zustellung erzeugt keinen zweiten Fall | Zufalls-ID mit Duplikatprüfung: mehr Code | Reader 3.5 |
| D15 | k3d für die eigenen Dienste; Kafka, PostgreSQL und Bank-Attrappe als externe Dienste | automatisierter Betrieb nachweisbar, Risiko klein | nur Compose: „passende Orchestrierung“ fraglich, Selbstheilung, N6 und N7 unmöglich. Alles im Cluster mit Strimzi: Hauptrisiko ohne zusätzlichen Nachweis | Reader 3.2, 3.5; Vorlesung 3 |
| D16 | Kubernetes schon im Walking Skeleton | Infrastrukturprobleme zeigen sich früh, einzeln und billig | Kubernetes als Ausbaustufe am Ende: fällt in die vollste Phase | Walking Skeleton nach Cockburn sowie Freeman und Pryce |
| D17 | Keine automatische Skalierung am Detector | Kafka puffert bis zum Einzug; höchstens 6 Instanzen wegen der Partitionen; jede neue Instanz kostet eine Umverteilungspause | Skalieren nach Warteschlangentiefe, wie Folie T5 es empfiehlt (z. B. KEDA): Elastizität ohne fachlichen Bedarf | Folie T5; Vorlesung 4 |
| D18 | Automatische Skalierung an der API | Spitzen treffen den synchronen Checkout | feste Instanzzahl auf die Spitze ausgelegt: teuer | Reader 3.5 („Auto-Scaling-Regeln reagieren auf Metriken“) |
| D19 | Ein Kafka-Broker | Laptop-Ressourcen; Broker-Ausfall ist nicht Teil der Nachweise | drei Broker: realistischer, mehr Speicher und Aufwand | Übung 13 |
| D20 | JSON mit Version, Änderungen nur additiv | lesbar, keine Zusatzkomponente, alte Ereignisse bleiben lesbar | Avro oder Protobuf mit Schema-Verzeichnis: strenger, für große Systeme | Folien T3 (Versionierung) |
| D21 | Sicherheits-Minimum: Token am Eingang, Geheimnisse von außen, Container ohne Root, Secret- und Abhängigkeits-Scan in der CI als Bericht | Zahlungsdaten; kein Fokusaspekt | Login, Tresor, Gateway (Keycloak, Vault, Kong) | Folie T2 („Secrets immer von außen“); Reader 3.4 (Secret-Scanning, Analyse der Abhängigkeiten); Vorlesung 6 |
| D22 | Timeout und Fail Fast am Bank-Aufruf, Circuit Breaker nur beschrieben | einziger synchroner Aufruf nach außen; nachgewiesen in N8 | Circuit Breaker sofort: Aufwand ohne zusätzlichen Nachweis | Reader 3.6; Folie T6 |
| D23 | Bank-Attrappe als eigener Container mit einstellbarer Verzögerung und Fehlerquote | Timeout und Fail Fast sind nur an einem echten Netzaufruf nachweisbar | Attrappe im Code der payment-api: kein Netzaufruf, kein Nachweis für D22 | Reader Kap. 2 (Attrappen erlaubt), 3.6 |
| D24 | Fallentscheidung als eigene Ressource `POST /api/v1/case-resolutions`; Weiterleitung per Ingress nach Pfad | jede Pfadgruppe gehört genau einem Dienst; Befehle und Abfragen sind schon in der Schnittstelle getrennt (CQRS) | `POST /cases/{id}/resolution`: teilt sich das Präfix mit Abfragen und bräuchte eine Traefik-eigene Route nach Methode und Pfadmuster | Reader 3.2 (Ingress-Steuerung), 3.3 (REST, CQRS) |
| D25 | Swagger statt Oberfläche, Lastgenerator statt Shop | einfaches oder kein Frontend reicht | eigene Web-Oberfläche: Aufwand ohne Cloud-native-Wert | Vorlesung 1 |
| D26 | GitHub Actions statt Jenkins | Code liegt auf GitHub, nichts selbst zu betreiben | Jenkins (Übungen 15 und 16): eigener Betrieb | Übungen 15, 16; Szenario in Übung 17 |
| D27 | Dashboard, Regeln, Topics und Manifeste als Dateien im Repository | reproduzierbar, im Pull Request prüfbar | Konfiguration von Hand in Oberflächen | Reader 3.1 („Automatisierung in allen Phasen“) |
| D28 | Schlanke Rule Engine: Regeln und Schwellen in einer versionierten Datei, ausgewertet im Detector | zwei Regeln; die Regelversion steht in jedem Ergebnis; eine neue Version kommt per Rolling Update (N7) | Drools: eigene Regelsprache und große Bibliothek im zustandsbehafteten Kern, lohnt erst bei vielen Regeln. Open Policy Agent: für Freigabe-Regeln gebaut, ohne Gedächtnis je Karte | Themenstellung; Drools- und OPA-Dokumentation (vor dem Zitieren nachschlagen) |
| D29 | Backpressure: Kafka puffert zwischen API und Detector; an der Systemgrenze lehnt die API mit 503 und Retry-After ab | Der Detector holt nur, was er verarbeiten kann; der Shop liegt außerhalb unserer Kontrolle und braucht ein Signal, wann er wiederholen soll | Drosselung je Shop mit 429: sinnvoll bei vielen Shops, hier ohne fachlichen Bedarf. Nur puffern ohne Ablehnung: Die API hängt, wenn Kafka fehlt | Folie T6 (Control, Buffer, Drop); Reader 3.6; Phelps; Vortrag in Vorlesung 7 |
| D30 | Fehler-Topic payments-dlq für unlesbare Zahlungsereignisse | „Keine geht verloren“ gilt auch für fehlerhafte Ereignisse; der Abgleich zählt das Fehler-Topic mit; geschrieben wird in derselben Exactly-once-Transaktion | Überspringen und zählen: Das Ereignis ist weg. Anhalten bei Fehlern: Eine kaputte Nachricht stoppt die ganze Partition | Folie T3 (Dead Letter Queue) |
| D31 | Detector mit der Processor API: ein Prozessor mit Fenster-Speicher und Duplikat-Speicher | genau ein Ergebnis je Zahlung; Duplikat-Prüfung und Zählung im selben Schritt | Fenster-Zählung der DSL: gibt bei jeder Zahlung einen neuen Zwischenstand aus und verliert die einzelne Zahlung | Kafka-Streams-Doku (Processor API) |

## Prüfkonzept

Geprüft wird vor allem durch sieben Experimente mit Hypothese, einen Soll-Ist-Abgleich nach jedem Lauf (N5) und ein Reserve-Experiment (N9), dazu ein Ende-zu-Ende-Smoketest in der CI und Regeltests im Detector. Absturz, langsame Bank, ausgefallenes Kafka und Selbstheilung sind als Chaos-Experimente formuliert, wie Doku-Kap. 3 und Folie T6 es beschreiben (Hypothese, Ausgangszustand, begrenzter Schaden, Messung vorher, währenddessen und nachher).

**Experimente**

Jedes Experiment ist ein Make-Befehl, läuft auf dem festen Messrechner und ergibt ein Nachweisblatt von höchstens einer Drittelseite mit Grafik: Hypothese, Aufbau, Durchführung, Messgröße, Ergebnis, Deutung, Grenzen.

| Nr. | Experiment | Hypothese | Messgröße | Plattform | Block |
| --- | --- | --- | --- | --- | --- |
| N1 | Lastprofil normal → Spitze → Stresstest zehnfach → normal, feste Ankunftsrate | Die API bleibt stabil, in Kafka baut sich ein Rückstau auf und danach von selbst ab. | Antwortzeit der API (99 %), Rückstau, Abbauzeit | Compose | B5 |
| N2 | Eine Detector-Instanz unter Last hart beenden, samt lokalem Zustand; in k3d den Pod löschen | Nichts geht verloren, nichts wird doppelt gezählt, das Gedächtnis kommt aus Kafka zurück. In k3d ersetzt die Plattform den Pod ohne Eingriff. | Soll-Ist-Abgleich, Wiederanlaufzeit, Fehlerquote der API während des Ausfalls | k3d, sonst Compose | B1 |
| N3 | Lesetabellen löschen, alles neu abspielen | Die Tabellen entstehen identisch neu. | Tabellenvergleich, Aufbauzeit | Compose | B2 |
| N4 | 1 → 2 → 3 Detector-Instanzen | Durchsatz steigt, Rückstau baut sich schneller ab; jede Umverteilung kostet eine messbare Pause. | Durchsatz, Abbauzeit, Dauer der Umverteilung | k3d, sonst Compose | B1 |
| N5 | kein eigener Lauf: Abgleichsskript nach jedem Experiment; der Datensatz enthält wiederholte Zahlversuche | Jede Zahlung hat genau ein automatisches Ergebnis und höchstens eine Fallentscheidung; Wiederholungen zählen nicht doppelt. | Soll gegen Ist | beide | B5 |
| N6 | Lastspitze mit automatischer Skalierung der API | Die Antwortzeit steigt kurz und sinkt wieder, sobald die API hochskaliert hat. | Instanzzahl, Antwortzeit, Reaktionszeit der Skalierung | nur k3d | B4 |
| N7 | Rolling Update unter Last: API und neue Regelversion im Detector | Die API antwortet ohne Fehler; der Detector zahlt die Umverteilungspause. | Fehlerquote, Pause | nur k3d | B4 |
| N8 | Bank-Attrappe unter Last langsamer stellen als das Timeout, danach zurück | Die API antwortet nach dem Timeout mit 503 statt zu hängen; für abgebrochene Versuche entsteht kein Ereignis; danach normalisiert sich die Antwortzeit. | höchste Antwortzeit, Anteil 503, Ereignisse in `payments` | beide | B3 |
| N9 | Kafka unter Last für rund 30 Sekunden stoppen | Die API antwortet in der Zeit nach höchstens etwa 2 s mit 503; der Lastgenerator wiederholt mit demselben Schlüssel; danach ist jede Zahlung genau einmal entschieden. | Anteil 503, Wiederholungen, Soll gegen Ist | beide; Reserve, Pflicht ohne k3d | B4 |

**Hinweise zur Durchführung**

- **N2:** Kafka Streams lädt beim Neustart zuerst aus seinem lokalen Verzeichnis. Die Wiederherstellung aus Kafka wird nur geprüft, wenn dieses Verzeichnis mit verschwindet: In k3d wird deshalb der Pod gelöscht, nicht nur der Container neu gestartet (ein flüchtiger Pod-Speicher überlebt einen Container-Neustart). In Compose werden Container und Volume entfernt. Ob Kafka Streams unter Exactly-once nach einem harten Absturz den lokalen Stand ohnehin verwirft, klärt der kleine Absturztest vor dem 23.12. Das Löschen des Pods zeigt zugleich die Selbstheilung.
- **N1:** Die Spitze wird relativ zur gemessenen Leistung gewählt, sonst entsteht kein Rückstau. Die Abbauzeit wird vorher ausgerechnet: Rückstau ÷ (Kapazität − Normallast).
- **N7:** Gelingt nur mit sauberem Herunterfahren und einer kurzen Wartezeit vor dem Stopp (preStop); beides steht als Regel in `AGENTS.md`.
- **N9:** Zeigt, ob die kurzen Kafka-Wartezeiten der API greifen. Ob Kafka Streams bei 30 s Ausfall einen Thread verliert, ist offen; die Fehlerbehandlung REPLACE\_THREAD und die an den Zustand gekoppelte Lebend-Prüfung fangen beide Fälle ab.
- **Alle:** Voraussetzung ist ein wiederholbarer Datensatz mit festem Startwert, in dem jede Zahlung ihr Soll-Ergebnis trägt und einige Zahlversuche wiederholt werden; der Detector sieht dieses Soll nie.

**Tests**

| Test | Zweck | Aufwand |
| --- | --- | --- |
| Ende-zu-Ende-Smoketest: System starten, rund 20 Zahlungen samt einer Wiederholung und einer Bank-Ablehnung senden, erwartete Status prüfen, alle Ereignisse gegen die Schemas prüfen, Ereignisse, Logs und Tabellen nach der Kartennummer durchsuchen, eine absichtlich kaputte Nachricht direkt nach payments schreiben und im Fehler-Topic wiederfinden | hält den Hauptstand lauffähig, wenn fünf Personen parallel mergen; ist zugleich die Anleitung zum Ausprobieren | ca. ½ Personentag |
| Regeltests im Detector mit dem `TopologyTestDriver` | Entwicklung ohne laufendes Kafka; belegen Zeitfenster, Kulanzzeit, Gedächtnis und Duplikat-Erkennung | Teil der Detector-Arbeit |
| Prüfung der Kubernetes-Manifeste mit `kubeconform` | Manifeste bleiben gültig, auch wenn gerade kein Cluster läuft | fast keiner |
| Secret-Scan mit gitleaks, Scan von Images und Abhängigkeiten mit Trivy | Geheimnisse im Repository und bekannte Schwachstellen fallen auf; nur als Bericht, ohne den Build zu stoppen | fast keiner |

Bewusst weggelassen: breite Unit-Tests, Abdeckungsziele, Tests je Endpunkt, eine eigene Sammlung von Vertragstests. Die Doku-Anleitung verlangt ein Prüfkonzept, keine Testsammlung; jeder Test hier hat einen eigenen Zweck.

## Umsetzung

Verträge zuerst, eine Anweisungsdatei für die KI, Referenz-Gerüste und eine CI, die jeden Stand prüft, halten die Qualität des KI-Codes von Anfang an hoch. Feste Regeln halten Compose und Kubernetes austauschbar.

**KI-Qualität von Anfang an**

1. **Vertragspaket zuerst** (Block B3): JSON Schema für alle Ereignisse mit je einem Beispiel, OpenAPI für alle REST-Endpunkte samt 402 bei Bank-Ablehnung, Topics mit Schlüssel und Partitionen, Status- und Entscheidungswerte, Regeln für den Idempotenzschlüssel, Fehlerverhalten.
2. **Anweisungsdatei** `AGENTS.md` im Repository (Block B3): Versionen, Bibliotheken, Log- und Metrikformat, Fehlerbehandlung, Testpflicht, Austauschbarkeitsregeln, Verbote (etwa Datenbankzugriffe in der payment-api, die aktuelle Uhrzeit in Projektionen, Lesen-Prüfen-Schreiben für Statusänderungen). Dazu die Fallstricke dieses Entwurfs: Processor API im Detector, kurze Kafka-Wartezeiten, Startreihenfolge im case-service, „einfügen oder aktualisieren“ in Projektionen.
3. **Referenz-Gerüste zuerst:** ein Dienst in der gewählten Variante (FastAPI oder Spring Boot, Kafka-Client, JSON-Logs, Metriken, Gesundheitsendpunkte, Test) und das Detector-Gerüst in Spring Boot. Die KI übernimmt danach bewährte Muster.
4. **Nur verbreitete Technik:** Kafka Streams, Spring Boot, je nach Variante FastAPI mit confluent-kafka oder Spring for Apache Kafka, PostgreSQL, Prometheus, Grafana, k6, k3d, Traefik, Kustomize, gitleaks, Trivy.
5. **Kleine Aufgaben mit Abnahmekriterium.** Jeder Pull Request wird von einer zweiten Person gelesen. Wer einen Teil verantwortet, muss ihn erklären können.
6. **Autorenkopf in jeder Datei:** ein Kommentar mit Autor und Block. Zusammen mit der CODEOWNERS-Datei und Namen an jedem Doku-Abschnitt macht er die Einzelanteile sichtbar, auch für eine KI, die das Projekt prüft (Reader Kap. 2).

**Repository**

| Ordner | Inhalt |
| --- | --- |
| services/\<dienst>/ | Code, Tests, Dockerfile je Dienst, auch für die Bank-Attrappe |
| contracts/ | JSON Schemas, OpenAPI |
| deploy/compose/ | Compose-Datei für Entwicklung, leichten Start sowie Kafka, PostgreSQL und Bank-Attrappe |
| deploy/k8s/ | Kustomize-Manifeste je Dienst, Ingress, ConfigMaps, Secret-Vorlagen |
| load/ | Datensatz-Generator, Lastskripte, Abgleichsskript |
| monitoring/ | Prometheus-Konfiguration, Grafana-Dashboard |
| docs/ | Kurzprotokolle der Entscheidungen, Nachweisblätter, Glossar, Abbildungen, Doku-Text |
| Wurzel | `Makefile`, `AGENTS.md`, `CODEOWNERS`, `README.md` |

**CI:** Ein GitHub-Actions-Ablauf läuft bei jedem Pull Request: Images bauen, Regeltests, Smoketest in Compose, Secret-Scan mit gitleaks, Scan von Images und Abhängigkeiten mit Trivy (nur als Bericht), Prüfung der Manifeste mit `kubeconform`. Ausgerollt wird per Befehl in den lokalen Cluster, weil GitHub Actions den Laptop nicht erreicht; Doku-Kap. 7 beschreibt, wie ein automatisches Ausrollen in einer echten Umgebung aussehen würde.

**Regeln für Austauschbarkeit und Betrieb** (stehen von Tag 1 in `AGENTS.md`)

1. Jede Einstellung kommt aus Umgebungsvariablen, keine festen Adressen im Code.
2. Kein Verlass auf die Startreihenfolge: Jeder Dienst wartet selbst und versucht es mit wachsendem Abstand erneut, bis Kafka, PostgreSQL und Bank erreichbar sind.
3. Getrennte Endpunkte für „lebt“ und „bereit“ von Anfang an.
4. Logs als JSON auf die Standardausgabe, immer mit Correlation-ID; sie reist als Kopfzeile in HTTP und in jedem Kafka-Record mit (Kafka Streams reicht Kopfzeilen weiter); Speicherort des Detector-Gedächtnisses konfigurierbar.
5. Sauberes Herunterfahren beim Stopp-Signal und eine kurze Wartezeit vor dem Stopp (preStop), damit ein Rolling Update ohne Fehler gelingt.
6. Keine Compose-Sonderfunktionen: kein `container_name`, keine eingebundenen Host-Ordner für Konfiguration, kein `network_mode: host`.
7. Topics werden explizit per Skript angelegt.
8. Ressourcengrenzen auch in Compose, damit Messungen vergleichbar sind.
9. Das Makefile versteckt die Umgebung: `make up`, `make crash`, `make scale`, `make replay`, `make slow-bank` funktionieren mit `ENV=compose` und `ENV=k8s`.

**Ausprobieren für den Professor:** Im README steht ein Abschnitt „In 5 Minuten ausprobieren“ (`make up`, Beispielzahlung, Status abfragen, Fall in Swagger entscheiden, erwartete Ergebnisse). Standard ist der leichte Weg mit Compose; der k3d-Weg läuft per Skript. Eine Aspekt-Landkarte im README und im Doku-Anhang führt von jedem Aspekt zur Entscheidung, zur Datei, zum Experiment-Befehl und zum Doku-Kapitel.

## Team: fünf Blöcke

Jeder Block umfasst etwa 7 bis 9 Personentage und trägt einen Teil des Systems vom Code über den Betrieb bis zu seinen Doku-Kapiteln und Experimenten. Wer viel Code hat, schreibt weniger Seiten, und jeder Block behält auch ohne Kubernetes mindestens ein Experiment.

| Block | Code und Betrieb | Doku-Kapitel (Seiten, Richtwert) | Experimente | Aufwand in Personentagen |
| --- | --- | --- | --- | --- |
| **B1 Zustandsbehaftete Prüfung** (Java-Entwickler) | fraud-detector: Regeln, Gedächtnis, Duplikat-Speicher, Exactly-once, Kulanzzeit, „bereit“ nach Wiederherstellung; Processor API, Fehler-Topic, Fehlerbehandlung; Regeltests; Manifest des Detectors | 4.3 Detector (2,5), 5 Stream-Technik (1), 9.2–9.3 Risiken und Weiterentwicklung mit Zulieferung aller (1,5), Nachweisblätter (0,7); zusammen ca. 5,7 | N2, N4 | Code 4,5–6,5, Doku 2,5; zusammen 7–9 |
| **B2 Event Sourcing und Leseseite** | case-service mit Startreihenfolge, query-service mit Replay-Modus, Status-Anweisung „einfügen oder aktualisieren“ und Projektionsabstand; Manifeste beider Dienste | 4.1 Zerlegung und Kommunikation (2), 4.4 Event Sourcing, CQRS, Datenhaltung (3,5), 5 Datenhaltung (0,5), 8.2 Resilienzmuster (1), Nachweisblatt (0,3); zusammen ca. 7,3 | N3 | Code 3,5–5, Doku 3; zusammen 6,5–8 |
| **B3 Eingang, Verträge und Koordination** (Verfasser:in des Konzepts) | Vertragspaket, `AGENTS.md`, payment-api mit Idempotenz, Timeout und Token, Bank-Attrappe; Backlog und Wochentermin | 1 Problem und Zielsetzung (3), 2 Cloud-native-Relevanz (2,5), 4.2 Eingang (1), 6 Entwicklungsplanung und Vorgehen (2,5), Nachweisblatt (0,3), Anhang Aspekt-Landkarte (1); zusammen ca. 10,3 | N8 | Code 3–3,5, Koordination 1, Doku 4; zusammen 8–8,5 |
| **B4 Plattform und Auslieferung** | Compose, Dockerfiles, Makefile, CI, k3d-Skript mit Verbindungstest, Kustomize, Ingress, ConfigMaps, Secrets, Rolling Update, automatische Skalierung der API, Scans in der CI | 5 Plattform-Werkzeuge (2), 7 Umsetzung und Deployment (4), Nachweisblätter (0,9); zusammen ca. 6,9 | N6, N7, N9 (Reserve) | Code 4,3–5,3, Doku 2,7; zusammen 7–8 |
| **B5 Messen und Nachweisen** | Prometheus und Grafana-Dashboard (nur in Compose), kafka-exporter, Datensatz-Generator mit Soll und Wiederholungen, k6-Lastprofile, Abgleichsskript, Experiment-Befehle, Grafiken; pflegt Glossar und Abbildungsliste | 3 Anforderungen und Prüfkonzept (4), 5 Messwerkzeuge (0,5), 8.1 Überwachung (1,5), 9.1 Kosten (1,5), Nachweisblätter (0,7), Anhang Glossar (0,5); zusammen ca. 8,7 | N1, Abgleich N5 | Code 3,5–4,5, Doku 3,5; zusammen 7–8 |

**Abhängigkeiten:** B3 liefert die Verträge, auf denen alle aufbauen; B4 liefert die Plattform, auf der alle laufen; B5 misst alle. Der kritische Pfad liegt bei B1 (Detector) und bei den Verträgen aus B3.

**Gegenlesen im Ring:** Pull Requests und Doku-Kapitel liest jeweils der nächste Block: B1 liest B2, B2 liest B3, B3 liest B4, B4 liest B5, B5 liest B1. Wer einen Block gegenliest, ist zugleich seine Vertretung. Ausnahme in Variante A: Pull Requests von B1 liest, wer Java-Code prüfen kann (im ersten Treffen klären). In Variante B gilt der Ring ohne Ausnahme.

**Kennzeichnung der Einzelanteile:** CODEOWNERS-Datei, Autorenkopf in jeder Datei und ein Name an jedem Doku-Abschnitt.

## Doku-Plan

Die Doku umfasst etwa 38 Seiten Text und Abbildungen plus höchstens 3 Seiten Anhang. Das lässt Puffer zur Grenze von 50 Seiten, auch falls die Vortragsfolien mitzählen. Früh ausformuliert wird nur, was sich kaum noch ändert.

**Kapitel**

| Kap. | Titel | Seiten | Block | Rohmaterial | Entwurf bis |
| --- | --- | --- | --- | --- | --- |
| 1 | Problem und Zielsetzung | 3 | B3 | Use Case, Kennzahlen | 20.12. |
| 2 | Cloud-native-Relevanz und Fokus | 2,5 | B3 | Aspekt-Ketten, Entscheidungen je Element | 20.12. |
| 3 | Anforderungen und Qualitätsmerkmale | 4 | B5 | Kennzahlen, Prüfkonzept | 20.12., Werte nach Messung |
| 4 | Systemarchitektur und Zerlegung | 9 | B2 (4.1, 4.4), B3 (4.2), B1 (4.3) | Verträge, Architekturbild, Kurzprotokolle | 27.12. |
| 5 | Technologieauswahl und Begründung | 4 | B1, B2, B4, B5 | Kurzprotokolle mit verworfenen Alternativen | 27.12. |
| 6 | Entwicklungsplanung und Vorgehen | 2,5 | B3 | Backlog, Wochennotizen, Architekturversionen, Planänderungen | 05.01. |
| 7 | Umsetzung und Deployment | 4 | B4 | Repository, Pipeline, Manifeste | 02.01. |
| 8 | Betrieb, Monitoring und Resilienz | 6 | B5 (8.1), B2 (8.2), alle (Nachweisblätter) | Dashboards, sieben bis acht Nachweisblätter zu je etwa einer Drittelseite | 05.01. |
| 9 | Kosten, Risiken und Weiterentwicklung | 3 | B5 (9.1), B1 (9.2–9.3) | Ressourcenmessung, Risikoliste, Rest-Backlog | 06.01. |
| Anhang | Aspekt-Landkarte, Glossar | bis 3 | B3, B5 | README, Glossar | 07.01. |

**Abbildungen** (vorab festgelegt; Abbildungen ersetzen Text, Reader Kap. 2)

| Nr. | Abbildung | Kap. | Block |
| --- | --- | --- | --- |
| A1 | Kontextdiagramm: System, Shop, Bank, Analystin, Betrieb | 1 | B3 |
| A2 | Ablauf einer Zahlung: synchroner und asynchroner Teil, Wiederholung | 1 | B3 |
| A3 | Lastprofil des Lasttests mit erwartetem Rückstau | 3 | B5 |
| A4 | Architekturbild in Versionen (Start, nach Walking Skeleton, Endstand) | 4, 6 | B2 |
| A5 | Ereignisfolge einer Zahlung und Ableitung des Status | 4 | B2 |
| A6 | Detector innen: Duplikat-Speicher, Zeitfenster, Gedächtnis, Changelog, Fehler-Topic; Karte → Partition → Instanz | 4, 8 | B1 |
| A7 | Plattform: was in k3d läuft, was außerhalb, Weiterleitung | 7 | B4 |
| A8 | CI-Ablauf | 7 | B4 |
| A9 | N1: Antwortzeit der API bleibt flach, Rückstau steigt und fällt | 8 | B5 |
| A10 | N2: Wiederanlauf nach Absturz, Soll gegen Ist | 8 | B1 |
| A11 | N4: Durchsatz und Abbauzeit je Instanzzahl | 8 | B1 |
| A12 | N3: Tabellenvergleich nach Replay | 8 | B2 |
| A13 | N8: Antwortzeit der API bei langsamer Bank, begrenzt durch das Timeout | 8 | B3 |

Als Tabellen statt als Abbildungen: Aspekt-Ketten (Kap. 2), Zeitplan mit Meilensteinen (Kap. 6), Kostenvergleich feste gegen elastische Auslegung (Kap. 9).

**Glossar** (Startliste; in Doku, Code-Kommentaren und Folien gelten nur diese Begriffe)

| Begriff in der Doku | Fachwort | Bedeutung |
| --- | --- | --- |
| Zahlung | Payment | eine autorisierte Kartenzahlung; nicht „Transaktion“ |
| Zahlversuch | Payment Attempt | ein Versuch des Shops, eine Zahlung autorisieren zu lassen; bekommt einen eigenen Idempotenzschlüssel |
| Detector | fraud-detector | der Dienst, der Zahlungen prüft; nicht „Fraud-Service“ oder „Prüfdienst“ |
| Ergebnis | Decision | automatisches Ergebnis: freigeben, ablehnen oder manuell prüfen; Werte im Code laut Vertragspaket |
| Fallentscheidung | Case Resolution | Entscheidung der Analystin: Betrug bestätigt oder freigegeben |
| Gedächtnis | State Store | Zustand je Karte im Detector |
| Duplikat-Speicher | Deduplication Store | gemerkte Zahlungs-IDs, damit Wiederholungen nicht doppelt zählen |
| Rückstau | Consumer Lag | noch nicht verarbeitete Ereignisse in Kafka |
| Projektionsabstand | Projection Lag | Zeit zwischen Ereignis und Aktualisierung der Lesetabelle |
| Idempotenzschlüssel | Idempotency Key | Kennung je Zahlversuch, die eine Wiederholung als denselben Versuch erkennbar macht |
| Karten-Token | Card Token | Ersatzwert für die Kartennummer, Schlüssel in Kafka |
| Walking Skeleton | Walking Skeleton | dünnster durchgehender Stand, der automatisch gebaut, ausgerollt und getestet wird |
| Kurzprotokoll | Architecture Decision Record | Entscheidung in höchstens zehn Zeilen |
| Nachweis | Experiment N1 bis N9, N5 als Abgleich | Experiment mit Hypothese und Nachweisblatt |
| Fehler-Topic | Dead Letter Queue | Topic payments-dlq für Ereignisse, die der Detector nicht lesen kann |
| Gegendruck | Backpressure | Ein überlasteter Teil puffert, bremst oder lehnt ab, statt unterzugehen |
| Sprachvariante | Variante A / B | A: Java-Detector, sonst Python; B: alles Java mit Spring Boot |

Offen: Wird die Doku als Markdown im Repository geschrieben (gleicher Ablauf wie Code, Autorenschaft in der Git-Historie) oder in einem gemeinsamen Textdokument? Das entscheidet das erste Treffen.

## Vorgehen und Zeitplan

Der Code endet am 30.12., danach gehört die Zeit der Doku. Die Meilensteine sind: Walking Skeleton am 20.12., derselbe Stand in k3d am 23.12., Entscheidungspunkt Kubernetes am 27.12., Funktionsstopp am 30.12., interne Abgabe am 08.01., Abgabe am 10.01.2027.

*Chart: Code endet am 30.12., danach gehört die Zeit der Doku (Zeitplan · 14.12.2026 bis 10.01.2027)*

Die Doku läuft ab dem ersten Tag mit; ab dem 03.01. gibt es nur noch Doku, und die interne Abgabe am 08.01. lässt zwei Tage Puffer.

| Zeitraum | Code : Doku | Ergebnis |
| --- | --- | --- |
| 14.–17.12. Iteration 0 | Start | Vertragspaket und `AGENTS.md` als Vorschlag bis 16.12. (B3); Repository, Compose, CI-Gerüst, Referenz-Gerüste, Verbindungstest k3d zu Kafka und Bank-Attrappe (B4); Detector-Gerüst (B1); Datensatz-Generator (B5); Doku-Vorlage mit Glossar und Abbildungsliste; erstes Treffen |
| 18.–20.12. | ca. 70 : 30 | **Walking Skeleton:** Zahlung → Bank-Attrappe → `payments` → Detector → `decisions` → query-service → Statusabfrage, abgesichert durch den Smoketest; Version v0.1. Doku Kap. 1–3 im Entwurf |
| 21.–23.12. | ca. 60 : 40 | Walking Skeleton in k3d mit Ingress (B4); kleiner Absturztest im Detector mit Exactly-once vor den Feiertagen (B1); Kernfunktionen beginnen |
| 24.–26.12. | nach Verfügbarkeit | Feiertage; jede Person trägt ihre verfügbaren Tage ein |
| 27.12. | Entscheidungspunkt | Kernfunktionen weitgehend fertig; k3d stabil? Danach entscheidet sich, wo N2 und N4 laufen und ob N6 und N7 stattfinden. Doku Kap. 4–5 im Entwurf |
| 28.12.–02.01. | ca. 40 : 60 | Experimente, Nachweisblatt am selben Tag; **Funktionsstopp am 30.12.**; Kap. 7 im Entwurf |
| 03.–08.01. | 0 : 100 | Kap. 8–9, Gesamtredaktion, Gegenlesen im Ring, Abgleich Doku gegen Code, Kürzen auf etwa 38 Seiten, Seitenzahlen nachtragen; **interne Abgabe am 08.01.** |
| 09.–10.01. | Puffer | Abgabe mit den Vortragsfolien als PDF |

**Einordnung:** Das Vorgehen ist angelehnt an Scrum und Kanban, kein Scrum; feste Rollen und tägliche Treffen fehlen bewusst. Übernommen sind inkrementelle Lieferung, ein Walking Skeleton zuerst, Continuous Integration mit immer lauffähigem Hauptstand, eine gemeinsame Definition von „fertig“, eine sichtbare Aufgabentafel und kurze Rückblicke. Das Walking Skeleton schließt den Weg bis zum Ausrollen ein, wie der Begriff es vorsieht: Infrastrukturprobleme sollen früh auftreten, solange der Code noch klein ist.

**Definition von „fertig“**

- läuft im Smoketest, CI ist grün
- im Detector hat jede Regel einen Test
- das Manifest des Dienstes ist aktuell und besteht `kubeconform`
- der Autorenkopf steht in jeder neuen Datei
- bei einer Entscheidung: ein Kurzprotokoll von höchstens zehn Zeilen (Frage, Entscheidung, Grund, Alternativen und Preis, Status)
- 2 bis 5 Sätze für die Doku liegen im Doku-Ordner

**Arbeitsregeln**

- Kurzlebige Zweige, mindestens täglich in `main` mergen, kleine Pull Requests mit Gegenlesen im Ring. `main` ist immer grün; bricht der Smoketest, hat die Reparatur Vorrang.
- Verträge ändern sich nur additiv und nur per Pull Request.
- Platzhalter ohne Wegwerfarbeit: Der Datengenerator schreibt gültige Ereignisse direkt in die Topics, der Detector testet mit dem `TopologyTestDriver`. So kann jede Person sofort arbeiten.
- Aufgabentafel in GitHub Projects mit den Blöcken als Epics und den Aufgaben als Stories; eine Versionsmarkierung pro Woche; fünf Stichpunkte pro Woche (Was lief? Was hat sich an der Architektur geändert, und warum?). Das ist das Material für Doku-Kap. 6.
- Ein Wochentermin von 30 bis 45 Minuten; der Doku-Stand ist fester Tagesordnungspunkt.
- Entscheidungsregel: Detailvorschläge, etwa Felder im Vertragspaket, gelten ohne begründeten Einwand nach 48 Stunden als angenommen. Grundsatzfragen wie Arbeitsgrundlage, Sprachvariante und Blockverteilung entscheidet die Gruppe gemeinsam im Treffen.

**Schnittreihenfolge bei Verzug:** N9, solange B4 mit N6 oder N7 ein anderes Experiment hat → N7 → N6 → N4 nur mit 1 und 2 Instanzen → k3d nur noch mit geprüften Manifesten im Anhang (N2 und N4 laufen in Compose, N9 wird Pflicht) → zweite Regel. Nie gestrichen werden die Doku, N1 bis N3, der Soll-Ist-Abgleich, N8 und der Schutz vor doppelten Zahlungen. So behält jeder Block mindestens ein Experiment.

## Aufwand und Risiken

Grob geschätzt sind es 34 bis 44,5 Personentage, gleich für beide Sprachvarianten, etwas mehr als die Hälfte Code und Betrieb, also 7 bis 9 je Person bis zum 08.01. Die Schätzung nimmt an, dass KI den Großteil des Codes schreibt und die Verantwortlichen ihn prüfen.

| Paket | Personentage |
| --- | --- |
| Verträge, `AGENTS.md`, Repository, Compose, CI mit Scans | 3–4,5 |
| payment-api mit Idempotenz, Timeout und Token | 1–1,5 |
| Bank-Attrappe als eigener Container | 0,5 |
| fraud-detector mit Regeln, Gedächtnis, Duplikat-Speicher, Exactly-once, Fehler-Topic, Regeltests | 4,5–6,5 |
| case-service | 1,5–2 |
| query-service mit Replay und Status-Anweisung „einfügen oder aktualisieren“ | 2–3 |
| k3d für die eigenen Dienste: Verbindungstest, Manifeste, Ingress, Prüfungen, automatische Skalierung | 2–3 |
| Metriken, Dashboard (Prometheus nur in Compose) | 1–1,5 |
| Datensatz-Generator, Lasttest, Abgleich, sieben Experimente | 3–4 |
| Koordination | 1 |
| **Code und Betrieb zusammen** | **19,5–27,5** |
| Doku (ca. 38 Seiten mit Abbildungen und Nachweisblättern, dazu Anhang) | 14,5–17 |
| **Gesamt** | **34–44,5** |

Die KI spart viel bei Gerüst-Code, Konfiguration und Manifesten. Beim Detector, bei der Integration und beim Schreiben der Doku spart sie wenig, weil dort Verstehen und Fehlersuche überwiegen.

**Risiken**

| Risiko | Gegenmaßnahme | Block |
| --- | --- | --- |
| Die Gruppe startet spät, Iteration 0 rutscht | Vertragspaket, `AGENTS.md` und Repository liegen zum ersten Treffen fertig vor; 48-Stunden-Regel für Detailvorschläge | B3 |
| Kafka oder die Bank-Attrappe sind aus k3d nicht erreichbar | Verbindungstest in Iteration 0, zwei Listener-Einträge für Kafka, `host.k3d.internal` als Plan B | B4 |
| Exactly-once oder die Wiederherstellung des Gedächtnisses verhalten sich anders als erwartet | kleiner Absturztest vor dem 23.12.; Kernrisiko zuerst | B1 |
| Der Java-Entwickler fällt über die Feiertage aus | riskanter Teil vor dem 23.12.; Vertretung liest jeden Pull Request mit | B1 |
| Kubernetes läuft am 27.12. nicht stabil | N2 und N4 in Compose, N6 und N7 entfallen; N9 wird Pflicht, damit jeder Block ein Experiment behält | B4 |
| Die automatische Skalierung springt nach CPU nicht an | Rückfall auf Anfragen pro Sekunde oder die Erkenntnis dokumentieren | B4 |
| Die Doku gerät ans Ende und wird zu knapp | Doku in der Definition von „fertig“, feste Anteile je Woche, Funktionsstopp 30.12., interne Abgabe 08.01. | alle |
| Begriffe und Aussagen widersprechen sich zwischen den Kapiteln | Glossar ab Tag 1, Gegenlesen im Ring, Abgleich Doku gegen Code | B5 |
| Die Doku überschreitet den Seitenplan | Seitenplan je Kapitel, Nachweisblätter höchstens eine Drittelseite, Abbildungen statt Text | B3 |
| Ungleicher Einsatz | verfügbare Tage eintragen, Vertretung im Ring, Schnittreihenfolge | alle |
| KI-Code, den niemand versteht | Erklärpflicht, Pull Request mit zweiter Person, Referenz-Gerüste | alle |
| Der Laptop schafft die Lastziele nicht; Lastgenerator und System teilen sich den Rechner | Kennzahlen relativ zur gemessenen Leistung; ein fester Messrechner; Ressourcen begrenzen und in der Doku benennen | B5 |
| Ein Broker ist ein einzelner Ausfallpunkt | benennen; drei Broker als Weiterentwicklung beschreiben | B1 |
| Unbegrenzte Aufbewahrung kollidiert mit Löschpflichten | Token statt Kartennummer; Löschen durch Schlüsselvernichtung beschreiben | B2 |
| Speicherwachstum im echten Betrieb | in Kap. 9 rechnen: 7 Mio. Zahlungen pro Tag × ca. 1 KB × 3 Kopien ≈ 21 GB pro Tag je Topic; mit `payments` und `decisions` rund 42 GB pro Tag, über ein Jahr etwa 15 TB; ältere Daten auf günstigen Speicher auslagern | B5 |
| Replay ergibt andere Tabellen, weil Ereignisse in anderer Reihenfolge ankommen | „einfügen oder aktualisieren“ mit Rangvergleich; ein Test spielt Ergebnisse vor ihren Zahlungen ein | B2 |
| Variante B: fünf JVMs neben Kafka überfordern den Laptop | Speichergrenzen je Container, fester Messrechner; Arbeitsspeicher schon im Walking Skeleton messen | B4 |

**Weiterentwicklung** (Rohmaterial für Kap. 9.3; wird beschrieben, nicht gebaut)

- Abgelehnte Autorisierungen als eigenes Ereignis: Viele Ablehnungen in kurzer Zeit sind selbst ein Betrugssignal (Card Testing, also das massenhafte Ausprobieren gestohlener Karten).
- Ergebnis zum Idempotenzschlüssel speichern, wie echte Zahlungs-APIs es tun, statt sich auf eine deterministische Bank zu verlassen.
- Benachrichtigung des Shops per Webhook statt Abfrage.
- Drei Kafka-Broker mit Strimzi und ein nachgewiesener Broker-Ausfall.
- Regeln zur Laufzeit über Kafka; Regel-Probelauf an früheren Zahlungen.
- Risikoprüfung zusätzlich vor der Autorisierung.
- Nachrichten aus dem Fehler-Topic nach Korrektur erneut einspielen.

## Offene Entscheidungen für das erste Treffen

Sieben Punkte entscheidet die Gruppe im ersten Treffen (60 Minuten, spätestens 17.12.); zu jedem steht ein Vorschlag.

- [ ] **Grundlage:** dieses Konzept als Arbeitsgrundlage annehmen, mit Änderungswünschen; die Kurzfassung im zweiten Reiter ist die Vorlage für das Treffen. Vorschlag: ja.
- [ ] **Sprache:** Variante A (Java-Detector, sonst Python) oder Variante B (alles Java mit Spring Boot, wie in v2), siehe Sprachvarianten im Abschnitt Architektur. Entscheidet sich an einer Frage: Kann jede Person Java-Pull-Requests des Nachbarblocks prüfen? Dann B, sonst A.
- [ ] **Verteilung der Blöcke B1 bis B5.** Vorschlag: B1 der Java-Entwickler, B3 die Verfasserin oder der Verfasser des Konzepts, die übrigen nach Neigung.
- [ ] **Verfügbare Tage** jeder Person vom 14.12. bis 08.01., besonders über die Feiertage.
- [ ] **Vertragspaket** bis 18.12. annehmen oder ändern (48-Stunden-Regel ab Vorlage am 16.12.).
- [ ] **Doku-Format:** Markdown im Repository (gleicher Ablauf wie Code, Autorenschaft in der Git-Historie, PDF über eine Vorlage) oder ein gemeinsames Textdokument. Vorschlag: Markdown im Repository, weil die Einzelanteile dann automatisch belegt sind.
- [ ] **Fester Messrechner** für alle offiziellen Messungen festlegen.

## Quellen

**Quellenregel für die Doku:** Zuerst begutachtete Paper und Fachbücher (am liebsten aus der Reader-Literatur), dann Standards, Dokumentation offener Projekte und großer Plattformen, dann Texte namhafter Praktiker unter eigenem Namen ohne Verkaufsabsicht. Nicht zitiert werden anonymes Anbieter-Marketing, Wissensseiten von SaaS-Firmen, gesponserte Fachartikel und Wikipedia. Prüffrage: Wer schreibt, mit welchem Ruf, und verkauft der Text etwas?

**Kursquellen** (Seitenzahlen werden beim Ausformulieren von Hand nachgetragen)

- Reader Cloud-native Software Development, Stand 27.10.2026: Kap. 2 (Portfolioprüfung), 3.1, 3.2, 3.3, 3.4, 3.5, 3.6, 4
- Projektdokumentationsanleitung (Moodle)
- Transkripte der Vorlesungen 1, 3, 4, 6 und 7 (automatisch erzeugt); Vorlesung 7 mit dem Gruppenvortrag zu Backpressure
- Folien Termin 2 bis 6 (Prof. Dorka), besonders die Fazit-Folien „Was bedeutet das für Cloud-native Software Development?“, die Best Practices Event Sourcing in Termin 3, die Skalierungsregeln nach Warteschlangentiefe in Termin 5, die Dead Letter Queue in Termin 3 und die Backpressure-Strategien in Termin 6
- Übungs-Repository: Übungen 6 und 14 (k3d), 13 (Kafka), 15 und 16 (Jenkins), 17 (Szenario mit GitHub Actions), 19 (Observability)
- Literatur laut Reader: Kratzke, Cloud-native Computing, Kap. 9 (StatefulSet); García und Telang, Learn Microservices with Spring Boot 3, Kap. 7 (REST für blockierende, Broker für nicht blockierende Befehle); Kleppmann, Datenintensive Anwendungen designen, Kap. 1 (Perzentile, Antwortzeiten auf Client-Seite messen)
- Konzepte der Gruppe: v1 Projektskizze, v2 Vereinfachtes Projektkonzept

**Vorgehen**

- Freeman und Pryce, Growing Object-Oriented Software, Guided by Tests (Walking Skeleton: dünnster Stand, der automatisch gebaut, ausgerollt und Ende-zu-Ende getestet wird)
- Cockburn, Crystal Clear (Ursprung des Begriffs Walking Skeleton)

**Praxis und Technik** (Wortlaut vor dem Zitieren an der Quelle prüfen)

- Adyen: Configure your risk profile; Adyen: Case management
- Stripe: Review uncaptured payments; Stripe API: Idempotent requests
- Apache Kafka: Configuring a Streams Application
- KEDA: Apache Kafka scaler und Prometheus scaler
- Kubernetes: Ingress (Pfadtypen Exact und Prefix); Traefik in k3d
- Apache Kafka: Kafka Streams Processor API (für D31)
- Drools-Dokumentation; Open Policy Agent: Dokumentation (für D28)
- gitleaks und Trivy: Projektdokumentation (für die Scans in der CI)

**Referenzen für die Kennzahlen** (Seitenzahlen und Wortlaut vor dem Zitieren prüfen)

- Miller, R. B. (1968): Response time in man-computer conversational transactions. AFIPS Fall Joint Computer Conference. [ACM Digital Library](https://dl.acm.org/doi/10.1145/1476589.1476628)
- Nielsen, J. (1993): Usability Engineering, Kap. 5; ergänzend Nielsen, J.: [Website Response Times](https://www.nngroup.com/articles/website-response-times/), Nielsen Norman Group
- Shneiderman, B. (1984): Response Time and Display Rate in Human Performance with Computers. ACM Computing Surveys 16 (3). [PDF der University of Maryland](https://www.cs.umd.edu/users/ben/papers/Shneiderman1984Response.pdf)
- Beyer, B.; Jones, C.; Petoff, J.; Murphy, N. R. (Hrsg.) (2016): Site Reliability Engineering. O’Reilly. Kap. 3 (Embracing Risk), Kap. 4 (Service Level Objectives), Anhang A ([Availability Table](https://sre.google/sre-book/availability-table/))
- Beyer, B. u. a. (2018): The Site Reliability Workbook. O’Reilly. Kap. 2 ([Implementing SLOs](https://sre.google/workbook/implementing-slos/))
- DORA (2024): [Accelerate State of DevOps Report 2024](https://services.google.com/fh/files/misc/2024_final_dora_report.pdf)
- Forsgren, N.; Humble, J.; Kim, G. (2018): Accelerate. IT Revolution Press
- Visa International Service Association (2024): [US-Patent 12118555 B2, Dynamic authorization response timeout](https://patents.google.com/patent/US12118555) (nur als Größenordnung)

**Praktiker-Texte** (namhafte Autoren, als Hintergrund und ergänzende Belege)

- Phelps, J.: [Backpressure explained – the flow of data through software](https://medium.com/@jayphelps/backpressure-explained-the-flow-of-data-through-software-2350b3e77ce7) (für Kap. 8: Puffern in Kafka, Ablehnen mit 503)
- Fowler, M. (2005): [Event Sourcing](https://martinfowler.com/eaaDev/EventSourcing.html); Fowler, M. (2011): [CQRS](https://martinfowler.com/bliki/CQRS.html)
- Kreps, J. (2013): [The Log: What every software engineer should know about real-time data’s unifying abstraction](https://engineering.linkedin.com/distributed-systems/log-what-every-software-engineer-should-know-about-real-time-datas-unifying), LinkedIn Engineering

**Verwaltete Dienste** (Hintergrund zu D15)

- Kratzke, Cloud-native Computing, Kap. 9 (StatefulSets für zustandsbehaftete Dienste); Reader 3.2 und 3.5
- AWS-Dokumentation zu Amazon MSK (verwaltetes Kafka) und Amazon RDS (verwaltete Datenbanken)

# Kurzfassung für das erste Treffen

Vorschlag: Wir nehmen dieses Konzept als gemeinsame Arbeitsgrundlage. Es baut auf v2 auf und ergänzt, was Reader, Doku-Anleitung und Professor bewerten. Sprache, Blockverteilung und Doku-Format entscheiden wir zusammen.

## Was aus v2 übernommen ist

- schlanker Fachkern mit wenigen Regeln und klaren Nicht-Zielen
- Java mit Kafka Streams für den zustandsbehafteten Detector
- Spring Boot: im Detector immer, in Variante B für alle Dienste
- Abnahmekriterien je Woche und eine gemeinsame Definition von „fertig“
- Start mit einem Befehl über Docker Compose

## Warum ergänzt wird

| Vorgabe | Quelle | Folge für uns |
| --- | --- | --- |
| Die Doku zählt 50 % der Note, nach dem gehaltenen Vortrag 62,5 % der offenen Note; neun Pflichtkapitel | Reader Kap. 2; Doku-Anleitung | Doku ab Tag 1, etwa 15 Personentage, etwa 38 Seiten |
| Einzelanteile müssen erkennbar sein, sonst gibt es nur eine Gruppennote | Reader Kap. 2 | fünf Blöcke, Autorenkopf in jeder Datei, CODEOWNERS, Namen an den Doku-Abschnitten |
| „passende, automatisierte Orchestrierung“ | Reader Kap. 2 | k3d für die eigenen Dienste; Kafka und PostgreSQL bleiben in Compose |
| ein bis drei Aspekte tief, der Rest angekratzt | Vorlesung 6 | Resilienz trotz Zustand, Skalierbarkeit, automatisierter Betrieb |
| Gute Beispiele: Lasttest mit Graph, Skalieren unter Last, Datenbank aus Events neu aufbauen | Vorlesungen 1 und 4 | Experimente N1, N6 und N3 |
| Prüfkonzept mit Lasttests und Chaos Engineering, CI/CD, Secrets und ConfigMaps, Kosten | Doku-Anleitung | sieben Experimente, CI mit Smoketest, Doku-Kap. 7 und 9 |
| Der Professor sucht die behaupteten Aspekte auch mit KI | Vorlesung 4 | Aspekt-Landkarte von jedem Aspekt zu Datei, Experiment und Kapitel |

## Das System in Kürze

Ein Zahlungsdienstleister autorisiert Kartenzahlungen synchron und prüft sie danach asynchron auf Betrug, bevor der Shop den Betrag einzieht. Vier eigene Dienste (payment-api, fraud-detector, case-service, query-service) und eine Bank-Attrappe bilden das System. Kafka verbindet die Dienste und ist die Quelle der Wahrheit; PostgreSQL hält nur Lesetabellen, die sich jederzeit neu aufbauen lassen. Leitkennzahl: Jede Zahlung bekommt genau ein Ergebnis, und keine geht verloren, auch nach Abstürzen und Wiederholungen.

## Was wir gemeinsam entscheiden

1. Das Konzept als Arbeitsgrundlage annehmen, mit Änderungswünschen.
2. Sprachvariante A oder B (Tabelle unten).
3. Verteilung der Blöcke B1 bis B5. Vorschlag: B1 der Java-Entwickler, B3 die Verfasserin oder der Verfasser des Konzepts, die übrigen nach Neigung.
4. Verfügbare Tage jeder Person bis 08.01., besonders über die Feiertage.
5. Doku-Format: Markdown im Repository oder ein gemeinsames Textdokument.
6. Ein fester Messrechner für alle offiziellen Messungen.
7. Vertragspaket: Vorlage am 16.12., annehmen oder ändern bis 18.12.

|  | Variante A: Java-Detector, sonst Python | Variante B: alles Java mit Spring Boot |
| --- | --- | --- |
| Voraussetzung | Mindestens eine weitere Person kann den Detector prüfen. | Jede Person kann Java-Pull-Requests des Nachbarblocks prüfen. |
| Vorteil | leichter Einstieg für Python-Erfahrene | eine Werkzeugkette; Gesundheitsendpunkte, Metriken und Swagger fast ohne Aufwand; gemeinsame Ereignisklassen |
| Preis | zwei Werkzeugketten; die Prüfung des Detectors hängt an wenigen Personen | schwererer Einstieg für Python-Erfahrene; mehr Arbeitsspeicher je Dienst |

Schnittstellen, Topics, Experimente und Blöcke sind in beiden Varianten gleich.

## Zeitplan und Aufwand

| Datum | Meilenstein |
| --- | --- |
| 17.12. | erstes Treffen |
| 20.12. | Walking Skeleton: eine Zahlung läuft einmal durch, Smoketest grün |
| 23.12. | derselbe Stand in k3d |
| 27.12. | Entscheidungspunkt Kubernetes |
| 30.12. | Funktionsstopp, danach nur noch Experimente und Doku |
| 08.01. | interne Abgabe |
| 10.01.2027 | Abgabe mit den Vortragsfolien als PDF |

Geschätzt sind es 34 bis 44,5 Personentage, also etwa 7 bis 9 je Person; davon entfällt rund ein Drittel auf die Doku. Bei Verzug wird nach einer festen Reihenfolge gekürzt; Doku, Lasttest, Absturz- und Replay-Nachweis bleiben immer.
