# Frost Peaks w nowym stylu: spis i plan

Stan na 2026-12-22. **Plan zaakceptowany przez autora („Akceptuję plan”), odpowiedzi na pytania jak w propozycjach. Robot dostaje twarz z kadru (pytanie 4).** Krok 0 (zrzuty i pomiar) wykonany 2026-12-22, wyniki w punkcie 6. W grze nic jeszcze nie zmieniono; krok 1 na sygnał Zarządcy, po Grzybowym Lesie. Wygląd określa [Styl_graficzny.md](Styl_graficzny.md), światło i cieniowanie prowadzi [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md). Kadr wzorcowy: `art/source/look_frames/img/PE_M.jpg`.

Oznaczenia: **[Z]** zmierzone wcześniej, **[K]** sprawdzone w kodzie, w plikach modeli lub na zapisanych zrzutach, **[P]** szacunek.

## 1. W skrócie

- Zasady gry, układ mapy i projekty stworów zostają. Zmieniają się ziemia, drzewa, skały, lód i kolory.
- Największa zmiana: **dolina ma być biała**. Dziś jest brązowa z łatami śniegu, a źródła są zielone.
- Najwięcej stworów wystarczy przemalować. Od nowa robimy głównie otoczenie: sosny, głazy, bryły lodu i góry w tle.
- **Budżet jest napięty.** Scena próbna to ok. 18 ms [P], a cel to 15 ms bez walki. Proponuję oszczędności warte ok. 5–9 ms w najcięższych kadrach [P], zanim ruszymy rozdzielczość obrazu.
- Lód z głębią proponuję zachować w prostszej i większej formie. Decyduje autor (pytanie 1).
- Start w grze: na sygnał Zarządcy, po Grzybowym Lesie. Pomiar stanu obecnego jest zrobiony (punkt 6): etap 1 ma zapas, etapy 2 i 3 są przy limicie.

## 2. Czego nie zmieniamy

- Teren, szlak, miejsca źródeł, robota, lodowca, kotła, Doliny i Arki, ziarno mapy, testy osiągalności.
- Zasady: ciepło, śnieg spowalnia, lód ślizga, lawiny, zamiecie, cienki lód, przesunięcia lodowca, tunele, fazy bossów.
- Kolizje, w tym droga na dłoń robota i osłony przed lawiną i oddechem.
- **Znaki, z których gracz czyta grę.** Mogą wyglądać inaczej, ale muszą być tak samo wyraźne: głęboki śnieg, lód, cienki lód, nawis, świecące pęknięcie, cień seraka, bąble gejzeru, kopczyk Cagefronda, wnęka w tunelu, szew skorupy z rdzeniem.
- Nazwy ruchomych części modeli, bo opiera się na nich kod [K]. Najwięcej mają `hjaltar` (`Seg00`–`13`, `FinL/R`, `Head`, `Mouth`, `MouthOpen`, `Tail`), `thawborer` (`Cup0`–`6`, `Head`, `Hole`, `Under`), `avalanche_matron` (`Head`, `Sac`, `Throw`, `Mantle`), `rimecat` i `hoarfrost` (`Leg`, `Arm`, `Tail`, `Armor`), `mimic_true` (`Leg0`–`3`, `Strips`).

## 3. Różnice między grą a kadrem, od najważniejszej

Podstawa: zapisane zrzuty `peaks_ingame_*.png`, `ice_1_day.png`. Część powstała przed zmianą lodu i śniegu z 19 grudnia.

| # | Co | W grze | W kadrze |
|---|---|---|---|
| 1 | **Kolor rządzący** | dolina brązowa i szara, śnieg tylko łatami, źródła jaskrawozielone | prawie wszystko białe, cienie śniegu błękitne |
| 2 | **Akcent** | pomarańczowy ginie: plamy porostu na skałach, obok turkus, fiolet, zieleń, róż | tylko kilka ciepłych plam, widać je od razu |
| 3 | **Światło** | z góry i równe, szare niebo | nisko zza szczytu, ciepły blask z prawej, zimne cienie |
| 4 | **Trzy plany** | skały blisko i daleko mają ten sam szary kolor | ciemne sosny z przodu, robot w środku, blada dal |
| 5 | **Góry** | gładkie, szare stożki bez śniegu; w tle różowe i pasiaste masywy z innych krain | postrzępione, ze śniegiem na każdej półce |
| 6 | **Powierzchnie** | drobny szum, cienkie linie w lodzie, bąble, iskry | duże, spokojne plamy farby |
| 7 | **Robot** | wizjer z trzema soczewkami, miękkie kształty, lód wokół biały jak śnieg | kanciasta głowa z dwojgiem okrągłych oczu, jedno świeci, niebieskie bryły lodu |
| 8 | **Sosny** | już grube i proste, ale w chłodnej, jednolitej zieleni | ciemne, z ciepłym brzegiem i śniegiem na gałęziach |
| 9 | **Szklane drzewa** | kryształowy pień z dzwoneczkami | jaśniejszy lód i duże żółte owoce |
| 10 | **Drobnica** | dużo piargu, ostów, kępek mchu i małych kamyków | kilka większych kamieni i traw |
| 11 | **Noc** | prawie czarna, świeci wiele drobiazgów | brak wzoru; obowiązuje wspólna noc z bioluminescencją ([Styl_graficzny.md](Styl_graficzny.md), „Noc”), potrzebny szkic |

