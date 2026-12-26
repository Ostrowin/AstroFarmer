# Farma w nowym stylu: spis i plan

Stan na 2026-12-22. **Plan zaakceptowany przez autora 2026-12-22, decyzje w punkcie 13. Start po sygnale, że bagno jest skończone. Krok 0 zrobiony, kadry do porównań zaakceptowane przez autora (punkt 8). W grze nic nie zmieniono.** Wygląd określa [Styl_graficzny.md](Styl_graficzny.md), światło i cieniowanie prowadzi [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md). Ten plik mówi, co z farmą zrobić i w jakiej kolejności.

Oznaczenia: **[Z]** zmierzone wcześniej, **[K]** sprawdzone w kodzie, plikach lub na zapisanych zrzutach, **[P]** szacunek.

## 1. W skrócie

- Układ farmy już pasuje do kadru `FA_M.jpg`: kapsuła i chatka po lewej, brama na wprost. **Nic nie przestawiamy**, więc zapisy gry działają dalej.
- Najwięcej zmienią cztery rzeczy: miętowa ziemia ze ścieżką, szeroka trawa blisko domu, mniej drzew o prostszych kształtach oraz grube budynki.
- Uprawy zachowują zasady i większość pomysłów na kształt. Dostają grubsze formy i czystsze kolory.
- Nowe drzewa, skały i trawa powstają **obok starych**. Łąka zmieni się dopiero, gdy przyjdzie jej kolej.
- Pełna farma zajmuje dziś karcie 14,1–15,9 ms, pusta 12,4–13,0 ms [Z]. Stary wygląd nocą przy pełnym polu przekracza więc cel 15 ms.
- Start: po sygnale, że bagno jest skończone. Plan jest już zaakceptowany.

## 2. Czego nie zmieniamy

- Siatka 1 × 1 m, sadzenie w dowolnym miejscu, podlewanie, cykle, najazdy, zasięgi, koszty i zapis gry.
- Miejsca budynków, stawów, lądowiska i startu gracza.
- Nazwy ruchomych części modeli, na których opiera się kod [K]:

| Model | Części, które muszą zostać |
|---|---|
| Kapsuła | `Capsule`, `Hatch` |
| Snapper | `Head`, `Claw0`–`Claw5` |
| Boomshroom, Mistbloom | `Cap`, `Orbs` |
| Wszystkie uprawy | `<gatunek>_stage0`–`_stage2` |
| Dron | `Rotor0`–`Rotor3`, `TankWater` |
| Pole ryżu | `Rice0`–`Rice2` |

- Znaki stanu: susza, podlanie, dojrzałość, mutacje, ślady najazdu. Mogą wyglądać inaczej, ale muszą być tak samo czytelne.

## 3. Różnice między grą a kadrem, od najważniejszej

Podstawa: zapisane zrzuty `farm_plants_6_ingame.png`, `farm_plants_8_ingame2.png`, `cloud_2_shadows.png`, `trees_ingame_1_base_day.png` i `trees_ingame_2_base_outward_day.png`. Część jest starsza niż obecne kolory gry, dlatego krok 0 robi nowe.

| # | Co | W grze | W kadrze |
|---|---|---|---|
| 1 | **Porządek kolorów** | wszystkie barwy naraz, podobnej wielkości; trawiasta zieleń | mięta rządzi, reszta to akcenty, jasna ścieżka daje odpocząć oczom |
| 2 | **Ziemia i trawa przy domu** | pusty, gładki trawnik; w promieniu 11 m nie ma trawy [K] | gęste, szerokie kępy w łatach mięty, fioletu i koralu |
| 3 | **Trzy plany** | drzewa tworzą jeden równy pas | ciemniejszy przód, czytelny środek, blada dal |
| 4 | **Światło** | w południe słońce do 68° nad horyzontem [K], ostre progi cienia | nisko i zza rzeczy, miękkie, przebija przez liście |
| 5 | **Drzewa** | 8 rodzajów, dużo drobnych liści, część wygląda jak palma, świerk i wierzba | jeden kształt drzewa w trzech kolorach, gruby pokręcony pień |
| 6 | **Budynki** | cienkie elementy, realistyczny barak | rakieta-bania, dach jak kapelusz, gruby pierścień bramy |
| 7 | **Pole** | osobne krążki ziemi pod roślinami | jedna ziemia z grubymi bruzdami i płotem ze sznurem |
| 8 | **Góry** | pasma warstw i drobna faktura | wielkie, blade, proste bryły: muszla i skalne wieże |
| 9 | **Biele** | kryształowe kwiaty i kapelusze przepalają się w słońcu | biały kadłub ma widoczne plamy farby |
| 10 | **Noc** | prawie czarna | brak wzoru, potrzebny szkic |

