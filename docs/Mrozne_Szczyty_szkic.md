# Mroźne Szczyty: szkic poziomu (etap 1 „Pierwszy Śnieg”)

> **Wygląd od 2026-12-22:** obowiązuje [Styl_graficzny.md](Styl_graficzny.md). Kadr wzorcowy: `art/source/look_frames/img/PE_M.jpg`, kolory: biel i błękit, pomarańczowe ciepło, średnie nasycenie. Opisy wyglądu niżej dotyczą starego szkicu; układ mapy, obiekty i zasady gry są aktualne.

Notatka z 2026-11-29. **Szkic zaakceptowany** 2026-11-30 („Akceptuję, do gry”). Opiera się na [Biomy_etapy.md](Biomy_etapy.md) (Mroźne Szczyty, etap 1), [Biomy_brainstorm.md](Biomy_brainstorm.md) (Szczyty, P1) i [Potwory_i_rosliny_brainstorm.md](Potwory_i_rosliny_brainstorm.md). Sposób pracy jak przy Grzybowym Lesie i Bagnach Mgieł: szkic nastroju → Szczyty testowe w grze (bez stworzeń) → plan rozgrywki etapu 1 ze szkicami stworzeń i bossa → kroki z testami. Cały biom robimy **proceduralnie**: teren, rośliny, lód i skały z generatorów (ziarno świata), ręcznie tylko bohaterowie (robot, stworzenia, boss).

> **Stan 2026-12-01: Szczyty testowe są w grze** (ekran wyprawy → „Frost Peaks”, tylko w buildzie debug): teren z ziarna ze szlakiem do kotła, czytanie gór (gruby śnieg spowalnia, lód ślizga, upadek z dużej wysokości boli), Parujące Źródła, zamarznięty robot, detale z generatora (`FrostGen`), śnieżyca na szczycie, zorza nocą; bez stworzeń i bossa. Zrzuty z gry: `art/source/sketches/peaks_ingame_1..8_*.png`, szczegóły w [ToDo.md](../ToDo.md) (M7).

Rendery: `art/source/sketches/peaks_*.png` + `peaks_9_spindrift.gif`. Źródło: `art/source/frost_peaks.blend`, skrypt `tools/blender/frost_peaks_sketch.py`. Teren w szkicu liczy się tak jak w grze (mapa wysokości z szumu + układ ze splajnów), więc kształty gór są już zapowiedzią generatora. To szkic, nie gotowe modele do gry.

## Decyzje autora (2026-11-29)

- Mapa szkicu **400 × 400 m** („zobaczymy”).
- Mini-biom etapu 1: **Parujące Źródła** (propozycja z planu przyjęta). Lustrzane Jezioro zostaje na później.
- Wielki punkt orientacyjny: **zamarznięty robot**. Roboty mają grać kluczową rolę w tym świecie (autor dopisze pomysły do dokumentów).
- **Nic nie prowadzi do bossa** (bez szronu grubiejącego ku arenie). Gracz i tak będzie go szukał. Ślady wleczenia zostają tylko na bagnie, grubiejąca grzybnia tylko w lesie.
- **Na szczycie zawsze śnieżyca**, żeby było trudniej.
- Boss: zamiast yeti (i wilków z opisu etapu) **śnieżne kocury**. Muzyka do bossa już jest.
- W górach **małe obrażenia od upadku** z dużej wysokości.
- Stworzenia robimy po staremu (skrypty Blendera) i wymienimy później na nowy kontrakt postaci.
- Odblokowanie poziomów autor zaplanuje później. Na razie w buildzie debug wszystko otwarte.

## Kadry

