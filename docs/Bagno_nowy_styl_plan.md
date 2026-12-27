# Bagno: plan przejścia na nowy styl (kształty, rośliny, stwory)

Stan na 2026-12-22. **Plan zaakceptowany przez autora, razem z propozycjami z punktu 9. Szkice roślin i całego kadru (`marsh_new_1b_sizes.jpg`, `marsh_new_1c_giants.jpg`, `marsh_new_3b_frame.jpg`) są zaakceptowane 2026-12-22. Nowe malowanie jest wpięte pod `look=new` i zaakceptowane 2026-12-22; w zwykłej grze włączy się dopiero po akceptacji całej krainy. Szkic 2, lądowisko, też jest zaakceptowany (2026-12-22, bez zmian).** Styl opisuje [Styl_graficzny.md](Styl_graficzny.md), a niebo, światło, mgłę i wspólne cieniowanie [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md) (punkt 6). Ten plik mówi tylko o części agenta bagna.

Oznaczenia: **[Z]** zmierzone w kroku 0, **[K]** sprawdzone w kodzie lub pliku, **[P]** szacunek albo propozycja. Na potrzeby planu nic nie uruchamiano. Wygląd oceniałem z `look_0_marsh_before_after.jpg`, `chars_0_lineup_marsh.png` i kadru `MA_M.jpg`, resztę z kodu i starszych zrzutów.

## 1. W skrócie

- Niebo, tarcza i kurhan już pasują do kadru. **Najbardziej odstaje przód kadru:** prawie czarna ziemia i cienka trawa jak igły.
- Główna zmiana: **mniej rzeczy, każda większa**. Trawa szeroka, pnie krzywe i grube, wierzby z dużymi liśćmi, wielkie różowe kwiaty.
- Prawie wszystkie rośliny robi już kod (`scripts/world/detail_gen.gd`), więc nowe kształty powstają bez Blendera [K].
- Układ mapy, kolizje, zasady i miejsca walki zostają.
- Bagno ma 15–17,3 ms przy limicie 16,7 [Z]. Moje zmiany mają dać ok. 0,5–2 ms zysku [P]. Do celu 15 ms potrzebna jest jeszcze decyzja o odbiciach w wodzie.
- Pierwsze trzy szkice da się zrobić, zanim skończy sesja „Wspólny wygląd”.

## 2. Spis: co widać na bagnie

Oceny: **zostaje**, **przemalować** (kształt dobry), **od nowa** (nowy kształt), **usunąć**.

### Rośliny i drzewa

| Rzecz | Ocena | Powód |
|---|---|---|
| Turzyce `tussock_a`, `tussock_b` | **od nowa** | cienkie źdźbła jak igły; największa różnica względem kadru |
| Sucha trawa kurhanu `tussock_dry` | **od nowa** | to samo; na kurhanie ma być jaśniejsza i niższa |
| Trzciny z pałkami `reeds` | **od nowa** | pałki są w kadrze, ale grubsze i rzadsze. Dziś to drobna kratka |
| Kwiaty Honeybell | **od nowa** | akcent krainy ma dziś kilka centymetrów. Uprawa na farmie to osobny model, nie ruszam jej |
| Wrzosy `heather_a`, `heather_b` | **usunąć** | drobnica z ziemskim wyglądem; zastąpią je kwiaty akcentu i większe plamy na ziemi |
| Lilie `lily_a`, `lily_b` | **przemalować**, większe i rzadsze | duży płaski liść już pasuje, przeszkadza drobny kwiat |
| Pnie Blackroot (3 wysokości) | **od nowa** | proste słupy jak maszty; mają być krzywe i grube |
| Brody mchu na Blackroot | **od nowa** | dziesiątki nitek; wystarczy kilka szerokich strzępów |
| Martwe drzewa `gnarl` | **przemalować**, grubsze gałęzie | najlepsza sylwetka na mapie, prawie jak w kadrze. Końcówki gałęzi za cienkie |
| Wierzby `weeper_a`, `weeper_b` | **od nowa** | zasłona z cienkich pasów i drobnych kropek; w kadrze są wielkie liście i kilka dużych kropli |
| Kolana pni `knees`, kłody `log_marsh` | **przemalować**, prostsze i grubsze | dobre jako duże bryły na brzegu |

### Olbrzymy i miejsca

| Rzecz | Ocena | Powód |
|---|---|---|
| Mire Titan: pień, konary | **przemalować** | to jest „coś olbrzymiego” z zasad stylu. Po konarach się chodzi, więc kształt i dane kolizji zostają |
| Mire Titan: liście | **od nowa** | setki małych płatków; ok. 150 tys. trójkątów na cały model drzewa [K] |
| Korzenie-mosty | **przemalować** | gruby łuk jest wprost z kadru. Kolizja powstaje z tej samej linii, więc jej nie zmieniam |
| Blizny | **przemalować** | różowy akcent jak w kadrze; krótsze i grubsze zamiast długich, łamanych linii |
| Huby (droga na drzewo) | **przemalować** | czytelne, ale cienkie. Górna powierzchnia i kolizja zostają |
| Pnącza | **od nowa** | mniej, grubsze, z dużą kroplą na końcu |
| Kościany Kurhan: wzgórze | **zostaje** kształt, kolor ze wspólnej ziemi | układ poziomu |
| Żebra, kręgi, czaszka | **przemalować** | żebra mają rytm jak w kadrze; jasna krawędź i dwa odcienie zamiast plamek |
| Gniazdo Bonepickera | **od nowa** | 170 cienkich patyków; wystarczy ok. 25 grubych gałęzi i kilka wielkich kości |
| Pnie i kości przy arenie | **przemalować** | proste i czytelne |
| Góry i wielka muszla na horyzoncie | nie moje | wspólne góry prowadzi „Wspólny wygląd”; muszla świetnie pasuje, proszę ją zostawić |

### Ziemia, woda i powietrze

| Rzecz | Ocena | Powód |
|---|---|---|
| Kształt terenu | **zostaje** | układ poziomu |
| Ziemia `marsh_floor` | **przemalować** | dziś drobny szum i prawie czerń; potrzebne 2–3 wielkie plamy i jaśniejsze miejsca wokół dróg |
| Jeziorko błota w arenie `marsh_mud` | **przemalować** | musi się różnić od wody, bo tam atakuje Bogmaw |
| Woda `marsh_water` | **przemalować** | gładka głębia dobra, rzęsa zbyt drobna |
| Rzęsa | **od nowa** (w shaderze wody) | duże, okrągłe placki z miękkim brzegiem. Oznacza płyciznę, więc jej zasięg zostaje ten sam |
| Linia brzegu w kolorze akcentu | **zostaje**, spokojniejsza | pomaga czytać brzeg |
| Tęczowy kożuch nad Bog Iron | **przemalować** | znak zasobu; ma odstawać, ale być jedną dużą plamą |
| Ogniki i świetliki | **przemalować** | ogników 18, bez zmian; świetliki większe i rzadsze |

