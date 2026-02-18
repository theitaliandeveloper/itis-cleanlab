# ITIS Pulizia PC

Script per pulire gli utenti dai PC scolastici.

## Come funziona
1. Lo script appena lanciato valuta se ha i permessi amministrativi, in caso negativo li richiede.
2. Una volta concessi i privilegi amministrativi definisce una lista di utenti da non eliminare (perchè di sistema o richiesti per fare l'accesso) e infine crea una lista con tutti gli utenti sul PC escludendo detti utenti
3. Dunque lo script va a elencare gli utenti che verranno eliminati e chiede conferma.
4. Data la conferma, gli account vengono eliminati dal PC assieme alle loro cartelle utente