| Plik | Co pokazuje |
|---|---|
| `peaks_1_valley_day.png` | dzień, widok zza pleców farmera z lądowiska w dolinie: po lewej robot do pasa w lodzie na półce pod klifem, w środku masyw ze szczytem w chmurze wiecznej śnieżycy, spiralne sosny, zamarznięty strumień, Heater Bloomy jak ciepłe lampki |
| `peaks_2_reading.png` | „czytanie gór” z bliska: z lewej skała (pewny krok), w środku niebieski lód strumienia (ślisko), z prawej zaspa po zawietrznej (wolno), za lodem parujący komin z pomarańczowym nalotem i Heater Bloomy (ciepło) |
| `peaks_3_ledge_dusk.png` | zmierzch na szlaku: półka wycięta w zboczu, z jednej strony ściana, z drugiej przepaść, sople pod krawędziami, różowa poświata na szczytach |
| `peaks_4_springs.png` | Parujące Źródła: tarasy trawertynu (biało-pomarańczowe brzegi z naciekami), turkusowa woda, para, zielony mech na wzgórzu |
| `peaks_5_frozen_robot.png` | zamarznięty robot z półki, farmer dla skali |
| `peaks_6_summit_blizzard.png` | kocioł na szczycie w śnieżycy: widać ok. 20–30 m, z zamieci patrzą oczy kocurów (po cztery na głowę) |
| `peaks_7_night_aurora.png` | ten sam widok co 1, nocą: zorza nad północnymi graniami, świecą szklane drzewa, bulwy Heater Bloom, groty sosen, wizjer i rdzeń robota, lód tli się błękitem |
| `peaks_8_overview.png` | mapa z góry, technicznie (bez mgły i śnieżycy): dolina na południu, masyw z kotłem, serpentyny szlaku na wschodnim zboczu, lodowiec ze szczelinami na północnym zachodzie, źródła na zachodzie, robot w środku |
| `peaks_9_spindrift.gif` | masyw z południa: nad szczytem kłębi się czapa śnieżycy, wiatr ciągnie ją na wschód, pada śnieg (klatka: `peaks_9_spindrift_frame.png`) |

## Nastrój: „szron i żar”

- **Kontrast z innymi biomami.** Las to zamknięty, fioletowy półmrok, a bagno jest płaskie i mleczne. Szczyty są pionowe i przejrzyste: rześkie powietrze, daleki widok, ostre cienie. Mgła jest tylko na szczycie (śnieżyca).
- **Paleta (stary szkic):** biały śnieg z niebieskimi cieniami, głęboki błękit lodu, ciemna skała w warstwach. Ciepłe akcenty to pomarańczowe porosty na skałach, świecące bulwy Heater Bloom, trawertyn i para źródeł. O świcie i zmierzchu szczyty różowieją.
- **Noc nie jest czarna.** Zorza nad graniami (zielony dolny brzeg, fiolet wyżej, pionowe promienie), szklane drzewa i ich złote dzwoneczki, groty sosen, lód i oszronione osty świecą lekko błękitem. Heater Bloomy świecą ciepło, więc nocą widać, gdzie można się ogrzać.
- **Wszystko się rusza:** śnieg pada, wiatr zdmuchuje go z grani (GIF), gałęzie sosen kołyszą się pod śniegiem, dzwoneczki szklanych drzew bujają się i dzwonią, para kłębi się nad źródłami, bulwy Heater Bloom pulsują, zorza faluje.

## Czytanie gór (główna zasada etapu 1)

Jak czytanie wody na bagnie: po samym wyglądzie widać, jak się tu idzie.

| Co widać | Co to znaczy | W grze (propozycja) |
|---|---|---|
| ciemna skała, żwir, szlak | pewny krok | pełna prędkość |
| gładki śnieg, zaspy po zawietrznej (z falami od wiatru) | głęboki śnieg | wolniej (ok. 75%) |
| głęboki błękit, połysk | lód (strumień, lodowiec) | ślisko: wolniejsze ruszanie i hamowanie |
| pionowa ściana | nie da się wejść | szukać półek i serpentyn |
| para nad ziemią, ciemny, mokry krąg wokół Heater Bloom | ciepło | tu spada wychłodzenie (zasada etapu, w planie rozgrywki) |
| szare kłęby na szczycie | śnieżyca | widać ok. 20–30 m, mocniej marzniesz |

## Rośliny i obiekty (nazwy w grze po angielsku)

| Nazwa | Wygląd | Rola w grze |
|---|---|---|
| **Frostspire** | spiralna sosna 5–14 m: skręcony pień, okółki płaskich, opadających gałęzi (końce unoszą się jak u obcej rośliny), na gałęziach czapy śniegu, kryształowy grot świecący nocą | zagajniki w dolinie i niżej na zboczach, osłona przed wiatrem |
| **Chimeglass** | szklane drzewo 4–9 m: kryształowy pień i gałęzie-pryzmaty z grotami, zwisają złote dzwoneczki | zagajnik między doliną a robotem; nocą świeci, na wietrze dzwoni |
| **Heater Bloom** | kępa bulw ze świecącymi szczelinami na krótkich łodygach, wokół ciemne, mięsiste liście; śnieg wokół stopiony | ciepło (wychłodzenie), przystanki przy szlaku, później uprawa w bazie (P1) |
| **Frost Thistle** | oset z kulą szklanych kolców, nocą lekko świeci | wypełnienie, później pułapka (kolce mrożą) |
| szronowa trawa | złotobrązowe źdźbła z oszronionymi końcami | tam, gdzie mało śniegu |
| sople | kępy pod krawędziami półek | półki skalne z daleka mają jasny brzeg |
| szronowe pióra | białe łuski rosnące pod wiatr na skałach przy szczycie | pokazują kierunek wiatru |
| seraki | bloki lodu na lodowcu, czapy śniegu na górze | lodowiec ze szczelinami (szczeliny w etapie 2) |
| głazy | warstwy skały, pomarańczowe porosty, czapa śniegu | wszędzie, większe przy szczycie |
| trawertyn | biało-pomarańczowe nacieki, kominy z parą | Parujące Źródła, komin w dolinie |