### Stwory

Zasady, zdrowie i zasięgi zostają. Autor 2026-11-30 przyjął kierunek „obce, nie ziemskie” ([Postacie_plan.md](Postacie_plan.md)), ale `Styl_graficzny.md` każe zostawić projekty stworów. Dlatego rozdzielam to na dwa etapy: teraz tylko czytelność, a nowe ciała po decyzji autora (pytanie 1).

| Stwór | Teraz | Później, przyjęty szkic |
|---|---|---|
| Puffer Frog | **przemalować**: jaśniejszy brzuch i worki; dziś ginie z 15 m | pęcherz na jednej nodze, ok. 1,4 m |
| Razorwing | **przemalować**: grubsze skrzydła i pasy ostrzegawcze | wirnik z jednym okiem |
| Stilt Shoebill | **przemalować**: grubsze nogi | trójnóg z wabikiem |
| Bog Basilisk | **przemalować**: grubsze nogi, mniej kolców | ślizgacz z koroną oczu |
| Pijawki | **przemalować**: jaśniejszy pasek i ślad na wodzie | brak szkicu |
| Bonepicker | **przemalować**: duże grupy piór zamiast setek małych | brak szkicu; dziś to po prostu sęp |
| Bogmaw Elder | **przemalować**: mniej płyt i zębów, każdy większy | paszcza z płatów (sam opis, bez szkicu) |

Żaden stwór bagna nie jest jeszcze w tabeli czułych punktów [K, `Wrogowie_zasady.md`]. Miejsca zaproponuję razem z nowymi ciałami, a trafienia krytyczne włącza sesja „Walka”.

### Reszta

| Rzecz | Ocena | Powód |
|---|---|---|
| Lądowisko, latarnia, słup światła | **od nowa** | wspólne dla czterech wypraw, punkt 6 |
| Zatopiona skrzynia, błotne wysepki w walce z Bogmawem | **przemalować** | czytelne; wysepka dostanie nową trawę sama, bo używa tego samego modelu |
| Znajdźki bagna (Bog Iron, Toxin Gland, Old Bones, ząb, projekt) | **przemalować** | prosty kształt i jeden mocny kolor |
| Dziki krzew Voidberry | robi farma | ten sam model co uprawa |

## 3. Nowe kształty i liczby

Wspólna zasada: każdy kształt oceniamy najpierw jako **czarną plamę** z odległości 5, 30 i 100 m.

„Dziś” to liczby z kodu. Kęp i prób nie da się przeliczyć na dokładną liczbę sztuk bez uruchomienia gry; zrobi to krok 0.

| Rzecz | Nowy kształt | Dziś na mapie [K] | Cel [P] | Gdzie |
|---|---|---|---|---|
| Trawa | kępa 6–8 szerokich, wygiętych liści, każdy 6–10 cm szeroki, jasny koniec. Trzy wielkości: niska, do kolan, duża na przód kadru | 1330 skupisk + brzeg z 26 000 prób | **połowa sztuk**, każda ok. 1,8 raza szersza | `detail_gen.gd`, `marsh_details.gd` |
| Trawa kurhanu | te same liście, krótsze i jaśniejsze | 220 skupisk | ok. 110 | jak wyżej |
| Pałki | 3–5 grubych łodyg w kępie, gruba pałka u góry, bez cienkich listków | 700 skupisk + brzeg | ok. 60% mniej; **gęsto tylko przy łęgach pijawek** | jak wyżej |
| Kwiat akcentu | 1–3 grube łodygi z jednym szerokim kloszem 25–40 cm, wysokość 0,5–1 m, świeci tylko brzeg klosza | 240 skupisk | ok. 90 skupisk przy ścieżkach i brzegu, 25 na kurhanie | nowy rodzaj w `detail_gen.gd` |
| Zwinięty pęd | gruba spirala 1,5–3 m, jak po lewej w kadrze | brak | 40 | jak wyżej |
| Lilie | jeden liść 1–2 m z wycięciem i zawiniętym brzegiem | 500 skupisk | ok. 200 | jak wyżej |
| Blackroot | pień wygięty w S, stopa 2 razy szersza od środka, 2–3 grube konary, wierzchołek jak hak; 4–6 szerokich strzępów mchu | 260 | 170 | `_blackroot()` |
| Martwe drzewo | jak dziś, mniej rozgałęzień, najcieńsza gałąź ok. 2 razy grubsza | 150 | 130 | `_gnarl()` |
| Wierzba | gruby, przechylony pień, 5–6 konarów, 60–90 wielkich liści (40–70 cm) i 6–10 pnączy z dużą różową kroplą | 44 | 36 | `_weeper()` |
| Liście olbrzyma | kępy z liści ok. 1,5–2,5 m, 6–8 razy mniej sztuk | 4–5 drzew | bez zmian | `tools/blender/marsh_titans.py` |
| Gniazdo | ok. 25 grubych gałęzi, 4 wielkie kości, ciemny środek | 1 | 1 | `tools/blender/marsh_bonepicker.py` |

### Wielkie rośliny (szkic 1b, zaakceptowany 2026-12-22)

Autor, 2026-12-22: większa różnica wielkości, coś nawet 5 razy większe od gracza, nowe drzewo i dużo większe krzewy. Liczby sztuk to propozycja [P], koszt klatki niezmierzony.

| Rzecz | Wysokość | Sztuk [P] | Gdzie |
|---|---|---|---|
| Wielka trawa | 4 m | 60 | brzegi i skraje polan |
| Wielkie pałki | 6 m | 20 | tylko przy łęgach pijawek |
| Krzew Wachlarz: przewieszone liście, różowy stożek | 3,5–5 m | 45 | skraje dróg |
| Krzew Kłąb: ciężka bryła, zwinięte pędy z kroplami | 2,5–5 m | 35 | osłona w walce, z kolizją |
| Wielki pęd | 9 m | 15 | nad wodą |
| Kwiat-latarnia: jeden wielki klosz | 8–10 m | 15 | pojedynczo, nie w rzędach prowadzących do bossa |
| Drzewo na szczudłach: łukowe korzenie, pod którymi się przechodzi, płaskie poduchy liści | 25 m | 12 | polany i płytka woda |
| Blackroot | 7, 13 i 21 m | bez zmian (170) | |
| Martwe drzewo | 5 i 12 m | bez zmian (130) | |
| Wierzba | 8 i 17 m | bez zmian (36) | |

Wielkie rośliny są grube, więc pień i Kłąb dostają kolizję, a liście i klosze nie.

