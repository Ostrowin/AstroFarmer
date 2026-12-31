# Wspólny wygląd: plan przejścia na nowy styl

Stan na 2026-12-26. **Nowe bagno jest włączone w grze (decyzja autora: od razu, bez próby).** Farma: światło przyjęte, w grze jeszcze stara. **Plan zaakceptowany przez autora. Kroki 0, 1, 2 i 3 bagna zaakceptowane (jasność dnia i nocy z `look_3_marsh_day_night.jpg`). Krok 3a: autor wybrał odbicia całej sceny i ciemną głębię. Krok 4: autor wybrał gęstszą mgłę (3). Krok 5 (noc) zaakceptowany. Krok 6 (pomiar) i krok 7 (włączenie) zrobione.** Styl opisuje [Styl_graficzny.md](Styl_graficzny.md), ten plik mówi tylko, jak do niego dojść.

Oznaczenia: **[Z]** zmierzone wcześniej, **[K]** sprawdzone w kodzie, **[P]** szacunek lub przypuszczenie. Pomiary z kroku 0 są w punkcie 6.

## 1. W skrócie

- Nowy wygląd włącza się **osobno dla każdej krainy**. Kraina bez włączonego nowego wyglądu działa na starym kodzie.
- Każda kraina dostaje **jeden zestaw ustawień** (`LandLook`): kolory, tarcza na niebie, światło, mgła, nasycenie. Bagno ma już coś takiego w `MarshMood`; robimy z tego wspólne narzędzie.
- Kolor krainy trafia **do materiałów**, a nie na cały ekran. Dzięki temu farmer i akcenty zachowują własne kolory.
- Poświatę ze scen próbnych (ok. 5 ms) zastępuje poświata wbudowana w Godota, która już działa w grze (ok. 1,4 ms na farmie [Z]).
- **Kolejność ustalona przez autora:** bagno → farma → łąka → Grzybowy Las → Frost Peaks. Sześć nowych krain jest wstrzymanych.
- Bagno jest rozpisane w punkcie 6, farma w dzień w punkcie 7. Oba obsłuży **to samo cieniowanie** z innymi wartościami; sprawdzimy to na próbnym zrzucie farmy, zanim bagno pójdzie dalej.
- Same światło i kolory nie wystarczą, żeby gra wyglądała jak kadry. Grube kształty (trawa, pnie, postać farmera) to osobna praca nad modelami.

## 2. Jak jest dziś i co zmienić

### Najważniejsze różnice

Porównanie zrzutu z gry `art/source/sketches/marsh_style_A.png` z kadrem `MA_M.jpg`:

| Co widać | W grze | W kadrze |
|---|---|---|
| Farmer | cały zielonkawy | żółty kapelusz, brązowy plecak, niebieskie spodnie |
| Przód kadru | prawie czarny, bez rysunku | ciemniejszy od dali, ale kolorowy i czytelny |
| Powierzchnie | drobny szum | duże, miękkie plamy farby |
| Światło na bryłach | ostre progi | miękkie przejście, światło przebija przez liście |
| Niebo i tarcza | bardzo podobne do kadru | — |

### Co zmienić w każdej rzeczy

| Rzecz | Jak działa dziś [K] | Co zmienić |
|---|---|---|
| **Stylize** (zwykłe modele) | Ustawia materiałom ostre progi światła, jasną krawędź i drobne plamy. Zmienia **wspólny materiał na stałe**, więc zmiana zrobiona w jednej krainie przechodzi do następnej. Nie obejmuje roślin rozsianych hurtem (`MultiMesh`) ani modeli z własnym shaderem. | Dodać drugi profil: miękkie światło, prześwit, większe plamy w dwóch odcieniach, jasna krawędź głównie od strony tarczy. Przy zmianie krainy przestawić wszystkie zapamiętane materiały i po wyjściu je przywrócić. |
| **Shadery krain** (rośliny, ziemia, woda) | Każda kraina ma własne, z ostrymi progami (`diffuse_toon`) albo zwykłym światłem. | Dodać wspólny plik `look.gdshaderinc` z czterema klockami z `paint.gdshader`: plamy farby, światło góra/dół, miękkie słońce z prześwitem, jasna krawędź. Shadery krain tylko go dołączają. |
| **ColorGrade** | W dzień przesuwa niebo w błękit, zwiększa nasycenie ×1,35 i kontrast ×1,13, dokłada tabelę kolorów (LUT). Szczyty jej nie używają, a na bagnie zastępuje ją `MarshMood`. | Wyłączyć w nowym wyglądzie: na pełnych kolorach dałaby przesadę. Zostaje nasycenie ×1,05–1,18 i kontrast ×1,1, jak w scenach próbnych. |
| **Clouds** | Różowe wstęgi (`ribbons`) i ich cienie na farmie, łące i w menu; po ok. 0,5–0,6 ms [Z]. | Mechanizm zostaje. Kolory chmur bierze z ustawień krainy: jasny brzeg od tarczy, spód w kolorze nieba. |
| **Niebo** (`DayNight`) | Gradient, małe słońce, gwiazdy. Bagno ma własne niebo z wielką tarczą. | Jedno wspólne niebo z wielką tarczą i blaskiem wokół niej, na wzór `marsh_sky.gdshader` (szum z tekstury). Niebo ze scen próbnych liczy szum w każdym pikselu, więc go nie kopiujemy. |
| **Światło** | Słońce wędruje do 68° nad horyzont, więc w południe świeci z góry. Światło otoczenia bierze się z nieba. | Światło pada od tarczy, nisko i zza rzeczy. Osobny kolor światła z góry i z dołu. |
| **Mgła** | Gęstnieje wykładniczo, prawie nie zmienia koloru w stronę słońca. Bagno używa mgły od–do. | Wszędzie mgła od–do (początek, koniec, siła) z kolorem jaśniejszym w stronę tarczy oraz niska mgła przy ziemi. Używamy mgły Godota, a nie własnej w shaderach, żeby zgadzała się na wodzie, cząsteczkach i stworach. |
| **Poświata i winieta** | Wbudowana poświata Godota i osobna winieta. | Zostają, zmieniają się tylko wartości. Shader `tale.gdshader` ze scen próbnych czyta obraz 88 razy na piksel i do gry nie trafia. |
| **Obraz końcowy** | Tonemapper Filmic. | Sceny próbne liczą liniowo, więc te same kolory wyjdą w grze inaczej. Porównać oba na zrzucie i wybrać jeden dla nowego wyglądu. |
| **Parametry globalne** | Noc, wiatr, gracz, ślady stóp. | Dodać kolory światła z góry i z dołu, kolor blasku, kolor krainy i kierunek tarczy. Każdy to cztery miejsca naraz: `project.godot`, `common.gdshaderinc`, `shader_globals.gd` i `tests/test_shaders.gd`. |

## 3. Przełącznik: nowy wygląd w jednej krainie