## Teren

- **Wymiary: 400 × 400 m**, w szkicu masyw ze szczytem do ok. 176 m nad doliną (lądowisko na ok. 4 m). Na brzegach mapy granie i szczyty 85–165 m: zamykają widok i są linią nieba (dalej góry tła z `MountainGen`).
- **Dolina** na południu: lądowisko, tundra ze śniegiem w płatach, zamarznięty strumień ze źródeł, zagajniki Frostspire i Chimeglass.
- **Masyw:** granie z szumu, warstwy skał (półki co ok. 11 m, tylko płatami), żleby rozchodzące się od szczytu. Szczyty na brzegach mapy są gładsze, bez półek.
- **Szlak:** półka wycięta w zboczu, serpentynami od lądowiska przez wschodnie zbocze do krawędzi kotła: 327 m drogi i 111 m w górę (ok. 19°, da się wejść). W grze generator najpierw wycina szlak, a dopiero potem dokłada szum, więc przejście jest zawsze. Poza szlakiem można się wspinać po półkach i zboczach, ale ściany są nie do przejścia.
- **Lodowiec** spływa z kotła na północny zachód: wygładzony jęzor, szczeliny w poprzek, seraki.
- **Kocioł na szczycie** (arena): misa o promieniu ok. 24 m, dno ok. 118 m, z poszarpanym brzegiem, wieczna śnieżyca. Nic do niego nie prowadzi (decyzja autora), ale widać go z całej mapy, bo nad szczytem kłębi się chmura.

## Parujące Źródła (mini-biom A)

- Wzgórze na zachodzie doliny, po którym spływa łańcuch 11 tarasów: każdy basen 0,9–1,3 m niżej od poprzedniego, brzegi i ścianki z trawertynu (biało-pomarańczowe, z naciekami od strony spadku), turkusowa woda, nad każdym basenem para, na górze komin, z którego bije para.
- Wokół zielony mech, śniegu nie ma: ciepło i kolor w białym świecie. Nocą woda i para świecą lekko turkusem i ciepłym pomarańczem.
- Mini-boss (Steamtusk z opisu etapu) i stworzenia, które się tu grzeją, trafią do planu rozgrywki. Wygląd od nowa, obcy (zasada: stworzenia kosmiczne, nie ziemskie).

## Zamarznięty robot (punkt orientacyjny)

- Siedzi oparty o klif na półce ok. 25 m nad doliną, twarzą do lądowiska, więc to pierwsze, co widać po wylądowaniu. W siadzie ok. 36 m (na stojąco byłby ok. 55 m).
- Wygląd: zmatowiała, morsko-szara farba w panelach, ciemne szwy, rdzawe zacieki. Okrągły rdzeń na piersi, kratka wentylacji, wyrwana płyta ze zwisającymi przewodami. Na plecach reaktor z żebrami chłodzenia, tłoki wzdłuż ramion, złamana antena. Głowa z ciemnym wizjerem i trzema soczewkami.
- Do pasa w lodzie z lodospadu, który zamarzł na nim, wokół spękane bryły lodu i zaspy. Prawa ręka wyciągnięta przed siebie, zwisają z niej przewody i sople. Lewa dłoń leży na ziemi w lodzie. Śnieg na barkach, głowie i rękach.
- Nocą tlą się soczewki i rdzeń, a na barku miga czerwona lampka (czy coś w nim jeszcze żyje?).
- W grze (propozycja do planu etapu): da się na niego wejść po lodzie i ramieniu jak na olbrzymy na bagnie, a na wyciągniętej dłoni leży nagroda. Rola robotów w fabule czeka na pomysły autora.