## 4. Spis i ocena

**Zostaje**: bez zmian lub tylko nowe światło. **Przemalować**: ten sam kształt, nowe kolory i materiał. **Od nowa**: nowy kształt. **Usunąć**: znika z farmy.

### Ziemia, pole i woda

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Kształt terenu i wzgórza (`TerrainRing`) | zostaje | płaski środek jest potrzebny do sadzenia |
| Kolor ziemi (`ground.gdshader`) | od nowa | zieleń zamiast mięty, za małe łaty, brak ścieżki |
| Ścieżki | nowe, tylko kolor na ziemi | prowadzą wzrok do domu, warsztatu i bramy; można na nich sadzić jak dziś |
| Krążek ziemi pod rośliną (`plant_soil`) | przemalować i łączyć | sąsiednie krążki zleją się w jedną zaoraną łatę; stany suchy, mokry i dojrzały zostają |
| Siatka sadzenia i podgląd | zostaje | to interfejs; sprawdzić, czy widać ją na mięcie |
| 7 stawów (`pond.glb`) | od nowa | kanciaste kamienie i ziemskie trzciny; ToDo też wskazuje staw do wymiany |

### Uprawy

Wszystkie dostaną ten sam przepis: grubsza łodyga, mniej większych liści, jeden wyraźny owoc widoczny z 10 m.

| Uprawa | Ocena | Dlaczego |
|---|---|---|
| Snapper | przemalować | już jest gruby i prosty, znakomita czarna plama |
| Boomshroom | przemalować | dobry kształt, kapelusz przepala się w słońcu |
| Honeybell | przemalować, pogrubić łodygi | czytelne dzwonki, za drobne |
| Crystal Bloom | przemalować, uprościć kwiat | dużo ostrych płatków, kwiat świeci na biało |
| Voidberry | od nowa według tego samego pomysłu | najcięższa uprawa (18 tys. trójkątów [Z]), drobne liście, ginie z daleka |
| Mistbloom | od nowa według tego samego pomysłu | cienkie, przezroczyste pęcherze prawie znikają |
| Moonpetal, Glade Bloom | pogrubić i przemalować | cienkie łodygi i małe kwiaty |
| Cluster Shroom | od nowa: kępa kilku kapeluszy | dziś to ten sam model co Boomshroom [K], nie da się ich odróżnić |
| Heater Bloom, Thermal Pepper, Snowglass Lily | ocena w kroku 6 | nie ma zrzutu tych upraw na farmie; chłodne kolory Szczytów mogą zostać akcentem |
| Kiełki i zapasowe modele z prostych brył | kiełki od nowa, zapas usunąć na końcu | zapas ma stare oczy i paszczę [K]; najpierw sprawdzić, że żaden gatunek go nie używa |
| Złota krawędź dojrzałej rośliny, kropla suszy | zostaje, dostroić | czytelność pola; sprawdzić na mięcie i nocą |

