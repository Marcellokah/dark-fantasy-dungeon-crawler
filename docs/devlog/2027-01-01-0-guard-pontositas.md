# Pontosabb védőhook (#0)
Dátum: 2027-01-01

**Mi készült el:** a hook soronként vizsgálja a parancsokat, és main ágról is enged más ágat feltölteni. Bekerült a két fejlesztő a CODEOWNERS fájlba, és a rejtett e-mail cím beállítása a telepítési leírásba.

**Miért így:** a repó feltöltésekor a hook többször tévesen állított meg engedélyezett parancsot.

**Ismert hiányok:** a hook szöveget vizsgál, ezért véletlen hibát fog meg, szándékos megkerülést nem.