## Szczyt w śnieżycy i arena kocurów

- Chmura śnieżycy siedzi na szczycie zawsze, w dzień i w nocy. Z doliny to biała czapa nad masywem, w środku widać ok. 20–30 m, śnieg tnie poziomo z wiatrem.
- Arena to kocioł: z zamieci patrzą oczy kocurów, po cztery na głowę (dwie pary), żeby od razu było widać, że to nie ziemskie koty.
- Wygląd kocurów, ich zachowanie i walka trafią do planu rozgrywki etapu 1 (z gotową muzyką bossa).

## Jak to zrobić w Godot (po akceptacji)

Proceduralnie, tą samą drogą co bagno:

- **Krok 0:** wspólna klasa terenu `BiomeTerrain` (siatka, kolizja, ściany, zapytania o wysokość; dziś skopiowane w lesie i na bagnie). Las i bagno po zmianie muszą wyjść identyczne na tych samych ziarnach.
- **Teren** `scripts/fx/peaks_terrain.gd`: siatka 257 × 257 punktów co 2 m (512 m, czyli pole gry 400 m i brzegi), kolizja `HeightMapShape3D`. Najpierw układ ze splajnów i ziarna (lądowisko, masyw z kotłem, szlak, źródła, półka robota, lodowiec, strumień, szczyty na brzegach), potem szum (granie, półki płatami, żleby). Zapytania jak na bagnie: `random_point`, `surface_point`, `in_arena`, `snow_depth`, `on_ice`.
- **Shader ziemi** `peaks_floor.gdshader`: skała w warstwach rzutowana z trzech stron (klify nie rozciągają tekstury), śnieg wg nachylenia, wysokości i zawietrznej, fale od wiatru i iskry na śniegu, gładki, ciemny lód, ślady stóp zasypywane przez śnieg.
- **Generator** `FrostGen` w `ProcGen` (pula wariantów z ziarna, jak drzewa i skały): Frostspire, Chimeglass, Heater Bloom, Frost Thistle, trawa, sople, szronowe pióra, seraki. Głazy z `RockGen` z czapą śniegu. Rozsiew MultiMesh w kawałkach mapy, ruch w shaderze (kołysanie, dzwoneczki, puls bulw).
- **Źródła**: tarasy z generatora (łańcuch basenów w dół zbocza, ścianki i nacieki), woda shaderem, para jako cząsteczki i mała `FogVolume`.
- **Robot**: model bohatera ze skryptu Blendera (jak Mire Titan), kolizja z danych modelu.
- **Pogoda** `PeaksWeather`: jeden wektor wiatru z ziarna dla wszystkiego (zaspy, śnieg, rośliny, pióra), padający śnieg wokół gracza, porywy z grani, oddech farmera. Śnieżyca na szczycie: `FogVolume` + smugi śniegu + strefa, w której mocniej marzniesz. `DayNight.frost`: przejrzyste powietrze, różowe świty i zmierzchy, zorza nocą (shader nieba).
- **Ruch**: głęboki śnieg spowalnia (`terrain_multiplier`), lód ślizga (nowe `Player.traction`), ściany zatrzymuje kąt podłoża, małe obrażenia od upadku z dużej wysokości (próg do strojenia, tylko w górach).
- **Testy:** `test_peaks` (`@slow`) i `test_peaks_seeds` na 200 mapach: z lądowiska da się dojść do źródeł, robota i kotła, nic nie stoi na szlaku, odstępy miejsc. Zrzuty `_peaks_shots`, pomiar `_peaks_bench`, cel ≥ 60 kl./s na GTX 1050 w 1920 × 1080.

## Pytania do autora

1. Nastrój „szron i żar” (biel, błękit lodu, ciemna skała, ciepłe akcenty, różowe zmierzchy, zorza): tak, czy zmienić paletę?
2. Czytanie gór (kadr 2): czy skała, śnieg i lód różnią się dość wyraźnie? Zaznaczyć mocniej?
3. Robot: wygląd i wielkość (ok. 36 m w siadzie) pasują? Ma się dać na niego wejść jak na olbrzymy na bagnie?
4. Śnieżyca na szczycie: widoczność ok. 20–30 m to dobra trudność, czy gęściej albo rzadziej?
5. Rośliny (Frostspire, Chimeglass, Heater Bloom, Frost Thistle): zostają, czy któraś za ziemska?
6. Wysokość: szczyt ok. 176 m nad doliną i szlak 327 m. Wyżej i dłużej, czy tak zostaje?
