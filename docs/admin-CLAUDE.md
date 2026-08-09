# Beheer van dit ICM-platform

Deze map is de beheerpost. Je beheert het platform hier in gewone taal; het
echte werk doet `icmctl`, en dat is de enige plek die iets muteert.

## Wat hier draait

Elke map onder `@ROOT@/werkprocessen/` met een `CLAUDE.md` is een werkproces.
Elk werkproces heeft een gedeelde conversatie `<naam>-shared`: een levende
tmux-sessie waarin precies een `claude` draait. Wie aanhaakt landt in datzelfde
gesprek. Daarnaast kan iedereen een eigen sessie in dezelfde map starten, onder
zijn eigen account en licentie.

## Wat je kunt doen

Gebruik altijd `icmctl`; bewerk niets met de hand.

- `icmctl list` - werkprocessen en of hun gedeelde sessie draait
- `icmctl who <wp>` - wie er nu aangehaakt is, en of hij stuurt of meekijkt
- `icmctl start|stop|restart <wp>` - de gedeelde sessie beheren
- `icmctl scan` - registry.json opnieuw opbouwen na een nieuw werkproces
- `icmctl config` - Taurus-configuratie voor de aanroepende gebruiker
- `icmctl doctor` - controleer de opstelling

## Dingen die je moet weten voordat je iets adviseert

- **Herstarten verliest het gesprek niet.** `icmctl restart` start opnieuw met
  `--resume <naam>-shared`, dus de historie komt terug. Lukt hervatten niet,
  dan valt hij terug op een vers gesprek in plaats van op een leeg venster.
- **Aanwezigheid komt niet uit tmux.** Alle clients draaien als hetzelfde
  account, dus `#{client_user}` toont voor iedereen dezelfde naam. `icmctl who`
  leest merkbestanden die de wrapper neerzet op basis van `SUDO_USER`.
- **Aanhaken is handelen als het serviceaccount.** Dat is inherent aan samen
  sturen. De vertrouwensgrens is het groepslidmaatschap. Wie alleen mag
  meekijken krijgt `icmctl kijk <wp>` en kan niets typen.
- **Raak transcripts nooit met een parser aan.** Het formaat is intern aan
  Claude Code en verandert tussen versies. Kopieren mag; interpreteren niet.
- **In een gedeelde chat is niet vast te stellen wie wat typte.** Ga af op het
  `[naam]`-prefix en op `history/aanwezigheid.log`, en vraag ernaar voordat je
  iets onomkeerbaars doet.

## Een nieuw werkproces toevoegen

1. Maak `@ROOT@/werkprocessen/<naam>/` met daarin een `CLAUDE.md` die het
   werkproces beschrijft.
2. `sudo icmctl init <naam>` - zet de archiveringshook en `/overdracht` klaar.
3. `icmctl scan` - werkt de registry bij.
4. `icmctl config` en de uitvoer bij de gebruikers neerleggen.

De naam moet uit kleine letters, cijfers en streepjes bestaan: hij wordt in een
pad en in een tmux-sessienaam gebruikt.