### Budynki i rzeczy stawiane przez gracza

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Kapsuła i lądowisko | od nowa | w kadrze to pękata rakieta ze złotymi obręczami; ląduje i otwiera właz jak dziś. Wyższa niż dziś, to samo miejsce i ta sama kolizja przy ziemi |
| Chatka | od nowa | dach jak krzywy kapelusz, kadłub-beczka z tyłu, okrągłe okna, dymiący komin |
| Brama | od nowa | gruby pierścień z nitami i wirem; dziś dużo drobnych części. Świeci mocno, bo to cel gracza |
| Warsztat | od nowa | cienkie nogi i drobne narzędzia; potrzebna jedna duża sylwetka z 2–3 wielkimi narzędziami |
| Słupek płotu | od nowa | gruby słupek z kolorową czapką |
| Poprzeczki płotu | od nowa | dziś proste pudełka [K]; w kadrze żółty, lekko zwisający sznur |
| Traktor | **usunąć** | decyzja autora z 2026-12-22; zakres w punkcie 11 |
| Dron i dok | pogrubić i przemalować | mały model z cienkimi śmigłami; 35 części [K] |
| Mushroom Log | przemalować, odchudzić | 27 tys. trójkątów [K]; materiały z Grzybowego Lasu |
| Rice Paddy | przemalować, odchudzić | plik ma 77 tys. trójkątów na trzy etapy [K]; materiały z bagna |
| Resonance Harp, Cryo Pylon | przemalować później | rzadkie; materiały ze Szczytów, zrobimy je razem z tamtą krainą |
| Ślady najazdu | od nowa, małe | kulki i pudełka z prostych brył |

### Drzewa, krzewy, skały i trawa

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| **Nowe drzewo farmy** | nowe | jeden gatunek z kadru, trzy kolory liści: różowy, żółty, turkusowy |
| **Drzewo-meduza** | nowe | pomarańczowy kapelusz z fioletowymi mackami, drugi charakterystyczny kształt |
| Lanternwood, Lantern Parasol | usunąć | wiszące kulki; autor odrzucił drzewo z kulkami |
| Spiral Frond, Spiral Pine, Ribbon Weeper | usunąć | czytają się jak palma, świerk i wierzba |
| Prism Fan | usunąć | drobna, blada korona |
| Anemone | od nowa według tego samego pomysłu | gruby, kosmiczny koral pasuje, potrzebuje mniej grubszych macek |
| Drzewo-grzyb | przemalować, uprościć | dobry duży kształt; drobne prążki pod kapeluszem do poszerzenia |
| Krzewy: puffbush, fernclump, tendrilbush | usunąć | drobnica; zastąpi je flora z następnego wiersza |
| **Kosmiczna flora ze szkiców z 2026-12-19** | nowe, 3 gatunki | wybór autora z arkusza `farm_mood_sheet_gallery.png`: Talerzowiec, Organki i Poduszka, grubsze i prostsze; do tego jajowate rośliny i spirale z kadru. Reakcja na dotyk zostaje |
| Głazy | od nowa | miękkie bryły z rozmytą teksturą; mają być proste, z miętowym mchem na górze |
| Iglice | od nowa | kilka grubych klocków jak filar w kadrze |
| Gniazda kryształów | przemalować, mniej | akcent zamiast stałego elementu |
| Trawa | od nowa | cienkie igły; ma być szeroka, w łatach trzech kolorów, także przy domu |

Liczba drzew na płaskim terenie spada z ok. 1080 do ok. 500 (850 z `TreeScatter` i 230 z `GroveScatter` [K]), każde większe i w wyraźnych gajach z polanami. Dokładną liczbę dobierzemy na zrzucie.

### Tło, niebo, noc

| Rzecz | Ocena | Kto |
|---|---|---|
| Drzewa na wzgórzach (320) | od nowa, mniej | farma: te same nowe gatunki w najprostszej wersji |
| Góry: kształty | uprościć | farma: muszla i skalna wieża jak w kadrze, mniej warstw |
| Góry: cieniowanie i mgła | zmiana | wspólny wygląd |
| Kopuła na horyzoncie | nowa, jedna | farma: duża, fioletowa, spokojna plama z kadru |
| Niebo, słońce, chmury, cienie chmur, światło, mgła | zmiana | wspólny wygląd |
| Świetliki i zarodniki | przemalować | farma: nocą są kwadratowe, mają być miękkie; mało także w dzień |
| Świecący mech nocą | mniej, większe plamy | farma |
| Świecące czubki trawy | przygasić | farma: dziś świeci cały las, a ma świecić to, co ważne |
| Świecące ślady stóp | zostaje | farma |
| Światła pod grzybami | mniej | farma: do zmierzenia |
| Księżyce | duży biały zmniejszyć | wspólny wygląd; autor odrzucił duży księżyc |

