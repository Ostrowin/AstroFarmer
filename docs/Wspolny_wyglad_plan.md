# Wspólny wygląd: plan przejścia na nowy styl

Stan na 2026-12-22. **Plan zaakceptowany przez autora. Kroki 0, 1 i 2 bagna zaakceptowane. Teraz agent bagna wpina malowanie do shaderów `marsh_*` (punkt 6), potem krok 3.** Styl opisuje [Styl_graficzny.md](Styl_graficzny.md), ten plik mówi tylko, jak do niego dojść.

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
- Tonemapper zostaje Filmic: liniowy dawał prawie ten sam obraz, tylko ciemniejszy.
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

### Krok 3a: woda

Dziś woda odbija całą scenę (3,1–4,8 ms). W kadrze odbija tylko niebo i tarczę, a uwagę przyciągają plamy rzęsy. Autor dostanie oba warianty z czasem klatki. Wcześniej odbicia świadomie zostały, dlatego nie wyłączymy ich bez decyzji.

### Krok 4: powietrze

- Porównać mgłę przestrzenną z ok. 9 miękkimi płatami mgły jak w scenie próbnej i zostawić tańszą, która wygląda dobrze.
- Najwyżej 4 smugi światła w kadrze. Świetliki już są (`MarshLights`).
- Mgła nie zasłania pijawek, żab, linii brzegu ani drogi.

### Krok 5: noc i pogoda

- Noc to ta sama kraina, tylko ciemniejsza. `MarshMood` już tak działa: mgła ma nocą 38% jasności dnia.
- Sprawdzić burzę, mgłę poziomu II i cień Bonepickera na ziemi, bo gracz musi go widzieć.
- Style B i C dostają te same ustawienia z własnymi kolorami. Pokazujemy je, gdy A jest zaakceptowany.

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

## 8. Sprzątanie

Rzecz wspólną usuwa się dopiero wtedy, gdy **nie używa jej żadna kraina, menu ani `combat_lab`**, a autor zaakceptował nowe wersje.

| Kiedy | Co usunąć |
|---|---|
| Po akceptacji danej krainy | stare wejścia jej shaderów. Na bagnie też LUT i dawne wartości w `MarshMood` (robi to agent krainy) |
| Gdy przejdą farma, menu i łąka | stare wersje ziemi i drzew, nieużywane style chmur |
| Gdy przejdzie też Grzybowy Las | `ColorGrade` i stary kształt nieba. Las też używa tej gradacji, więc nie wcześniej |
| Gdy przejdą też Frost Peaks | stary profil `Stylize`, stare wersje gór, stara ścieżka i stałe `MARSH_*`, `CANOPY_*`, `FROST_*` w `DayNight`, przełącznik, F5 i lista krain |
| Na samym końcu | porównania stare/nowe w testach i pomiarach |

Przed usunięciem sprawdzamy nazwę pliku, `uid` i ścieżki składane w kodzie. Pliki spoza gita usuwamy tylko za zgodą autora. Potem całe `tests/run_tests.ps1` i lista usuniętych rzeczy.

Do poprawienia przy okazji [K]: w `DayNight.apply()` linia z `MARSH_MOON_ENERGY` stoi w bloku `if indoor > 0.0`, więc na bagnie nigdy nie działa. Dziś tego nie widać, bo światło i tak ustawia `MarshMood`.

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