1. **Nowa klasa `LandLook`** (`scripts/fx/land_look.gd`) trzyma ustawienia jednej krainy i listę krain z włączonym nowym wyglądem. Na początku lista jest pusta.
2. **`DayNight` sam rozpoznaje krainę** po pliku sceny, w której stoi. Nie trzeba zmieniać `main.gd` ani kodu wypraw. Gdy krainy nie ma na liście, wykonuje się dokładnie stary kod.
3. **Wspólny kod shaderów, dwa wejścia.** Shader krainy dzieli się na część wspólną oraz starą i nową wersję, a wejście do krainy wybiera właściwą. Stare światło zostaje w starym pliku bez zmian, a na koniec wystarczy ten plik usunąć.
4. **Wyjście z krainy przywraca wszystko:** materiały `Stylize`, shadery i kolory. To konieczne, bo farma używa części modeli bagna (Honeybell, pole ryżu). Ten sam sposób działa już w `MarshMood.restore_materials()`.
5. **Do porównań:** argument `-- look=new` w scenach testowych i klawisz **F5** w wersji debug (F6–F11 są zajęte). Podgląd pod F5 może pominąć kopie materiałów niektórych stworów, więc zrzuty dla autora powstają z dwóch osobnych uruchomień.

**Dowód, że reszta gry się nie zmieniła**, nowy test `tests/test_look.gd` bez okna:

- światło, niebo i mgła na farmie, łące, w lesie i na Szczytach mają o ośmiu porach doby te same wartości co przed zmianą,
- po wyjściu z krainy z nowym wyglądem materiały mają dawne wartości.

Do tego po jednym zrzucie kontrolnym z każdej starej krainy.

### Kolejność przechodzenia

Krainy włączamy po jednej. Następna zmienia się w grze dopiero po akceptacji poprzedniej.

| # | Kraina | Co przechodzi razem z nią | Co jeszcze zostaje stare |
|---|---|---|---|
| 1 | Bagno | shadery `marsh_*` | farma używa ich starych wersji (Honeybell, pole ryżu) |
| 2 | Farma | menu główne | łąka: stara ziemia, drzewa i chmury |
| 3 | Łąka | te same shadery ziemi, drzew i gór co na farmie | las i Szczyty |
| 4 | Grzybowy Las | shadery `forest_*`, jaskinie | Szczyty |
| 5 | Frost Peaks | shadery `peaks_*`, zamieć, wnętrza | nic |

Góry w tle są wspólne dla kilku krain i mają **własną mgłę w shaderze** [K]. Ich nowa wersja powstaje już przy bagnie i musi brać mgłę z `LandLook`, inaczej odetną się od reszty kadru.

## 4. Budżet i pomiar

**Limit:** 16,7 ms na klatkę na GTX 1050 w 1920 × 1080. **Cel dla krainy bez walki: najwyżej 15 ms**, żeby zostało ok. 1,7 ms na wrogów, efekty i interfejs.

### Czego się spodziewać [P]

Sceny próbne liczyły obraz w 75% rozdzielczości, czyli 56% pikseli. Po odjęciu poświaty i przeliczeniu na pełną rozdzielczość:

| Kadr | Zmierzone, 75% [Z] | Bez poświaty | Pełna rozdzielczość | Z tańszą poświatą |
|---|---|---|---|---|
| Farma | 11,6 ms | 6,6 | do 11,7 | ok. 13 ms |
| Bagno | 10,9 ms | 5,9 | do 10,5 | ok. 12 ms |
| Las grzybów | 11,5 ms | 6,5 | do 11,6 | ok. 13 ms |
| Frost Peaks | 14,2 ms | 9,2 | do 16,4 | ok. 18 ms |

To ostrożny rachunek dla samych scen próbnych. Prawdziwe mapy są większe, mają wodę, góry i stwory. Wniosek: farma, bagno i las mają szansę zmieścić się w pełnej rozdzielczości, a **Szczyty będą wymagały oszczędności**.

### Skąd wziąć czas, gdy zabraknie

W tej kolejności:

1. Odbicia ekranowe w wodzie bagna: na bagnie 3,1–4,8 ms [Z, krok 0].
2. Rzadsza i szersza trawa, bez cienia. Tego i tak wymaga styl.
3. Krótszy dystans cieni. Prostszy filtr dał na farmie tylko ok. 0,3 ms [Z].
4. Mniej warstw mgły i smug światła.
5. Na końcu 75% rozdzielczości z FSR, bo zmiękcza cały obraz.

### Jak mierzyć

Nowa scena `tests/_look_bench.gd` według wzoru `tests/_farm_bench.gd`:

- okno 1920 × 1080, bez synchronizacji pionowej, stałe ziarno mapy, zatrzymany zegar, tylko przy wolnej karcie i jednym oknie gry,
- te same kadry w starym i nowym wyglądzie, na przemian; wynik to mediana i rozrzut,
- osobno koszt każdej części: poświata, mgła, cienie, niebo, woda, trawa,
- co najmniej jeden kadr nocny i jeden z grupą stworów,
- kadr zaliczony, gdy mediana wynosi najwyżej 15 ms bez walki i 16,7 ms ze stworami.

Dwie rzeczy, na które trzeba uważać przy starych pomiarach [K]:

- `_farm_bench.gd` po teście wygładzania włącza FXAA, a gra używa SMAA. Warianty `opt` przywracają też dawne ustawienia nieba i poświaty. Nowy pomiar ma wracać do ustawień z projektu.
- Instrukcja w `_marsh_bench.gd` podaje okno 1600 × 900. Do budżetu trzeba uruchomić je w 1920 × 1080.

## 5. Kroki dla dowolnej krainy

Po każdym kroku autor dostaje zrzut **przed i po z tego samego miejsca, obok kadru wzorcowego**, wersję szarą i czas klatki. Następny krok zaczyna się po akceptacji.

| # | Krok | Co zobaczy autor |
|---|---|---|
| 0 | Przełącznik, test, scena pomiaru i zrzuty stanu obecnego | dwa jednakowe zrzuty: dowód, że nic się nie zmieniło |
| 1 | Niebo z tarczą, kierunek światła, mgła | trzy plany i sylwetki pod światło |
| 2 | Malowanie i miękkie światło: `Stylize`, `look.gdshaderinc`, shadery krainy | plamy farby, farmer we własnych kolorach |
| 3 | Ekran: nasycenie, kontrast, poświata, winieta | końcowe kolory |
| 4 | Powietrze: mgła przy ziemi, kilka smug światła, świetliki | głębia i nastrój |
| 5 | Zmierzch, noc, burza i mgła poziomu II | arkusz pór doby |
| 6 | Pomiar, oszczędności, całe `tests/run_tests.ps1` | tabela czasów i krótki film z chodzenia |
| 7 | **Akceptacja autora:** kraina trafia na listę włączonych na stałe | gra |

Kroki 0 i 2 są najdłuższe tylko za pierwszym razem. Następna kraina korzysta z tych samych narzędzi i dostaje głównie własne ustawienia.

**Podział pracy.** Agent wspólnego wyglądu robi narzędzia, niebo, światło, mgłę i ekran. Agent krainy dołącza wspólny plik do swoich shaderów, poprawia kształty i rozsiew roślin. Potrzebne zmiany zgłasza przez Zarządcę Poziomami.

**Co jest gdzie indziej w innych krainach:**