### Co autor już zaakceptował i czy pasuje do nowego stylu

| Rzecz | Co pasuje | Co się gryzie | Propozycja |
|---|---|---|---|
| **Lód z głębią** | duże ciemne plamy, wrażenie ogromu, zatopione kawałki robotów (historia świata) | cienkie białe linie i dziesiątki bąbli to drobny rysunek; w kadrze lód to prawie sama farba | zostawić głębię, szczątki i **kilka grubych pęknięć**, usunąć bąble i drobne linie. Taniej i bliżej kadru |
| **Iskry w śniegu** | dają życie bieli | dużo małych punktów | zostawić mniej i większe, tylko blisko gracza |
| **Czyste góry** | gładkie, duże płaszczyzny bez błyszczących kresek | pasy warstw i różowy kolor nie należą do Szczytów | zostawić czysty sposób rysowania, a na Szczytach dać własne kształty ze śniegiem |

To propozycje. Decyzja należy do autora (pytania 1 i 2).

## 4. Spis i ocena

**Zostaje**: tylko nowe światło. **Przemalować**: ten sam kształt, nowe kolory i materiał. **Od nowa**: nowy kształt. **Usunąć**: znika ze Szczytów.

### Ziemia, skały i tło (wszystkie etapy)

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Kształt terenu (`PeaksTerrain`) | zostaje | na nim stoi cała gra |
| Dolina: brązowa ziemia | przemalować | cienki, jasny śnieg zamiast tundry. Bez zmiany zasad: to tylko kolor, a głęboki śnieg musi odróżniać się wałem i cieniem (pytanie 3) |
| Głęboki śnieg i ślady stóp | przemalować | większe, miękkie plamy; ślady zostają |
| Skała ścian i półek | przemalować | ciemny, chłodny fiolet i śnieg na poziomych półkach; to największa powierzchnia w kadrze |
| Plamy pomarańczowego porostu | usunąć | zabierają akcent rzeczom, które naprawdę grzeją |
| Szlak | przemalować | jaśniejszy i szerszy w kolorze, ma prowadzić wzrok do szczytu |
| Zamarznięty strumień | przemalować | duże plamy błękitu z białym brzegiem, jak w kadrze |
| Lodowiec | przemalować | prostsza głębia, punkt 3 |
| Góry w tle (`MountainRange`) | od nowa | dziś to masywy wspólne z innymi krainami, różowe i pasiaste; potrzebne postrzępione szczyty ze śniegiem |
| Niebo, tarcza, zorza, mgła dali | zmiana | wspólny wygląd |
| Czapa chmury i zamieć na szczycie | przemalować, uprościć | jedna duża, miękka chmura, widoczna z całej mapy |

### Rośliny, kamienie i drobiazgi

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Sosny Frostspire, 3 rozmiary | od nowa według tego samego pomysłu | czytają się dobrze, ale mają być ciemniejsze, bardziej krzywe, z grubym pniem i mniejszą liczbą większych gałęzi. Świecący czubek zostaje, słabszy |
| Szklane drzewa Chimeglass | od nowa według tego samego pomysłu | grubsze konary, 5–8 dużych ciepłych owoców zamiast wielu małych dzwonków |
| Heater Bloom | pogrubić i przemalować | główny akcent krainy, ma być widoczny z daleka jak w kadrze |
| Krzak i strąk Thermal Pepper | przemalować | dobry, ciepły; zieleń liści przygasić |
| Trawa szronowa | od nowa | mniej kęp, każda szersza |
| Oset Frost Thistle | usunąć | cienkie igły, ginie z daleka |
| Kępki mchu | usunąć | zieleń nie należy do krainy, a rozsiew jest gęsty |
| Piarg | usunąć | drobnica; starczą większe głazy |
| Głazy, 2 rodzaje | od nowa, mniej | proste, duże bryły z czapą śniegu |
| Sople pod półkami | mniej i grubsze | dziś 360 kęp [K] |
| Pióra szronu przy kotle | usunąć albo 10 dużych | wyglądają jak latające blaszki |
| Seraki na lodowcu | od nowa | stare są okrągłe, nowe z etapu 3 kanciaste. Jeden wspólny, kanciasty rodzaj |
| Lądowisko i latarnia | przemalować | model wspólny dla wypraw. Przejmuję wersję krainy, która zrobi go pierwsza |