Czego pilnuję:

- **Nauka pijawek zostaje:** gęste pałki oznaczają łęg. Dzięki rzadszym pałkom gdzie indziej widać to lepiej niż dziś.
- **Drzewa w tych samych miejscach:** przy zmniejszaniu liczby usuwam część, reszta stoi tam, gdzie stała. Po usunięciu znika też kolizja.
- **Grubszy pień nie wychodzi poza kolizję.** Promień kolizji zmieniam razem z modelem i sprawdzam, czy da się przejść między drzewami.
- **Testy** wymagają m.in. ponad 150 pni Blackroot, 700 trzcin i 50 wrzosów [K, `test_marsh.gd`]. Nowe progi wpiszę w tym samym kroku, w którym zmieniam rozsiew.
- **Trawa nie zasłania** pijawek, żab, znajdziek ani zapowiedzi ataków. Wokół lądowiska, gniazda i areny zostaje niska.
- **Bez twarzy na roślinach** i bez ziemskich gatunków: kwiat ma obcy klosz, a nie kształt grzyba z lasu.

## 4. Czas klatki

Stan dziś: lądowisko 17,2 ms, kadr wzorcowy 16,6, noc 16,3, stwory 15,3 [Z]. Rośliny i pnie razem 1,5–4,1 ms, cienie słońca 1,6–2,8 [Z].

**Wszystkie liczby w tabeli to szacunki [P].** Potwierdzi je `tests/_look_bench.gd` po każdym kroku.

| Zmiana | Wpływ na klatkę |
|---|---|
| Połowa trawy i pałek | −0,3 do −0,8 ms |
| Szersze źdźbła (więcej malowania na ekranie) | +0,2 do +0,5 ms |
| Wierzby: duże liście zamiast setek pasów, prostszy cień | −0,2 do −0,6 ms |
| Mniej pni i mchu | −0,2 do −0,4 ms |
| Mniejsza liczba liści olbrzymów | −0,3 do −0,8 ms, głównie pod olbrzymem |
| Kwiaty, spirale | +0,1 do +0,2 ms |
| Prostszy wzór ziemi i rzęsy | od −0,2 do +0,1 ms |
| Lądowisko | bez różnicy |
| **Razem** | **ok. −0,5 do −2 ms**, zależnie od kadru |

- Nowe wspólne cieniowanie też będzie kosztowało i nie ma go w tej tabeli.
- **Same kształty nie dadzą 15 ms na lądowisku.** Woda odbijająca tylko niebo i tarczę daje 3,1–4,8 ms [Z]. To decyzja autora ze wspólnego planu.
- Zapas: krótszy zasięg cieni drzew oraz znikanie drzew bliżej, jeśli mgła skończy się na ok. 110 m zamiast 170 m.
- Uwaga na liście wycinane przezroczystością: są drogie. Nowe liście będą zwykłą geometrią.

## 5. Kolejność kroków

Każdy krok kończy się obrazem dla autora. Następny zaczyna się po akceptacji.

| # | Krok | Co zobaczy autor | Przed końcem „Wspólnego wyglądu”? |
|---|---|---|---|
| 1 | **Arkusz sylwetek:** trawa, pałki, kwiat, spirala, Blackroot, martwe drzewo, wierzba; dziś i propozycja, na czarno i w farbie | jeden szkic | **tak** |
| 2 | **Szkic lądowiska:** trzy ujęcia i próba w kolorach czterech krain | jeden szkic | **tak** |
| 3 | **Cały kadr próbny:** nowe kształty ustawione jak w `MA_M.jpg`, z miejscem na walkę | szkic i wersja szara | **tak**, kolory tylko orientacyjne |
| 4 | Trawa, pałki, kwiaty i lilie w grze | zrzut przed i po, czas klatki | nie |
| 5 | Blackroot, martwe drzewa, kolana i kłody | zrzut przed i po, przejście między drzewami | nie |
| 6 | Wierzby | zrzut przed i po, dzień i noc | nie |
| 7 | Ziemia, błoto, woda i rzęsa (kształt plam; światło robi „Wspólny wygląd”) | zrzut z brzegu, z łęgu pijawek i z areny | nie, wspólne pliki |
| 8 | Olbrzymy: liście, huby, blizny, pnącza | zrzut z ziemi i z konaru | szkic liści tak, gra nie |
| 9 | Kurhan i gniazdo, arena, znajdźki | zrzut kurhanu z lądowiska i z bliska | nie |
| 10 | Lądowisko w grze, tylko na bagnie | zrzut dzień i noc | nie |
| 11 | Czytelność stworów | rząd stworów na tle bagna z 5, 15 i 30 m | nie |
| 12 | Style B i C, noc i burza na nowych kształtach | arkusz | nie |
| 13 | Pomiar, `tests/run_tests.ps1`, akceptacja, sprzątanie | tabela czasów i lista usuniętych | nie |

- „Tak” znaczy: praca nie zmienia plików gry. Szkice wymagają jednak renderu, więc zaczną się **dopiero, gdy pomiar zwolni kartę graficzną** i Zarządca da znak.
- Nowe kształty dostaną w `DetailGen` **osobne nazwy**, a wybór zrobi przełącznik `LandLook`. Stare bagno działa do akceptacji, a las, który dzieli ten plik, się nie zmienia.
- Kroki 4–6 zaczynam po kroku 2 „Wspólnego wyglądu” (malowanie), inaczej kolory stroilibyśmy dwa razy.

### Wynik: nowe malowanie w grze (zaakceptowane 2026-12-22)

Nowy wygląd widać tylko pod F5 w wersji debug albo z `-- look=new`. Zwykła gra ma stary wygląd. Zrzuty przed i po: `art/source/sketches/marsh_new_4_paint_ingame.jpg`.

- Nowe pliki: `marsh_prop_look`, `marsh_floor_look`, `marsh_mud_look` (`.gdshader`). Stare shadery są bez zmian. Woda i tęczowy kożuch zostają stare do kroku 7.
- `MarshProps.LOOK`: kolor krainy i prześwit osobno dla każdego materiału. Akcenty zachowują własny kolor.
- `MarshMood.PAINT`: kolory ziemi i błota dla stylów A, B i C. Kolory B i C są wstępne, do strojenia w kroku 12.
- Błoto areny jest jaśniejsze i żółtobrązowe, żeby odcinało się od ziemi.

| Kadr, GPU w ms [Z] | Stary | Nowy |
|---|---|---|
| lądowisko | 17,3 | 14,5 |
| brzeg wody | 15,2 | 14,0 |
| kurhan | 16,2 | 14,3 |
| kadr jak `MA_M.jpg` | 15,4 | 13,5 |
| pod olbrzymem | 15,5 | 15,3 |
| noc nad wodą | 16,4 | 14,9 |
| 8 stworów | 15,5 | 14,2 |