- **Farma:** punkt 7. Menu główne ma to samo niebo, więc przechodzi razem z nią.
- **Łąka:** bierze od farmy narzędzia, ziemię i drzewa, ale potrzebuje własnego koloru rządzącego. Zaproponuje go agent łąki w `docs/Laka_nowy_styl_plan.md`. Dochodzą burza i mgła poziomu II.
- **Las grzybów:** nie ma otwartego nieba, więc zamiast tarczy świeci jasna plama między kapeluszami, a dzień i noc różnią się mało.
- **Frost Peaks:** zamieć i wnętrza etapu 3 sterują tą samą mgłą, więc muszą działać na nowych ustawieniach. Najciaśniejszy budżet.
- **Sześć nowych krain:** wstrzymane przez autora. Gdy wrócą, powstaną od razu w nowym wyglądzie, bez starej wersji.

## 6. Bagno krok po kroku

### Punkt wyjścia

- `MarshMood` już ma wielką tarczę nad kurhanem, światło od tarczy, mgłę od–do, jeden kolor i jeden akcent.
- Tarcza ma prawie ten sam rozmiar co w kadrze, a kolory stylu A są prawie te same.
- Kolory są już zebrane w jednym miejscu, a materiały wracają po wyjściu.

Ryzyko: bagno ma najmniej wolnego czasu, **14,0–16,5 ms** [Z, 2026-11-25]. Pomiar pochodzi sprzed `MarshMood`, więc krok 0 musi go powtórzyć.

### Kroki w skrócie

| Krok | Główne pliki | Gotowe, gdy |
|---|---|---|
| 0. Stan obecny i przełącznik | `land_look.gd`, `day_night.gd`, `marsh_mood.gd`, `test_look.gd`, `_look_bench.gd` | obraz się nie zmienił, testy przechodzą, jest tabela czasów |
| 1. Niebo, światło, mgła | wspólne niebo, `day_night.gd`, shader gór | trzy plany widać też w wersji szarej, kurhan widać z lądowiska |
| 2. Malowanie | `look.gdshaderinc`, `stylize.gd`, `marsh_prop`, `marsh_floor`, `marsh_mud` | farmer ma własne kolory, próbny zrzut farmy też wygląda dobrze |
| 3. Ekran | `land_look.gd`, `day_night.gd` | kadr obok `MA_M.jpg` wygląda jak ta sama gra |
| 3a. Woda | `marsh_water` | autor wybrał wariant odbić |
| 4. Powietrze | mgła przy ziemi, smugi światła | widać pijawki, żaby i brzeg |
| 5. Noc i pogoda | `land_look.gd`, `marsh_mood.gd` | noc, burza i mgła poziomu II są czytelne |
| 6. Pomiar | `_look_bench.gd`, `run_tests.ps1` | wszystkie kadry w budżecie, testy przechodzą |
| 7. Akceptacja | lista krain w `land_look.gd` | autor powiedział „tak” |

### Krok 0: stan obecny

- Kadry z `tests/_marsh_shots.gd`: lądowisko, brzeg wody, kurhan z daleka, pod olbrzymem, noc nad wodą, grupa stworów. Do tego nowy kadr ustawiony jak `MA_M.jpg`: tarcza po lewej, kończyna olbrzyma po prawej, woda w środku.
- Pomiar tych kadrów w 1920 × 1080.
- Część `MarshMood`, która ustawia niebo, mgłę i światło, przechodzi do `LandLook`. W `MarshMood` zostają materiały bagna. Obraz ma być taki sam.

**Wynik kroku 0 (2026-12-22)**

- Przełącznik działa: `scripts/fx/land_look.gd`, `-- look=new`, F5. Nowy zestaw bagna ma na razie te same wartości co stary. Lista zaakceptowanych krain jest pusta.
- Zrzuty porównawcze: `art/source/sketches/look_0_marsh_before_after.jpg`. Inne są tylko pojedyncze ruchome drobiny (poniżej 0,3% pikseli), tak samo jak między dwoma uruchomieniami starego kodu.
- `tests/test_look.gd`: 168 przypadków (farma, łąka, las, Szczyty, bagno) zgodnych ze starym kodem.

Czas GPU, GTX 1050, 1920 × 1080, ms [Z]:

| Kadr (`tests/_look_bench.gd`) | Przed zmianą | Stary zestaw | Nowy zestaw | Odbicia w wodzie |
|---|---|---|---|---|
| lądowisko | 17,2 | 17,2 | 17,3 | 3,2 |
| brzeg wody | 15,1 | 15,0 | 15,3 | 3,8 |
| kurhan | 16,6 | 15,9 | 16,1 | 3,1 |
| kadr jak `MA_M.jpg` | 17,6 | 16,6 | 16,7 | 3,8 |
| pod olbrzymem | 16,2 | 15,3 | 15,3 | 4,8 |
| noc nad wodą | 17,8 | 16,3 | 16,4 | 4,1 |
| 8 stworów | 16,5 | 15,3 | 15,6 | 4,0 |

Różnice do ok. 1,5 ms między uruchomieniami to rozrzut pomiaru, a nie zysk. **Bagno już dziś jest na granicy budżetu albo ponad nim.** Inne duże koszty: rośliny i pnie 1,5–4,1 ms, cienie słońca 1,6–2,8, poświata 1,4–1,5, mgła przestrzenna 0,7–1,0. Obraz w 75% dałby 4,1–5,2 ms.

### Kroki 1–3: wartości startowe

Kolumna „Nowe” jest przeliczona z `main4.gd` (`MA_M`) i służy za punkt wyjścia do strojenia.

| Ustawienie | Dziś | Nowe |
|---|---|---|
| Wysokość tarczy | 13° | ok. 15° |
| Początek i koniec mgły | 10–170 m | 11–108 m (po strojeniu 11–145 m) |
| Siła mgły | 0,92 | 0,92 |
| Mgła przy ziemi | mgła przestrzenna nad wodą | do 1,6 m nad wodą |
| Kolor światła z góry i z dołu | jeden kolor | `#4a9a7c` i `#0c2a2c` |
| Kolor i siła słońca | kolor blasku, 1,2 | `#e6ff8a`, 1,5 |
| Kolor krainy | LUT na całym ekranie, 34% | w materiałach: ok. 22%, farmer 12%, akcenty 0% |
| Nasycenie i kontrast | 1,15 i 1,08 | 1,11 i 1,1 |
| Winieta | 0,5 w dzień | 0,36 |

- **Zasięg widzenia:** mgła kończąca się na 108 m zamiast 170 m może schować kurhan, a on prowadzi gracza. Koniec mgły dobieramy na zrzucie z lądowiska.
- **Shadery bagna:** `marsh_prop` (rośliny, pnie, olbrzymy, stwory), `marsh_floor`, `marsh_water`, `marsh_mud`. `marsh_film` tylko kolory.
- **Ziemia:** jaśniejsza niż dziś, z dużymi plamami. Teraz styl A ściąga błoto prawie do czerni.
- **Jasna krawędź farmera i stworów** (`rim_overlay`): słabsza i głównie od strony tarczy, bo dziś zalewa farmera na zielono.
- **Czytanie bagna zostaje:** płycizna z rzęsą, głębia gładka, linia brzegu w kolorze akcentu. To zasada gry, nie ozdoba.

