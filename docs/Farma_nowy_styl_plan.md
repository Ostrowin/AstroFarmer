# Farma w nowym stylu: spis i plan

Stan na 2026-12-22. **Plan zaakceptowany przez autora 2026-12-22, decyzje w punkcie 13. Start po sygnale, że bagno jest skończone. Krok 0 zrobiony, kadry do porównań zaakceptowane przez autora (punkt 8). Kroki 2 i 3 (ziemia, ścieżka, trawa) są w kodzie gry od 2026-12-26, ale tylko pod `look=new`; zwykła gra pokazuje starą farmę.** Wygląd określa [Styl_graficzny.md](Styl_graficzny.md), światło i cieniowanie prowadzi [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md). Ten plik mówi, co z farmą zrobić i w jakiej kolejności.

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
| Brama | grupa `gate` i kolizja `CollisionPortal` (omijają ją cienie chmur) |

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
| 7 | **Pole** | osobne krążki ziemi pod roślinami | jedna ziemia z grubymi bruzdami i płotem ze sznurem. **Nie robimy** (decyzja autora z 2026-12-27): gracz sadzi, gdzie chce |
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
| Krążek ziemi pod rośliną (`plant_soil`) | przemalować w kroku 6 | zostaje osobny krążek pod każdą rośliną, z czytelnymi stanami suchy, mokry i dojrzały |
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
| Płot (słupki i poprzeczki) | **usunięty** | decyzja autora z 2026-12-27, usunięty z całej gry; opis pod tabelą kroków |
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
| 5 | ~~Pole i płot~~ **wypada** (decyzja autora z 2026-12-27); płot usunięty z gry | — | — |
| 6 | **Uprawy**, w trzech partiach po 4, razem z krążkiem ziemi (suchy, mokry, dojrzały) | arkusz: etapy, dzień, noc, mutacje; pojedynczo i rozsadzone luzem w trawie, bez równych rzędów | każda partia oddzielnie |
| 7 | **Drzewa, skały i flora** | arkusz gatunków, potem widok z gry | kształty, potem rozstawienie |
| 8 | **Stawy i góry w tle** | widok z gry | horyzont |
| 9 | **Maszyny i rzeczy stawiane**: usunięcie traktora, potem dron, kłoda, pole ryżu | arkusz (bez traktora) | farma bez traktora; wygląd w ruchu |
| 10 | **Noc, zmierzch i menu główne** | arkusz pór doby | noc i ekran startowy |
| 11 | **Pomiar, testy, sprzątanie** | — | lista usuniętych rzeczy, końcowa akceptacja |

**Szkic kroków 2 i 3: przyjęty przez autora 2026-12-26 z trawą B, po udostępnieniu podglądu do chodzenia. W kodzie gry od tego samego dnia, pod `look=new`, opis niżej.** Arkusz `art/source/sketches/farm_look_1b_ground.jpg`, po jednej rundzie krytyka. Robi go `tests/_farm_sketch_ground.gd`; z argumentem `walk` można po szkicu chodzić, na osobnym zapisie. Koszt trawy na karcie [Z]: A 0,8–1,0 ms, B 1,7–2,0 ms, C 3,2–3,7 ms, już z lżejszymi kępami z daleka. Pełna farma z trawą B: 14,6–15,8 ms przy celu 15 ms, jeszcze ze starymi drzewami, budynkami i uprawami.

**Kroki 2 i 3 w grze (2026-12-26, tylko `look=new` albo F5):** `scripts/fx/farm_look.gd`, shadery `farm_ground.gdshader` i `farm_grass.gdshader`, test `tests/test_farm_look.gd`.

- W starym wyglądzie nic się nie buduje. W nowym znikają stara trawa, mech i 1200 drobnych krzewów (i tak do usunięcia), a zostają świetliki i światła grzybów.
- Układ ścieżek i trawy przy domu jest stały, taki sam w każdym zapisie. Dalej niż 46 m stoją gotowe łaty trawy.
- Trawa znika z pola, na którym coś stoi, a na sąsiednich jest niższa. Sadzić można wszędzie jak dotąd, także na ścieżce.
- Kępy z bliska do 14 m, prostsze do 48 m, dalej sam kolor ziemi.
- Budowa przy starcie: 0,9 s na pustej i 1,9 s na pełnej farmie.
- Menu główne ma nową farmę od kroku 10.

| Kadr, pełna farma, czas karty [Z] | Stary wygląd (krok 0) | Nowe światło, ziemia i trawa |
|---|---|---|
| pole, dzień | 14,9 / 15,2 | 15,0 |
| pole, noc | 15,6 / 15,9 | **15,4** |
| dom, dzień | 14,9 / 14,9 | 14,8 |
| dom, noc | 14,9 / 15,4 | 15,2 |