**Farmer** nie należy do tego planu. W kadrze jest niższy i grubszy; pytanie o niego jest już w planie wspólnego wyglądu.

## 5. Noc na farmie: propozycja do szkicu

- Ziemia i niebo w ciemnym granacie z miętą, sylwetki czytelne bez latarki.
- Świecą w tej kolejności: brama, okna domu i rakiety, dojrzałe uprawy, potem kilka roślin.
- Góry i trawa świecą słabo albo wcale.
- Dom ma zapraszać do powrotu: ciepłe światło w oknach i na ganku, czytelniejsze niż góry. Szkic chatki (krok 4a) ma od razu wersję nocną. Farmer nie ma własnego światła.

## 6. Ruch

| Rzecz | Ruch |
|---|---|
| Trawa, liście, flora | wspólny wiatr, odginanie od farmera jak dziś |
| Drzewo-meduza | kapelusz oddycha, macki falują |
| Chatka | dym z komina, lekko bujający się czubek dachu |
| Brama | powolny wir |
| Płot | sznur drży przy porywie |
| Rakieta | mrugające światło na antenie |
| Uprawy | obecne kołysanie, podskok wzrostu, chwyt Snappera |

Ruch liczy shader. Wyjątkiem są rzeczy, które już dziś rusza kod.

## 7. Kroki

Każdy krok: **szkic → akceptacja → w grze → zrzut przed i po z tego samego miejsca obok `FA_M.jpg` + wersja szara + czas klatki → akceptacja.** Stare modele zostają w plikach do kroku 11.

| # | Krok | Szkic | Co autor ocenia |
|---|---|---|---|
| 0 | **Stan obecny.** Kadr gry ustawiony jak `FA_M`, zestaw zrzutów dzień, zmierzch, noc, menu. Pomiar pustej i pełnej farmy | — | czy kadry są dobrze wybrane |
| 1 | **Światło, niebo i cieniowanie** od agenta wspólnego wyglądu, na starych modelach | jego | nastrój dnia |
| 2 | **Ziemia i ścieżki**: mięta, duże łaty, jasna ścieżka | widok z gry i z góry | przebieg ścieżek, odcień mięty |
| 3 | **Trawa**: szerokie kępy w trzech kolorach, także przy domu | trzy gęstości | gęstość, czy widać pole |
| 4 | **Budynki**, osobno: 4a chatka, 4b rakieta, 4c brama, 4d warsztat | 2–3 ujęcia i czarna sylwetka każdego | każdy budynek oddzielnie |
| 5 | **Pole i płot**: łączona ziemia, słupki, sznur | pole suche, mokre i dojrzałe | czytelność stanów |
| 6 | **Uprawy**, w trzech partiach po 4 | arkusz: etapy, dzień, noc | każda partia oddzielnie |
| 7 | **Drzewa, skały i flora** | arkusz gatunków, potem widok z gry | kształty, potem rozstawienie |
| 8 | **Stawy i góry w tle** | widok z gry | horyzont |
| 9 | **Maszyny i rzeczy stawiane**: usunięcie traktora, potem dron, kłoda, pole ryżu | arkusz (bez traktora) | farma bez traktora; wygląd w ruchu |
| 10 | **Noc, zmierzch i menu główne** | arkusz pór doby | noc i ekran startowy |
| 11 | **Pomiar, testy, sprzątanie** | — | lista usuniętych rzeczy, końcowa akceptacja |

