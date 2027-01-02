# Zónák

A zónák listáját, látványát, fényét és egyedi elemét a projektgazda elfogadta (2027-01-02). A nevek munkacímek. A három mélységre osztást és a három zónás útvonalat a [008-as specifikációval](../specs/008-room-generation.md) fogadta el. A közös stílus: [009](../decisions/009-festett-pixelstilus.md).

Minden zónának saját színei, saját faragása, saját fényforrása és egy csak rá jellemző veszélye van. Új zóna akkor kerül be, ha ez a négy megvan.

## Felső mélység
| # | Zóna | A játékban (JAVASLAT) | Látvány | Fény | Ami csak itt van |
|---|---|---|---|---|---|
| 1 | Benőtt romok | Overgrown Ruins | moha, okker faragás, indák | meleg fáklya | az indák elrejtik az ellenfelet |
| 2 | Elsüllyedt csatornák | Sunken Canals | penészzöld, rozsdás rács, fekete víz | visszatükröződő fény | a víz lassít, és valami mozog benne |
| 3 | Éhező konyhák | Hungry Kitchens | zsíros barna, rézüstök, húskampók | kemencék | tűz és forró zsír, de több növény terem |

## Középső mélység
| # | Zóna | A játékban (JAVASLAT) | Látvány | Fény | Ami csak itt van |
|---|---|---|---|---|---|
| 4 | Gótikus kripta | Gothic Crypt | korom, szürke, pókháló | kevés fáklya, nedves kő | a halottak felkelnek, ha zajt csapsz |
| 5 | Elégett könyvtár | Burnt Library | fekete fa, pergamen, hamueső | izzó lapok | a polcok égnek és leomlanak |
| 6 | Fagyott börtön | Frozen Prison | kékesfehér, vas, zúzmara | hideg holdfény | fagyott rabok, a tűz kiengeszteli őket |

## Alsó mélység
| # | Zóna | A játékban (JAVASLAT) | Látvány | Fény | Ami csak itt van |
|---|---|---|---|---|---|
| 7 | Csontkápolna | Bone Chapel | csontfehér, alvadt vér | gyertyatenger | az elesett ellenfelek csontjából új épül |
| 8 | Vak bánya | Blind Mine | fekete kő, lila kristály | csak a játékosok lámpája | eloltott lámpánál az ellenfél nem lát, de a játékos sem |
| 9 | Gyökérszív | Root Heart | hús és gyökér, sötétvörös | lüktető erek | maga a pálya él, a folyosók összehúzódnak |
| 10 | Fekete nap | Black Sun | hibátlan sötét kő, halvány arany faragás | egy fekete nap koronája | minden felé húz: a por, az árnyék és talán a játékos is |

## Útvonal
Egy futam három zónán vezet át: egy felső, egy középső és egy alsó. Boss után két ajtó közül lehet választani. A Fekete nap nélkül ez 3 × 3 × 3 = 27 útvonal.

A harmadik boss után a hős a Fekete nap kapujához ér. Ez csak a teljesen tiszta vagy a teljesen rothadt hősnek nyílik ki, két játékosnál az [endings.md](endings.md) szabálya dönt.

## Ami még nincs eldöntve
- **JAVASLAT:** minden nemzedék rátemette magát az előzőre, hogy elzárja, ami alatta volt. Lejjebb egyre régebbi bűnök vannak. Az már eldőlt, hogy a város a Fekete nap eltemetéséért épült lefelé ([bible.md](bible.md)).
- **Elvetve:** a tisztán fehér csarnok. Próba után bántotta a szemet (2027-01-02).

## Sorrend
Először az 1., a 4. és a 7. zóna látványa készült el: [003](../specs/003-zone-look.md). Utána a másik hété: [004](../specs/004-remaining-zones.md), ennek részletei `JAVASLAT` jelölésűek. Az egyedi veszélyek, az ellenfelek és a bossok külön specifikációt kapnak.