Pusta farma: 12,7–13,1 ms. Do celu 15 ms brakuje do 0,4 ms nocą. Trawa kosztuje ok. 1,5 ms, dzisiejsze drzewa 1,6–1,7 ms (`tests/_farm_grass_bench.gd`), a uprawy 1,3–2,0 ms (krok 0). Zapas mają dać kroki 6 i 7: lżejsze uprawy i połowa drzew.

Cienie chmur (agent wspólnego wyglądu, 2026-12-26, przyjęte przez autora) dodają 0,5–0,6 ms w dzień. Według jego pomiaru pełna farma w dzień ma z nimi 14,5 (jak wzór), 15,5 (pole) i 15,3 ms (dom).

**Szkic kroku 4a, chatka (2026-12-26): po jednej rundzie krytyka, przyjęty przez autora 2026-12-26 (przekazał Zarządca Poziomami) z jedną uwagą: dym w grze ma być luźniejszy i rzednąć ku górze.** Autor przyjął też cienie chmur. Arkusz `art/source/sketches/farm_look_2b_hut.jpg`, robi go `tests/_farm_sketch_hut.gd` z modelem `tools/farm_models/hut.gd`. Ok. 8 tys. trójkątów, dwa materiały i dym, nocą dwa światła bez cieni. Karta w całym kadrze [Z]: stara 13,3 ms w dzień i 13,6 nocą, nowa 12,1 i 13,1. Obrys trzyma się dzisiejszej kolizji z dokładnością ok. 10 cm; dalej wystają okap (powyżej 2 m) i podest ganku, wysoki na 15 cm i na razie bez własnej kolizji.

**Chatka w kodzie gry (2026-12-26, `look=new`):** gotowy model `art/models/buildings/farm_hut.scn`, zapisuje go `tools/farm_models/build.gd` z `hut.gd`. Miejsce, kolizja i baza wiedzy bez zmian, podest ma 5 cm i nie blokuje. Pełna farma z chatką i cieniami chmur [Z]: pole 15,2 ms w dzień i 15,3 nocą, dom 15,1 i 15,2; pusta 12,8–12,9. Pełne testy 27/27.

**Szkic kroku 4b, rakieta (2026-12-26): po jednej rundzie krytyka, przyjęta przez autora 2026-12-26 razem z kolizją na statecznikach.** Arkusz `art/source/sketches/farm_look_3b_rocket.jpg`, kształt `tools/farm_models/rocket.gd`, zrzuty `tests/_farm_sketch_rocket.gd`. Ok. 6 m wysokości, właz patrzy na ścieżkę. Zamiast cienkich nóg z kadru ma cztery morskie stateczniki. Części `Pad`, `Capsule` i `Hatch` zostają, żeby działało lądowanie.

**Rakieta w kodzie gry (2026-12-26, `look=new`):** gotowy model `art/models/buildings/farm_rocket.scn`, wstawia go `LandingPod.add_rocket`. Lądowanie i właz działają jak dotąd, lampka na antenie powoli mruga. Stateczniki zatrzymują farmera tylko w nowym wyglądzie, droga do włazu jest wolna. Pod statecznikami, na samym lądowisku, nie da się sadzić. Karta przy pełnej farmie [Z]: pole 15,2 ms w dzień i 15,3 nocą, dom 14,7 i 14,9; pusta 12,5–13,0.

**Szkic kroku 4c, brama (2026-12-26): po jednej rundzie krytyka, przyjęta przez autora 2026-12-26.** Arkusz `art/source/sketches/farm_look_4b_gate.jpg`, kształt `tools/farm_models/gate.gd`, wir `art/materials/farm_portal.gdshader`, zrzuty `tests/_farm_sketch_gate.gd`. Ok. 5 m wysokości, to samo miejsce i środek portalu. Po krytyce: blask portalu pada na pierścień, stopień i ścieżkę (w dzień słabo), wir jest gładszy, kula ze szczytu zniknęła, a łapy przylegają do pierścienia.

**Brama w kodzie gry (2026-12-26, `look=new`):** gotowy model `art/models/buildings/farm_gate.scn`. Miejsce, grupa `gate` i `CollisionPortal` bez zmian; w nowym wyglądzie doszła kolizja łap. Światło portalu w dzień słabo świeci (meta `day`). Karta przy pełnej farmie [Z]: pole 15,1 ms w dzień i 15,3 nocą, dom 14,7 i 14,8, tyle co przed bramą.

