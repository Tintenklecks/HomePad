[English](../README.md) · [Deutsch](README.de.md) · [Français](README.fr.md) · **Italiano**

# HomePad per macOS

HomePad trasforma un iPad in un pannello per il Mac. Il server integrato resta nella barra dei menu. Sull’iPad basta Safari per consultare il meteo e il calendario, seguire le build o visualizzare le foto.

![Vista Oggi con dati di esempio](Heute.png)

## Installazione

Servono macOS 14 o successivo e Xcode con Swift 6.2 o successivo. La prima compilazione richiede una connessione Internet.

```sh
git clone https://github.com/Tintenklecks/HomePad.git
cd HomePad
swift test -c release -j 5
bash mac/build.sh
open dist/HomePad.app
```

L’app è firmata localmente e non autenticata da Apple. Per installarla, esci da HomePad e copia l’app da `dist` nella cartella Applicazioni. Apri una sola copia alla volta.

## Connessione e lingua

1. Fai clic sulla montagna nella barra dei menu. La lingua predefinita è l’inglese. Scegli **Settings & Plugins… → HomePad → Language → Italiano**.
2. Apri il [pannello locale](http://127.0.0.1:8787/). Controlla le autorizzazioni in **Accessi** e attiva la condivisione sulla rete privata. Mantieni il Mac attivo e connesso. HomePad usa l’interfaccia `en0` e una sottorete IPv4 privata /24.
3. Collega l’iPad alla stessa rete e apri in Safari l’indirizzo mostrato dal Mac. Se il nome locale non funziona, prova l’indirizzo IP con la porta 8787. Aggiungi la pagina alla schermata Home.
4. Sull’iPad scegli **Customize → Language → Italiano → Save**. Nelle [impostazioni web del Mac](http://127.0.0.1:8788/) puoi scegliere la lingua separatamente in alto a destra.

## Utilizzo

Con **Personalizza** scegli la schermata iniziale, il cambio automatico e i widget del dispositivo. Usa lo stesso indirizzo per mantenere le preferenze. Tocca il meteo per vedere le previsioni a sette giorni. Cerca una località o un codice postale in **Località meteo**. Gli articoli di SRF rimangono nella lingua originale.

In **Foto**, scorri a sinistra per passare alla foto successiva e tocca l’immagine per mostrare i comandi. L’apertura manuale sospende il cambio di vista. Per una cornice permanente, scegli Foto come schermata iniziale e disattiva il cambio automatico.

Sviluppo e Sistema mostrano gli assistenti di programmazione, Git, Xcode, Docker e le risorse del Mac. Casa riunisce attività, eventi, dati domestici e file locali. Attiva i plugin sul Mac.

## Privacy

Tutti i dispositivi della sottorete autorizzata possono leggere i widget attivi, le foto e le anteprime via HTTP senza autenticazione né crittografia. Usa solo una rete fidata e non esporre le porte su Internet. Le anteprime dei titoli e degli oggetti delle email sono facoltative. Autorizza solo plugin fidati, perché usano i tuoi permessi.

Per Apple Home crea un comando rapido di sola lettura chiamato `HomePad Status` che restituisca un valore come testo. Per Home Assistant usa HTTPS e un token a lunga durata salvato nel portachiavi del Mac. La [guida inglese](../README.md) descrive le fonti, i limiti e la risoluzione dei problemi.