### Etap 1

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| **Zamarznięty robot** | głowa od nowa jak w kadrze, reszta przemalować | bryła i ręka działają, kolizja i droga na dłoń zależą od kształtu. Lód wokół ma być niebieski. Twarz z kadru zastępuje wizjer z trzema soczewkami (decyzja autora) |
| Lodowe grzbiety na robota | od nowa, ta sama kolizja | dziś rząd posklejanych brył; ma być kilka wielkich stopni |
| Parujące Źródła: baseny | przemalować | duży, świetny kształt. Woda spokojniejsza, trawertyn w ciepłym kremie: to drugie miejsce akcentu |
| Zieleń wokół źródeł | przemalować | jaśniejsza, szaroniebieska albo ciepła ziemia; dziś najbardziej psuje kolor krainy |
| Para nad źródłami | uprościć | mniej warstw, każda większa; dziś najdroższe miejsce etapu 1 |
| Ciepłe szczeliny w kotle | przemalować | ratują życie, więc mają być najcieplejszą rzeczą w kadrze |
| Żyły i kryształy Frost Core | przemalować, mniej i większe | 6 drobnych kryształów na żyłę [K] |

### Etap 2

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Dolina Kryształowych Golemów | przemalować, trawę od nowa | różowo-żółta, drobna, wygląda jak inna kraina. Propozycja: błękitny kryształ z ciepłym światłem w środku (pytanie 5) |
| Drzewa Songglass | od nowa według tego samego pomysłu | cienkie, gęste gałązki; potrzebne 5–6 grubych konarów |
| Lodowa hala: kopuła, filary, zaspy | przemalować | duże formy pasują; filary jaśniejsze, sople rzadsze i większe |
| Lodospady | od nowa | dziś pęczek rurek; ma być 4–5 grubych, zlanych kolumn |
| Nawisy i lawina | przemalować | czytelne; pęknięcie nawisu wyraźniejsze |
| Cienki lód | przemalować | musi się odróżniać także po uproszczeniu lodu: ciemniejszy, z grubymi białymi pęknięciami |
| Zamieć | zmiana | mgła ze wspólnego wyglądu, u mnie smugi i obraz na ekranie. Ciepłe światła dalej przebijają przez biel |

### Etap 3

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Tunele | przemalować, uprościć | spokojne plamy światła zamiast gęstej siatki linii |
| Portal, otwór, wał przy oknie | pogrubić | jeden prosty kształt każdy; dziś cienkie blaszki i posklejane kulki |
| Okna czystego lodu | przemalować | mniej rys, żeby było widać Hjaltara |
| Seraki i pęknięcia | przemalować | dobrze czytelne |
| Szronowa sieć | od nowa | cienkie nitki; mniej i grubszych |
| Arka z zewnątrz | przemalować, uprościć | świetna sylwetka. Setki małych blach zamienić na duże płyty, okna rzadsze i większe |
| Arka w środku | przemalować, uprościć | dobry nastrój; duże płyty zamiast plamistego szronu. Reaktory zostają ciepłym akcentem. Dziś 220 tys. trójkątów [K] |
| Serce Lodowca i kry | przemalować | czytelna, duża forma; śnieg na płycie w większych łatach |

### Stwory i bossowie

Projekty są zaakceptowane, więc zmieniamy tylko grubość detalu i kolory. Każdy dostaje jedną ciepłą albo świecącą rzecz: swój czuły punkt według [Wrogowie_zasady.md](Wrogowie_zasady.md).

| Stwór | Ocena | Dlaczego |
|---|---|---|
| Shardskipper | pogrubić | trzy cienkie kolce, z daleka znika |
| Gale Piper | pogrubić nogi, przemalować | 34 tys. trójkątów [K], cienkie nogi |
| Driftroller | przemalować | najlepszy kształt w krainie: kula |
| Cagefrond | przemalować | czytelny; szew świeci mocniej |
| Puffmite | uprościć | 12 tys. trójkątów na małą kulkę [K] |
| Steamtusk | przemalować, odchudzić | świetna sylwetka, ale 203 tys. trójkątów i drugi, ukryty model 182 tys. [K] |
| Rimecat, Hoarfrost | przemalować, mniej kolców | dobra sylwetka; drobne igły w kilka dużych |
| Frostskater | pogrubić żagiel i płozy | cienki, a jest szybki |
| Echoveil | przemalować | ma być ledwo widoczny, zostają jasne punkty |
| Prism Warden, golemy | przemalować | razem z Doliną |
| Avalanche Matron, młode | przemalować, odchudzić | 94 tys. trójkątów [K]; duży kształt pasuje |
| Thawborer | przemalować | wzór na nowy styl: gruby, prosty, ciepły w środku. 47 osobnych powierzchni [K] do połączenia |
| Rimeweaver | uprościć | 57 tys. trójkątów, bo ma dwie pełne wersje ciała [K]; mniej wici, grubsze |
| Mimic, skorupy i prawdziwa postać | przemalować, pogrubić szczudła | skorupa korzysta z modelu farmera, więc zmieni się razem z nim |
| Hjaltar | przemalować, uprościć łuski | sylwetka zostaje. 158 osobnych powierzchni [K] do połączenia |