**Szkic kroku 4d, warsztat (2026-12-26): po jednej rundzie krytyka, przyjęty przez autora 2026-12-27.** Arkusz `art/source/sketches/farm_look_5b_workshop.jpg`, kształt `tools/farm_models/workshop.gd`, zrzuty `tests/_farm_sketch_workshop.gd`. Ok. 3,5 m wysokości z młotem, to samo miejsce i obrys przy ziemi; klucz stoi z lewej, ok. 0,7 m poza dzisiejszą kolizją. Po krytyce: klucz niżej, nocą okno i lampa słabsze niż w domu, zębatka nad blatem, bez nakrętki. Zębatka kręci się w grze powoli.

**Warsztat w kodzie gry (2026-12-27, `look=new`):** gotowy model `art/models/buildings/farm_workshop.scn`. Miejsce, grupa `workbench` i okno receptur bez zmian; w nowym wyglądzie doszła kolizja klucza (`CollisionWrench`). Zębatka robi obrót w ok. 29 s, lampa świeci tylko nocą. Karta przy pełnej farmie [Z]: pole 15,1 ms w dzień i 15,2 nocą, dom 14,6 i 14,7, tyle co przed warsztatem. Pełne testy 2026-12-27: wszystko OK poza jednym sprawdzeniem numeru narzędzia w `farm_loop`, poprawionym i sprawdzonym osobno.

**Płot usunięty z gry (2026-12-27).** Słowa autora: „Płot będzie nieprzydatny, pole nie jest przydatne w ogóle bo sadzę gdzie chcę”.

- Zniknęły receptura, narzędzie na pasku, słupki i poprzeczki na farmie, obrońca w najeździe, model i ikona. Dron ma teraz klawisz 8, a kłoda i pole ryżu 9.
- Stary zapis wczytuje się bez słupków, bez zwrotu kryształów. Liczby najazdu są bez zmian.
- Zostały pliki źródłowe w `art/source/texturecraft/fence_post*` i szkice; do decyzji w kroku 11.
- Pełna farma w pomiarach nie ma już 30 słupków. Ich koszt mieścił się w błędzie pomiaru, więc wyniki można porównywać z wcześniejszymi.

**Pomiar bez płotu (2026-12-27), dzisiejsze uprawy, pełna farma [Z]:** pole 14,97 ms w dzień i 14,98 nocą, dom 14,46 i 14,62.

**Szkic kroku 6, partia 1 (2026-12-27): Voidberry, Crystal Bloom, Snapper, Boomshroom; po jednej rundzie krytyka, przyjęte przez autora 2026-12-27 razem z trawą na dawnym polu.** Arkusz `art/source/sketches/farm_look_6b_crops.jpg`, kształty `tools/farm_models/crops.gd`, shadery `farm_crop`, `farm_crop_soil` i `farm_mote`, zrzuty `tests/_farm_sketch_crops.gd`.

- Dojrzałe mają 0,6–1,9 tys. trójkątów zamiast 4–18 tys. i jeden materiał; złota krawędź jest w tym samym shaderze, więc roślina nie rysuje się drugi raz.
- Sucha roślina zwisa i blednie, ziemia pęka; podlana ma ciemną ziemię z chłodnym połyskiem; dojrzała złoty pierścień.
- Golden: cała złota. Giant: dużo większy sam owoc. Glowing: jasne końcówki i drobinki, nocą także światło.
- Trawa tuż przy uprawach jest niska i miętowa (0,5 w mapie pól).
- Karta, 60 dojrzałych upraw tych czterech gatunków, pole w dzień / nocą [Z]: dzisiejsze 14,9 / 15,2 ms, nowe 13,2 / 13,3, nowe z trawą na dawnym polu 13,3 / 13,4. Trawa na polu kosztuje więc ok. 0,1 ms i ją polecam.

**Partia 1 w kodzie gry (2026-12-27, `look=new`):** `scripts/farm/crop_look.gd` (`CropLook`) i biblioteka siatek `art/models/plants/farm_crops.scn` z `tools/farm_models/build.gd`.

- `FarmLook` włącza i wyłącza nowe uprawy w locie; stan rośliny, animacje i stare modele zostają. Uprawy z następnych partii mają na razie stary model.
- Młode rośliny są nocą lekko rozjaśnione, a sucha jest wtedy blada, z jasną ziemią (poprawka przyjęta przez autora 2026-12-27).
- Na dawnym polu rośnie trawa w luźnych grupach.
- Karta, pełna farma z 12 gatunkami [Z]: pole 14,5 ms w dzień i 14,6 nocą, dom 14,2 i 14,3; pusta 12,8–13,2 (razem z nową trawą).
- Rośliny na wyprawach (dzikie krzewy, rzucane nasiona) mają stary wygląd; to osobna decyzja przy łące i innych krainach.

