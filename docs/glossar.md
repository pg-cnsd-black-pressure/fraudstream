# Glossar

Diese Begriffe gelten in Doku, Code-Kommentaren und Folien. Startliste aus `docs/konzept/Projektkonzept.md`; Block B5 pflegt das Glossar.

| Begriff in der Doku | Fachwort | Bedeutung |
|---|---|---|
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
| Fehler-Topic | Dead Letter Queue | Topic `payments-dlq` für Ereignisse, die der Detector nicht lesen kann |
| Gegendruck | Backpressure | Ein überlasteter Teil puffert, bremst oder lehnt ab, statt unterzugehen |
| Sprachvariante | Variante A / B | A: Java-Detector, sonst Python; B: alles Java mit Spring Boot |
