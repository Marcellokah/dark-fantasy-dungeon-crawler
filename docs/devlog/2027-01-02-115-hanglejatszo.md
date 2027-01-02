# Hanglejátszó változatokkal és felső határral (#115)
Dátum: 2027-01-02

**Mi készült el:** közös lejátszó a világ hangjainak (`Sounds`). Egy hangnak több változata lehet, ugyanaz nem szól kétszer egymás után, és a hangmagasság ±5%-ot mozog. Egyszerre legfeljebb 32 hang szól: ha több kellene, a legtávolabbi marad el, a játékos saját hangja soha.

**Miért így:** egyetlen, mindig betöltött lejátszó kell, mert a 32-es határ az egész játékra szól. Elvetettük, hogy minden szereplő saját lejátszót kapjon: akkor senki nem látná az összes hangot. A „koszolás” (recésítés és tompítás) a World hangcsatornán van, egy helyen állítható, és a menü hangjait nem érinti.

**Mit vett észre a QA, és hogyan javítottuk:** két komoly hibát talált. Közelről a halkítás nem hallatszott, a hang a végén hirtelen elvágódott: most a térbeli hang felső korlátja is csökken vele. Szünet közben a lejátszó elfelejtette a szóló hangokat: most addig tartja számon őket, amíg tényleg véget nem érnek. Kimaradt néhány teszt is, ezek elkészültek. A második körben kiderült, hogy a javítás új hibát hozott: ha egy hang a határ miatt elmaradt, a lejátszó megszólaltnak vette, és így ismétlődhetett egy változat. Most csak a tényleg megszólaló hang számít. A harmadik kör hibát nem talált.

**Ismert hiányok:** a játékban még semmi nem használja, a hangfájlok a #116-tal jönnek. A koszolás erőssége (0,15 torzítás, 7000 Hz-es tompítás) kiinduló érték, füllel kell beállítani. Az erőforrás-ellenőrző is változott, hogy ismerje a mindig betöltött lejátszó nevét. Jelenetváltáskor a jelenetnek kell hívnia a `Sounds.stop_all()` függvényt.

## Patch notes
- Internal: Groundwork for sound effects: varied sounds and a limit on how many play at once.
