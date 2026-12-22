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

- stare modele olbrzymów i gniazda, jeśli nowe dostaną inne nazwy,
- `mist_marsh_sketch.py`, `marsh_stage1_sketch.py`, `marsh_props.py`: korzystają z nich skrypty stworów, więc najpierw trzeba wydzielić wspólne funkcje,
- stare zrzuty wyglądu w `art/source/sketches`: `marsh_ingame_*`, `marsh_mood_*`, `marsh_style_*`, `marsh_props_*`, `details_4/5_marsh_*`, `trees_ingame_*marsh*`. Zostają szkice projektów stworów i mapy,
- `art/source/mist_marsh.blend`: poza gitem, tylko za zgodą autora.

**Nie moje:** LUT i stare wartości `MarshMood`, stare wejścia shaderów, `Stylize`, `ColorGrade`, góry. `evac_beacon_painted` znika dopiero, gdy przejdą wszystkie cztery wyprawy. Materiały `Sedge`, `Soil`, `RiceLeaf`, `RiceGrain` i `PaddyWater` zostają, bo używa ich pole ryżu na farmie.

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