### Wynik kroku 4: trawa, pałki, kwiaty, lilie i zwinięte pędy (zaakceptowany 2026-12-22)

Zrzuty przed i po: `art/source/sketches/marsh_new_5_plants_ingame.jpg` (lewa kolumna: nowe malowanie ze starymi roślinami, prawa: nowe rośliny). Zwykła gra ma nadal stary wygląd.

- Kształty: `scripts/world/marsh_flora.gd` (rodzaje `m_*`). `DetailGen` ma tylko wydzieloną wspólną budowę siatki, a stare rodzaje bagna i lasu są bez zmian.
- Rozsiew: `SCATTER_NEW` i `GIANTS` w `marsh_details.gd`. Rośliny zmieniają się przy starcie poziomu z `-- look=new`; F5 przełącza tylko światło i materiały.
- Trawy jest więcej kęp, niż zakładał plan: przy połowie mapa była pusta. Wielkich roślin też jest ok. 2 razy więcej niż w tabeli szkicu 1b.
- Drzewa stoją w tych samych miejscach. Kwiat-latarnia i wielki pęd mają kolizję, wielką trawę można przejść.
- Gęste pałki, także wielkie, rosną tylko w łęgach pijawek. Poza nimi zostało kilkadziesiąt małych kęp.

| Kadr, GPU w ms [Z] | Stary wygląd | Nowe malowanie | Nowe rośliny |
|---|---|---|---|
| lądowisko | 17,3 | 14,5 | 13,9 |
| brzeg wody | 15,2 | 14,0 | 13,6 |
| kurhan | 16,2 | 14,3 | 13,2 |
| kadr jak `MA_M.jpg` | 15,4 | 13,5 | 13,2 |
| pod olbrzymem | 15,5 | 15,3 | 15,2 |
| noc nad wodą | 16,4 | 14,9 | 14,5 |
| 8 stworów | 15,5 | 14,2 | 13,8 |

Pomiar jest sprzed zagęszczenia pałek w łęgach. Kadry pomiaru nie pokazują łęgu.

### Wynik kroku 5: drzewa i krzewy (zaakceptowany 2026-12-22)

Zrzuty: `art/source/sketches/marsh_new_6_trees_ingame.jpg`. Widać to tylko z `-- look=new`. Rośliny z bliska robi `tests/_marsh_flora_shots.tscn`.

- Blackroot w trzech wielkościach, martwe drzewa, drzewo na szczudłach, krzewy Wachlarz i Kłąb, kolana, kłody, kolizje. Znajdźki omijają pnie. Wierzby są jeszcze stare (krok 6).
- 337 z 342 drzew stoi w miejscach starych. Pozostałe usunięto, bo grubsze pnie zwężałyby przejście. Między pniami jest co najmniej 1,6 m (test na 30 mapach).
- Nowe modele są lżejsze: Blackroot 1–2,2 tys. trójkątów zamiast 3,8–5,3 tys., martwe drzewo 1,7 zamiast 3,7 tys.

Poprawki kroku 4 po uwagach krytyka (`Krytyka_kadrow.md`):

- Trawa i kwiaty rosną w zwartych grupach przy brzegach i pniach (`MEADOWS` w `marsh_details.gd`), środek polan i drogi są puste.
- Klosze mają ciemny, śliwkowy wierzch, jasny brzeg i środek.
- Zwinięte pędy rosną pojedynczo. Z bliska pęd ma jedną nogę, więc „dwie nogi” to najpewniej dwa pędy obok siebie.
- Rzęsa (krok 7) jest następna, przed wierzbami.

Główki pałek (`marsh_new_7_reed_heads.jpg`): autor wybrał obie (2026-12-22). „Szpon” rośnie w łęgach i ostrzega przed pijawkami, „paciorki” (`m_reeds_safe`) na pozostałych płyciznach. Ziarno jest przygaszone, małe szpony grubsze (uwaga krytyka).

| Kadr, GPU w ms [Z] | Stary wygląd | Krok 4 | Krok 5 |
|---|---|---|---|
| lądowisko | 17,3 | 13,9 | 14,0 |
| brzeg wody | 15,2 | 13,6 | 13,1 |
| kurhan | 16,2 | 13,2 | 13,2 |
| pod olbrzymem | 15,5 | 15,2 | 15,1 |
| noc nad wodą | 16,4 | 14,5 | 14,3 |
| 8 stworów | 15,5 | 13,8 | 13,5 |

Kadr `ref` pominięty: po zmianie drzew test wybiera inne miejsce. Łęgi pijawek nadal nie mają osobnego pomiaru.

### Wynik kroku 7, część wodna: rzęsa i płycizna (zaakceptowany 2026-12-22)

Zrzuty: `art/source/sketches/marsh_new_9_water_final.jpg` (wcześniejsza wersja: `marsh_new_8_water_reeds_ingame.jpg`). Kod: `art/materials/marsh_water_look.gdshader`, tylko pod `-- look=new`.

- Rzęsa: duże i małe, okrągłe placki z miękkim brzegiem. Zasięg płycizny bez zmian.
- Płycizna ma chłodny, morski kolor (`water` w `MarshMood.PAINT`), słabsze cienie i kręgi wokół brodzącego farmera; głębia nadal odbija. Ustawienia odbić (SSR) bez zmian, wybór z kroku 3a należy do autora.
- Linia brzegu ma stałą szerokość i słabszy blask, więc na płaskim nie robi różowych kleksów.
- Czarne pasy na korzeniu olbrzyma i smugi na wodzie to były cienie pasm starych wierzb. W nowym wyglądzie stare wierzby nie rzucają cienia; nowe (krok 6) dostaną prosty cień.
- Poprawki drzew po krytyku: wielkie liście uginają się blisko kamery (`part` w `marsh_prop_look`), drzewo na szczudłach ma szerokie stopy.
- Krople na drzewach i krzewach: autor zdecydował (2026-12-22), że mają być przygaszone do śliwki, ale w tej samej liczbie. Wierzby dostaną takie same w kroku 6.
- GPU w ms [Z]: lądowisko 14,1, brzeg 13,4, kurhan 13,3, kadr jak `MA_M.jpg` 13,5, olbrzym 14,5, noc 14,2, stwory 13,4.

### Wynik kroku 6: wierzby (zaakceptowany 2026-12-22)

Zrzuty: `art/source/sketches/marsh_new_11_willows_final.jpg` (pierwsza wersja: `marsh_new_10_willows_ingame.jpg`). Kształt: `_weep()` w `marsh_flora.gd`, tylko pod `-- look=new`.

