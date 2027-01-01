# Pontosabb védőhook, működő jóváhagyási kapu (#0)
Dátum: 2027-01-01

**Mi készült el:** a hook soronként vizsgálja a parancsokat, és main ágról is enged más ágat feltölteni. Bekerült a két fejlesztő a CODEOWNERS fájlba, és a rejtett e-mail cím beállítása a telepítési leírásba.

A human-gate a CI után indul.

**Miért így:** a GitHub publikus repóban tiltja a `pull_request_target` eseményt, a tiltást pedig nem akartuk lazítani. Emellett a repó feltöltésekor a hook többször tévesen állított meg engedélyezett parancsot.

**Ismert hiányok:** a hook szöveget vizsgál, ezért véletlen hibát fog meg, szándékos megkerülést nem.