**Szkic kroku 6, partia 2 (2026-12-27): Mistbloom, Moonpetal, Glade Bloom, Cluster Shroom i żarzące się szczeliny Boomshrooma; po jednej rundzie krytyka, przyjęte przez autora 2026-12-27.** Arkusz `art/source/sketches/farm_look_7b_crops2.jpg`, te same pliki co partia 1. Po krytyce: Boomshroom ma sześć osobnych płatów, które rozchylają się nad żarem (czerwień, pomarańcz, prawie biel), gdy farmer podchodzi; Moonpetal ma skręcony rogal i krótką nogę z trzema stopami; Cluster Shroom gruby, nierówny brzeg i jaśniejsze wnętrze. Karta, 60 dojrzałych upraw partii 2, pole [Z]: dzisiejsze 14,5 ms w dzień i nocą, nowe 13,6.

**Partia 2 i nowy Boomshroom w kodzie gry (2026-12-27, `look=new`):** ta sama biblioteka i `CropLook`. Boomshroom rozchyla się od 5 m do 1,7 m od gracza; sam wybuch (1,7 m, przerwa 3 s, odrzut) jest bez zmian. Dźwięk rozchylania to na razie `snap`, wpis jest w spisie dźwięków. Karta, pełna farma [Z]: pole 14,2 ms w dzień i 14,3 nocą, dom 14,0 i 14,2. Pełne testy 27/27.

**Szkic kroku 6, partia 3 (2026-12-27): Honeybell, Heater Bloom, Thermal Pepper, Snowglass Lily; po jednej rundzie krytyka, przyjęte przez autora 2026-12-27 z poprawką Heater Bloom (cienkie szczeliny żaru zamiast pasów).** Arkusz `art/source/sketches/farm_look_8b_crops3.jpg`. Dojrzałe mają 1,2–2,5 tys. trójkątów. Po krytyce: Snowglass Lily leży jak talerz i ma dużą perłę, Heater Bloom ma ciemne żebra i żar w rowkach, Honeybell jeden bursztynowy kolor i dużą kroplę, a młoda jeden dzban z boku. Karta, 60 dojrzałych upraw partii 3, pole [Z]: dzisiejsze 13,8 ms w dzień i nocą, nowe 13,7.

**Partia 3 w kodzie gry (2026-12-27, `look=new`), krok 6 zamknięty:** wszystkie 12 gatunków ma nowy model, stare zostają pod przełącznikiem. Heater Bloom to teraz popękana, ciemna bulwa z cienkimi szczelinami żaru; zrzut z gry `art/source/sketches/farm_look_8c_heater_ingame.jpg`. Karta, pełna farma [Z]: pole 13,9 ms w dzień i 14,1 nocą, dom 13,5 i 13,7; pusta 12,8–13,2. Pełne testy 27/27.

**Szkic kroku 7, drzewa, skały i flora (2026-12-27): po jednej rundzie krytyka, przyjęte przez autora 2026-12-27.** Arkusz `art/source/sketches/farm_look_9b_flora.jpg`, kształty `tools/farm_models/flora.gd`, shader `land_flora.gdshader`, zrzuty i pomiar `tests/_farm_sketch_flora.gd`.

- Drzewa: drzewo z kadru (4 kształty, 3 kolory liści, skręcony pień, zwinięte pędy), drzewo-meduza, drzewo-grzyb, niski koral. Skały: głaz, filar, gniazdo kryształów. Flora: Talerzowiec, Organki, Poduszka, jajo i spirala z kadru. Jajo ma kliny skręcone jak śruba, bo poziome pierścienie wyglądają jak ul.
- Po krytyce: Poduszka to pikowana bryła z trzema szpilkami (przedtem przypominała biedronkę), mała flora nie ma już pomarańczu, bo myliłaby się z plonem, a skały są ciosane, ciemniejsze i mają spływający mech.
- Jeden materiał na roślinę i trzy wersje szczegółów; drzewo z bliska ma ok. 4 tys. trójkątów, z daleka ok. 0,6 tys.
- Gaje mają jeden główny gatunek i kolor, między nimi są szerokie polany. Rozstawienie w szkicu jest stałe; w grze musi omijać uprawy gracza.

| | Przedtem | W szkicu |
|---|---|---|
| Drzewa na płaskim terenie | 1093 | 530 |
| Drzewa na wzgórzach | 320 | 170 |
| Skały i kryształy | 175 | 60 |
| Flora | 0 (dawniej 1200 krzewów) | 208 |
| Karta, pole, dzień / noc [Z] | 13,7 / 13,7 ms | 12,1 / 11,9 ms |
| Karta, dom, dzień / noc [Z] | 13,5 / 13,7 ms | 12,4 / 12,5 ms |