- Dwie wielkości (ok. 9 i 17 m) w miejscach starych wierzb, ok. 100 wielkich liści w pięciu ciężkich kiściach różnej długości, 9 pnączy ze śliwkową kroplą.
- Cienie to teraz duże plamy, bez kresek na korzeniach i wodzie.
- Woda ciemnieje nocą razem z krainą.
- GPU w ms [Z]: lądowisko 13,6, brzeg 14,1, kadr jak `MA_M.jpg` 14,1, olbrzym 15,2, noc 14,8 (wersja końcowa); kurhan 13,1 i stwory 13,9 (pierwsza wersja wierzb).

Do kroku 3a (wybór odbić): pokazać też wersję, w której głębia jest ciemnoniebieska. Teraz głęboka woda jest oliwkowa, a płytka morska, a gracz zwykle czyta ciemniejszy błękit jako głębię (uwaga Zarządcy).

Stan 2026-12-22, po uwagach krytyka: ciemna głębia (`BLUE_DEEP` w `marsh_mood.gd`) włączona w nowym wyglądzie decyzją autora z 2026-12-23, odbicia zostają pełne. Argument `water=old` pokazuje dawną głębię. Głębia to ciemny turkus, na bagnie niebieskim granat, na czerwonym bordo. Zrzut: `art/source/sketches/look_3a_marsh_blue_deep.jpg`. GPU w ms bez odbić sceny [Z]: brzeg 11,1, `ref` 11,2 (obecny kolor 11,2 i 11,3). W obu kolorach głębia ma szerokie, poziome smugi. Czarny klin pod rzęsą to było głębokie dno widziane ukosem przez szparę przy brzegu; dno ma teraz kolor zielonego mułu.

### Krok 8: olbrzymy, szkic liści (autor wybrał B 2026-12-23)

Szkic: `art/source/sketches/marsh_new_12_titan_leaves.jpg`, narzędzie: `tests/_titan_leaf_sketch.tscn`. Kolumny: dziś, A, B, C. Rzędy: z lądowiska, spod drzewa, z konaru.

| Wariant | Liście | Trójkąty liści i pnączy na drzewo [K] |
|---|---|---|
| A | kopuły z liści ok. 2,5–3 m, najbliżej liczb z tabeli wyżej | ok. 24 tys. |
| **B (wybrany)** | parasole po 13 liści, 4–8 m każdy | ok. 44 tys. |
| C | gładkie poduchy z liśćmi na brzegu, podobne do drzewa na szczudłach | ok. 55 tys. |

We wszystkich: po trzy grube pnącza z dużą kroplą na każdym najniższym konarze zamiast cienkich bród.

### Wynik kroku 8: olbrzymy w grze (zaakceptowane przez autora 2026-12-23)

Zrzuty: `art/source/sketches/marsh_new_13_titans_ingame.jpg`. Tylko pod `-- look=new`, stary wygląd bez zmian.

- Pień i konary są z tego samego modelu. Liście, pnącza, huby, blizny i dziuplę buduje `MarshFlora._k_m_titan()` z danych `titan_*.json` (doszły pola `tips` i `scars`).
- Huby mają grubszy, zaokrąglony brzeg, a wierzch i kolizja są tam, gdzie były.
- Blizny na pniu i korzeniach są krótkie i grube, nocą pulsują jak dotąd.
- GPU w ms [Z]: lądowisko 12,7, brzeg 13,1, kadr jak `MA_M.jpg` 13,4, pod olbrzymem 14,3, noc 14,0. Zmierzone już z płatami mgły „Wspólnego wyglądu” zamiast mgły przestrzennej, co według tej sesji daje ok. 0,8 ms mniej. Pełne testy 2026-12-23: 26/26.

### Wynik kroku 9: kurhan, gniazdo, arena, znajdźki (zaakceptowane przez autora 2026-12-23)

Zrzuty: `art/source/sketches/marsh_new_14_barrow_ingame.jpg` (lewa kolumna w rzędach 1, 2 i 4: przed) i `marsh_new_15_night_warnings.jpg`. Tylko pod `-- look=new`.

- **Kości:** żebra, kręgi, czaszka i drobne kości buduje `MarshFlora`. Krem od góry, śliwka od spodu, zielony nalot przy ziemi. Nastrój krainy ich nie barwi (`MarshMood._own_bones`), więc odcinają się od zieleni. Kolizja żeber jest o 25% grubsza, linia ta sama. Drobne kości leżą równo na zboczu.
- **Gniazdo:** 25 grubych gałęzi, 4 wielkie kości, ciemny środek. Kolizja bez zmian, w środku nie rosną już kwiaty. Model z Blendera zostaje dla starego wyglądu.
- **Arena:** obgryzione pnie z jasną koroną drzazg i grube kości.
- **Znajdźki:** Bog Iron, Toxin Gland, Old Bones, ząb i projekt mają jeden prosty kształt i jeden kolor, lekko świecą, unoszą się i obracają.
- **Noc, na prośbę „Wspólnego wyglądu”:** cień nurkującego Bonepickera ma nocą świecący obrys, pałki-szpony przy łęgach pijawek świecą akcentem, końcówki pędów i dużych turzyc słabo świecą, blizny i huby olbrzymów są o ok. jedną trzecią ciemniejsze.
- GPU w ms [Z], dzień: lądowisko 12,9, kurhan 12,4, gniazdo 12,6, stwory 13,5, pod olbrzymem 14,7, łęg pijawek z bliska 15,0. Noc: brzeg 14,5, kurhan 13,3, cień 12,9, **łęg z bliska 16,2** (ponad cel 15, pod limitem 16,7; do sprawdzenia w kroku 13). Pełne testy: 26/26.

**Poprawki kroku 9 po uwagach krytyka (2026-12-23), aktualny zrzut: `marsh_new_17_barrow_fixes.jpg`.** Cień Bonepickera ma miękki obrys także w dzień i sylwetkę z grubymi piórami; w prawdziwym nurkowaniu widać go od początku, choć w dzień przez pierwsze pół sekundy słabo. Pijawki mają nocą świecący grzbiet. Luźne kości mają trzy obce kształty, żebra ciemnieją z odległością, Old Bones to pęk żeberek ze śliwkową opaską.

### Wynik kroku 10: lądowisko w grze, tylko na bagnie (zaakceptowane przez autora 2026-12-23)

Zrzuty: `art/source/sketches/marsh_new_16_landing_ingame.jpg` (z lewej dzień, z prawej noc; na dole trwa ewakuacja). Tylko pod `-- look=new`.

