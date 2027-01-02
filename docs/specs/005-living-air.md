# 005: Élő levegő
Állapot: a projektgazda kérte, a számok `JAVASLAT`
Jelenetek: game/scenes/zones/ mind a tíz jelenete

## Mit él át a játékos
A levegő sosem üres. A tűzből szikra pattan és füst száll, a lezúduló víz permetez és párolog, a padlón szakadozott köd kúszik, amelyet a közeli lámpák megfestenek.

## Szabályok
- Minden zónában van padlóköd és a teljes termet betöltő szálló részecske. Színük és mennyiségük a zóna adatfájljában van.
- Minden fáklya, kemence és égő polc szikrázik és füstöl. Minden kiömlő víz permetez és párásodik.
- A szikra és a csepp kocka, a füst és a pára durva képpontokból áll. Közvetlenül a szem előtt mindkettő eltűnik.
- A Vak bánya koromsötét marad: sok kristály van, de mindegyik gyenge. A köd csak a saját környezetükben színeződik el.

## Elfogadási feltételek
1. Ha bármelyik zóna felépül, akkor pontosan egy padlóköd van benne a zóna adatai szerint, és van a terem teljes hosszát betöltő részecske.
2. Ha egy zóna ködsűrűsége 0, akkor nincs padlóköd.
3. Ha a romok, a konyha és a könyvtár felépül, akkor a 6, 6 és 4 tűz mindegyikétől 2,2 m-en belül van szikra és füst.
4. Ha a csatorna felépül, akkor mind a 6 kiömlő víznél van permet és pára.
5. Ha a Vak bánya felépül, akkor legalább 30 kristályfény van benne, egyenként legfeljebb 1,0 erősséggel.
6. Ha egy részecskefelhő gyorsan vagy lefelé húzva repül, akkor a láthatósági doboza a teljes útját lefedi.
7. Ha bármelyik zóna 1920×1080 felbontáson fut a leggyengébb fejlesztői gépen (AMD Radeon 680M), akkor legalább 60 FPS.

## Emberi próba
- Elég dús-e a levegő, vagy valahol már zavarja a harcot?
- Hol látnátok át nehezen egy ellenfelet a köd miatt?

## Nem része
- Lépésre felverődő por, találat szikrái, hangok.

## Feladatok
#34, kész, a 7. feltétel mérése hiányzik.
