# 🎩 TopNotch Shuffle

**TopNotch Shuffle** è un'applicazione nativa per macOS che unisce il mascheramento della notch (stile TopNotch) a un motore integrato di **shuffle automatico degli sfondi**, risolvendo il noto conflitto con le impostazioni di sistema di macOS.

---

## 🧐 Il Problema: Perché TopNotch si disattiva con lo Shuffle di macOS?

Quando imposti lo shuffle dei wallpaper dalle *Impostazioni di Sistema* di macOS:
1. Il demone interno di macOS (`wallpaperagent`) cambia periodicamente l'immagine del desktop attingendo direttamente dai file originali senza barra notch.
2. Questa operazione sovrascrive continuamente l'immagine modificata da TopNotch.
3. TopNotch non può intercettare in anticipo la coda di shuffle interna del sistema operativo e finisce per disattivarsi, sfarfallare o perdere la barra nera a ogni cambio sfondo.

### ✨ La Soluzione di TopNotch Shuffle

**TopNotch Shuffle gestisce sia lo shuffle che il rendering della barra nera in un'unica applicazione nativa:**
- Gestisce autonomamente il timer di shuffle (ogni 1m, 5m, 15m, 1h, al risveglio dal sonno, ecc.).
- **Prima** di impostare qualsiasi sfondo sul desktop, ne calcola la risoluzione nativa del display e disegna:
  - La **barra nera** che si fonde perfettamente con la notch fisica del MacBook e rende scura la menu bar.
  - Gli **angoli superiori arrotondati** con curvatura regolabile, identici al profilo curvo delle cornici del MacBook.
- Applica lo sfondo elaborato a livello di sistema: **la notch rimane perennemente invisibile e lo shuffle funziona senza interruzioni!**

---

## 🚀 Caratteristiche Principali

- **Mimetizzazione Notch**:
  - Barra nera pura (`#000000`) allineata all'altezza esatta della safe area e della menu bar.
  - Arrotondamento degli angoli superiori dello schermo sotto la barra nera (raggio regolabile 6–24 pt, default 12 pt).
  - Rilevamento automatico degli schermi dotati di notch fisica.
  - Opzione per applicare la barra nera solo allo schermo integrato o anche ai monitor esterni.
  - Modalità di adattamento: *Riempi schermo (Fill)*, *Adatta (Fit)* o *Centrato*.

- **Motore di Shuffle Flessibile**:
  - Scegli qualsiasi cartella di immagini (predefinita su `~/Desktop/wallpapers` o `~/Pictures`).
  - Supporto a tutti i formati immagine moderni: PNG, JPG, JPEG, WebP, HEIC, TIFF.
  - Supporto per la scansione ricorsiva delle sottocartelle.
  - Intervalli configurabili: 1 min, 5 min, 15 min, 30 min, 1 ora, 2 ore, 6 ore, 12 ore, 24 ore (giornaliero).
  - Modalità Casuale (senza ripetizioni fino a ciclo completato) o Sequenziale.
  - **Shuffle al Risveglio**: cambia sfondo ogni volta che apri il coperchio del MacBook o risvegli il Mac.

- **Interfaccia Utente & Menu Bar**:
  - Icona dedicata nella barra dei menu con menu rapido contestuale.
  - Pulsanti rapidi *Prossimo Sfondo* e *Sfondo Precedente*.
  - Switch immediati per attivare/disattivare la barra notch, gli angoli curvi o lo shuffle.
  - Visualizzazione del nome dello sfondo attivo con comando rapido *Mostra nel Finder*.
  - Finestra Impostazioni moderna in SwiftUI con:
    - **Galleria Sfondi**: griglia visiva di tutti i wallpaper con badge "In Uso", ricerca per nome e anteprime ad alta efficienza.
    - **Anteprima dal Vivo**: simulazione a video del MacBook con notch e angoli in tempo reale.
    - **Rilevamento Schermi**: panoramica dei display collegati con risoluzione e stato notch.
    - **Rilevatore di Conflitti**: avvisa se l'app originale TopNotch è attiva e consente di chiuderla con un clic.

- **Scorciatoie da Tastiera**:
  - `⌥ ⌘ →` : Passa al prossimo sfondo (*Shuffle Now*)
  - `⌥ ⌘ ←` : Torna allo sfondo precedente
  - `⌘ ,` : Apri Galleria & Impostazioni
  - `⌘ Q` : Esci dall'applicazione

- **Avvio al Login**:
  - Supporto nativo a `SMAppService` di macOS per avviarsi silenziosamente all'accensione del Mac.

---

## 🛠️ Come Avviare o Installare

### 1. Avvio Immediato
L'applicazione è già compilata e pronta nella cartella del progetto:
```bash
open "TopNotch Shuffle.app"
```

### 2. Installazione nelle Applicazioni
Per spostarla nella cartella standard `/Applications`:
```bash
cp -R "TopNotch Shuffle.app" /Applications/
```

### 3. Ricompilazione dai Sorgenti
Se desideri ricompilare il codice o creare una nuova build:
```bash
./scripts/build_app.sh
```

---

## 💻 Requisiti di Sistema
- **macOS**: 13.0 (Ventura) o superiore (ottimizzato e testato per macOS 14 Sonoma e macOS 15 Sequoia).
- **Architettura**: Apple Silicon (M1, M2, M3, M4) e Intel Mac.