### Przedmioty, budowle i ekran

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Znajdźki, trofea, Cryo Rifle | przemalować | ocena na jednym arkuszu, ikony po nich |
| Resonance Harp, Cryo Pylon | przemalować | stoją na farmie, więc robię je tak, żeby pasowały do obu krain |
| Uprawy ze Szczytów | nie ruszam | prowadzi agent farmy |
| Szron na brzegach ekranu | przemalować | kilka dużych kryształów zamiast drobnego szumu |
| Smugi i biel zamieci na ekranie | uprościć | ma informować, a nie zasłaniać |

## 5. Nowe kształty

Sprawdzian dla każdego: czarna plama musi być czytelna z kamery gry. **Nowe wersje powstają obok starych**, pod nowymi nazwami.

| Rzecz | Kształt | Co go robi |
|---|---|---|
| Sosna Frostspire | krzywy, gruby pień; 5–7 pięter po 5–6 szerokich łap | `scripts/world/frost_gen.gd` |
| Szklane drzewo | gruby pień-świeca, 4–5 wygiętych konarów, 5–8 owoców wielkości głowy farmera | `frost_gen.gd` |
| Heater Bloom | 3–4 pękate bulwy na poduszce z szerokich liści | `frost_gen.gd` |
| Głaz, serak | 3–5 wielkich płaszczyzn, ścięty wierzch, gruba czapa śniegu | `frost_gen.gd`; duży serak `tools/blender/peaks_models3.py` |
| Trawa | 4–6 szerokich źdźbeł | `frost_gen.gd` |
| Góry w tle | 3 postrzępione szczyty, śnieg na półkach | nowy rodzaj w generatorze gór (`scripts/world/mountain_gen.gd`), uzgodniony z farmą |
| Lodospad, filar, nawis | 4–5 zlanych kolumn; jedna klepsydra; jedna warga śniegu | `peaks_models2.py` |
| Drzewo Songglass | spiralny pień, 5–6 konarów, wielkie dzwony | `peaks_models2.py` |
| Robot, lód wokół niego | duże niebieskie bloki; kanciasta głowa, dwoje okrągłych oczu, jedno świeci | `peaks_robot.py`, droga na dłoń w `scripts/fx/peaks_landmarks.gd` |
| Arka, wnętrze, sieć | duże płyty, rzadsze okna, grube nici | `peaks_models3.py` |
| Otwory, portale, płyta lodu | grubszy, prosty brzeg | `scripts/expedition/ice_tunnel.gd`, `ice_plate.gd` |
| Stwory | grubsze kończyny, mniej kolców, te same części | `peaks_models.py`, `peaks_models2.py`, `peaks_models3.py` |

Malowanie jest w jednym miejscu: prawie wszystkie rzeczy Szczytów biorą materiał z `scripts/fx/peaks_props.gd` i trzech shaderów (`peaks_prop`, `peaks_ice`, `peaks_clear`) [K]. Zmiana tych plików przemaluje większość krainy naraz.

## 6. Budżet klatki

Limit to 16,7 ms na GTX 1050 w 1920 × 1080, **cel 15 ms bez walki**.

### Stan obecny, zmierzony w kroku 0 (2026-12-22)

GTX 1050, 1920 × 1080, pełna jakość, z farmerem i interfejsem, stwory zatrzymane. Czas GPU w ms, dwa przejścia [Z]. **Autor zatwierdził te kadry do porównań przed i po (2026-12-22)**, ich miejsca zapisuje `tests/_peaks_look_views.json`. Zrzuty: `art/source/sketches/peaks_new_0_now.jpg`, kadr obok wzoru: `peaks_new_0_ref_vs_PE_M.jpg`.

