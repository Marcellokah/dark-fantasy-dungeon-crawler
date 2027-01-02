# Az első három zóna látványa (#28)
Dátum: 2027-01-02

**Mi készült el:** egy mintaterem a Benőtt romokhoz, a Gótikus kriptához és a Csontkápolnához (`game/scenes/zones/`). Egy zóna színei, faragása, növényzete és fénye egyetlen adatfájlban van (`game/assets/zones/`), új zóna látványához nem kell új kód.

**Miért így:** a textúrák az adatokból készülnek indításkor, ezért tíz zóna sem igényel tíz kézzel rajzolt készletet. A durva képernyőpixel külön réteg, így a feliratok élesek maradnak. A Csontkápolna a prototípusban még fáklyás volt, a zónaterv szerint most gyertyák és csontcsillárok világítják.

**Mit vett észre a QA, és hogyan javítottuk:** a képernyőpixel tesztje hibás kódnál is zöld maradt, most valódi átméretezést ellenőriz. A fali oszlopok szilárdak lettek, a gyertyák nem lebegnek, a falkövek nem fedik egymást, a köd és a fénynyaláb a zóna adatai közé került.

**Ismert hiányok:** a szereplők és a főmenü még a régi stílusban vannak. A zónák egyedi veszélyei, ellenfelei és valódi pályái külön feladatok. A sebesség csak RTX 4060-on van megmérve, a leggyengébb fejlesztői gépen (Radeon 680M) nincs.