**Krok 7 w kodzie gry (2026-12-27, `look=new`):** `scripts/fx/farm_flora.gd` (`FarmFlora`: układ i palety farmy) i `scripts/fx/land_flora.gd` (`LandFlora`: wspólne kształty, materiał z palety, kolizje). Siatki: `art/models/nature/land_flora.scn` z `tools/farm_models/build.gd`. Zrzut `art/source/sketches/farm_look_9c_ingame.jpg`.

- Stare drzewa, skały i krzewy w nowym wyglądzie znikają razem z kolizją, po powrocie do starego wracają.
- Układ jest stały w każdym zapisie: 513 drzew na płaskim i 170 na wzgórzach. W promieniu 36 m od domu nie ma gajów, a w dolinie jest sześć pustych polan po 32–38 m na sadzenie i przyszłą rozbudowę (`FarmFlora.GLADES`). Pól do sadzenia w promieniu 40 m od domu jest tyle co dotąd (4900, przedtem 4899).
- Rzeczy gracza mają pierwszeństwo. Drzewo albo skała, która wypadłaby na uprawie, doku, kłodzie, polu ryżu, harfie albo pylonie, nie powstaje i nie wyrasta nagle po zbiorach; może się pojawić dopiero przy następnym wczytaniu farmy, jeśli miejsce jest wolne. Mała flora nie ma kolizji, chowa się na zajętych polach i wraca.
- Trawa omija pnie i skały w całej dolinie.
- **Na później, bez wdrażania (pomysł autora: wycinka drzew i duże kopuły z roślinami z różnych krain).** Układ już na to pozwala: każde drzewo to osobny węzeł z własną kolizją, a miejsca są takie same w każdym zapisie. `FarmFlora.make_room` umie schować jedno drzewo razem z kolizją i oddać pole trawie. Do dodania będzie:
  - lista wyciętych drzew w zapisie gry i jej odczyt przy budowie `FarmFlora`. Kluczem powinno być miejsce drzewa (`at`, np. do 0,1 m), nie numer z nazwy węzła, bo numery przesuną się po każdej zmianie listy `HOME`;
  - od tej chwili nie wolno zmieniać `LAYOUT`, `HOME` ani kolejności losowania, bo wycięte drzewa trafiłyby w inne miejsca;
  - narzędzie, animacja, dźwięk i ewentualna nagroda. Szkic przed kodem;
  - dla kopuł: `FarmFlora.GLADES` ma sześć pustych polan o promieniu 16–19 m, a nowa budowla musi trafić do `Farm.placed()`, żeby flora i trawa ją omijały (promień w `FarmLook._player_things`).
- Karta, pełna farma [Z]: pole 12,3 ms w dzień i nocą, dom 12,2 i 12,4; pusta 11,3–11,6. Pełne testy 27/27.

**Szkic kroku 8, stawy i góry (2026-12-27): góry przyjęte przez autora 2026-12-27, mały staw odrzucony.** Arkusz `art/source/sketches/farm_look_10b_horizon.jpg`, kształty `tools/farm_models/horizon.gd`, shadery `land_mountain.gdshader` i `land_water.gdshader`, zrzuty i pomiar `tests/_farm_sketch_horizon.gd`.

- Góry: muszla za bramą, skalne wieże z półkami, jedna fioletowa kopuła, druga mniejsza muszla na południu. Między grupami jest dużo nieba. Podnóża giną w jasnej mgle.
- Po krytyce: muszla jest w dzień jaśniejsza i bledsza, z głębszym zwojem i szerokimi żebrami; wieże mają szerokie, blade łaty mchu zamiast kresek, nierówne stopnie i w grupie jedną wyższą, przechyloną; kopuła jest gładka; woda jest niebieska, żeby najmocniejszy turkus został w bramie.
- **Decyzja autora o wodzie:** „ten staw jest tak mały że usunąłbym ten staw, a dał olbrzymie jezioro gdzieś dalej przy krawędzi gry”. Powstaje szkic jeziora na południu doliny (`tests/_farm_sketch_lake.gd`). Staw przy domu to dziś jedyne miejsce w pobliżu, gdzie napełnia się konewkę i tankuje dron, więc szkic zawiera też małe źródło w tym samym miejscu.

**Góry w kodzie gry (2026-12-27, `look=new`):** `scripts/fx/farm_horizon.gd` (`FarmHorizon`), siatki `art/models/nature/farm_horizon.scn`. Układ jest taki sam w każdym świecie, stare góry zostają pod przełącznikiem. Menu główne przechodzi razem z krokiem 10.