**Wynik kroku 1 (2026-12-22, zaakceptowany)**

- Zrzuty: `art/source/sketches/look_1_marsh_day.jpg` (lewa kolumna stary wygląd, prawa nowy; na dole kadr wzorcowy i styl B). W grze nadal domyślnie stary wygląd, nowy pod F5 albo `-- look=new`.
- Tarcza zostaje w jednym miejscu, za kurhanem. **Góry w tle odsuwają się na boki** (`MountainRange.open_view`), a chmury jej nie zasłaniają. Góry są poza mapą i bez kolizji, więc rozgrywka się nie zmienia.
- Mgła 11–145 m, siła 0,85: dalekie drzewa i kurhan są ciemnymi sylwetkami, zamiast świecić mocniej niż niebo. 108 m ze sceny próbnej było za mało na mapę tej wielkości.
- Góry dostały ten sam blask mgły w stronę tarczy co reszta świata. W innych krainach jest wyłączony, a ich zrzuty się nie zmieniły.
- Tonemapper: w kroku 1 został Filmic, w kroku 3 zmieniony na liniowy (bez LUT-u jasna zieleń nieba uciekała w Filmicu w żółć).
- Osobne światło z góry i z dołu przechodzi do kroku 2, bo liczy się w shaderach. Na razie jest jeden kolor pośredni.
- Koszt: bez zmian w granicach pomiaru (różnice do 0,4 ms w obie strony). Testy 26/26.

**Wynik kroku 2, część wspólna (2026-12-22, zaakceptowana)**

Zrzuty: `art/source/sketches/look_2_marsh_paint.jpg` (lewa kolumna stary wygląd, prawa próba) i `look_2_farm_trial.jpg` (to samo cieniowanie na farmie w południe). To **próba**: malowanie jest doklejone do dzisiejszych shaderów tylko w teście (`tests/_look_trial.gd`), a kolory są z `main4.gd`. Pliki `marsh_*` są nietknięte, więc F5 w grze pokazuje na razie tylko część efektu.

- `art/materials/look.gdshaderinc`: plamy farby, światło z góry i z dołu, miękkie słońce, prześwit, jasna krawędź, kolor krainy.
- `Stylize`: nowy profil dla zwykłych modeli, a po wyjściu z krainy powrót do starego.
- Kolor krainy działa teraz w materiałach, więc LUT w nowym wyglądzie jest wyłączony.
- Farma: to samo cieniowanie pasuje bez zmian w kodzie, wystarczyły inne wartości. Blada mgła i niebo farmy są do strojenia, gdy przyjdzie jej kolej.
- Rozpad i błysk trafienia działają z nowym malowaniem (zrzut z rozpadem w połowie).

- Farmer ma w nowym wyglądzie żółty kapelusz i brązowy plecak (`Stylize.FILM_ALBEDO`) oraz małe ciepłe światło, które świeci tylko na niego (`fill` w `LandLook`). Bez tego zielone światło krainy barwiło go na szarozielono.

| Kadr, GPU w ms [Z] | Stary | Próba |
|---|---|---|
| lądowisko | 17,3 | 15,0 |
| brzeg wody | 14,9 | 14,4 |
| kurhan | 15,9 | 14,9 |
| kadr jak `MA_M.jpg` | 15,2 | 14,0 |
| pod olbrzymem | 15,3 | 15,4 |
| noc nad wodą | 16,3 | 15,3 |
| 8 stworów | 15,3 | 14,4 |

Odbicia w wodzie są jeszcze włączone.

**Jak agent krainy z tego korzysta**

1. Skopiuj `x.gdshader` jako `x_look.gdshader` i dodaj trzy rzeczy opisane na początku `look.gdshaderinc`. Podmiana i powrót dzieją się same, także w `MultiMesh`. Starego pliku nie zmieniaj.
2. Liczby na start (plama w m, siła, kolor krainy, krawędź, prześwit): rośliny i pnie bagna 4 / 1 / 1 / 0,8 / 0,5; ziemia 4,5 / 1 / 1 / 0 / 0 (`LITE`); błoto 6 / 0,9 / 1 / 0 / 0. Kwiaty i akcenty: kolor krainy 0. Liście z `DetailGen`: prześwit 0,8–1.
3. `LandLook.wants_new(&"marsh")` mówi przed zbudowaniem poziomu, czy wybrać nowe modele i rozsiew. Działa już w `_ready()` roślin. F5 przełącza tylko światło i materiały.
4. Po podmianie `mat.shader` jest inny. Porównania typu `mat.shader == MarshProps.SHADER` zamień na `Stylize.base_shader(mat) == …`; dotyczy `MarshMood._plants()`.
5. W nowym shaderze ziemi usuń ze starego kodu drobne grudki z bliska (blok `if (near > 0.0)`) i szum co 4 m, a `noise_tex` ustaw na `filter_linear_mipmap_anisotropic`. Inaczej zamiast plam farby widać rozciągnięte smugi. Wzór: `LookTrial.twin()`.
6. W `MarshMood`: jaśniejsza ziemia (kolory próby są w `LookTrial.recolor()`), krawędź farmera ok. 4× słabsza, krawędź stworów ok. 0,6 dzisiejszej, żeby było je widać.

**Wynik kroku 3, ekran (2026-12-22, do akceptacji)**

- Zrzuty: `art/source/sketches/look_3_marsh_screen.jpg`. Tonemapper liniowy, nasycenie 1,11, kontrast 1,1, winieta 0,36, poświata szersza w dzień i słabsza w nocy.
- Ocena krytyka: „po poprawkach” ([Krytyka_kadrow.md](Krytyka_kadrow.md)). Po uwagach ziemia i dal są jaśniejsze (światło otoczenia 2,2, słońce 1,6, dal 1,45), a różowa blizna świeci nocą słabiej. Tarcza zostaje bladożółta: mocniejsza wypalała się na biało i zasłaniała żebra.
- **Uwaga autora:** dzień ma być jaśniejszy, noc ciemniejsza. Poprawione, pary dzień/noc z tych samych miejsc: `look_3_marsh_day_night.jpg`. Farmer nie ma już nocą własnego światła (`fill` 0).
- Średnia jasność kadru jak wzorzec (0–255): dzień 130, noc 27, `MA_M.jpg` 124. Przed uwagą autora dzień miał 113.
- Czas klatki przed uwagami bez zmian względem kroku 2 (12,5–14,9 ms). Po uwagach zmieniły się tylko wartości liczbowe; pomiar do powtórzenia przy kroku 6.

### Krok 3a: woda

Dziś woda odbija całą scenę (3,1–4,8 ms). W kadrze odbija tylko niebo i tarczę, a uwagę przyciągają plamy rzęsy. Autor dostanie oba warianty z czasem klatki. Wcześniej odbicia świadomie zostały, dlatego nie wyłączymy ich bez decyzji.

Zrzuty: `art/source/sketches/look_3a_marsh_water.jpg`. Pomiar z 2026-12-22 (dzień, GTX 1050, 1920 × 1080, dwa przebiegi zgodne do 0,1 ms):

