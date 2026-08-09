# Werkproces: voorbeeld

Deze map IS het werkproces. Wat hier staat is de context waarmee elke agent
start, of dat nu de gedeelde chat is of iemands eigen sessie. Vervang de tekst
hieronder door je eigen proces; de structuur is wat telt.

## Wat dit werkproces doet

Beschrijf in twee of drie zinnen waar dit proces over gaat, voor wie, en wat
"klaar" betekent. Wees concreet: paden, systemen, ticketnummers. Dit is wat een
agent leest voordat hij iets doet.

## Gedeeld of prive

Dit werkproces heeft een gedeelde conversatie: `voorbeeld-shared`. Iedereen die
daar binnenkomt landt in hetzelfde gesprek, ziet wat collega's eerder deden, en
stuurt dezelfde agent. Onderin het venster staat wie er nog meer in de room zit
en wie als laatste typte.

Wil je iets uitproberen zonder dat gesprek te vervuilen, start dan een eigen
sessie in deze map. Die draait onder jouw account, op jouw licentie, met een
eigen transcript - maar met dezelfde context uit dit bestand.

## Zet je naam voor je bericht

In de gedeelde chat typt iedereen in hetzelfde invoerveld. Het transcript kent
daardoor maar een stem: technisch is niet vast te stellen wie wat intypte.

Begin je bericht daarom met je naam tussen blokhaken:

```
[anna] loop de configs na op TLS-instellingen
```

Als dat ontbreekt en het is niet duidelijk wie er praat, **vraag ernaar**
voordat je iets uitvoert dat niet triviaal terug te draaien is. Neem de naam
over in wat je naar `history/` schrijft.

## Historie - verplicht

Voordat je een werksessie afsluit, schrijf je een overdrachtsnotitie. Gebruik
`/overdracht`; die kent de indeling. Kort: wat is er gedaan (met paden), wat
staat er open, en waar moet de volgende persoon op letten.

Schrijf voor iemand die er niet bij was. De ruwe transcripts in `history/raw/`
worden automatisch bewaard, maar die zijn voor naslag - niemand leest een
transcript terug om te weten waar hij moet beginnen. In
`history/aanwezigheid.log` staat wie er wanneer in de room zat.

## PRIKBORD.md - als er meerdere agents tegelijk werken

Werkt er meer dan een agent in deze map (de gedeelde chat plus iemands eigen
sessie, of twee eigen sessies), gebruik dan `PRIKBORD.md` om elkaar bij te
werken. Dat is de enige plek waar agents elkaar kunnen bereiken: ze delen geen
gesprek, ze delen deze map.

- **Lees het prikbord voordat je aan een taak begint.** Iemand kan er al mee
  bezig zijn.
- **Claim wat je oppakt**, met naam en tijd, en haal het weg als je klaar bent.
- **Voeg toe, herschrijf niet.** Een regel van iemand anders laat je staan.
- Wat af is verhuist naar een notitie in `history/`; het prikbord blijft kort.

Bestaat het bestand nog niet, maak het dan aan met deze kop:

```markdown
# Prikbord - voorbeeld

Korte, actuele berichten tussen agents die nu in deze map werken.
Wat af is gaat naar history/.
```