**Szkic olbrzymiego jeziora i źródła przy domu (2026-12-27): po jednej rundzie krytyka, przyjęte przez autora 2026-12-27.** Arkusz `art/source/sketches/farm_look_11b_lake.jpg`, kształty `tools/farm_models/horizon.gd`, shader `land_lake.gdshader`, zrzuty i pomiar `tests/_farm_sketch_lake.gd`.

- Jezioro ma ok. 210 × 110 m, dwie zatoki i cypel, leży na południu doliny przed ścianą mapy. Plaża jest raz szeroka, raz znika pod trawą. Na wyspie rośnie ogromne drzewo-meduza, ok. 25 m.
- Ścieżka od domu dochodzi do plaży, a na jej końcu stoją dwa wielkie zwinięte pędy. Korytarz od domu do wody jest bez drzew.
- Odbicia (meduza i jedna grupa wież) maluje shader z położenia tych rzeczy, świat nie rysuje się drugi raz.
- Źródło w miejscu stawu: gliniana misa z wodą, zwinięty pęd i kropla.
- **Potwierdzone przez autora:** znikają wszystkie 7 małych stawów; przy domu zostaje źródło; rzeczy gracza ze starych zapisów w miejscu jeziora wracają do magazynu.
- Polan pod budowle nadal jest sześć: cztery w dawnych miejscach, dwie spod jeziora przeniesione na `(-128, -8)` i `(16, -120)`.
- Płaskie miejsce: do sadzenia 142 → 123 tys. m², pod duże budowle (8 m wolnego dookoła) 70 → 61 tys. m².
- Karta [Z]: widok na całe jezioro 7,8 ms w dzień i 7,5 nocą (dziś 7,7 i 7,5); pełna farma: pole 10,9, dom 11,0 w dzień i 11,2 nocą, tyle co dziś.

**Jezioro w kodzie gry (2026-12-28, `look=new`), krok 8 zamknięty:** `scripts/fx/farm_lake.gd` (`FarmLake`), linia brzegu `scripts/fx/lake_shape.gd` (`LakeShape`), siatki `art/models/nature/farm_lake.scn`. Mapa z góry: `art/source/sketches/farm_map_1.jpg` (kadr `map` w `tests/_farm_sketch_lake.gd`).

- W grupie `water` są w nowym wyglądzie tylko tafla jeziora i misa źródła; małe stawy znikają z niej razem z kolizją i wracają po F5.
- Farmer wchodzi w wodę na 1,6 m, dalej zatrzymuje go niewidzialny brzeg na warstwie fizyki 4 (`shore`), przez którą przechodzą kamera i celowanie. Gdyby znalazł się na wyspie, wraca na plażę.
- Stary zapis: `Farm.clear_area` oddaje budowle do magazynu, dojrzałe rośliny jako plon, a młode jako ziarno.
- Układ drzew liczy się od dawnych polan i stawów (`LAYOUT_GLADES`), więc żadne drzewo się nie przesunęło.
- Karta, pełna farma [Z]: pole 10,8 ms w dzień i nocą, dom 10,8 i 11,2; całe jezioro 7,8 i 7,5. Pełne testy: 26 z 27 naraz; `character_motion` (przysiad po lądowaniu) nie przeszedł pod obciążeniem, a osobno przeszedł, razem z nowym `danger`.

**Szkic kroku 9, maszyny (2026-12-28): po jednej rundzie krytyka, przyjęte przez autora (przekazał Zarządca).** Arkusz `art/source/sketches/farm_look_12b_machines.jpg`, kształty `tools/farm_models/machines.gd`, zrzuty i pomiar `tests/_farm_sketch_machines.gd`.

- Wspólny przepis, także dla przyszłej automatyzacji bazy: kremowy kadłub ze złotą obręczą, grube morskie nogi albo ramiona, żywa część wykonuje pracę, jedna okrągła lampa mówi, że maszyna działa, a zasób widać na zbiorniku.
- Dron i dok, kłoda z trzema osobnymi grzybami (widać, ile czeka na zbiór), pole ryżu w trzech etapach. Zasady, miejsca, kolizje i nazwy ruchomych części bez zmian.
- Harfa i pylon później, razem ze Szczytami.
- Po krytyce: kłoda leży w dwóch szerokich kołyskach z płatków i jest wygięta, bez pędu (przedtem przypominała świnkę); pęd doku stoi z boku i niżej niż kadłub, płatki wypełniają wirniki, woda w zbiorniku jest jasna na ciemnym tle; pole ryżu ma nierówny brzeg z mchem i jedną lampę, a złoto pojawia się dopiero z ziarnem.
- Karta [Z]: podwórze 11,7 → 11,4 ms w dzień i 11,4 → 11,1 nocą.