| Kadr | A: odbija wszystko | B: tylko niebo | Zysk |
|---|---|---|---|
| `ref` | 14,2 ms | 11,2 ms | 2,9 ms |
| `water` | 14,1 ms | 11,1 ms | 3,0 ms |
| `barrow` | 13,1 ms | 10,6 ms | 2,4 ms |

Kolor głębi: `look_3a_marsh_depth.jpg`, obecna oliwkowa albo ciemnoniebieska z jaśniejszą, morską płycizną (`water=blue`, w kodzie `MarshMood.blue_deep`, domyślnie wyłączona). Oba kolory kosztują tyle samo: 11,1–11,2 ms z odbiciem samego nieba. **Autor wybrał (2026-12-23): odbicia A (woda odbija wszystko, jak dotąd) i ciemną głębię.** Bagno z odbiciami to 14,1–14,2 ms nad wodą, więc na kroki 4 i 5 zostaje ok. 2,5 ms do limitu 16,7 ms.

### Krok 4: powietrze

- Porównać mgłę przestrzenną z ok. 9 miękkimi płatami mgły jak w scenie próbnej i zostawić tańszą, która wygląda dobrze.
- Najwyżej 4 smugi światła w kadrze. Świetliki już są (`MarshLights`).
- Mgła nie zasłania pijawek, żab, linii brzegu ani drogi.

**Zaakceptowane 2026-12-23: autor wybrał wersję 3, gęstszą dal i mocniejsze smugi** (`art/source/sketches/look_4_marsh_air_more.jpg`). Wartości są w `LandLook.TUNE`. W burzy płaty biorą kolor burzowej mgły.

- Wspólny klocek `LookAir` (`scripts/fx/look_air.gd`, `art/materials/look_air.gdshader`): 44 miękkie płaty mgły wokół gracza i najwyżej 4 smugi światła, które rozchodzą się od tarczy. Włącza go `LandLook` dla krain z kluczem `patches`; na nowym bagnie zastępuje mgłę przestrzenną.
- Płaty znikają bliżej niż ok. 8 m od kamery, więc nie zasłaniają farmera ani walki. W burzy i mgle poziomu II mgła gęstnieje, a smugi gasną.
- Po uwagach krytyka: płaty są szersze i niższe, w kolorze dali, gęstsze nad wodą, a słabsze tuż przed pniem. Smugi są szersze i słabsze, omijają kurhan i góry orientacyjne. Pijawki, żaby i brzeg są czytelne (kadry `leech` i `creatures`).
- Stary wygląd dalej ma mgłę przestrzenną (F5 wraca do niej).

| GPU | Mgła przestrzenna | Płaty i smugi |
|---|---|---|
| `ref` dzień | 14,2 ms | 13,5 ms |
| `water` dzień | 14,0 ms | 13,2 ms |
| `ref` noc | 14,9 ms | 14,1 ms |
| `water` noc | 14,9 ms | 14,1 ms |

### Krok 5: noc i pogoda

**Zaakceptowane 2026-12-23.** Kadry i film z marszu: `art/source/sketches/look_5_marsh_night.jpg` i `.mp4`.

- Wspólna fala: `NightWave` (`scripts/fx/night_wave.gd`) i `look_wave()` w `look.gdshaderinc`. Pierścień rusza przy krokach, najwyżej co 2 s, biegnie 9 m/s, po 12 m ma połowę siły i gaśnie na 32 m; każdy starszy jest słabszy. Szkic łąki miał 2,2 m/s, ale farmer idzie 5 m/s i biegnie 8,5 m/s, więc taka fala zostawała za kamerą. Mocniejszy po lądowaniu. Gdy farmer stoi, nowe nie powstają.
- Materiały z `LOOK_FRAGMENT` i `LOOK_FRAGMENT_LITE` dostają falę same, a ziemia także świecące ślady stóp (`TrailMap`). Własne shadery, np. woda: `EMISSION += look_wave(pozycja, siła)`.
- Inna kraina włącza ją kluczem `wave` w `LandLook.TUNE`. Kolor bierze się z palety krainy albo z jej klucza `wave`.
- Nocne niebo, dal i światło księżyca mają chłodny, nasycony odcień krainy (`night_hue`) i są jaśniejsze od ziemi, żeby było na nich widać sylwetki. Tarcza ma nocą 55% wielkości (`disc_night`).
- Film z marszu: `_look_bench` z `film=8` i `--write-movie`.
- Koszt fali: 0,3–0,5 ms. Noc: 14,7 ms (`ref`, `water`), najcięższy kadr `leeches` (gęste pałki nad wodą) 16,0 ms, z tego odbicia w wodzie 3,5 ms.
- Agent bagna: nocą świeci obrys cienia Bonepickera, pałki-szpony i końcówki pędów, a blizny olbrzymów są słabsze.

- Decyzje autora z 2026-12-22: noc jeszcze ciemniejsza, z bioluminescencją i falą światła od kroków, jeden wspólny klocek z kolorem krainy ([Styl_graficzny.md](Styl_graficzny.md), sekcja „Noc”). Farmer nie ma nocą własnego światła, więc `fill` w nocy schodzi do zera.
- Noc to ta sama kraina, tylko ciemniejsza. `MarshMood` już tak działa: mgła ma nocą 38% jasności dnia.
- Sprawdzić burzę, mgłę poziomu II i cień Bonepickera na ziemi, bo gracz musi go widzieć.
- Style B i C dostają te same ustawienia z własnymi kolorami. Pokazujemy je, gdy A jest zaakceptowany.

### Krok 6: pomiar

GPU w ms, GTX 1050, 1920 × 1080, 2026-12-23, karta wolna, latarka włączona, nocą dwie fale naraz. Limit 16,7 ms. Kadry: `art/source/sketches/look_6_marsh_final.jpg`.

| Kadr | Dzień: stare | Dzień: nowe | Noc: stare | Noc: nowe |
|---|---|---|---|---|
| lądowisko `pad` | 17,2 | 12,9 | 17,9 | 13,9 |
| brzeg `water` | 15,1 | 13,4 | 16,3 | 14,7 |
| kurhan `barrow` | 16,0 | 12,4 | 17,0 | 13,3 |
| kadr wzorcowy `ref` | 15,6 | 13,7 | 16,3 | 14,7 |
| olbrzym `titan` | 15,5 | 14,8 | 17,0 | 16,0 |
| stwory `creatures` | 15,4 | 13,6 | 16,6 | 15,0 |
| łęg pijawek `leeches` | 16,2 | 15,0 | 17,8 | 16,5 |

Nowy wygląd mieści się w limicie wszędzie, stary przekracza go na lądowisku w dzień i w czterech z siedmiu kadrów nocą. Najmniejszy zapas ma łęg pijawek nocą: 0,2 ms. Po nowych stworach pomiar trzeba powtórzyć.

**Krok 7 zrobiony 2026-12-26:** autor zdecydował „Włącz od razu”, więc `LandLook.ACCEPTED` zawiera `marsh`. Stary wygląd bagna usunięto tego samego dnia po słowach autora „można sprzątać”; można go odzyskać tylko z gita.

