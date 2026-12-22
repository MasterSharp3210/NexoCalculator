# Guida alla Compilazione e Sideload su iOS/iPadOS

Questa guida spiega come trasformare i file sorgente Objective-C dell'app Calcolatrice (`CalcEngine`, `CalculatorViewController`, `AppDelegate`, `main.m`) in un pacchetto installabile (`.ipa`) e come installarlo sul tuo dispositivo tramite **sideload**.

---

## 1. Struttura del Progetto e Compilazione in `.ipa`

Il codice fornito è una classica app **UIKit in Objective-C** senza Storyboard (tutta la UI è scritta da codice in `CalculatorViewController.m`). Per poterla installare su iPhone o iPad con un loader, devi prima compilarla in un file `.ipa`.

### Metodo A: Tramite macOS e Xcode (Consigliato)

1. Apri **Xcode** e crea un nuovo progetto: `iOS` -> `App`.
2. Imposta:
   * **Interface**: `Storyboard` (verrà poi ignorato)
   * **Language**: `Objective-C`
   * **Product Name**: es. `CalcApp`
3. Rimuovi `ViewController.h`, `ViewController.m` e `Main.storyboard` (opzionale, ricorda nel caso di togliere la voce *Main storyboard file base name* in `Info.plist` o *UIKit Main Storyboard File Base Name* nei Build Settings).
4. Aggiungi i tuoi file al progetto:
   * `CalcEngine.h` / `CalcEngine.m`
   * `CalculatorViewController.h` / `CalculatorViewController.m`
   * `AppDelegate.h` / `AppDelegate.m`
   * `main.m`
5. Assicurati di eliminare `SceneDelegate.h`/`.m` se il progetto lo include, poiché `AppDelegate.m` gestisce direttamente `self.window` senza scene.
6. **Esportazione dell'IPA senza firma (Unsigned IPA):**
   * Imposta come target `Any iOS Device (arm64)`.
   * Premi `Product` -> `Build` (`Cmd + B`).
   * Nel menu `Product` -> `Show Build Folder in Finder`, vai in `Products/Release-iphoneos/` (o `Debug-iphoneos/`).
   * Troverai `CalcApp.app`. Crea una cartella chiamata esattamente **`Payload`**, sposta `CalcApp.app` dentro `Payload`, comprimila in un file `.zip` e rinomina l'estensione da `.zip` a **`.ipa`**.

### Metodo B: Tramite GitHub Actions (Senza Mac)

Se usi Windows o Linux, puoi caricare i file su un repository GitHub insieme a un progetto Xcode base (o un `Makefile` per **Theos**) e usare un workflow macOS per generare l'`.ipa` automaticamente.

---

## 2. Come fare il Sideload (Installazione tramite Loader)

Una volta ottenuto il file `CalcApp.ipa`, scegli uno dei seguenti strumenti per firmarlo e installarlo sul dispositivo.

### 1. Sideloadly (Windows & macOS) - *Più semplice*

Ideale per installazioni rapide tramite cavo USB o Wi-Fi.

1. Scarica e installa [Sideloadly](https://sideloadly.io/) (su Windows installa anche iTunes e iCloud non dal Microsoft Store).
2. Collega il tuo iPhone/iPad al computer e autorizza il computer ("Autorizza").
3. Apri Sideloadly, trascina `CalcApp.ipa` nell'icona IPA.
4. Inserisci il tuo **Apple ID** (è consigliato un account secondario).
5. Clicca su **Start** e inserisci la password/codice 2FA se richiesto.
6. Sul dispositivo vai in: `Impostazioni` -> `Generali` -> `VPN e gestione dispositivi` e **autorizza lo sviluppatore** (la tua email).
7. *Nota:* Con un Apple ID gratuito l'app dura **7 giorni**, poi va ri-firmata (Sideloadly può farlo automaticamente in Wi-Fi).

### 2. AltStore / SideStore (Windows, macOS & On-Device) - *Più comodo per il rinnovo*

* **AltStore** richiede un PC acceso nella stessa rete Wi-Fi per rinnovare automaticamente l'app ogni 7 giorni.
* **SideStore** (fork di AltStore) permette di rinnovare l'app direttamente dal dispositivo usando solo una VPN locale (WireGuard/StosVPN), senza bisogno del PC dopo la prima installazione.

Procedura rapida:

1. Installa AltServer sul PC e installa AltStore (o SideStore) sul telefono.
2. Trasferisci `CalcApp.ipa` sul dispositivo (via AirDrop, iCloud, Telegram, ecc.).
3. Apri AltStore/SideStore -> scheda **My Apps** -> tocca **`+`** in alto a sinistra e seleziona `CalcApp.ipa`.

### 3. TrollStore (Solo versioni iOS compatibili) - *Permanente*

Se il tuo dispositivo è su una versione di iOS compatibile con TrollStore (es. iOS 14.0 – 16.6.1 / 17.0 a seconda del chip):

1. Condividi il file `CalcApp.ipa` direttamente con **TrollStore**.
2. Tocca **Install**.
3. L'app verrà installata con **firma permanente** (non scade mai dopo 7 giorni e non occupa uno dei 3 slot di sideload).

---

## 3. Note Tecniche sul Codice e Comportamento su iOS

Analizzando i file sorgente prima di compilare, tieni presente questi dettagli:

* **Layout / Dimensioni:** In `CalculatorViewController.m`, i font e le altezze (`displayContainer` alto `155pt`, font display `78pt`, margini laterali `24pt`) sono ottimizzati molto bene per **iPad** o iPhone in modalità larga/orizzontale. Su iPhone piccoli in verticale la griglia scientifica (8 colonne) potrebbe risultare stretta.
* **Compatibilità API:** Viene usato `safeAreaLayoutGuide` (iOS 11+) e `UIAlertControllerStyleActionSheet` con `popoverPresentationController` già configurato correttamente per non crashare su iPad.
* **Stato:** Il `Converter` usa `UISegmentedControl` con `.tintColor` (su iOS 13+ è consigliabile `selectedSegmentTintColor` se vuoi mantenere il verde `#7FBA00` come sfondo della selezione attiva).
* **Modalità Sviluppatore (iOS 16+):** Se fai sideload su iOS 16 o superiore, ricorda di attivare `Impostazioni` -> `Privacy e sicurezza` -> **Modalità sviluppatore** e riavviare il dispositivo prima di aprire l'app.

---

## 4. Risoluzione Problemi Comuni

| Problema | Soluzione |
| :--- | :--- |
| **"App non disponibile / Impossibile verificare"** | Vai in *Impostazioni > Generali > VPN e gestione dispositivi* e premi *Autorizza* con connessione internet attiva. |
| **Limite 3 app raggiunto** | Con un account Apple gratuito puoi avere massimo 3 app firmate attive contemporaneamente (incluso AltStore/SideStore). |
| **Schermata nera all'avvio** | Controlla che il file `Info.plist` non punti a un `Main.storyboard` inesistente e che `AppDelegate` sia impostato come entry point in `main.m`. |
| **Sideloadly si blocca su "Installing"** | Controlla che il cavo USB sia collegato bene, che lo schermo dell'iPhone sia sbloccato e che non ci siano popup di autorizzazione aperti. |