| Poziom | Kadr | Dzień | Noc |
|---|---|---|---|
| I | jak `PE_M` | 11,6 / 11,7 | 12,1 / 12,3 |
| I | lądowisko | 12,8 / 13,4 | 13,6 / 13,8 |
| I | robot | 11,3 / 11,6 | 11,3 / 11,8 |
| I | źródła | 12,8 / 13,2 | 13,5 / 14,0 |
| I | lodowiec | 11,7 / 12,0 | 11,8 / 10,7 |
| I | kocioł w śnieżycy | 10,6 / 10,6 | 11,3 / 11,6 |
| I | grupa 9 stworów | 13,6 / 12,4 | 14,3 / 13,6 |
| II | zamieć | 12,7 / 13,0 | 13,5 / 13,7 |
| II | Dolina | 14,8 / 14,9 | 14,8 / 14,9 |
| II | hala | 14,8 / 14,8 | |
| III | lądowisko | 14,1 / 14,0 | 14,3 / 14,6 |
| III | **lodowiec** | **15,0 / 15,2** | **15,2 / 15,5** |
| III | tunel | 14,5 / 14,6 | |
| III | korytarz Arki | 13,6 / 13,4 | |
| III | sala reaktorów | 11,6 / 11,6 | |
| III | Hjaltar, faza 1 | 14,2 / 15,1 | **15,3 / 15,1** |
| III | **Hjaltar, faza 3** | **14,9 / 15,4** | **15,4 / 16,1** |
| III | Hjaltar, faza 4 | 14,5 / 14,2 | **14,7 / 15,4** |

- Pogrubione przekraczają cel 15 ms. Cała klatka jest dłuższa od GPU o 0,6–0,8 ms, więc noc w fazie 3 (16,7 ms) stoi na samej granicy 60 kl./s.
- **Poziom I ma zapas 1–4 ms, poziomy II i III prawie żadnego.** To samo lądowisko na poziomie III kosztuje ok. 1 ms więcej.
- Noc jest zwykle droższa od dnia o 0–1 ms, a nie ma jeszcze fali światła.
- Pomiar nie obejmuje prawdziwej walki: wrogowie stoją, nie ma strzałów i wybuchów.
- Dokładność ok. ±0,5 ms, w kilku kadrach ±1 ms (karta zmieniała taktowanie).
- Scena próbna `PE_M`: 14,2 ms w 75% obrazu, ok. 18 ms w pełnym [P].

Ile kosztują części, zmierzone przez wyłączanie [Z]:

| Część | Koszt w ms |
|---|---|
| Rysunek ziemi (śnieg, lód, skała) | 0,4–0,6 w kadrze jak `PE_M`, 1,8–3,0 przy źródłach, **3,6–4,2 na lodowcu III** |
| Wnętrze Arki, gdy jest się w środku | 7,6 |
| Płyta lodu i woda Hjaltara | 3,2–3,4 |
| Dolina (podłoże, drzewa, golemy) | 2,8–3,3 |
| Cienie wszystkich świateł | 1,1–1,6, arena 2,4 |
| Poświata | 1,2–1,9 |
| Tunele widziane z powierzchni | 1,0 |
| Pokrywy lodu nad tunelami | 0,8 |
| Wygładzanie | 0,5–1,3 |
| Para i woda źródeł | 0,4 w dzień, 1,1 w nocy |
| Góry w tle | 0,3–0,6 |
| Wszystkie detale razem | 0,3–0,7 |
| Obraz w 75% | oszczędza 3,8–5,6 |

### Skąd wziąć oszczędności, od najmniej widocznych

Zyski w tabeli to szacunki [P] sprzed pomiaru. **Nie sumują się**, bo dotyczą różnych kadrów. Co zmienił krok 0:

- **Punkty 3 i 4 są najważniejsze:** ziemia i lód kosztują najwięcej, a na lodowcu III decydują o przekroczeniu limitu.
- **Punkt 1:** same tunele widziane z powierzchni dają ok. 1 ms [Z], bez zmiany wyglądu.
- **Punkt 10:** płyta z wodą to 3,2–3,4 ms, więc zysk 1–2 ms jest realny.
- **Punkty 6 i 7 dadzą mniej, niż zakładałem:** wszystkie detale razem to 0,3–0,7 ms. Robimy je dla wyglądu.
- **Punkt 8 także:** para i woda źródeł to 0,4–1,1 ms, a nie 1–2,5 ms.
- **Wnętrze Arki** (7,6 ms) dopisuję do kroku 11c, ale nie jest pilne: kadry w Arce mieszczą się w 15 ms.

