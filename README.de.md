# Samsung Family Hub ins vorhandene Thread-Netz holen

[English](README.md)

Ein Samsung Family Hub kann Thread-Border-Router sein, startet aber ein eigenes Netz (`ST-TIZEN`). SmartThings kann ihn in dein vorhandenes Netz umziehen, verlangt dafür aber einen **einmaligen Passcode aus diesem anderen Netz**. Oft gibt es kein Gerät, das so einen Code anzeigt.

Dieses Repo erzeugt den Passcode. Ein vorübergehender [OpenThread-Border-Router](https://github.com/openthread/ot-br-posix) läuft mit **simuliertem Funk** auf deinem Rechner, bekommt die Zugangsdaten deines Netzes, gibt sie an den Kühlschrank weiter und wird danach gelöscht. **Ein Thread-Funkstick ist nicht nötig.**

## Funktioniert das?

| Was | Stand |
| --- | --- |
| Family Hub nimmt den Passcode an, holt die Zugangsdaten und wechselt das Netz | Hat am 23.12.2026 mit einem Kühlschrank und einem Apple-Thread-Netz geklappt. Der Router lief in einer Ubuntu-VM auf einem Mac. |
| Diese Skripte auf macOS (Apple-Chip) und Ubuntu 24.04 | Mit Wegwerf-Netz und Test-Client getestet, nicht mit einem Kühlschrank |
| Windows mit WSL2 | **Ungetestet.** Rückmeldungen willkommen. |
| Thread-Netze ohne Apple-Router | **Ungetestet** |
| Kühlschrank und vorhandene Router bilden ein gemeinsames Funknetz | Bestätigt: Eine Thread-Lampe im Apple-Netz führte den Kühlschrank als verbundenen Router, siehe [unten](#ist-es-wirklich-ein-gemeinsames-netz) |

## Das brauchst du

- Ein zweites Thread-Netz, in das der Kühlschrank soll. Ist seines dein einziges, bringt dir das hier nichts.
- Die Zugangsdaten dieses Netzes („Active dataset TLVs“). Home Assistant zeigt sie an.
- Die SmartThings-App mit eingerichtetem Kühlschrank.
- Einen Rechner im selben Netz wie der Kühlschrank: [Linux](docs/linux.md), [macOS](docs/macos.md) oder [Windows](docs/windows.md) (Anleitungen auf Englisch, die Befehle sind dieselben).

**Abkürzung:** Läuft in deinem Home Assistant die App „OpenThread Border Router“ ab 3.3.0, versuch es zuerst mit deren Weboberfläche. Laut [Changelog](https://github.com/home-assistant/addons/blob/master/openthread_border_router/CHANGELOG.md) kann sie Zugangsdaten per Passcode (ePSKc) teilen. Mit dem Kühlschrank ist das nicht getestet.

## Ablauf

1. **Zugangsdaten holen.** In Home Assistant: Settings → Thread → bevorzugtes Netz → Network information → **Active dataset TLVs** kopieren.
2. **Router starten** und Zugangsdaten laden: [Linux](docs/linux.md) · [macOS](docs/macos.md) · [Windows](docs/windows.md)
3. **In SmartThings:** Einstellungen → Thread-Netzwerk verwalten → Thread-Netzwerk vereinheitlichen → Einem anderen Netzwerk beitreten.
4. **Passcode erzeugen** mit `router.sh code` und innerhalb von 10 Minuten in der App eingeben.
5. **Warten.** Der Kühlschrank verband sich nach rund zwei Minuten und wechselte etwa fünf Minuten später das Netz.
6. **Prüfen**, ob der Netzname stimmt, mit `routers.py` oder auf der Thread-Seite von Home Assistant, danach `router.sh clean`.

> [!WARNING]
> Die TLV-Zeichenkette enthält den Schlüssel deines Thread-Netzes. Poste sie nie in Issues, Chats oder Screenshots.

## Ist es wirklich ein gemeinsames Netz?

Der Netzname zeigt nur, dass der Kühlschrank die Zugangsdaten hat. Ob Router ein gemeinsames Funknetz bilden, zeigt die **Partition**. Der getestete Kühlschrank meldet über mDNS aber eine **veraltete Partition**, auch nach einem Neustart. In `routers.py` sieht er deshalb getrennt aus, obwohl er es nicht ist.

Er war trotzdem im Netz: Eine Lampe in der Partition der Apple-Router hatte ihn 5 Sekunden vorher gehört und führte ihn als Router mit bestehender Verbindung. Auch die Rolle ist ein Hinweis: Allein in seiner Partition wäre er `leader`, nicht `router`.

Unterscheiden sich die Partitionen, frag also ein anderes Thread-Gerät. Öffne in Home Assistant bei der Matter-Integration die Netzwerkansicht („Network visualization“) und such nach Verbindungen zwischen Kühlschrank und deinen Thread-Geräten. Gibt es keine, starte den Kühlschrank neu oder stell ein Thread-Gerät mit Netzstrom dazwischen.

Wir empfehlen für den Kühlschrank **dasselbe Subnetz** wie für deine anderen Border-Router. Der Passcode klappte auch über zwei Subnetze, danach nutzten aber beide Seiten denselben IPv6-Bereich in getrennten Netzen. Das kann das Routing stören, beobachtet haben wir es bisher nicht.

## Mit Claude nutzen

Der Ordner [skills/samsung-family-hub-thread](skills/samsung-family-hub-thread) ist ein Skill für Claude Code. Kopiere ihn nach `~/.claude/skills/` und sag: „Hol meinen Family Hub in mein Thread-Netz.“

Fehlersuche und Technik stehen in der [englischen Fassung](README.md#how-it-works).

Inoffizielles Projekt ohne Verbindung zu Samsung, Apple, Home Assistant oder OpenThread. Nutzung auf eigenes Risiko. Thread-Geräte, die direkt am Kühlschrank hängen, musst du nach dem Wechsel eventuell neu verbinden. [MIT-Lizenz](LICENSE).
