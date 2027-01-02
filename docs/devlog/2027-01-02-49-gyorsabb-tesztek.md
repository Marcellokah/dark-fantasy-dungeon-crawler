# Gyorsabb tesztek és párhuzamos próbarontás (#49)
Dátum: 2027-01-02

**Mi készült el:** a `tools/mutate.mjs` ideiglenes másolatokban, egyszerre legfeljebb négyet futtatva rontja el a kódot, és kiírja, melyik rontást kapták el a tesztek. A teljes teszt nyolc fájlt futtat egyszerre, és minden tesztfájl saját mentésmappát kap.

**Miért így:** a mérés szerint egy átlagos QA-kör 6,3 perc, ebből kb. 200 másodperc próbarontás volt, egyesével. Nyolc rontás 96 helyett 40 másodperc, a teljes teszt 21 helyett kb. 17. Ellenőrzést nem hagytunk el.

**Mit vett észre a QA, és hogyan javítottuk:** egy futás közbeni „parse error” üzenet miatt az elkapott rontás érvénytelennek látszott. Ha egy lista ugyanazt a fájlt kétféle kis- és nagybetűvel írta, a másolat rontott maradt. A külön mentésmappa átadását nem védte teszt. Mind javítva.

**Ismert hiányok:** a rontásokat továbbra is a QA találja ki, az eszköz csak futtatja őket. Új fájlt vagy képet nem tud hozzáadni.

## Patch notes
- Internal: Quality checks run faster, and two branches can be tested at the same time.