| # | Oszczędność | Gdzie | Zysk [P] | Co widać |
|---|---|---|---|---|
| 1 | Nie rysować tego, czego nie widać: Arka tylko z bliska, wnętrze tylko w środku, wnętrza tuneli z powierzchni, ukryty model Steamtuska | etap 3, źródła | 0,3–1,5 | nic |
| 2 | Połączyć powierzchnie stworów, lżejsza wersja z daleka | walki | 0,3–1,0 | nic |
| 3 | Mniej szumu w skale i śniegu: dziś sama skała to 11 odczytów na piksel [K], wystarczą 3–4 | wszędzie | 0,8–1,5 | spokojniejsza powierzchnia, czyli to, czego chce styl |
| 4 | Lód bez bąbli i drobnych linii, szczegół do 20–25 m zamiast 45 m | lodowiec, strumień, bryły | 1,0–2,0 | mniej rysunku w lodzie |
| 5 | Jeden rodzaj iskier zamiast dwóch, do 20 m | śnieg | ok. 0,2 | rzadsze iskry |
| 6 | Mniej drobnicy: bez piargu, ostów i mchu, połowa kęp trawy | dolina, zbocza | 0,3–0,8 | większe, rzadsze rzeczy |
| 7 | Nowe sosny z mniejszą liczbą gałęzi i lekką wersją z daleka | dolina | 0,3–0,8 | mało |
| 8 | Para i mgiełki: jedna trzecia warstw, każda większa | źródła, tunele, Arka | 1,0–2,5 przy źródłach | rzadsza para |
| 9 | Zamieć na szczycie zwykłą mgłą i płatkami zamiast mgły przestrzennej | kocioł w etapie 1 | 0,7–1,0 (na bagnie tyle kosztuje [Z]) | trochę prostsza chmura |
| 10 | Płyta lodu Hjaltara i woda pod nią bez nakładania przezroczystości; jego cień jako malowana plama | arena | 1,0–2,0 | płytsza woda |
| 11 | Mniej świateł naraz: w Arce ok. 5 zamiast 13 [K], reszta malowana | Arka, tunele | 0,5–1,5 | mało, jeśli lampy świecą same |
| 12 | Cienie słońca do 40–45 m zamiast 60 m [K] | na zewnątrz | 0,3–0,8 | brak cieni w dali, zakryje je mgła |
| 13 | Obraz w 75% z powiększaniem (FSR) | wszędzie | 4–5 (bagno: 4,1–5,2 [Z]) | cały obraz miększy |

Punkty 3–8 są zarazem wymaganiami stylu, więc nie są stratą. Punkt 13 jest **ostatecznością** i wymaga zgody autora.

### Podział czasu, cel

| Część | Cel [P] |
|---|---|
| Ziemia, śnieg, skała, lód | ≤ 4,0 |
| Drzewa, głazy, robot, duże obiekty | ≤ 2,0 |
| Góry w tle i niebo | ≤ 1,5 |
| Cienie słońca | ≤ 2,0 |
| Śnieg w powietrzu, para, mgła przy ziemi | ≤ 1,5 |
| Poświata i wygładzanie | ≤ 2,2 |
| Farmer, światła punktowe, reszta obrazu | ≤ 1,2 |
| Zapas | 0,6 |
| **Razem bez walki** | **≤ 15,0** |

Na walkę i interfejs zostaje 1,7 ms. Bossowie są duzi, więc każdego mierzymy osobno.

### Jak mierzyć

- Kadry w `tests/_peaks_look_*` (krok 0 wykonany 2026-12-22; start: `tests/_peaks_look_run.ps1 shots` albo `bench`): lądowisko, kadr jak `PE_M`, robot, źródła, lodowiec, kocioł w śnieżycy, Dolina, hala, zamieć, tunel, korytarz Arki, sala reaktorów, arena Hjaltara w fazach 1, 3 i 4, noc w dolinie, grupa stworów.
- Okno 1920 × 1080. Instrukcja w `_peaks_bench.gd` podaje 1600 × 900 [K], więc do porównań służy tylko `_peaks_look_bench.gd`.
- Tylko przy wolnej karcie. Kadry na zewnątrz mierzymy w dzień **i nocą**, bo fala światła dojdzie do budżetu nocy. Etap 3 ma stałe koszty na całej mapie, więc dolinę mierzymy na poziomach I i III.

## 7. Kroki

Każdy krok: **szkic → akceptacja → w grze → zrzut przed i po z tego samego miejsca obok `PE_M.jpg`, wersja szara, czas klatki → akceptacja.** Kroki są małe, żeby zawsze dało się cofnąć tylko jeden.