- `scripts/fx/landing_pad.gd` podmienia model w scenie bagna, reszta krain ma stary. Kolizja, wejście i nazwy węzłów bez zmian. Słup światła (`EvacBeam.slim`) jest węższy i turkusowy.
- Krem jest ciemniejszy niż na szkicu, żeby nie przyćmiewał farmera.
- GPU w ms [Z], dzień: z lądowiska 12,8, przy platformie 12,0, ewakuacja 12,8, kurhan 12,3, łęg z bliska 14,8. Noc: przy platformie 13,0, ewakuacja 13,5, cień 12,8, łęg z bliska 15,9 (ponad cel 15, pod limitem 16,7). Pełne testy na końcowej wersji: 26/26.

### Wynik kroku 11: czytelność stworów (zaakceptowane 2026-12-23, przekazał Zarządca Poziomami)

Zrzuty: `art/source/sketches/marsh_new_18_creatures.jpg`. Lewa kolumna przed, prawa po: 5, 15 i 30 m w dzień, 5 m nocą. Piąty rząd to błysk trafienia (biały) i zapowiedź ataku w 60% (czerwona, dalej widać kolor stwora), szósty Bogmaw i Bonepicker po zmianie.

- Dwie duże plamy koloru na stwora: śliwka, fiolet albo granat i ciepły znak (`MarshProps.COATS`). Projekty, zdrowie i zasięgi bez zmian.
- Z daleka stwory są jaśniejsze, żeby mgła ich nie zjadała. Nocą słabo świeci ciepły znak. Biała krawędź jest cieńsza, bo zalewała kolor.
- Pogrubione nogi Shoebilla i Basiliska oraz szersze skrzydła Razorwinga. Pogrubienie jest w siatce (`MarshProps._thicker`), bo w shaderze zasłaniało błysk trafienia i zapowiedź ataku.
- **Nie zrobione z tabeli w punkcie 2:** mniej kolców Basiliska, większe grupy piór Bonepickera, mniej płyt i zębów Bogmawa. To przebudowa modeli, a te ciała mają być później wymienione.
- Obrys cienia Bonepickera w dzień jest czytelny od pierwszej chwili zapowiedzi. Żebra ciemnieją bliżej niż dotąd.
- Po uwagach krytyka: nocą cienka krawędź w kolorze stwora, Bogmaw w mocniejszej śliwce, a jego tylne nogi mają biodra (w modelu kończyły się pustym walcem obok tułowia). Uwaga, że zapowiedź ataku i trafienie są podobne, dotyczy tylko ostatniego jasnego błysku zapowiedzi. To plik `hit_flash.gdshader` sesji „Walka”, nie zmieniałem go.
- **Sprostowanie (2026-12-23):** błysk trafienia i kolorowa zapowiedź na całym ciele (`HitFx`, `AttackTells`) działają dziś tylko na arenie walki. Na bagnie ich nie ma [K]. Arkusz pokazuje, jak będą wyglądać, gdy trafią na wyprawy. Dziś stwory zapowiadają atak ruchem i oczami, Bonepicker cieniem, a Bogmaw bąblami i błotem.
- GPU w ms [Z]: 8 stworów w dzień 13,7; nocą z falą i 8 stworami łęg 15,8 i olbrzym 15,5 (przed przemalowaniem 15,7 i 15,5, pomiar „Wspólnego wyglądu”). Pełne testy: 25/26 za pierwszym razem; `expedition` (znacznik lądowiska na łące, tolerancja 1 m) przeszedł potem 6 razy na 6.

### Wynik kroku 12: niebieska i czerwona odmiana, noc, burza (zaakceptowane przez autora 2026-12-23)

Zrzuty: `art/source/sketches/marsh_new_19_blue_red.jpg`. Kolumny: niebieska dzień i noc, czerwona dzień i noc; ostatni rząd to burza.

- **Kolor ostrzeżeń** (`MarshMood.WARN`): na czerwonym bagnie cień Bonepickera, pałki przy łęgach i pijawki świecą na cytrynowo, bo pomarańczowy akcent ginął na pomarańczowej ziemi. Na zielonym i niebieskim zostaje róż.
- **Stwory i znajdźki, które zlewały się z tłem** (`MarshMood.COATS`): na czerwonym Basilisk jest morski, Bonepicker i Bogmaw granatowe, a Bog Iron stalowy; na niebieskim Shoebill jest różowy.
- Po uwagach krytyka: na czerwonym pałki mają cytrynowe ziarno i krawędź także w dzień, niebieska ziemia jest mniej nasycona, a brzeg wody nocą o połowę słabszy we wszystkich odmianach, żeby nie mylił się z pijawkami. Niebo burzy na niebieskim jest granatowofioletowe (`LandLook.STORMS`, zrobił „Wspólny wygląd”).
- Nalot na kościach ma kolor krainy. Lądowisko i pozostałe znajdźki bez zmian. W burzy wszystko zostaje czytelne.
- GPU w ms [Z], noc z falą i 8 stworami: czerwona łęg 15,5 i olbrzym 15,4, zielona łęg 15,8. Pełne testy: 26/26.
- **Kolory etapów (decyzja autora, 2026-12-26): 1 zielony, 2 niebieski, 3 czerwony** (`STAGE_STYLES` = A, B, C) [K]. W zwykłej grze widać na razie tylko zielony, bo bagno ma dostępny tylko etap 1 (`ExpeditionPrep._max_level()` zwraca 1, napis „Marsh II coming soon”). Niebieski i czerwony: F6 w wersji debug, `_look_bench style=B|C`, a w grze po dodaniu etapów 2 i 3. Test: `test_marsh`, `_check_stage_colors`.

## 6. Wspólne lądowisko z latarnią

Dziś to płaska szara płyta z małym żółto-pomarańczowym masztem 3,8 m [K]. Z daleka widać tylko słup światła. Nie prowadzi oczu i nie pasuje do malowanego świata.

**Propozycja [P]: „mały dom w obcej krainie”.**

- **Platforma:** gruby, okrągły krążek z zaokrąglonym brzegiem, wgnieciony w ziemię, z trzema krótkimi, pękatymi nogami. Jasny środek, na nim jeden duży znak lądowania.
- **Latarnia:** gruby, lekko wygięty maszt z wielką szklaną kulą w klatce z trzech złotych obręczy. Obręcze są jak w pękatej rakiecie z kadru farmy, więc od razu widać, że to rzecz farmera.
- **Światło:** w kuli turkus, bo to kolor domu i powrotu we wszystkich krainach. Platforma w kremie i żółci kapelusza. To jedno z niewielu miejsc na bagnie, które nie bierze koloru krainy.
- **Słup światła:** węższy i miękki, jaśniejszy tuż nad kulą. Dalej ma być widać go nad drzewami.
- **Dwa stany:** spokojne świecenie oraz mocniejszy, wolny puls, gdy trwa ewakuacja.
- **Ślad krainy:** mały dodatek przy brzegu, na bagnie mech i jeden kwiat. Osobny model, więc platforma jest wszędzie ta sama.