- Sprawdzone w oknie: wejście na bagno z farmy daje nowe modele, światło, wodę i kolory farmera, noc bez latarki.
- Uruchomienie samej sceny `expedition_marsh.tscn` (F6 w edytorze) raz pokazało bledszy kapelusz i plecak. Przy wejściu z farmy tego nie ma; przyczyna nieznana.
- `tests/_look_bench.gd` bez argumentu `look=` pokazuje teraz to, co jest w grze. Przedtem cofał światło do starego.
- `test_marsh`, `test_marsh_seeds` i `test_look` badają wygląd z gry. Sprawdzenia starego bagna usunięte razem z nim.
- Walka nocą zmierzona (8 ruszających się i atakujących stworów, żywe pijawki, trafienia, śmierci, fala; 900 klatek; `tests/_look_bench.tscn -- time=0.95 crowd fight only=leeches flashlight wave`):

| Kadr | GPU, mediana | 95% klatek do | klatek ponad 16,7 ms | cała klatka, mediana |
|---|---|---|---|---|
| łęg pijawek, latarka | 16,9 ms | 17,3 ms | 501 z 900 | 17,5 ms |
| łęg pijawek bez latarki | 16,5 ms | 16,9 ms | 291 z 900 | 17,2 ms |
| brzeg wody, latarka | 15,3 ms | 16,1 ms | 15 z 900 | 16,1 ms |
| łęg pijawek, latarka, stare bagno | 18,1 ms | 18,9 ms | 900 z 900 | 18,7 ms |

- Pierwszy przebieg łęgu z latarką dał medianę 16,5 ms i 330 klatek ponad limit, więc wynik waha się o ok. 0,3 ms.
- W łęgu nocą brakuje więc ok. 1 ms do równych 60 kl./s. Przyjęte rozwiązanie (niżej): na bagnie liczyć obraz świata w 95% szerokości i wysokości (szacunek: 1 ms mniej, napisy bez zmian). Zmierzone koszty w tym kadrze: odbicia 3,5 ms, poświata 1,4 ms, 75% boku zamiast 100% daje 5,0 ms.
- **Obraz świata 95% (włączony w grze, decyzja autora z 2026-12-26: „Włącz 95%”):** `art/source/sketches/look_7_marsh_scale.png`. Walka nocą w łęgu z latarką, oba rozmiary na przemian w jednej walce (`fight pair=1,0.95`): 100% mediana 17,1 ms, 95% klatek do 17,4, ponad 16,7 ms 74% klatek; 95% mediana 16,0 ms, 95% klatek do 16,3, ponad limit 2%. Cała klatka: 17,7 i 16,7 ms. Osobne uruchomienia różnią się między sobą nawet o 0,9 ms, więc porównywać tylko na przemian. W grze: klucz `image_scale` w `LandLook.TUNE`, tylko nowe bagno; wyjście z bagna (`leave()`) wraca do 100%. Sprawdzone w oknie na trasie farma, bagno, farma, menu: 1,0 / 0,95 / 1,0 / 1,0.
- Próba autora z licznikiem klatek nadal możliwa: [Bagno_proba.md](Bagno_proba.md).
- **Sprzątanie starego bagna zrobione 2026-12-26** (krok 13 w [planie bagna](Bagno_nowy_styl_plan.md)). Bagno jest w `LandLook.NEW_ONLY`, więc F5 i `look=old` nic tam nie zmieniają. Ze wspólnych plików zniknęły: LUT krainy (`_lut()`, klucz `lut`, `ramp` w paletach), stałe `MARSH_*` i zmienna `marsh` w `DayNight`. Wartości światła, nieba i mgły bagna są takie same przed i po (3 odmiany, 7 pór, pogoda i burza, z mgłą i bez).

#### Pomiar końcowy po stworach i odmianach (kroki 11–12 agenta bagna)

GPU w ms, bagno zielone. „Najgorzej”: noc, osiem nieruchomych stworów, latarka i fala, bez strzałów i efektów broni.

| Kadr | Dzień | Noc | Najgorzej |
|---|---|---|---|
| lądowisko | 12,8 | 13,4 | 14,0 |
| brzeg | 13,4 | 14,1 | 14,8 |
| kurhan | 12,3 | 12,9 | 13,6 |
| kadr wzorcowy | 13,5 | 13,7 | 14,9 |
| olbrzym | 14,5 | 15,2 | 16,0 |
| stwory | 13,3 | 14,0 | 14,8 |
| łęg pijawek | 14,7 | 15,5 | 16,4 |

Zmierzone 2026-12-23 po akceptacji kroku 12. Olbrzym i łęg w najgorszym przypadku: niebieskie 16,0 i 16,3 ms, czerwone 16,1 i 16,4 ms. Wszędzie poniżej 16,7 ms; cel 15 ms bez walki przekraczają tylko olbrzym i łęg nocą.

#### Odbicia w wodzie: czy da się taniej

Kadry: `art/source/sketches/look_6_marsh_reflections.jpg`. GPU nocą, bez latarki, `ref` / `leeches`:

| Wariant | ms | Uwagi |
|---|---|---|
| 1. Dziś (cała scena, 16 kroków, połowa rozdzielczości) | 14,2 / 15,6 | **zostaje**, potwierdzone przez autora 2026-12-23 |
| 2. Krótszy zasięg (8 kroków) | 14,1 / 15,5 | oszczędność 0,1 ms, odbicia prawie znikają: nie warto |
| 3. Tylko niebo | 11,2 / 12,2 | odrzucony przez autora w kroku 3a |
| 4. Sonda (`ReflectionProbe`, zapamiętane otoczenie) | 11,8 / 12,9 | duże, miękkie odbicia drzew; każde odświeżenie to jedna klatka 21–23 ms i skok obrazu w wodzie |
| Pełna rozdzielczość odbić | 15,1 / 16,8 | ponad limit |

Osiem stworów w kadrze, połowa trafiona, nocą w najcięższych miejscach: 15,5–15,7 ms (spokój 15,3–15,4). Stwory stoją w miejscu, bez strzałów i efektów broni.

#### Latarka

Decyzja autora z 2026-12-23: w krainie z nowym wyglądem latarka jest zgaszona na początku każdej nocy, a F zapala ją na tę noc (`Player.dark_start`). Stare krainy i zapis gry (`GameState.flashlight_on`) bez zmian.

### Co musi zrobić agent bagna

Bez tego bagno będzie miało kolory kadru, ale nie jego kształty:

- trawa i turzyce: mniej kęp, każda szersza i jaśniejsza na końcach,
- grubsze, bardziej pokręcone pnie i konary,
- wierzby o mniejszej liczbie większych liści,
- większe kwiaty akcentu zamiast drobnych kropek.

## 7. Farma w pełnym dniu: czy wystarczy to samo cieniowanie?

**Tak.** `MA_M.jpg` i `FA_M.jpg` narysował ten sam shader `paint.gdshader` [K]. Różnią się tylko wartościami:

| Ustawienie | Bagno | Farma w dzień |
|---|---|---|
| Kolor krainy w materiałach | ok. 22% | ok. 5% |
| Początek i koniec mgły | 11–108 m | 24–262 m |
| Siła mgły | 0,92 | 0,69 |
| Mgła przy ziemi | do 1,6 m | brak, tylko 3 lekkie płaty w oddali |
| Promień tarczy | ok. 9° | ok. 4° |
| Wysokość światła | ok. 21° | ok. 33° |
| Siła słońca | 1,5 | 1,3 |
| Nasycenie i kontrast | 1,11 i 1,1 | 1,18 i 1,1 |
| Chmury | cienkie smugi | duże, jasne kłęby |