**Maszyny w kodzie gry (2026-12-30, `look=new`), krok 9 zamknięty:** `scripts/farm/machine_look.gd` (kolory i wczytywanie), siatki `art/models/machines/farm_machines.scn` z `tools/farm_models/build.gd` (szybko: `-- only=machines`). Zrzut `art/source/sketches/farm_look_12c_ingame.jpg`.

- `FarmLook` włącza i wyłącza je w locie jak uprawy; lot drona, woda, grzyby, etap ryżu, miejsca i kolizje zostają. Stare modele są pod przełącznikiem.
- Karta, pełna farma [Z]: pole 10,8 ms w dzień i 11,1 nocą, dom 11,0 i 11,2; pusta 10,2–10,5.
- Nowa maszyna bazy: kształt w `tools/farm_models/machines.gd`, kolory i nazwa w `machine_look.gd`, a w jej skrypcie `refresh_look()`.

**Traktor usunięty z gry (2026-12-28).** Słowa autora: „Traktor wypada”.

- Zniknęły: `tractor.gd`, `tractor.glb`, siewnik, sterowanie i podpowiedzi, klawisze +/- muzyki traktora, `Farm.plant_at_cell`, głośność muzyki w `Sfx`, testy.
- Stary zapis wczytuje się bez błędu, wpis traktora jest pomijany. Traktor niczego nie wiózł: brał nasiona prosto z magazynu i tam oddawał plon.
- „Hoedown Circuit” zostaje w zapasie utworów, jak „Stampede” i „Rodeo Rave”; traktor grał go tylko zastępczo.
- Zostały na przyszłe pojazdy: pole `vehicle` i siedzenie farmera w `player.gd`, `GameState.machines`.
- Pełne testy po usunięciu: wszystkie zestawy przeszły; `marsh` (czas ładowania) i `forest` dopiero uruchomione osobno.
- Do kroku 11: `cotton_eye_joe.mp3` (poza gitem, tylko na dysku autora), część traktora w `tools/blender/machines_models.py` i `art/source/machines*.blend`, szkice `machines_1`, `machines_4`–`6`.

**Szkic kroku 10, pory doby i menu (2026-12-28): po jednej rundzie krytyka, przyjęte przez autora 2026-12-30: noc i kadr A (przekazał Zarządca).** Arkusz `art/source/sketches/farm_look_13b_night.jpg`.

- Nocą świecą dolny brzeg koron, dwie, trzy wielkie plamy trawy i brzeg jeziora (`night_tips`, `night_shore` w `land_flora.gdshader` i `farm_grass.gdshader`; domyślnie 0, wartości farmy ustawia `FarmNight`). Zamiast kwadratowych świetlików małe, złote świetliki w grupach nisko nad ziemią.
- Menu: A farma nocą, B jezioro o zmierzchu. Przyciski bez zmian, nowy tylko kadr za nimi.
- Karta nocą [Z]: dom 10,1 ms, jezioro 7,9, tyle co dziś; menu A 9,4, B 7,0. Krytyk poleca A.
- **W kodzie gry od 2026-12-30, krok 10 zamknięty:** noc `scripts/fx/farm_night.gd` (`look=new`), menu `scripts/ui/main_menu.gd` (zawsze nowa farma, niezależnie od przełącznika). Zrzuty `art/source/sketches/farm_look_13c_ingame.jpg`, robią je `tests/_farm_sketch_night.gd` i `tests/_farm_menu.gd`.
- Karta nocą w grze, bez świecenia / z nim [Z]: dom 9,9 / 10,0 ms, jezioro 7,7 / 7,8, brama 10,0 / 10,1. Menu 8,7 ms.
- Start menu [Z]: przyciski po 4,4–4,5 s, całe tło po 6,4–6,5 s (stare menu ok. 3,9 s). Menu nie buduje starej przyrody ani trawy poza kadrem.
- Uprawy w menu są tylko obrazem (`Farm.show_plant`), zapis gracza ich nie widzi.
- Rano i zmierzch mają te same kolory z palety `dusk`; osobny poranek wymagałby zmiany w `LandLook` (agent wspólnego wyglądu).
- Staw: gruby brzeg z gliny w kolorze ścieżki, malowana woda z pierścieniami od kropli, miskowate liście, kępa zwiniętych pędów zamiast trzcin i dwie grupy ciosanych kamieni. Miejsce, wielkość i kolizja bez zmian.
- Karta, pełna farma, dziś / w szkicu [Z]: pole 12,0 / 11,0 ms w dzień i nocą, dom 12,3 / 11,1 w dzień i 12,5 / 11,2 nocą.

Pełne testy z partią 1 (2026-12-27): 26 z 27; jedno sprawdzenie `character_motion` (przysiad po lądowaniu) nie przeszło przy trzech grupach naraz, a uruchomione osobno przeszło 51/51.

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

