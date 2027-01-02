# 008: Automatikus review kézi jóváhagyás helyett
Dátum: 2027-01-02 · Döntötte: Marcellokah · Felváltja: [003](003-merge-kockazat-szerint.md)

**Helyzet:** a két fejlesztő folyamatosan hívásban dolgozik, és ismeri egymás munkáját. A kézi jóváhagyás csak lassított.

**Döntés:** minden PR-t két független agent néz át. Ha átengedik, a PR magától bekerül. Ember csak akkor kell, ha 3 javítókör után is hibás.

**Elvetett lehetőségek és okuk:** AI futtatása a GitHubon: megosztott kulcs és külön költség kellene hozzá.

**Következmény:** történet, látvány, egyensúly és maga az automatizálás is bekerülhet úgy, hogy a másik fejlesztő nem látta. A review a fejlesztő gépén fut, a GitHub csak a rögzített eredményt látja. Bármelyik fejlesztő megállíthat egy PR-t, ha változtatást kér.