W grze farma ma jednak rzeczy, których bagno nie sprawdzi. Dlatego wspólny kod od początku musi umieć:

- **Wiele kolorów naraz.** Na farmie kolory pochodzą z modeli, a kolor krainy prawie nic nie zmienia. Jego siła musi być osobna dla każdej krainy i materiału.
- **Ruchome słońce.** Kierunek i kolory światła zmieniają się co klatkę, a na bagnie stoją.
- **Białe powierzchnie w słońcu.** Kadłub rakiety i jasna ścieżka nie mogą się przepalić, więc próg i siła poświaty są osobne dla każdej krainy.
- **Gotowe malowane tekstury.** Budynki `*_painted` mają własny rysunek, więc dodatkowe plamy muszą być na nich słabsze albo wyłączone.
- **Liście wycinane w shaderze** (`flora_leaf`): miękkie światło i prześwit bez zmiany ich kształtu.
- **Cienie chmur:** kolor cienia zgodny ze światłem z dołu, a nie stały błękit.
- **Czytelność upraw:** dojrzała, sucha i zmutowana roślina muszą się różnić także w nowym świetle.

**Zabezpieczenie:** w kroku 2 bagna robimy próbny zrzut farmy w południe z tym samym cieniowaniem. Autor widzi go tylko do oceny, a farma w grze się nie zmienia. Jeśli coś nie pasuje, poprawiamy wspólny kod, zanim oprze się na nim całe bagno.

Szczegóły farmy i łąki dopiszemy, gdy Zarządca przekaże potrzeby z `docs/Farma_nowy_styl_plan.md` i `docs/Laka_nowy_styl_plan.md`.

### Stan farmy: krok 1, światło, niebo i noc na starych modelach (2026-12-23)

Kadry stare i nowe: `art/source/sketches/farm_look_1_light.jpg`. **Zaakceptowane przez autora 2026-12-23**, po poprawkach z uwag krytyka. Działa za `look=new`; zwykła gra i menu bez zmian.

- `LandLook.TUNE["farm"]` (tylko „new”) i `LandLook.PALETTES["farm"]`: dzień, niskie słońce (`dusk`) i noc. Stary wygląd farmy nadal robi samo `DayNight`; F5 włącza nowy i wraca dokładnie do starego (test).
- Słońce wschodzi o 0,225, zachodzi o 0,775, w południe stoi 35° nad bramą. Kolory nocy przychodzą dopiero po zachodzie, więc zmierzch jest złoto-różowy. Potem wschodzi księżyc. Światło nie schodzi niżej niż 14°.
- Nad horyzontem jasny pas (`horizon`): kremowy w dzień, złoty o zmierzchu; góry są na nim sylwetkami. Niskie słońce jest mocniejsze (`dusk_sun`).
- Niebo: osobne białe kłęby (`puffy` w `marsh_sky.gdshader`). Noc: granat, fala od kroków w mięcie, latarka zgaszona, góry i rośliny świecą słabiej (`night_glow_top`, `mountain_glow`), żeby dom, brama i uprawy były najczytelniejsze.

| GPU, pełna farma | Stare | Nowe |
|---|---|---|
| jak `FA_M`, dzień / noc | 14,3 / 14,9 | 13,8 / 14,0 |
| pole, dzień / noc | 15,1 / 15,8 | 14,7 / 14,9 |
| dom, dzień / noc | 15,3 / 15,4 | 14,3 / 14,4 |

### Stan farmy: cienie chmur (przyjęte przez autora 2026-12-26)

Kadry: `art/source/sketches/farm_look_3_clouds.jpg`, ruch w tempie gry (5 m/s): `farm_look_3_clouds.mp4`. Tylko nowy wygląd (`look=new`), scena prób i pomiaru: `tests/_look_clouds.tscn`.

- Rysuje je dotychczasowy `Clouds` (jeden prostokąt na ekranie), więc cień pada także na domy, uprawy i farmera. W shaderach ziemi i trawy nic się nie zmienia.
- Kolor cienia to część światła, która zostaje bez słońca (`up` krainy), a nie stały błękit. Siła 0,6 (`cloud_shadow`), plamy 4 razy mniejsze niż w starym wyglądzie (`cloud_finer`), bo tamte były większe niż cała farma.
- Gasną przy niskim słońcu, w burzy i w nocy; wyłącza je też ustawienie Cloud shadows.
- Po uwagach krytyka: węższy, falisty brzeg plamy, słaby cień na ścianach odwróconych od słońca, brak cienia na górach w tle i na portalu.
- Koszt w dzień 0,5–0,6 ms, w nocy zero. Pełna farma w dzień z cieniami: 14,5 (jak `FA_M`), 15,5 (pole), 15,3 ms (dom), czyli do 0,5 ms ponad cel farmy 15 ms, a poniżej granicy 60 kl./s (16,7 ms).
- Kłęby na niebie i cienie na ziemi mają osobne kształty.

Do zrobienia później: shadery `*_look` farmy i nowe modele (agent farmy).

### Las: pierwszy zestaw światła (2026-12-27, przed oceną autora)

Tylko z `look=new`, na prośbę agenta lasu, po przyjęciu nowych olbrzymów. Bez `ACCEPTED`, więc w zwykłej grze nic się nie zmienia.

- Kolory z kadru `FO_M`, siły ze szkicu olbrzymów: `TUNE` i `PALETTES` `mushroom` w `land_look.gd`.
- Zamiast tarczy jasna plama (`disc_radius` 0). Stoi stale ok. 29° w prawo od kierunku lądowisko → arena, żeby nie wskazywała bossa (nowy klucz `toward`).
- Słup światła lądowiska nie znika we mgle, bo jego shader jej nie używa.
- Dawny półmrok (`DayNight.canopy`) na nowy wygląd nie działa.
- Płaty mgły wyłączone: zasłaniałyby doły i brzeg kanionu. Smugi światła najwyżej 4.
- Obejrzane na 16 kadrach lasu, dzień i noc. **Do zrobienia przez agenta lasu:** ziemia, jaskinie, detale i wioska mają stare materiały, więc ziemia jest prawie czarna, a jaskrawa zieleń zostaje.
- Czas karty zmierzony przez agenta lasu, ze starą ziemią i roślinami: kadr jak `FO_M` 11,5–11,8 ms, wioska 13,4, arena 12,7–12,9. **Ponad 15 ms:** lądowisko 16,2, Polana 16,8, grupa stworów 16,7. Burzy nie obejrzano ani nie zmierzono.

### Łąka: pierwszy zestaw światła (2026-12-27, przed oceną autora)

Tylko z `look=new`, na prośbę agenta łąki przekazaną przez Zarządcę. Bez `ACCEPTED`, więc w zwykłej grze nic się nie zmienia.