**Pomiar pełnej farmy:** 60 dojrzałych upraw, 30 słupków (do 2026-12-27), dwa drony, pole ryżu, kłoda, farmer i interfejs, w dzień i nocą. To mój punkt odniesienia, liczby mogą się zmienić po uwagach autora. Obecny `tests/_farm_bench.gd` zostaje bez zmian, żeby wyniki dało się porównać.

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

### Co z kroku 7 jest wspólne z łąką (kroki 5 i 6 jej planu)

Kształty są w siatce, a kolory w palecie materiału, więc łąka bierze ten sam kształt z własną paletą: `LandFlora.material(gatunek, kolory)`, `LandFlora.place(...)` i `LandFlora.add_shapes(...)`, bez kopiowania kodu. Próba z jej kolorami B2 jest na arkuszu `farm_look_9b_flora.jpg`, kadr 5.

| Rzecz | Farma | Łąka |
|---|---|---|
| Niski koral (`anemone`), drzewo-grzyb (`cap_tree`) | tak | te same kształty, morska i fioletowa paleta |
| Spirala | tak | ten sam kształt jako zwinięty pęd zamiast paproci |
| Głaz, filar (iglica), kryształy | tak, mech miętowy | te same kształty, mech miodowy, kryształy niebieskie |
| Drzewo z kadru, drzewo-meduza | tak | **nie**, to znaki farmy |
| Talerzowiec, Organki, Poduszka, jajo | tak | **nie** |
| `ribbon_weeper`, `lantern_parasol`, `lanternwood` | nie | osobne zadanie po akceptacji farmy, z własnym szkicem |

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

**Stan na 2026-12-30: kroki 1–10 są w grze pod `look=new`, krok 11 niezaczęty.** Zostało:

1. **Decyzja autora** po przejściu się po nowej farmie (F5): włączyć ją na stałe.
2. **Włączenie:** dopisać `farm` do `LandLook.ACCEPTED` (plik agenta wspólnego wyglądu). Sprawdzić start bazy, zapis z rzeczami w miejscu jeziora i pełną farmę.
3. **Bez nowego wyglądu:** Resonance Harp, Cryo Pylon i ślady najazdów (`raid_marks.gd`). Harfa i pylon czekają na materiał swoich krain. Autor musi zdecydować, czy farma może ruszyć bez nich.
4. **Sprzątanie:** lista niżej. Wspólne modele drzew zostają, dopóki używa ich stara łąka, a `mushroom_log.glb` jest też ikoną znajdźki na wyprawie. Potem `farm` trafia do `NEW_ONLY`, a testy tracą części o starym wyglądzie.
5. **Porządek w kodzie:** zamiana własnej trawy w `FarmLook` na wspólną `LandGrass`.

Według zasad ze [Styl_graficzny.md](Styl_graficzny.md). Wstępna lista, każdą rzecz trzeba wtedy sprawdzić jeszcze raz:

- **Zastąpione budynki:** `hut_painted`, `landing_pod_painted`, `gate_painted`, `workbench_painted` z teksturami, `pond.glb`.
- **Już dziś bez użycia w grze [K]:** `hut.glb`, `den.glb`, oraz `mountain.glb`, `tree_pine_painted.glb` i `tree_lantern_painted.glb`, które ładuje tylko laboratorium `tests/tree_lab.gd`.
- **Kod:** zapasowe modele z prostych brył w `plant_visuals.gd`, `landing_pod.gd`, `workbench.gd`.
- **Traktor (krok 9): usunięty 2026-12-28.** Pierwotny zakres:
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

- **Rakieta:** decyduje agent farmy, ewentualne poprawki później. Przyjęte: wyższa niż dziś, na tym samym miejscu i z tą samą kolizją przy ziemi (2026-12-26 autor dodał kolizję stateczników).
- **Pole:** ~~może się samo zaorać~~. Zmienione 2026-12-27: bez wydzielonego pola, łączonej ziemi i płotu, zostaje krążek pod rośliną.
- **Traktor:** usunąć z gry.
- **Szkice przed końcem bagna:** nie. Blendera i karty graficznej używa naraz tylko jeden agent.
- **Drzewa:** zostają drzewo z kadru, drzewo-meduza, drzewo-grzyb i niski koral (Anemone). Z farmy znikają Lanternwood, Ribbon Weeper, Spiral Frond, Prism Fan, Spiral Pine i Lantern Parasol.
- **Flora:** Talerzowiec, Organki i Poduszka. Unosek, Sprężyniec, Żyrokwiat i Nieśmiałek odpadają.

Pytania o noc, wędrówkę słońca i sylwetkę farmera są w [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md), punkt 10. Farma zależy od wszystkich trzech.