**Szkic kroków 2 i 3: autor wstępnie przyjął go 2026-12-23 z trawą B, ostatecznie oceni w grze.** Arkusz `art/source/sketches/farm_look_1b_ground.jpg`, po jednej rundzie krytyka. Robi go `tests/_farm_sketch_ground.gd`; z argumentem `walk` można po szkicu chodzić, na osobnym zapisie. Koszt trawy na karcie [Z]: A 0,8–1,0 ms, B 1,7–2,0 ms, C 3,2–3,7 ms, już z lżejszymi kępami z daleka. Pełna farma z trawą B: 14,6–15,8 ms przy celu 15 ms, jeszcze ze starymi drzewami, budynkami i uprawami.

Kroki 2, 4 i 6 nie zależą od siebie, więc kolejność można zmienić. **Szkice też czekają na koniec bagna:** Blendera i karty graficznej używa naraz tylko jeden agent (decyzja autora).

**Co może zmienić bagno:** odcienie po ustaleniu światła, wygląd nocy, sposób malowania modeli i to, które stare modele zostają.

## 8. Budżet klatki

Limit to 16,7 ms na GTX 1050 w 1920 × 1080. Plan wspólnego wyglądu wyznacza **15 ms bez walki**.

- Farma dziś: tabela kroku 0 niżej. Dawne 11,5–12,8 ms [Z] było bez upraw, farmera i interfejsu [K].
- Scena próbna: 11,6 ms [Z] w 75% rozdzielczości, bez wrogów i interfejsu. Agent wspólnego wyglądu szacuje ją na ok. 13 ms w pełnej rozdzielczości z tańszą poświatą [P].

| Część | Dziś [Z] | Cel [P] |
|---|---|---|
| Cienie słońca | 1,5–2,7 | ≤ 2,0 |
| Ziemia ze ścieżkami i mieszaniem łat | 1,4–2,1 | ≤ 2,0 |
| Drzewa, krzewy, skały | drzewa 0,9–2,5 | ≤ 2,0 |
| Trawa i flora | nie podano osobno | ≤ 2,0 |
| Poświata | ok. 1,4 | ≤ 1,4 |
| Chmury i ich cienie | 1,0–1,2 | ≤ 1,1 |
| Góry | nie podano osobno | ≤ 1,0 |
| Pełne pole, budynki, maszyny, farmer | uprawy 1,3–2,0, farmer 0,3–0,4, kłoda i ryż ok. 0,2; budynków osobno nie mierzono | ≤ 1,5 |
| Niebo, mgła, reszta obrazu i zapas | — | ≤ 2,0 |
| **Razem** | | **≤ 15,0** |

Skąd oszczędności:

- **Trawa:** w scenie próbnej gęsta trawa pokrywa tylko 36 × 33 m [K], a mapa ma 384 × 384 m. W grze gęsto będzie do ok. 25–30 m od kamery, dalej rzadko, a w dali zostaje sam kolor ziemi w tych samych łatach. Trawa nie rzuca cienia.
- **Uprawy:** cel to 3–5 tys. trójkątów na dojrzałą roślinę z bliska i najwyżej 2 materiały. Dziś jest to 4–18 tys. [Z].
- **Budynki i maszyny:** po 2–4 materiały zamiast 9–12; znika traktor i jego 101 części.
- **Drzewa:** mniej sztuk i mniej liści, każdy większy.
- Rozdzielczość 75% dopiero w ostateczności.

### Krok 0: pomiar z 2026-12-22 [Z]

GTX 1050, 1920 × 1080, świat 4242, z farmerem i interfejsem, stary wygląd. Czas karty w ms, mediana każdego z dwóch przebiegów; ostatnia kolumna to drugi przebieg (`tests/_farm_look_bench.gd`). Pełna farma jak w opisie niżej, z traktorem.