| # | Krok | Szkic lub zrzut | Co autor ocenia |
|---|---|---|---|
| 0 | **Stan obecny:** kadr gry ustawiony jak `PE_M`, zrzuty wszystkich miejsc z punktu 6, pomiar | tylko zrzuty i tabela | wybór kadrów |
| 1 | **Oszczędności bez zmiany wyglądu:** punkty 1, 2 i 5 z listy | zrzuty muszą być prawie jednakowe | nic się nie zepsuło |
| 2 | **Światło, niebo, mgła** od wspólnego wyglądu, na starych modelach | jego | nastrój dnia |
| 3 | **Biała dolina i skały** | widok z lądowiska i z góry | biel, odcień skał, czy widać głęboki śnieg i szlak |
| 4 | **Lód:** lodowiec, strumień, cienki lód, bryły | trzy wersje: obecna, uproszczona, sama farba, każda z czasem | która zostaje |
| 5 | **Drzewa, głazy, Heater Bloom, trawa** | arkusz z czarnymi sylwetkami, potem dolina | kształty, potem gęstość |
| 6 | **Góry w tle i sylwetka szczytu** | horyzont z lądowiska | czy szczyt przyciąga wzrok |
| 7 | **Robot i jego lód** | przód, bok, noc | twarz, kolor lodu |
| 8 | **Źródła, szczeliny, para** | dzień i noc | ciepło jako akcent |
| 9 | **Stwory etapu 1** z Steamtuskiem i Hoarfrost | arkusz, potem grupa w grze | każda partia osobno |
| 10 | **Etap 2:** 10a Dolina, 10b hala i lodospady, 10c lawiny i zamieć, 10d stwory i Matrona | po jednym szkicu na część | każda część osobno |
| 11 | **Etap 3:** 11a lodowiec i tunele, 11b Arka z zewnątrz, 11c wnętrze, 11d Serce Lodowca, 11e stwory, Mimic, Hjaltar | po jednym szkicu na część | każda część osobno |
| 12 | **Noc, zmierzch, śnieżyca na szczycie** | arkusz pór doby | noc |
| 13 | **Przedmioty, ikony, szron na ekranie** | jeden arkusz | czytelność |
| 14 | **Pomiar, testy, sprzątanie** | tabela, lista usuniętych rzeczy | końcowa akceptacja |

- Po kroku 5 dolina powinna już wyglądać jak kadr. To dobry moment na przerwę i ocenę całości, zanim ruszymy etapy 2 i 3.
- Jeśli po kroku 4 dolina nadal nie mieści się w 15 ms, wracam do listy oszczędności, a nie do następnego kroku.
- **Noc według wspólnej zasady autora z 2026-12-22** ([Styl_graficzny.md](Styl_graficzny.md), „Noc”): ciemna, z bioluminescencją. Falę światła od kroków farmera robi agent wspólnego wyglądu, jedną dla całej gry. Propozycja do szkicu, co świeci na Szczytach:
  - **śnieg i lód** pod falą, chłodnym błękitem; w lodzie zapalają się grube pęknięcia, a nie cała bryła,
  - bez fali jest ciemno, ale widać sylwetki gór i drogę; zorza zostaje, spokojniejsza,
  - czytelniejsze od fali muszą być: źródła ciepła (jedyne ciepłe światło), latarnia, stwory, znajdźki, cienki lód i świecące pęknięcia lodowca,
  - drobiazgi, które dziś świecą same, gasną. Fala nie wskazuje drogi do bossa.

## 8. Czego potrzebuję od sesji „Wspólny wygląd”

Do przekazania przez Zarządcę Poziomami:

1. **Zestaw Szczytów w `LandLook`:** tarcza nisko przy szczycie, ciepłe światło i zimne cienie. Wartości startowe z kadru: mgła 26–330 m, siła 0,85, promień tarczy ok. 4°, nasycenie 1,12, kolor krainy ok. 20% [K, `main4.gd`].
2. **Biel bez przepalania:** osobny próg poświaty i jasność śniegu. To najważniejsza prośba, bo prawie cały kadr będzie biały.
3. **Klocki malowania**, które działają bez UV (teren, tunele i płyta ich nie mają [K]) i mają tani wariant dla dużych powierzchni.
4. **Śnieg na wierzchu** jako wspólny klocek: ta sama biel na skałach, drzewach, robocie i górach.
5. **Trzy stany mgły:** zwykła, zamieć (widać ok. 15 m) i wnętrze (tunel, Arka). Dziś ustawiają je `whiteout`, `whiteout_density` i `indoor` w `DayNight` [K]. Nowa wersja musi umieć płynnie między nimi przechodzić.
6. **Światło przebijające zamieć:** latarnia i źródła ciepła muszą być widoczne, bo to zasada gry.
7. **Zorza** w nowym niebie, spokojniejsza i tańsza, oraz mniejszy księżyc.
8. **Góry:** rodzaj ze śniegiem i kolorem Szczytów bez zmieniania gór innych krain. Kształty uzgodnię z farmą.
9. **Wnętrza:** wyłączone słońce i niebo, malowane światło z lamp.
10. **Jasna krawędź** farmera i stworów, która działa na białym tle: tam lepsza jest ciemniejsza sylwetka niż jaśniejszy brzeg.
11. **Nocna fala światła** na śniegu i lodzie: także na lodowcu, w tunelach i na płycie Serca Lodowca, które nie mają UV [K]. W Arce i w pełnej zamieci słabsza albo wyłączona, do ustalenia na szkicu.
12. **Przełącznik krainy**, który wybiera też stare albo nowe modele. O to samo prosi farma.