Co się nie zmienia: rozmiar i miejsce platformy, wejście pod klawiszem, kolizja, miejsce startu gracza, nazwy węzłów `EvacBeacon`, `Model` i `BeaconLight`. Nowy model dostaje **nową nazwę pliku**, a podmienia go tylko scena bagna. Łąka, las i Szczyty zostają przy starym, dopóki same nie przejdą na nowy styl. Słup światła jest wspólnym skryptem, więc nowa wersja musi być włączana tylko na bagnie.

## 7. Do sprzątnięcia na końcu (tylko lista)

Nic nie usuwam teraz. Przed usunięciem każdej pozycji sprawdzam nazwę, `uid` i ścieżki składane w kodzie.

**Pewne po akceptacji kształtów**

- stare rodzaje bagna w `DetailGen`: turzyce, trzciny, wrzosy, lilie, Blackroot, wierzby, martwe drzewa,
- modele z Blendera, które zastąpił już `DetailGen`: `tussock_*`, `reeds`, `lily_*`, `heather_*`, `knees`, `log_marsh`, `blackroot_*`, `weeper_*` (`.glb` i `.import`). Gra ładuje je dziś tylko przy porównaniach `use_model` [K],
- `honeybell.glb` z bagna. Uprawa na farmie ma inny plik,
- nieużywane wpisy w `MarshProps.MATERIALS` i `MOTION`,
- budowniczowie zastąpionych roślin w `marsh_props.py`.

**Po sprawdzeniu**

- z modeli olbrzymów: liście, brody, huby i blizny (nowy wygląd bierze z nich tylko korę),
- stare modele kurhanu i areny: `bone_nest`, `rib*`, `vertebra`, `skull`, `bone_small`, `stump_*`; stare znajdźki dopiero po sprawdzeniu ikon plecaka,
- narzędzie szkicu liści: `tests/_titan_leaf_sketch.*` i `art/source/look_frames/godot_src/titan_tips.json`,
- `mist_marsh_sketch.py`, `marsh_stage1_sketch.py`, `marsh_props.py`: korzystają z nich skrypty stworów, więc najpierw trzeba wydzielić wspólne funkcje,
- stare zrzuty wyglądu w `art/source/sketches`: `marsh_ingame_*`, `marsh_mood_*`, `marsh_style_*`, `marsh_props_*`, `details_4/5_marsh_*`, `trees_ingame_*marsh*`. Zostają szkice projektów stworów i mapy,
- `art/source/mist_marsh.blend`: był poza gitem, usunięty 2026-12-27 za zgodą autora.

**Nie moje:** LUT i stare wartości `MarshMood`, stare wejścia shaderów, `Stylize`, `ColorGrade`, góry. `evac_beacon_painted` znika dopiero, gdy przejdą wszystkie cztery wyprawy. Materiały `Sedge`, `Soil`, `RiceLeaf`, `RiceGrain` i `PaddyWater` zostają, bo używa ich pole ryżu na farmie.

### Lista do kroku 13 (przygotowana 2026-12-23, nic nie usunięte)

Warunek: ostateczna zgoda autora na bagno **i** decyzja, że stary wygląd (`look=old`) już nie jest potrzebny. Do tego czasu stary wygląd używa prawie wszystkiego z tej listy.

| Co | Kto jeszcze używa [K] | Uwaga |
|---|---|---|
| Modele roślin i drzew (`tussock_*`, `reeds`, `lily_*`, `heather_*`, `knees`, `log_marsh`, `blackroot_*`, `weeper_*`) i te same rodzaje w `DetailGen` | `marsh_details` (stary rozsiew), `mud_island`, `tree_lab`, `_marsh_bench`, `_marsh_mood`, `test_marsh`, `test_world_gen` | w gicie; najpierw testy i `mud_island` |
| `honeybell.glb` z bagna | `marsh_details`, `test_marsh`, `test_look` | uprawa na farmie ma inny plik w `art/models/plants` i zostaje |
| Modele kurhanu i areny (`bone_nest`, `rib*`, `vertebra`, `skull`, `bone_small`, `stump_*`) | `bone_nest`, `marsh_landmarks`, `bone_throw`, `marsh_details` | w gicie |
| Stare znajdźki (`bog_iron`, `toxin_gland`, `old_bones`, `bogmaw_tooth`, `plan_scroll`) | `pickup`, `_make_icons` | **zostają**, bo z nich powstają ikony; do usunięcia dopiero po nowych ikonach |
| `rice_paddy.glb`, materiały `Sedge`, `Soil`, `RiceLeaf`, `RiceGrain`, `PaddyWater`, `bone_meal`, `rice` | farma | **zostają** |
| Narzędzia `_titan_leaf_sketch.*`, `_marsh_flora_shots.*`, `titan_tips.json` | nikt w grze | jeszcze niezapisane w gicie: usunąć tylko za zgodą autora |
| 93 stare zrzuty bagna w `art/source/sketches` | nikt | wszystkie w gicie |
| `art/source/mist_marsh.blend` (231 MB) | nikt w grze | **poza gitem**: usunięty 2026-12-27 za zgodą autora |

**Sprawdzenie użycia, 2026-12-26 (tylko odczyt, nic nie usunięte).** Stan sprzed sprzątania; co zrobiono, jest niżej.

- **24 stare modele** z `art/models/marsh` (rośliny, drzewa, `honeybell`, kości, gniazdo, pnie): w grze używa ich tylko stary wygląd bagna (`marsh_details`, `marsh_landmarks`, `bone_nest`, `bone_throw`, `mud_island`). Poza grą: `tree_lab`, `_marsh_bench`, `_marsh_mood`, `test_marsh` (też `_check_old_plants`), `test_world_gen`, `test_look` (honeybell). Najpierw poprawić ten kod, potem usuwać modele.
- **`DetailGen`**: usuwać tylko rodzaje z listy `MARSH`. Las (`forest_*`), Szczyty (`frost_gen`), `marsh_flora` i `landing_pad` korzystają z tej samej klasy.
- **Zostaje dla farmy** (potwierdził agent farmy): `rice_paddy.glb`, `marsh_props.gd` z materiałami `Soil`, `PaddyWater`, `Sedge`, `RiceLeaf`, `RiceGrain`, shadery `marsh_prop`, `marsh_prop_look`, `marsh_sky` i kod pola w `tools/blender/marsh_props.py`.
- **Zostają też** pozostałe shadery `marsh_*` (nowe wersje `_look` dołączają stare albo są podmieniane po ich nazwie; `peaks_prop` korzysta z `marsh_prop`) oraz modele do ikon (`_make_icons`: `waders`, `honey`, `honey_tea`, `plan_scroll` i znajdźki).
- **Zmiana wobec tabeli:** `_titan_leaf_sketch.*`, `_marsh_flora_shots.*` i `titan_tips.json` są już w gicie. `titan_tips.json` leży w `art/source/look_frames/godot_src`. Nadal pytać autora.
- **Zrzuty:** liczbę 93 sprawdzić przed usuwaniem. W `art/source/sketches` jest w gicie 161 plików z „marsh” w nazwie poza `marsh_new_*`.
- **Poza gitem:** `art/source/mist_marsh.blend` (231 MB), usunięty 2026-12-27 za zgodą autora.