| Kadr | Pusta | Pełna | Cała klatka, pełna (95% klatek do) |
|---|---|---|---|
| jak `FA_M`, dzień | 12,4 / 12,5 | 14,1 / 14,1 | 14,7 (15,8) |
| jak `FA_M`, noc | 12,5 / 12,6 | 14,7 / 14,9 | 15,8 (17,7) |
| pole, dzień | 12,7 / 12,5 | 14,9 / **15,2** | 15,9 (16,7) |
| pole, noc | 13,0 / 12,8 | **15,6 / 15,9** | **16,9 (18,2)** |
| dom, dzień | 12,7 / 12,5 | 14,9 / 14,9 | 15,5 (16,3) |
| dom, noc | 12,7 / 12,6 | 14,9 / **15,4** | 16,0 (16,5) |

- Pełna farma kosztuje 1,7–2,8 ms więcej niż pusta, najwięcej nocą przy polu.
- Największe części: wszystkie cienie świateł 2,0–2,8 ms, uprawy 1,3–2,0, poświata 1,2–1,5, wygładzanie 0,7–1,3. Traktor, płot i interfejs mieszczą się w błędzie pomiaru.
- Zrzuty: `art/source/sketches/farm_look_0_vs_FA_M.jpg`, `farm_look_0_sheet.jpg`, `farm_look_0_menu.jpg`. Odtwarza je `tests/_farm_look_shots.gd`.

**Pomiar pełnej farmy:** 60 dojrzałych upraw, 30 słupków, dwa drony, pole ryżu, kłoda, farmer i interfejs, w dzień i nocą. To mój punkt odniesienia, liczby mogą się zmienić po uwagach autora. Obecny `tests/_farm_bench.gd` zostaje bez zmian, żeby wyniki dało się porównać.

## 9. Czego potrzebuję od agenta wspólnego wyglądu

Do przekazania przez Zarządcę Poziomami:

1. **Światło farmy:** słońce w dzień najwyżej ok. 35° nad horyzontem. W południe już dziś stoi po stronie bramy [K], więc światło zza rzeczy wyjdzie samo po obniżeniu.
2. **Klocki malowania** w `look.gdshaderinc` dla ziemi, trawy, liści, kory i skał: plamy farby, światło góra/dół, miękkie słońce, prześwit, jasna krawędź.
3. **Osobna siła plam dla każdego materiału**, żeby budynki z własnym rysunkiem nie dostały podwójnych plam.
4. **Odporność na biel:** kadłuby i jasna ścieżka bez przepalania.
5. **Kolor z wierzchołków i świecenie** w zwykłych materiałach upraw: mutacje i pulsowanie kopiują materiał w trakcie gry [K].
6. **Góry:** nowe cieniowanie działające także dla prostszych brył; mniej pasków warstw; kolory zależne od krainy.
7. **Chmury:** duże jasne kłęby, spokojne niebo nad polem.
8. **Noc:** kolory z punktu 5 i mniejszy księżyc.
9. **Menu główne:** używa tej samej doliny [K], więc przechodzi razem z farmą.
10. **Przełącznik krainy**, który obejmie także wybór starych lub nowych obiektów, nie tylko światła. Bez tego zrzuty przed i po będą wymagały dwóch wersji sceny.
11. **Mapa zajętych pól** jako parametr materiału: mała tekstura, jeden piksel na pole, mówi trawie i ziemi, gdzie rosną uprawy. Robię ją sam jako zwykły parametr farmy; proszę tylko o potwierdzenie, że nie koliduje ze wspólnymi shaderami.

## 10. Rzeczy wspólne z łąką

Sekcja dla agenta łąki. **Wspólne modele i generatory zmienia agent farmy, łąka je przejmuje.**

**Zasada:** nowe gatunki dostają nowe nazwy obok starych. `valley.tscn` przełącza się na nowe, a `expedition_meadow.tscn` używa starych do czasu swojej kolejki. Stare usuwamy, gdy żadna scena ich nie używa.