## 9. Do sprzątnięcia na końcu

Tylko lista. Dopiero po akceptacji nowych Szczytów i po sprawdzeniu, że nic tego nie używa.

- **Kształty w `frost_gen.gd`:** stare sosny, szklane drzewa, głazy, serak, oset, mech, piarg, pióra szronu.
- **Zastąpione modele** w `art/models/peaks/`, z plikami `.import`. Osobno `steamtusk_vent.glb`, jeśli para dostanie tańsze rozwiązanie.
- **Shadery:** stare wersje `peaks_floor`, `peaks_ice`, `peaks_prop`, `peaks_clear`, `peaks_spring_water`, `thin_ice`. Także `peaks_blizzard` i `peaks_cloudcap`, jeśli zamieć na szczycie będzie zwykłą mgłą. `ice_depth.gdshaderinc` zostaje, jeśli autor zostawi głębię.
- **Kod w `peaks_props.gd`:** nieużywane powierzchnie.
- **Szkice i zrzuty starego wyglądu:** `peaks_stage1_*`, `peaks_stage2_*`, `peaks_stage3_*`, `peaks_ingame_*` i pliki `.blend` w `art/source/`. Uwaga: **skrypty szkiców muszą zostać**, bo `peaks_models*.py` budują z nich modele do gry [K].
- **Do zgłoszenia Zarządcy, nie do usunięcia przeze mnie:** `FROST_*` i `WHITEOUT_*` w `DayNight`, stary profil `Stylize`.

## 10. Ryzyka

| Ryzyko | Co robimy |
|---|---|
| Wszystko białe: gracz nie widzi, co spowalnia, a co ślizga | trzy różne odczyty: śnieg z wałem i cieniem, lód niebieski, szlak ciepły i ciemniejszy. Sprawdzenie w wersji szarej |
| Śnieg i poświata przepalają obraz | próg w `LandLook`, zrzut w południe już w kroku 2 |
| Zmiana jednego materiału psuje inne rzeczy | arkusz wszystkich obiektów po każdej zmianie `peaks_props.gd` |
| Nowy model gubi ruchomą część | nazwy z punktu 2 i testy `peaks`, `peaks2`, `peaks3` |
| Prostszy lód upodabnia cienki lód do zwykłego | zrzut obu obok siebie w kroku 4 |
| Budżet pęka dopiero w walce z bossem | pomiar faz bossa w krokach 0, 10 i 11 |
| Większe drzewa i głazy blokują drogę | kolizje nie większe niż dziś, test osiągalności na 20 mapach |

## 11. Pytania do autora

**Odpowiedź autora:** akceptuje plan, więc obowiązują propozycje z pytań 1–3 i 5–7. Pytanie 4: **twarz z kadru**, czyli kanciasta głowa z dwojgiem okrągłych oczu, z których jedno świeci.

1. **Lód z głębią:** zostaje w prostszej formie (duże plamy, kilka grubych pęknięć, szczątki robotów, bez bąbli), czy ma być samą farbą jak w kadrze? Propozycja: prostsza głębia. Ostatecznie zdecydujesz w kroku 4 na trzech zrzutach.
2. **Góry w tle:** własne, postrzępione i ośnieżone, zamiast wspólnych różowych masywów? Propozycja: tak.
3. **Biała dolina:** może być cała pod cienkim śniegiem, który nie spowalnia, a głęboki śnieg pokażemy wałem i cieniem? Propozycja: tak, zasady zostają.
4. **Twarz robota:** zostaje obecna (wizjer z trzema soczewkami) czy ta z kadru (dwoje okrągłych oczu, jedno świeci)? Robot jest ważny dla Twojej historii, więc nie wybieram. Kształt z kadru łatwiej rozpoznać z daleka.
5. **Dolina Kryształowych Golemów:** ma zostać różowo-złota jako wyjątkowe miejsce, czy przejść na błękit z ciepłym światłem w środku? Propozycja: błękit z ciepłem, bo w krainie rządzi jeden kolor.
6. **Zieleń przy źródłach:** może zniknąć? Propozycja: tak, zostaje ciepły kamień i topniejący śnieg.
7. **Obraz w 75%** jako ostateczność, gdyby reszta nie wystarczyła: zgadzasz się obejrzeć taki zrzut obok pełnego? Propozycja: tak, decyzja dopiero na zrzutach.

Pytania o wędrówkę słońca, noc i sylwetkę farmera są w [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md), punkt 10. Szczyty zależą od wszystkich trzech.