### Krok 13: sprzątanie zrobione 2026-12-26

Autor napisał „można sprzątać”. Stary wygląd bagna nie istnieje już w grze. Nic nie jest zacommitowane.

- **Usunięte pliki (123, ok. 85 MB, wszystkie do odzyskania z gita):** 24 stare modele z `art/models/marsh` z plikami `.import`, 70 starych zrzutów z `art/source/sketches`, `marsh_mist.gdshader` (dawny koc mgły), `tests/_marsh_mood.*` (generator szkiców nastroju).
- **Usunięty kod:** rośliny bagna w `DetailGen`, stary rozsiew w `MarshDetails`, stare kolory i woda w `MarshMood`, ładowanie modeli roślin i nieużywane materiały w `MarshProps`, stare blizny i liście w `MarshTitans`, stary cień Bonepickera, mgła przestrzenna w `marsh_expedition`, wartości `old` bagna w `LandLook.TUNE`, wzorzec starego bagna w `tests/look_baseline.json`.
- **F5 i `look=old`:** `LandLook.NEW_ONLY` zawiera bagno, więc nic tam nie przełączają (F5 pisze o tym w konsoli). Inne krainy bez zmian. F6 dalej zmienia odmianę koloru.
- **Nowe bagno bez zmian:** odcisk rozsiewu, pni, kolizji, siatek, materiałów, światła i znajdziek na 3 mapach, w etapach 1 i 3, jest taki sam przed i po. Różnią się tylko ustawienia wyłączonej mgły przestrzennej i brak nieużywanego materiału liści. Dwa „puste losy” w `MarshDetails` pilnują, żeby mapy się nie przelosowały.
- **Testy:** 26 z 27, 1730 sprawdzeń. `peaks2` raz nie przeszedł (prędkość Frostskatera 5,3 m/s, miejsce na lodzie losowane bez stałego ziarna); dwa powtórzenia przeszły.
  Po dodatkowym sprzątaniu „Wspólnego wyglądu” (LUT, `ramp`, `MARSH_*` w `DayNight`) powtórzone `marsh`, `look`, `farm_look`, `shaders`: 4/4.
- **Pomiar (GPU, ms, obraz 95%, `_look_bench -- quick`):** dzień: lądowisko 12,1, brzeg 12,4, kurhan 9,1, pod olbrzymem 13,6, łęg z bliska 13,7. Noc: 12,7, 12,2, 9,5, 14,4, 14,6. Walka nocą w łęgu z latarką: mediana 16,0, 95% klatek do 16,4, ponad 16,7 ms 10 z 900 (cała klatka: mediana 16,6, 95% do 17,7).

**Zostało celowo:** pliki farmy z listy wyżej, shadery `marsh_*`, modele do ikon, skrypty Blendera (stwory korzystają z ich wspólnych funkcji; ponowne uruchomienie `marsh_props.py` i `marsh_bonepicker.py` odtworzy usunięte modele), modele `titan_*.glb` (gra bierze z nich korę), 12 zrzutów z odnośnikami w dokumentach lub skryptach oraz `marsh_mood_sheet_*` i `marsh_style_*` (zapis wyboru trzech kolorów).

**Usunięte 2026-12-27 za zgodą autora (poza gitem, nie do odzyskania):** `art/source/mist_marsh.blend` (231 MB, scena pierwszych szkiców bagna) i `art/source/marsh_props.blend` (1,4 MB, podgląd starych modeli).

**Do decyzji autora:** `marsh_stage1_sketch.blend` (15 MB, poza gitem, szkice etapu 1: stwory, przystań, przedmioty), `_titan_leaf_sketch.*` z `titan_tips.json` (szkic koron olbrzymów), `_marsh_flora_shots.*` (zrzuty pojedynczych roślin).

## 8. Ryzyka

| Ryzyko | Co robię |
|---|---|
| Szeroka trawa zasłoni pijawki i znajdźki | niska trawa przy łęgach i znajdźkach, zrzut ze stworami w kroku 4 |
| Mniej drzew odsłoni pustą mapę | zrzuty z lądowiska i środka mapy; mgła i olbrzymy trzymają tło |
| Grube drzewa zablokują drogę | test przejść na wielu mapach (`test_marsh_seeds`) |
| Różowe kwiaty pomylą się z zapowiedzią ataku albo znajdźką | znajdźka się rusza i świeci cała, kwiat tylko brzegiem |
| Zmiana wspólnego `DetailGen` zepsuje las | osobne nazwy rodzajów i zrzut kontrolny lasu |
| Wszystko w jednym odcieniu zlewa się w walce | jasna krawędź stworów i krok 11 |

## 9. Pytania do autora

**Odpowiedź autora (2026-12-22): tak na wszystkie propozycje poniżej.**

1. **Stwory:** przemalować teraz, a obce ciała z przyjętych szkiców zrobić osobno po bagnie? *Propozycja: tak.* Inaczej bagno czekałoby na siedem nowych stworów.
2. **Bonepicker i Bogmaw** nie mają obcego szkicu. Zostają takie, tylko prostsze i przemalowane? *Propozycja: na razie tak.*
3. **Lądowisko** jako kremowa platforma z wielką kulą w złotych obręczach, turkusowe światło w każdej krainie? *Propozycja: tak.*
4. **Mniej drzew:** ok. 340 zamiast 450, za to grubsze. Zgoda? *Propozycja: tak, bez zmiany dróg.*
5. **Pałki** są w kadrze wzorcowym, ale wyglądają ziemsko. Zostawić je grubsze, czy zrobić obcą wersję ze świecącym zwiniętym końcem? *Propozycja: grubsze pałki, jak w kadrze.*

## 10. Do Zarządcy Poziomami

- Proszę o znak, gdy karta będzie wolna, żebym mógł zrobić szkice 1–3 (po akceptacji planu).
- Od „Wspólnego wyglądu” potrzebuję: przełącznika, który odczyta `MarshDetails` przed rozsianiem roślin; wspólnego malowania z prześwitem dla liści z `DetailGen`; osobnej siły koloru krainy dla kwiatów (0%) i lądowiska (bliska 0%).
- Kto robi nowe ciała stworów, jeśli autor tak zdecyduje: ja czy sesja od postaci?