| Rzecz | Kto używa [K] | Co zrobi farma | Co zostaje dla łąki |
|---|---|---|---|
| `AlienTree` + `flora_leaf`, `flora_bark`, `flora_pod` | farma, łąka | nowe drzewo i drzewo-meduza jako nowe gatunki, z kolorami podawanymi z zewnątrz | wybór gatunków i własne kolory |
| `RockGen` + `flora_rock`, `flora_crystal` | farma, łąka; `DetailGen` (las, bagno) też korzysta z generatora | nowe głazy i filar jako nowe rodzaje; **stare bez zmian** | kolor i mech |
| `MushroomGen` + `flora_mush` | farma, łąka | prostszy wariant kapelusza | kolor, większe rozmiary |
| `rock.tscn`, `rock_stack.tscn`, `crystal_cluster.tscn`, `tree_*.tscn` | farma, łąka | nowe sceny obok, te same zasady kolizji | podmiana w swojej scenie |
| `TreeScatter`, `PropScatter` | farma, łąka | nowe ustawienia tylko z domyślną wartością równą dzisiejszej | własne liczby i gaje |
| `Bioluminescence` | farma, łąka | nowa trawa, okrągłe świetliki i mniej mchu jako osobny tryb | kolory trawy, gęstość |
| `TerrainRing` | farma, łąka | kształt bez zmian | nic |
| `ground.gdshader` | farma (`style 0`), łąka (`style 1`) | nowa ziemia z łatami, ścieżkami i maską | własny zestaw kolorów i przebieg ścieżek |
| `MountainRange`, `MountainGen` | farma, łąka, las, bagno, Szczyty | prostsze bryły jako nowe rodzaje; stare zostają dla innych krain | wybór brył |
| Lądowisko ewakuacji (`evac_beacon_painted`) | wyprawy, nie farma | nic | prowadzi agent krainy, która pierwsza go potrzebuje |

### Odpowiedź na prośby z planu łąki

[Laka_nowy_styl_plan.md](Laka_nowy_styl_plan.md) zachowuje gatunki, których farma się pozbywa. To dobrze, bo krainy będą się wyraźnie różnić.

| Prośba łąki | Odpowiedź |
|---|---|
| Kolory drzew, skał, grzybów i trawy osobne dla każdej krainy | tak, to **warunek kroków 3 i 7**. Paletę podaje scena krainy. Siatka przechowuje tylko odcień i maski (kora, liść, mech, owoc), a kolory są w materiale, osobnym dla każdej palety; dziś materiał jest jeden na gatunek dla całej gry [K]. Kształty pozostają wspólne. Gotowe, gdy to samo drzewo, głaz i kępa trawy mają na zrzucie próbnym dwie różne palety, a stara łąka się nie zmieniła |
| Grubsze `ribbon_weeper`, `anemone`, `lantern_parasol`, `lanternwood`, `cap_tree` | `anemone` i `cap_tree` robię w kroku 7, bo zostają na farmie. Pozostałe trzy jako dodatkowe zadanie dla łąki, po akceptacji farmy, z własnym szkicem |
| Jedna paleta skał i wyłączanie mchu | tak, w ustawieniach sceny |
| Strefy `keep_clear`, znaczniki, wysokości terenu | bez zmian |
| Ziemia łąki nie zmienia się przed czasem | tak; `ground_meadow.tres` zostaje na starym kodzie. Używa go też arena `combat_lab` [K] |

Dla obu krain:

- Miejsca obiektów zależą od ziarna świata. Zmiana liczby lub gatunków zmienia układ drzew w istniejących zapisach. Uprawy i budowle gracza są zapisane osobno, więc zostają na miejscu.
- Nowe drzewo albo głaz może wypaść tam, gdzie gracz już sadzi. Rozsiew farmy musi omijać zajęte pola.
- Pamięć generatora mieści 600 plików [K]. Nowe rodzaje dostają 8–12 wariantów zamiast 24, żeby stare i nowe zmieściły się razem.
- `Bioluminescence` rozpoznaje drzewa-grzyby po nazwie zaczynającej się od `Mushroom` [K]. Nowe obiekty muszą trzymać się tych nazw albo dostać grupę.

## 11. Sprzątanie na końcu

