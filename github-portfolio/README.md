# 👋 Hatef Ramezani — IT-Systemadministrator

[![LinkedIn](https://img.shields.io/badge/LinkedIn-Connect-0077B5?style=flat&logo=linkedin)](https://linkedin.com/in/hatef-ramezani)
[![Email](https://img.shields.io/badge/Email-Contact-D14836?style=flat&logo=gmail)](mailto:ramezanihatef14@gmail.com)
![Experience](https://img.shields.io/badge/Experience-15%2B%20Years-green?style=flat)
![Location](https://img.shields.io/badge/Location-Iran%20%7C%20Open%20to%20Germany-blue?style=flat)

---

## 🧑‍💻 Über mich / About Me

> IT-Systemadministrator mit über **15 Jahren Erfahrung** in der Administration komplexer Linux- und Windows-Infrastrukturen — zuletzt im klinischen Umfeld eines öffentlichen Krankenhauses.

**Ich suche eine Stelle als IT-Systemadministrator in Deutschland.**  
Deutschkenntnisse: **B2** | Verfügbar für: Vollzeit

---

## 🛠️ Technische Kenntnisse

| Bereich | Tools & Technologien |
|---|---|
| **Betriebssysteme** | Linux (RHEL, Ubuntu, Debian) · Windows Server 2012–2022 |
| **Virtualisierung** | VMware vSphere · Proxmox · Hyper-V |
| **Container** | Docker · Docker Compose · Nginx Reverse Proxy |
| **Monitoring** | Zabbix · Nagios |
| **Backup** | Veeam Backup & Replication |
| **Netzwerk & Security** | TCP/IP · VLANs · Firewall · HAProxy · VPN · Active Directory |
| **Skripting** | Bash · Python |

---

## 📁 Projekte in diesem Repository

### 🔒 [Backup Manager](./backup/backup-manager.sh)
Automatisiertes Backup-System für Linux-Server im klinischen Betrieb.
- ✅ SHA-256 Integritätsprüfung nach jedem Backup
- ✅ E-Mail-Alarmierung bei Fehlern
- ✅ Konfigurierbare Aufbewahrungsfristen
- ✅ Speicherplatz-Vorabprüfung

```bash
# Beispiel: Tägliches Backup um 02:00 Uhr
0 2 * * * /opt/scripts/backup-manager.sh
```

---

### 📊 [System Health Monitor](./monitoring/system-health-monitor.sh)
Echtzeit-Systemüberwachung mit Schwellenwert-basierter Alarmierung.
- ✅ CPU, RAM, Festplatte, Load Average
- ✅ Zabbix-Integration via `zabbix_sender`
- ✅ CRITICAL-Alerts per E-Mail
- ✅ Alle 5 Minuten via Cron ausführbar

```
====================================
 System Health Monitor — server01
 2026-06-09 08:00:01
====================================
[OK]       CPU: 23%
[OK]       Memory: 61%
[WARNING]  Disk /var: 78%
[OK]       Load Average: 1.2
====================================
Overall Status: WARNING
====================================
```

---

### 🐳 [Docker Stack — Monitoring & Management](./docker/docker-compose.yml)
Produktions-Stack für interne IT-Dienste mit Netzwerktrennung.

```
┌─────────────────────────────────────────┐
│           Internet / LAN                │
└──────────────┬──────────────────────────┘
               │ :80 / :443
        ┌──────▼──────┐
        │    Nginx    │  ← SSL-Terminierung & Reverse Proxy
        └──────┬──────┘
    ┌──────────┼──────────┐
    │          │          │
┌───▼───┐ ┌───▼───┐      │
│Zabbix │ │Porter-│  [Backend-Netz — kein Internetzugang]
│  Web  │ │ainer  │       │
└───┬───┘ └───────┘  ┌────▼─────┐
    │                │ Zabbix   │
┌───▼──────┐         │  Server  │
│ MySQL DB │◄────────┤          │
└──────────┘         └──────────┘
```

---

### 👥 [Active Directory User Sync](./automation/ad-user-sync.sh)
Bulk-Verwaltung von AD-Benutzerkonten über LDAP (Onboarding/Offboarding).
- ✅ CSV-gesteuert: mehrere Konten auf einmal anlegen oder deaktivieren
- ✅ Kein Klartext-Passwort im Skript (Umgebungsvariable)
- ✅ Vollständiges Logging für Audit-Trail

```csv
# Beispiel users.csv
action,username,firstname,lastname,department,role
create,j.mueller,Johann,Mueller,Radiology,Radiologist
create,s.schmidt,Sandra,Schmidt,ICU,Head Nurse
disable,old.account,,,,
```

---

## 🏆 Zertifizierungen

| Jahr | Zertifikat |
|---|---|
| 2020 | IT-Sicherheitsmanagement & Firewall-Administration |
| 2018 | VMware vSphere: Install, Configure, Manage |
| 2017 | LPIC-1 & LPIC-2 (Linux Professional Institute) |
| 2016 | MCSA – Windows Server |
| 2014 | CCNA (Cisco Certified Network Associate) |

---

## 💼 Berufserfahrung (Kurzübersicht)

| Zeitraum | Position | Unternehmen |
|---|---|---|
| 2019 – heute | IT-Systemadministrator | Ansarih Öffentliches Krankenhaus |
| 2018 – 2019 | IT-Spezialist | Industrieunternehmen (Metallbranche) |
| 2016 – 2018 | IT-Trainer & Spezialist | IT-Schulungszentrum |
| 2009 – 2016 | Systemadministrator | Gesundheitsministerium Iran |
| 2008 – 2009 | IT-Administrator | Infrastrukturmanagement |

---

## 📬 Kontakt

Ich freue mich über Ihre Nachricht — auf **Deutsch oder Englisch**.

📧 ramezanihatef14@gmail.com  
📍 Rudsar, Gilan, Iran — offen für Relocation nach Deutschland

---

*Alle Skripte sind für die öffentliche Weitergabe bereinigt — Hostnamen, IPs und Zugangsdaten wurden durch Platzhalter ersetzt.*