- Kolory dnia z miodowej palety B2, noc ze szkicu `meadow_look_B2_honey_night5`: `TUNE` i `PALETTES` `meadow` w `land_look.gd`.
- **Tarcza stoi stale na zachodzie, 12° nad horyzontem**, promień 5° w dzień i 2,75° w nocy. O świcie i zmierzchu zmieniają się same kolory: najpierw złoto, potem noc. Te kolory dobrałem sam, w planie łąki ich nie było.
- **Łuk 300 m od środka:** środek prześwitu ok. 64 m nad ziemią, prześwit co najmniej 80 m szerokości. Sprawdzone na prostym pierścieniu. Tarcza jest nieskończenie daleko, więc stoi w łuku tylko dla gracza patrzącego przez niego prosto na zachód; łuk na wprost lądowiska miałby z = 66.
- Góry w tle odsuwają się sprzed tarczy (`clear_disc`). Góra przypięta w scenie metadaną `kind` zostaje na miejscu, więc łuk trzeba przypiąć w ten sposób.
- Mgła kończy się na 116 m, przed znikaniem drzew (120 m). Poziom II: ta sama barwa, koniec na ok. 75 m.
- Mniej gwiazd: nowy klucz `star_cut`.
- Czas karty, stary i nowy wygląd na zmianę w jednym uruchomieniu, stare modele i nowa mapa: różnica od −0,4 do +0,6 ms. Start 11,4 ms, zachód 12,8, brzeg 12,6, nora 14,6 (stary wygląd: 14,5). Mierzone przed dodaniem kolorów zmierzchu, które zmieniają tylko liczby.
- **2026-12-30, jaśniejsza noc** (prośba autora, zgoda Zarządcy; wpisał agent łąki, zmienił tylko noc wpisu `meadow`): `sun_energy` 0,3 → 0,85, `ambient` 0,8 → 2,6, `fog_light` 0,8 → 1,0, `up` `1a3448` → `22405e`, `haze` `0c2636` → `10304a`, `mid` `0a2436` → `0c2a44`. Wzór: noc farmy `farm_look_13b_night.jpg`, zrzuty: `meadow_ground_3.jpg`. Dzień bez zmian.
- **2026-12-31, ciemniejsza noc łąki i mocniejsze kolory** (prośba autora, wpisał agent łąki): noc `sun_energy` 0,85 → 0,55, `ambient` 2,6 → 1,65, `fog_light` 1,0 → 0,9, `sky_light` i `halo_light` 1,0 → 0,75, `up` `22405e` → `1e3a53`, `haze` `10304a` → `0e2b40`, `mid` `0c2a44` → `0b273d`. Nowy, nieobowiązkowy klucz `saturation_night` (łąka 1,45); kraina bez niego ma nocą to samo nasycenie co w dzień.
- **2026-12-31, noc łąki nr 5** (wybór autora, wpisał agent łąki): noc `sun_energy` 0,098, `ambient` 0,294, `fog_light` 0,16, `sky_light` i `halo_light` 0,134, `horizon` 0,071, `night_glow_top` 0,75, `saturation_night` 1,95, `fill` 0,35. Nowe, nieobowiązkowe klucze: `fill_night` (kolor światła farmera nocą) i `mountain_haze` (jaśniejsza mgła gór niż świata, `MountainGen.haze`). Krainy bez tych kluczy wyglądają jak dotąd.
- Ziemia i rośliny mają stare materiały, więc trawa jest zielona, a nocą rośliny świecą za mocno. To kroki agenta łąki.
- Przez krótką chwilę między złotym zmierzchem a nocą niebo jest szarooliwkowe. Do oceny z nowymi modelami.

## 8. Sprzątanie

Rzecz wspólną usuwa się dopiero wtedy, gdy **nie używa jej żadna kraina, menu ani `combat_lab`**, a autor zaakceptował nowe wersje.

| Kiedy | Co usunąć |
|---|---|
| Po akceptacji danej krainy | stare wejścia jej shaderów. Na bagnie też LUT i dawne wartości w `MarshMood` (robi to agent krainy) |
| Gdy przejdą farma, menu i łąka | stare wersje ziemi i drzew, nieużywane style chmur |
| Gdy przejdzie też Grzybowy Las | `ColorGrade` i stary kształt nieba. Las też używa tej gradacji, więc nie wcześniej |
| Gdy przejdą też Frost Peaks | stary profil `Stylize`, stare wersje gór, stara ścieżka i stałe `CANOPY_*`, `FROST_*` w `DayNight`, przełącznik, F5 i lista krain |
| Na samym końcu | porównania stare/nowe w testach i pomiarach |

Przed usunięciem sprawdzamy nazwę pliku, `uid` i ścieżki składane w kodzie. Pliki spoza gita usuwamy tylko za zgodą autora. Potem całe `tests/run_tests.ps1` i lista usuniętych rzeczy.

Linia z `MARSH_MOON_ENERGY` w `DayNight.apply()`, która stała w złym bloku, zniknęła przy sprzątaniu bagna (2026-12-26).

## 9. Ryzyka

| Ryzyko | Co robimy |
|---|---|
| Nowy wygląd przecieka do starych krain przez wspólne materiały | przywracanie przy wyjściu i `tests/test_look.gd` |
| Stwory i rośliny kopiują materiały w trakcie gry (`creature.gd`, `plant.gd`, `player.gd`, `hit_fx.gd`) | `Stylize` dalej używa zwykłych materiałów Godota, więc kopie i świecenie działają jak teraz |
| Własne światło w shaderach psuje błysk trafienia albo rozpad ciała | sprawdzenie w `combat_lab`, uzgodnienie z sesją „Walka” |
| Światło zza rzeczy zaciemnia wrogów od strony gracza | jasna krawędź i zrzut z grupą stworów w każdej krainie |
| Kolory z kadrów wychodzą inaczej przez tonemapper | porównanie w kroku 1, zanim zaczniemy stroić resztę |
| Kilka sesji zmienia te same pliki | wspólne pliki tylko tutaj, kolejność ustala Zarządca |

## 10. Pytania do autora

1. **Czy bagno robimy najpierw w zielonym stylu A?** Tak wygląda kadr wzorcowy i tak jest dziś w grze. Style B i C potem.
2. **Czy woda bagna może odbijać tylko niebo i tarczę?** Propozycja: tak, daje 3,1–4,8 ms. Decyzja po zrzutach obu wariantów.
3. **Czy słońce w innych krainach ma wędrować?** Na bagnie tarcza stoi. Propozycja: na farmie i w górach wędruje, ale nisko (do ok. 35°), żeby światło częściej padało zza rzeczy.
4. **Jaka ma być noc?** Dziś na farmie i łące jest prawie czarna. Propozycja: ciemna wersja kolorów krainy, z widocznymi sylwetkami. Najpierw szkic.
5. **Czy wolno liczyć obraz w 75% rozdzielczości?** Propozycja: tylko w ostateczności, prawdopodobnie na Szczytach.
6. **Czy farmer dostaje nową sylwetkę razem z pierwszą krainą?** W kadrach jest niższy, grubszy i ma większy kapelusz. Propozycja: nie, teraz tylko kolory i światło, a postać jako osobne zadanie.

**Do Zarządcy Poziomami:** kto prowadzi pliki `marsh_*` i `MarshMood`, skoro bagno jest pierwsze? Shadery krain nie są na liście plików wspólnych.