Dopiero po akceptacji nowej farmy w grze, według zasad ze [Styl_graficzny.md](Styl_graficzny.md). Wstępna lista, każdą rzecz trzeba wtedy sprawdzić jeszcze raz:

- **Zastąpione budynki:** `hut_painted`, `landing_pod_painted`, `gate_painted`, `workbench_painted`, `fence_post_painted` z teksturami, `pond.glb`.
- **Już dziś bez użycia w grze [K]:** `hut.glb`, `den.glb`, oraz `mountain.glb`, `tree_pine_painted.glb` i `tree_lantern_painted.glb`, które ładuje tylko laboratorium `tests/tree_lab.gd`.
- **Kod:** zapasowe modele z prostych brył w `plant_visuals.gd`, `landing_pod.gd`, `workbench.gd`, `fence_post.gd`.
- **Traktor (krok 9, decyzja autora):**
  - pliki `scripts/farm/tractor.gd` i `art/models/machines/tractor.glb`, część traktora w `tools/blender/machines_models.py`;
  - użycia w `main.gd`, `player_interaction.gd` i `test_machines.gd`; opisy w `README.md` i `ToDo.md`; pozycje w spisach dźwięków i muzyki;
  - wspólne pole `vehicle` i siedzenie farmera zostają dla przyszłych pojazdów;
  - stare zapisy muszą się wczytać: wpis `machines["tractor"]` jest pomijany;
  - skutek dla gry: znika sadzenie i zbiór pasem 3 pól. Podlewanie dronem zostaje;
  - pomysły zależne od traktora w `Biomy_brainstorm.md` i `Biomy_etapy.md` (głowice, ulepszenia od Chordlinga) wymagają osobnej decyzji autora.
- **Szkice i testy:** `tests/_farm_mood.*`, `tests/_farm_flora.gd` i zrzuty `farm_*`, gdy flora będzie w grze.
- **Po przejściu łąki:** stare wersje drzew, krzewów i skał oraz stary kod ziemi. Gatunki, które łąka zachowuje, zostają.

## 12. Ryzyka

| Ryzyko | Co robimy |
|---|---|
| Trawa zasłania uprawy i siatkę | maska zajętych pól, niższa trawa wokół pola, zrzut z kamery gry |
| Większa rakieta lub chatka wejdzie na posadzone uprawy | kolizje mieszczą się w dzisiejszych, chyba że autor zdecyduje inaczej |
| Dojrzałe rośliny giną wśród kolorowej flory | dzika flora poza rdzeniem farmy; złoty kolor dojrzałości tylko dla upraw |
| Zmiana wspólnego generatora popsuje inną krainę | nowe rodzaje obok starych, zrzut kontrolny łąki |
| Pełna farma nie mieści się w budżecie | pomiar w kroku 0, zanim powstaną nowe modele |
| Pole ryżu, kłoda, harfa i pylon mają materiały innych krain | przemalowanie dopiero, gdy dana kraina ustali swój materiał |

## 13. Decyzje i pytania do autora

Rozstrzygnięte 2026-12-22:

- **Rakieta:** decyduje agent farmy, ewentualne poprawki później. Przyjęte: wyższa niż dziś, na tym samym miejscu i z tą samą kolizją przy ziemi.
- **Pole:** może się samo zaorać. Sadzisz jak dziś, a sąsiednie rośliny łączą się w jedną ziemię z bruzdami.
- **Traktor:** usunąć z gry.
- **Szkice przed końcem bagna:** nie. Blendera i karty graficznej używa naraz tylko jeden agent.
- **Drzewa:** zostają drzewo z kadru, drzewo-meduza, drzewo-grzyb i niski koral (Anemone). Z farmy znikają Lanternwood, Ribbon Weeper, Spiral Frond, Prism Fan, Spiral Pine i Lantern Parasol.
- **Flora:** Talerzowiec, Organki i Poduszka. Unosek, Sprężyniec, Żyrokwiat i Nieśmiałek odpadają.

Pytania o noc, wędrówkę słońca i sylwetkę farmera są w [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md), punkt 10. Farma zależy od wszystkich trzech.
