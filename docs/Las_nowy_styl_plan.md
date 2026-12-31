# Grzybowy Las w nowym stylu: spis i plan

Stan na 2026-12-27. **Autor odpowiedział na pytania i przyjął propozycje (punkt 15). Od 2026-12-27 trwa przygotowanie bez karty graficznej (koniec punktu 9). W grze zmienił się kanion i sposób rysowania grzybni; nowe olbrzymy, ziemia i jaskinie są tylko pod `look=new`. Krok 0 zamknięty: autor przyjął kadry do porównań (2026-12-22), pomiar jest w punkcie 10.** Wygląd określa [Styl_graficzny.md](Styl_graficzny.md), światło i cieniowanie prowadzi [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md). Las jest czwarty: bagno → farma → łąka → **las** → Frost Peaks.

Oznaczenia: **[Z]** zmierzone wcześniej, **[K]** sprawdzone w kodzie, plikach lub na zapisanych zrzutach, **[P]** szacunek lub przypuszczenie.

## 1. W skrócie

- Las ma już dobry szkielet: olbrzymy, półmrok, turkusowe blaszki i fiolet. **Układ mapy i zasady zostają.**
- Najwięcej zmienią cztery rzeczy: jaśniejsza, fioletowa mgła z poświatą między kapeluszami, grubsze olbrzymy z szerokimi pasami blaszek, czytelna ziemia zamiast czerni oraz usunięcie jaskrawej zieleni.
- Drobne rośliny z 15 rodzajów schodzą do 9: jest ich mniej i są większe.
- Stwory zachowują projekt i zachowanie. Rotling na razie zostaje przy `muncher.glb`. **Nowy wygląd Rot Thornbacka jest wstrzymany do decyzji autora** (2026-12-23): Thornback z łąki prawdopodobnie zniknie z gry, a o Rot Thornbacku autor jeszcze nie zdecydował. Z gry nic nie usuwamy.
- Nowe kształty powstają **obok starych**, a wybiera je przełącznik krainy. Stary las działa do akceptacji.
- Stary las nie mieści się w budżecie: 14 z 16 kadrów przekracza 15 ms, najdroższe są wnętrza jaskiń (ok. 21 ms). Pomiar jest w punkcie 10.

## 2. Czego nie zmieniamy

- Teren, kanion, doły, arena, wioska, Polana, lądowisko i miejsca znajdziek. Wyjątek: kanion jest głębszy tam, gdzie wychodził za płytki (punkt 9). Jaskinie zmieniają się na życzenie autora (krok 5).
- Zachowanie, obrażenia, zdrowie i zasięgi stworów, reżyser przeciwników, halucynacje, handel i nagrody.
- Schody z Shelfcapów: rozstaw co 1,15 m, płaski blat i kolizja.
- Grubiejąca grzybnia jako droga do bossa. To zasada tego lasu, nie ozdoba.
- Nazwy, na których opiera się kod [K]:

| Rzecz | Co musi zostać |
|---|---|
| Sporebat | części `WingL`, `WingR`, `Body`; materiał `BatGlow` |
| Hammer Cap | część `Arm`; materiał `HammerGlow` |
| Rot Shepherd, Puffking | materiały `RotGlow` i `PuffVent` (rozbłysk = słaby punkt) |
| Rot Thornback | ruchy `Walk`, `Run`, `Idle`, `Attack`, `Stunned` |
| Mushroom Log | materiały `OysterTop`, `GillOrange`, `StemPale` (chowają się, gdy nic nie urosło) |

**Układ się nie przesunie przy zmianie roślin [K]:** teren, grzyby, detale, półki, jaskinie, wioska i znajdźki losują osobno. Mniej roślin nie zmieni więc położenia terenu ani łupów. Zmieni się tylko rozstawienie samych roślin.

## 3. Różnice między grą a kadrem, od najważniejszej

Podstawa: `trees_ingame_9`, `10`, `16`, `chars_2_forest_day_15m`, `forest_ingame_3`, `4`, `7`, `14`, `19`, `20`, `24`, `27`, `28`. Część zrzutów jest starsza niż obecne modele roślin, dlatego krok 0 robi nowe.

| # | Co | W grze | W kadrze |
|---|---|---|---|
| 1 | **Trzy plany** | przód prawie czarny, tło jednolicie fioletowe, szare niebo | ciemny przód z rysunkiem, czytelny środek, dal rozpływa się w jasnym fiolecie |
| 2 | **Światło** | płaskie, bez kierunku | jasna plama między kapeluszami, jasne krawędzie, smugi |
| 3 | **Porządek kolorów** | jaskrawa zieleń wachlarzy krzyczy najgłośniej, zaraz obok pomarańcz i magenta | fiolet rządzi, turkus jest nad głową i pod nogami, bursztyn tylko w głębi |
| 4 | **Blaszki olbrzymów** | 90 cienkich falistych pasków, z daleka mora | 44 szerokie, równe pasy, jaśniejsze ku brzegowi |
| 5 | **Olbrzymy** | proste słupy, cienkie w stosunku do kapelusza | grubszy trzon, rozlana stopa, kołnierz pod kapeluszem, lekki przechył |
| 6 | **Ziemia** | czarna, bez plam | fiolet z łatami morskiego mchu |
| 7 | **Grzybnia** | zamknięte pętle jak poziomice na mapie | nitki wychodzą promieniście z jednego serca |
| 8 | **Glowcapy** | spłaszczone kule wiszące nad ziemią, bez nóżek [K] | małe grzybki z nóżką i kapeluszem, w kępach |
| 9 | **Drobnica** | postrzępione wachlarze, rozety, koralowce z kropkami | kilka dużych, obłych kształtów: grzyb, spirala, szeroki liść |
| 10 | **Góry w tle** | gęsta faktura warstw | gładkie, blade ściany |
| 11 | **Noc** | czerń, z której świecą tylko kapelusze | brak wzoru w kadrze; zasada w punkcie 7, potrzebny szkic |

Skala w grze jest lepsza niż w kadrze: olbrzymy mają 22–40 m, w kadrze 13–25 m [K]. To zostaje.

## 4. Spis i ocena

**Zostaje**: bez zmian lub tylko nowe światło. **Przemalować**: ten sam kształt, nowe kolory i materiał. **Od nowa**: nowy kształt. **Usunąć**: znika z lasu.

### Teren, ziemia i powietrze

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Kształt terenu, kanion, doły | zostaje | układ mapy |
| Ziemia i skała (`forest_floor`) | przemalować | za ciemna; potrzebne duże łaty fioletu i morskiego mchu, skała w szerokich pasach |
| Świecące kropki porostu na skale | usunąć | drobny szum na każdej ścianie |
| Grzybnia na ziemi | od nowa, ten sam pomysł | pętle zamienić w nitki rozchodzące się z serc; nadal włosowate, przy arenie grube |
| Serca grzybni | od nowa | dziś serce to tylko miejsce w shaderze; w kadrze niski, ciemny guz, z którego wychodzą nitki |
| Czerwone ślady stóp w grzybni | zostaje | dostroić jasność do nowej ziemi |
| Zarodniki pod kapeluszami | zostaje | drobne jak piksele, tak chciał autor; najwyżej mniej |
| Góry w tle | przejąć | prostsze bryły z farmy w kolorach lasu |
| Niebo, światło, mgła, smugi, noc | zmiana | robi sesja „Wspólny wygląd”, także falę światła od kroków |

### Grzyby

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Towercap (110 olbrzymów) | od nowa | najważniejszy kształt krainy: gruby trzon, rozlana stopa, kołnierz, szerokie blaszki |
| Bellcap (110 średnich) | od nowa | kapelusz dobry, ale trzon to prosty kij; ma być gruby i wygięty. Drobne kropki na kapeluszu znikają. Różowy spód mniejszy i spokojniejszy |
| Glowcap | od nowa | dostaje nóżkę i kapelusz; mniej kęp, każda większa |
| Shelfcap (schody) | przemalować, pogrubić brzeg | bursztynowy spód jest dobrym drogowskazem; kolizja bez zmian |
| **Średni grzyb** z morskim kapeluszem | nowy | ten z przodu kadru; zapełnia miejsce po czernidłakach |

### Detale (ok. 2300 sztuk)

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Boczniaki `oyster` | od nowa | prostsza, gruba półka z trzema zwisającymi, świecącymi nitkami jak w kadrze; główny bursztynowy akcent |
| Świecące wachlarze `ghost_wall_a`, `ghost_wall_b`, `ghost_ground` | usunąć | jaskrawa zieleń łamie zasadę jednego akcentu; postrzępiony kształt |
| Rozeta `ruffle` | usunąć | to samo; do tego gęste falbanki |
| Czernidłaki `inkcap_a`, `inkcap_b` | usunąć | poszarpany świecący brzeg czyta się jak błąd grafiki; miejsce zajmie średni grzyb |
| Koralowiec `coral` | usunąć | cienkie gałązki z kropkami |
| Paprocie `fern_a`, `fern_b` | od nowa: jedna kępa szerokich liści | drobne listki, zbyt ziemskie |
| **Spirala** | nowa | wielka zwinięta łodyga z kadru; mocna czarna plama |
| **Trawa lasu** | nowa | krótkie, szerokie, fioletowe kępy; dziś poza Polaną trawy nie ma |
| Krzew `shrub` | od nowa: niski bąbel z 3–5 dużymi bulwami | dziś chmura liści i kropek |
| Głazy `rock_a`, `rock_b` | przejąć z farmy | proste bryły z morskim mchem; kolizja jak dziś |
| Kłoda `log` | od nowa | gruby, wygięty, zwalony trzon grzyba zamiast ziemskiej kłody |
| Martwy pień `snag` | od nowa | wygląda jak brzoza; ma być złamanym trzonem olbrzyma |

Zostaje 9 rodzajów: boczniak, średni grzyb, spirala, trawa, liście, krzew, głaz, kłoda i złamany trzon. Cel to ok. 900 większych sztuk bez trawy [P].

### Jaskinie

**Uwagi autora (2026-12-27, przekazał „Zarządca Poziomami”):** nie podoba mu się, „że są w kształcie koła, mało szczegółów. Niech tam będą nieregularne skały. Niech wyglądają naturalnie, a [nie] po prostu prosta owalna grota. Dodaj stalagmity, stalaktyty i stalagnaty. We wnękach skał możemy dodać jakieś bioluminescencyjne pleśnie. Niech będą większe. Niech mają jakieś korytarze”.

Kształt i kolizja powstają więc od nowa. Propozycja jest w punkcie 9, „Krok 5: nowe jaskinie”. Do gry nic przed akceptacją szkicu.

### Wioska Sporekinów

**Decyzja autora (2026-12-27):** Sporekini zostają w lesie, a wioska jest zamieszkana („Niech zostaną. Jakoś trzeba ich odblokować”). Wcześniej autor napisał, że „wyglądają brzydko”, więc starego projektu **nie przemalowujemy**: powstają 3 nowe propozycje do wyboru. Na razie tylko szkic. Chatki, lampiony i ognisko dopiero do wybranego kierunku. Sposób odblokowania ustala autor, niczego tu nie wymyślamy. Później Sporekin ma być też sojusznikiem w bazie, który śpiewa roślinom ([Pomysly_notatnik.md](Pomysly_notatnik.md)).

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Sporekini i handlarz | **od nowa, 3 propozycje** | stary projekt odrzucony; głowa jest kanciasta, włosy to cienkie patyki, warto dać mniej grubszych |
| Chatki (2 modele) | od nowa, to samo miejsce i kolizja | trzcina i stożek wyglądają ziemsko i płasko; pękaty kosz na grubych palach, krzywy dach, wielkie okrągłe okno. Autor chce tu więcej szczegółów: plecionka, łaty, sznury, garnki, grzybki na dachu |
| Kładka | pogrubić | dziś cienkie deski z kodu |
| Lampiony | od nowa | patyk z kulką; gruby wygięty słupek z dużym lampionem |
| Ognisko | od nowa | biały pierścień się przepala, płomień składa się z kwadratów |
| Dymki z emocjami | zostaje | czytelne, to interfejs |

Ciepłe światło zostaje jedynym takim miejscem w lesie. Gracz ma widzieć z daleka, że tu jest bezpiecznie.

### Słoneczna Polana

| Rzecz | Ocena | Dlaczego |
|---|---|---|
| Słup słońca | zostaje, mocniejszy | jedyne złote światło w lesie, bardzo filmowe |
| Trawa (7000 źdźbeł) | od nowa | cienka, ziemska zieleń; szerokie kępy w starym złocie z różem, mniej sztuk |
| Kwiaty | od nowa | drobne białe gwiazdki; kilkanaście dużych kosmicznych kwiatów Glade Bloom |
| Motyle | od nowa | na zrzutach to białe prostokąty; małe latające płatki |
| Zgnilizna na brzegu | przemalować | ma się wyraźnie cofać po walce |

### Stwory i bossowie

**Wstrzymane (2026-12-27).** Wrogów ma być mało, za to silni i wielcy; dziś jest ich za dużo ([Wrogowie_zasady.md](Wrogowie_zasady.md), punkt 2). Liczb jeszcze nie ma, więc niczego nie usuwamy ani nie stroimy.

| Stwór | Ocena | Dlaczego |
|---|---|---|
| Sporebat (usunięty z lasu 2026-12-30) | przemalować, pogrubić skrzydła | dobra sylwetka; ma się różnić od fioletowego tła, więc większe turkusowe blaszki od spodu |
| Rotling | od nowa: nowy Muncher z łąki + grubsze narośla | na razie zostaje przy `muncher.glb`; nowy Muncher („Śpioch”, [Postacie_plan.md](Postacie_plan.md)) będzie w osobnym pliku; dziś 10 cienkich grzybków na patykach |
| Rot Thornback | **wstrzymany, czeka na decyzję autora** | autor pomija Thornbacka z łąki i prawdopodobnie usunie go z gry; do decyzji w grze zostaje bez zmian |
| Spore Tick | przemalować, pogrubić | cienkie nogi znikają w mroku i wygląda jak ziemski pająk; sześć grubych, krótkich odnóży i wielki świecący worek |
| Hammer Cap | przemalować, pogrubić trzon | projekt zaakceptowany; ciemna czerwień ginie, spód ma mocno świecić bursztynem przed uderzeniem |
| Kokon | przemalować | mniej nitek, grubsze |
| Rot Shepherd | przemalować, uprościć płaszcz | dobra sylwetka; płaszcz z cienkich nitek zamienić w kilka szerokich pasm |
| The Puffking | przemalować, wygładzić | groźna twarz zostaje, tak chciał autor; bryła jest kanciasta, a szary brąz ginie w tle |
| Pufflingi | przemalować, wygładzić | to samo, ma być widać, że to jego kawałki |
| Lantern Moth | od nowa: nowy Lumimoth z łąki | towarzysz chodzi na każdą wyprawę |
| Fantomy i fałszywe znajdźki | zostaje | sprawdzić, czy fiolet fantomów odróżnia się od nowego tła |

- **Kolor zagrożenia:** zgnilizna ma dziś żółtą zieleń. Zostaje **tylko na wrogach i ich chmurach**. Po usunięciu zielonych wachlarzy będzie wreszcie coś znaczyć.
- **Czuły punkt:** dziś w tabeli mają go tylko Rotling i Sporebat [K]. Nowe modele Ticka, Pasterza, Puffkinga i Pufflingów dostaną wyraźne miejsce na taki punkt. Samą zasadę dopina sesja „Walka”. Po zmianie Rotlinga i Sporebata trzeba sprawdzić położenie ich punktów.

### Rzeczy lasu poza lasem

| Rzecz | Gdzie | Ocena |
|---|---|---|
| Spore Pod | Łąka II | przemalować; ma nadal wyglądać obco |
| Mushroom Log | farma | farma chce go zrobić w swoim kroku 9, czyli przed lasem. Podam jej kolory z tego planu |
| Cluster Shroom, Glade Bloom | farma | kształty robi farma; tu tylko nasiona i kwiaty na Polanie |
| Mycelium Fiber, Spore Mask, Fungicide, Mushroom | plecak, ikony | przemalować na końcu, nowe ikony |
| Lądowisko ewakuacji | las | przejąć nowy model z bagna, z małym dodatkiem lasu przy brzegu |

## 5. Nowe kształty i skąd się biorą

Każdy ma być rozpoznawalny jako czarna plama. Szkic pokazuje też samą sylwetkę.

| Kształt | Opis | Robi go |
|---|---|---|
| Towercap | trzon o ok. 1/3 grubszy, stopa jak rozlany wosk, kołnierz, lekki łuk, 3–4 odmiany kapelusza | `forest_mushrooms.gd` |
| Bellcap | gruby wygięty trzon, wysoki dzwon | `forest_mushrooms.gd` |
| Glowcap | nóżka i pękaty kapelusz, kępa 3–7 jako jedna siatka | `forest_mushrooms.gd`, te same w `forest_caves.gd` |
| Średni grzyb, boczniak z nitkami, spirala, liście, krzew, kłoda, złamany trzon | po 3–4 odmiany | `detail_gen.gd`, pod nowymi nazwami |
| Trawa | szerokie kępy | przepis z farmy; rozsiew w `forest_details.gd` |
| Głazy | proste bryły | `RockGen` z farmy |
| Shelfcap | grubszy, obły brzeg | `detail_gen.gd` |
| Serce grzybni | niski guz z korzeniami | `detail_gen.gd`, miejsca z `ForestTerrain.hearts` |
| Jaskinie | komory, korytarze, nacieki, wnęki z pleśnią (punkt 9, krok 5) | `scripts/fx/forest_cave_gen.gd` |
| Oprawa wejścia do jaskini | gruby wałek | `forest_caves.gd` |
| Chatki, lampion, ognisko | pękate, krzywe | nowy skrypt Blendera, wzór: `stage1_sketch.py` |
| Stwory | grubsze części, mniej drobiazgów | `forest_creatures.py` i źródła z `stage1_sketch.py` |

**Zasada wspólna z bagnem:** `DetailGen` obsługuje las i bagno, a Szczyty z niego dziedziczą [K]. Nowe kształty dostają osobne nazwy, starych nie ruszam.

**Olbrzymy a kolizja:** dziś kolizja trzonu ma 1,1–1,5 m promienia [K]. Grubszy trzon zwęzi przejścia o ok. 0,4–0,5 m z każdej strony [P]. Środki olbrzymów zostają. Test sprawdzi, że lądowisko, wejścia do jaskiń i kanionu są wolne.

## 6. Kolory: punkt wyjścia do szkicu

Wartości z kadru `FO_M` [K]. Dostroimy je w świetle gry.

| Rola | Kolor |
|---|---|
| Fiolet: mgła, jasna plama, ziemia | `#4c3486`, `#9a7ae8`, `#4a3a7a` |
| Trzony i wierzchy kapeluszy | `#8a78b8`, `#7a4ab0` |
| **Turkus:** blaszki, grzybnia, Glowcapy | `#2cc4cc`, `#8af0ea`, `#9affd0` |
| **Bursztyn:** półki i boczniaki | `#c8742e`, `#ffb84a` |
| Morski mech | `#2f6a70` |
| Róż pod Bellcapami | `#ff6ac8` |
| Zgnilizna, tylko wrogowie | żółta zieleń, jedna dla wszystkich |

Róż Bellcapów jest w kadrze, ale nie na liście akcentów. Zostaje jako mały dodatek: mniej Bellcapów przy drodze i słabsze świecenie.

## 7. Noc: propozycja do szkicu

**Obowiązuje wspólna zasada nocy** z [Styl_graficzny.md](Styl_graficzny.md), sekcja „Noc” (decyzja autora z 2026-12-22): ciemna noc z bioluminescencją, a świat rozświetla się tam, gdzie idzie farmer. Falę od kroków robi agent wspólnego wyglądu. Las podaje tylko jej kolor i to, co ma świecić. Pierwsza wersja tego punktu nie znała tej zasady: świeciło w niej wszystko naraz, bez związku z farmerem.

- Ciemny fiolet. Sylwetki i drogę widać bez latarki.
- **Od kroków zapala się grzybnia**, turkusowo, nitka po nitce, i powoli gaśnie. Świecące ślady w grzybni już są w grze, więc fala je rozwija.
- Bez farmera las świeci słabo: brzegi blaszek olbrzymów, półki i kępy Glowcapów. Reszta gaśnie. Gdy fala dojdzie do Glowcapów, rozbłyskują.
- **Fala rozchodzi się równo w każdą stronę i nie wskazuje bossa.** Grubsza grzybnia przy arenie zostaje, bo to kształt lasu, ale nocą nie świeci mocniej ani nie pulsuje w stronę areny. Własne fale z serc są nocą słabsze niż fala od kroków.
- Wrogowie, znajdźki i schody z półek są czytelniejsze niż grzybnia.
- Jaskinie: ten sam efekt od kroków, bo tam jest ciemno także w dzień. Do potwierdzenia przy uwagach autora do jaskiń.
- Na Polanie zamiast słońca blady snop księżyca, dużo słabszy.
- Czas klatki mierzymy też nocą, bo fala dochodzi do ziemi, która już jest droga.

## 8. Ruch

| Rzecz | Ruch |
|---|---|
| Kapelusze olbrzymów | brzeg powoli faluje jak dziś |
| Blaszki | oddychają światłem, każdy grzyb w swoim rytmie |
| Boczniaki | zwisające nitki lekko się bujają |
| Spirala | powoli się zwija i rozwija o kilka stopni |
| Trawa, liście, krzew | wspólny wiatr |
| Glowcapy | migoczą, kępa razem |
| Grzybnia | fale światła z serc, nocą głównie od kroków farmera (punkt 7) |
| Wioska | lampiony się bujają, z chatek idzie dym |

Ruch liczy shader. Odginanie roślin od gracza autor wcześniej odłożył, więc go tu nie dodaję.

## 9. Kroki

Każdy krok: **szkic → akceptacja → w grze → zrzut przed i po z tego samego miejsca obok `FO_M.jpg` + wersja szara + czas klatki → akceptacja.**

| # | Krok | Szkic | Co autor ocenia |
|---|---|---|---|
| 0 | **Stan obecny.** Stałe kadry: jak `FO_M`, kanion, jaskinia, Grota, wioska, Polana, arena, noc, grupa stworów. Pomiar | — | czy kadry są dobrze wybrane |
| 1 | **Światło, mgła i jasna plama** od „Wspólnego wyglądu”, na starych modelach | jego | nastrój, trzy plany |
| 2 | **Olbrzymy**: Towercap, potem Bellcap | sylwetki i widok z gry | grubość, blaszki |
| 3 | **Ziemia, skała i grzybnia** | widok z gry i z góry | jasność ziemi, grubość nitek, droga do bossa |
| 4 | **Detale**, dwie partie: 4a ściany i półki, 4b ziemia | arkusz sylwetek, potem widok z gry | kształty, potem gęstość |
| 5 | **Jaskinie i Grota Zarodników**, najpierw uwagi autora | 2 wnętrza i wejście | czy widać wejście, czy Grota jest inna |
| 6 | **Na razie tylko szkic.** **Wioska**: najpierw 3 propozycje Sporekina, potem chatki, lampiony, ognisko, Sporekini | arkusz i widok placu | domy, światło |
| 7 | **Polana** z Rot Shepherdem | widok z gry, przed walką i po niej | kolor trawy, pasterz |
| 8 | **WSTRZYMANY.** **Małe stwory**: Sporebat, Spore Tick, Rotling, Rot Thornback (wstrzymany), Hammer Cap, kokon | arkusz w kolorze i jako czarne plamy | każdy oddzielnie, potem ruch |
| 9 | **WSTRZYMANY.** **The Puffking i Pufflingi** | arkusz i widok areny | groźny wygląd, czytelne ataki |
| 10 | **Noc i burza** | arkusz pór doby | widoczność bez latarki |
| 11 | **Rzeczy do plecaka i ikony**, Lantern Moth, lądowisko | arkusz | ikony |
| 12 | **Pomiar, testy, sprzątanie** | — | film z chodzenia, lista usuniętych rzeczy, końcowa akceptacja |

- Kroki 5, 6 i 7 nie zależą od siebie.
- Krok 8: Rot Thornback czeka na decyzję autora. Muncher ma już nowy wygląd, ale w osobnym pliku, więc Rotling na razie zostaje przy `muncher.glb`. Na nowy model Lumimotha z łąki krok nadal czeka; jeśli go nie będzie, zostaje stare ciało z nowymi kolorami.
- Po krokach 2–4 las jest już wyraźnie nowy. To dobry moment, żeby autor w niego zagrał.

### Za płytki kanion: naprawiony

Stan na 2026-12-27, na polecenie autora (przekazał „Zarządca Poziomami”).

- **Przyczyna:** `_layout_canyon()` liczyło dno ze średniej wysokości wzdłuż osi i nie patrzyło na boki. Na zboczu niższa ściana wychodziła za niska.
- **Naprawa:** `_deepen_canyon()` w `forest_terrain.gd` sprawdza obie krawędzie co ok. 1 m i tam, gdzie trzeba, łagodnie obniża dno (`canyon_min_depth` = 7,4 m).
- **Test:** `test_forest.gd` mierzy dno i krawędź w tym samym przekroju i sprawdza też 5 znanych złych map. Próg 7 m bez zmian.

| Próbka 400 map, w tym 19 znanych złych | Przed | Po |
|---|---|---|
| za płytko w środku | 13 | 0 |
| za płytko gdziekolwiek między 20% a 80% długości (25 przekrojów) | 77 | 0 |
| najmniejsza głębokość | 5,0 m | 7,3 m |

- Dno zmieniło się na 158 z 400 map, na 95 o ponad 0,5 m, najwięcej o 2,7 m. To więcej niż wcześniejszy szacunek „ok. 7% map”: tamten pomiar miał tylko 13 przekrojów na mapę.
- Jaskinie, wioska, Polana, arena, doły, serca grzybni i przebieg kanionu są identyczne na wszystkich 400 mapach. Ziemia poza kanionem też (200 punktów na każdej zmienionej mapie). Zejścia nie są bardziej strome.
- Na 10 z 400 map zejście ma odcinek stromszy niż 42 stopnie, tak samo przed zmianą i po niej. Nie ruszałem tego.
- **Pełna próba, 3000 map (2026-12-27):** za płytko w środku było na 31 mapach, jest na 0; gdziekolwiek w głównej części było na 394, jest na 1 (6,8 m). Dno zmieniło się na 1028 mapach, na 589 o ponad 0,5 m, najwięcej o 3,7 m. Reszta układu jest identyczna.
- **Czeka:** obejrzenie półek i Hammer Capów w pogłębionym kanionie. Dziesięciu przebiegów `test_forest` z rzędu nie zrobiono; próba 3000 map sprawdza to samo dokładniej.

### Przygotowane bez karty graficznej (2026-12-27)

**Tańsza grzybnia, w grze** (decyzja autora z 2026-12-27). `mycelium_baked.gdshaderinc` czyta wzór z tekstury 16-bitowej (`mycelium_threads.res`, 5 MB): jeden odczyt na warstwę zamiast trzech szumów, a poza grzybnią nic. Dawną pokazuje do porównania `-- mycelium=exact`. Nitki leżą w innych miejscach niż dziś i wzór powtarza się co ok. 31 m.

Pomiar z 2026-12-27, GTX 1050, 1920 × 1080, dwa przebiegi, czas karty:

| Miejsce | Dziś | Tańsza grzybnia |
|---|---|---|
| kanion | 18,2 / 18,6 ms | 14,2 / 14,5 ms |
| jaskinia w środku | 21,1 / 21,0 ms | 13,6 / 13,6 ms |
| Grota | 20,3 / 20,3 ms | 13,3 / 13,4 ms |

Wszystkie trzy miejsca schodzą poniżej 15 ms. Wygląd jest prawie taki sam: `art/source/sketches/forest_look_2_mycelium.jpg`.

Nowy rysunek nitek wychodzących z serc to nadal krok 3.

**Krok 2, olbrzymy: przyjęte 2026-12-27** (`art/source/sketches/forest_look_1b_giants.jpg`) i wstawione pod `look=new`; dzisiejszy las bez zmian. Kształty robi `scripts/fx/forest_giants.gd`, wstawia je `forest_mushrooms.gd`.

- Miejsca i wysokości są te same, trzony o 1/3 grubsze także w kolizji. Boczniaki siedzą na skórze wygiętego trzonu.
- Kapelusze się rozmijają: na 12 sprawdzonych mapach zostaje 0–4 przebijających się par (dawniej ok. 60). Gdy obrót i odmiana nie wystarczą, kapelusz się zwęża, najwyżej o 1/3; dotyczy to 6–24 ze 110 olbrzymów.
- Dobieranie dokłada ok. 0,5–1 s do wczytywania lasu.
- Światło lasu jest w `land_look.gd` („Wspólny wygląd”, tylko `look=new`). Nocą blaszki świecą słabo, samym brzegiem.

**Czas karty pod `look=new`** (2026-12-27, jeden przebieg, ziemia, rośliny i jaskinie jeszcze stare, stwory stoją): jak `FO_M` 11,5 dzień / 11,8 noc, lądowisko 16,1 / 16,2, kanion 15,1, jaskinia 14,1–14,2, Grota 14,0, wioska 13,4 / 13,5, Polana 16,8 / 16,1, arena 12,7 / 12,9, grupa stworów 16,7 / 16,6 ms. Ponad 15 ms są jeszcze: lądowisko, Polana, grupa stworów i minimalnie kanion.

- Podział na kawałki 100 m daje ok. 180 grup. Jeśli pomiar pokaże, że to za dużo, zwiększ `CHUNK`.

### W grze pod `look=new` (2026-12-27)

Autor przyjął ziemię (5c) i jaskinie (3d), każde z jedną poprawką. Jest w grze razem z poprawkami; **dzisiejszy las i jego mapa bez zmian**. Zrzuty: `art/source/sketches/forest_look_6_ingame.jpg`.

- **Ziemia, skała, grzybnia i serca:** `forest_ground.gdshader`, `forest_hearts.gd`, wstawia je `ForestTerrain`. W połowie drogi do bossa (ok. 40 m) jest więcej nitek.
- **Jaskinie:** miejsca losuje `ForestTerrain` z osobnego ziarna, kształt robi `forest_cave_gen.gd`, a `forest_cave_system.gd` buduje je w tle (jeden krok w klatce na wszystkie jaskinie razem, najdłuższy ok. 4 ms), prowadzi światła pleśni i chowa to, czego nie widać. Pleśń jest przygaszona i gruba, jak miękki nalot.
- **Stwory:** Rotling i Spore Tick idą po mapie przejść. Sporebat w jaskini lata nisko po tej samej drodze i nurkuje tylko w wolnej linii, więc nie przenika skały. Rot Thornback na razie idzie prosto (czeka na decyzję autora). Reżyser nie stawia stworów w skale.
- **Halucynacje** działają we wszystkich komorach i korytarzach Groty; przedsionek jest wolny. Fałszywe znajdźki i fantomy pojawiają się na wolnej podłodze.
- **Znajdźki** leżą głównie w najdalszych komorach. Gdy jaskinia się zbuduje, te, które wypadły w skale, trafiają na najbliższą podłogę, do której da się dojść.
- **Nacieki:** na niektórych mapach zwisały do 1,2–1,7 m nad podłogą i zatrzymywały gracza i stwory. Teraz czubek jest co najmniej 2,4 m nad podłogą, a mapa przejść sprawdza całą wysokość ciała. Próba na wielu mapach: `tests/_forest_cave_walk.tscn` (27 map bez utknięcia).
- **Test:** `test_forest` z `look=new` przeprowadza ciało gracza i stwora do każdej komory każdej jaskini, a Rotlinga i Sporebata do gracza w najdalszej komorze Groty.

Czas karty pod `look=new`, jeszcze ze starymi detalami: lądowisko 14,1 ms, Polana 13,4, kanion 12,2, wnętrza jaskiń 9,8, 8 stworów w jaskini 10,1, 10 stworów w Grocie 10,3, **noc z 12 stworami w walce 15,3, burza nocą z 12 stworami 15,3**. Cała klatka w walce trwa ok. 16,0 ms (95% klatek do 17,4).

### Sporekin: trzy propozycje, szkic (2026-12-27)

**Decyzja autora (2026-12-28): Peek**, z jednym krzywym czubem zamiast rogów i płaszczem jak skóra grzyba. „Dodałbym im więcej szczegółów i żeby byli bardziej zieloni, leśni, dodać im jakieś szczegóły krzakowe, liściaste. Dodać jakiegoś dziadka krzaka”. **Przyjęte przez autora 2026-12-30 (`forest_look_11_sporekin.jpg`) i w grze pod `look=new`.**

**W grze (2026-12-30):** kadry `forest_look_14_sporekin_ingame.jpg`. Kształty: `scripts/fx/forest_folk.gd`, zachowanie: `scripts/expedition/sporekin.gd` (liczby w `TUNE`).

- Cztery odmiany chodzą po placu, śpiewają przy dymku z nutą i mrugają. Boją się strzału do 16 m, gracza biegnącego prosto na nich i stwora w pobliżu: wtedy zamykają płaszcz i na 3–5 s udają krzaczek.
- Dziadek krzak jest handlarzem: stoi przy ognisku w miejscu starego handlarza i nie odchodzi. Boi się tylko strzałów.
- Handel, dymki, wpis w dzienniku i bezpieczna strefa działają jak dotąd. Chatki, lampiony i ognisko bez zmian.
- Siatki: 5–8 tys. trójkątów, dziadek 14 tys. (szkic miał 8–40 tys.). Wioska nocą: ok. 14 ms czasu karty, sami Sporekini do 0,4 ms.
- Test `test_sporekins`, podgląd `./tests/_forest_look_run.ps1 village -Options look=new,shots`.

- **Cztery Sporekiny:** mszysty (ciemny, morski), gałązkowy (kora i gałązki), liściasty (szmaragdowy) i dziecko z kiełkiem (jako jedyne jasne, żółtawe). Czub wyrasta z płaszcza, od środka są blaszki, spody liści są fioletowe.
- **Dziadek krzak:** zamiast czapki korona krzaka z gałęziami, mech zwisający po bokach kaptura, zmęczone powieki, laska z żywego, zwiniętego pędu.
- **Strach:** zamykają płaszcz i udają krzaczki, zdradzają ich tylko świecące oczy.

Poniżej zapis pierwszego szkicu.

Arkusz `forest_look_9_sporekin.jpg` jest po uwagach krytyka i **czeka na autora**. Krytyk poleca Huma. W grze nic się nie zmieniło. Narzędzie: `tools/forest_models/sporekins.gd`, zrzuty: `./tests/_forest_look_run.ps1 kin -Options look=new`, farma: `tests/_forest_look_kin_farm.tscn`. Nazwy są robocze.

- **A. Hum:** bez twarzy, ciało jak miech, zamiast głowy trąba. Po uwagach krytyka jasny, kremowoliliowy, z krzywą trąbą, która w spokoju jest mała i zwieszona. Śpiewa z trąbą w górze; ze strachu składa się i chowa trąbę w objęciach.
- **B. Peek:** płaszcz z kapturem, z cienia patrzą wielkie oczy. Śpiewa z rozchylonym płaszczem; ze strachu kurczy się i zerka przez szparę.
- **C. Pipes:** beczułka na trzech nogach, jedno oko, piszczałki na plecach. Śpiewa piszczałkami; ze strachu przypada do ziemi i je kładzie.

Wszyscy mają ok. 1,3 m w spokojnej pozie i ciepłe kolory, bo wrogowie są fioletowi, a świecące rośliny turkusowe.

### Trzecia jaskinia na ciasnych mapach (2026-12-27)

W dzisiejszym lesie 12 z 1500 map miało za mało jaskiń, bo losowanie nie znajdowało miejsca. `ForestTerrain` próbuje teraz drugi raz z mniejszymi odstępami i osobnym losowaniem. Wszystkie 1500 map ma trzy jaskinie, a pozostałe 1488 się nie zmieniło.

### Krok 4: detale, przyjęte przez autora (2026-12-27)

Arkusze `forest_look_7a_walls.jpg` (ściany i półki) i `forest_look_7b_ground.jpg` (ziemia) **przyjął autor**. Wstawione pod `look=new`: kształty i miejsca robi `scripts/fx/forest_flora.gd`, stawia je `ForestDetails`; dzisiejszy las bez zmian. Kadry z gry: `forest_look_7c_ingame.jpg`. Zrzuty: `./tests/_forest_look_run.ps1 flora -Options look=new,measure`.

Czas karty w grze: lądowisko 12,8 ms, Polana 13,1, kanion 11,4, kadr jak `FO_M` 9,8, grupa stworów 13,0, nocą 14,3 (stwory stoją).

- Znikają zielone wachlarze, rozety, czernidłaki, koralowce, paprocie i czarne głazy. Zostaje jedenaście: boczniak z nitkami, półka schodów, złamany trzon, średni grzyb, spirala, liście, krzew z bulwami, głaz, kłoda, trawa i Glowcapy z nóżkami.
- Na ziemi stoi ok. 135 większych skupisk po kilka rodzajów razem, a między nimi jest wolne miejsce. Większych sztuk jest ok. 1800, trawy ok. 3400 kęp.
- **Schody a boczniaki:** stopień jest gruby, z bursztynowym bokiem i bez nitek; boczniak ma ciemny wierzch i zawsze nitki. W promieniu 9 m od schodów nie ma boczniaków. Rozstaw, blat i kolizja stopni bez zmian.
- Po uwagach krytyka: złamany trzon ma jedno skośne złamanie, kłoda bruzdy i resztkę kapelusza, krzew jest wtopiony w ziemię, głaz ma ścięte boki i łatę mchu. Kopce jaskiń z zewnątrz też dostały mech zamiast smug (to już jest pod `look=new`).
- Kolory wierzchołków w `forest_giant.gdshader` są liniowe: liczby z sRGB wychodzą wyblakłe.
- Koszt względem dzisiejszych detali: lądowisko −1,2 ms, kanion −1,7, grupa stworów −1,0, kadr jak `FO_M` −0,3, Polana −0,2.
- Kolizję mają kłody, złamane trzony, głazy (z kształtu siatki) i trzony większych średnich grzybów. Schody mają tę samą kolizję co wcześniej.
- Do sprawdzenia w grze: noc Glowcapów z falą od kroków i chodzenie między roślinami.

### Krzywe olbrzymy: w grze pod `look=new` (2026-12-28)

Autor przyjął pięć krzywych sylwetek, Tiercapa i rzadkiego Stiltcapa; Trumpetcap odpadł. Kadry z gry: `forest_look_8c_ingame.jpg`, szkice: `forest_look_8a_towercaps.jpg` i `forest_look_8b_species.jpg`. Dzisiejszy las bez zmian.

- **Kształty:** `scripts/fx/forest_giant_shapes.gd`. Prosty Towercap, łuk z owiniętą wicią, litera S z falbaną, pochylony, dwa splecione trzony i rozwidlony, każdy po ok. 15 na mapę, sąsiedzi się różnią. Tiercap to co szósty olbrzym, Stiltcap 1–2 na mapę, tylko na płaskim.
- **Miejsca i wysokości** bez zmian. Olbrzymy obracają się, aż kapelusze się rozminą, a gdy to nie wystarczy, kapelusze się zwężają.
- **Kolizja:** 6 albo 8 walców wzdłuż każdego trzonu, gęściej tam, gdzie mocno skręca. Zwisy i kapelusze jej nie mają. Z tej samej osi korzystają boczniaki, a zarodniki lecą spod prawdziwego kapelusza.
- **Czas karty:** lądowisko 13,1 ms, Polana 13,0, kanion 11,6, jaskinia z 8 stworami 10,1, Grota z 10 stworami 10,9, **noc z 12 stworami w walce 14,2** (cała klatka 14,9, 95% klatek do 16,1).
- **Mapa z góry:** `forest_map.jpg` (`./tests/_forest_look_run.ps1 giants2 -Options look=new,only=map`). Robić po większej zmianie układu.

### Strome zejście do kanionu: naprawione (2026-12-28)

Na ok. 1% map na każdym z końców kanionu do spadku rampy dokładał się uskok terenu i zejście miało 42–49 stopni. `ForestTerrain._ease_ramps()` rozkłada teraz taki uskok na dłuższy odcinek, dno schodzi najwyżej o 1,7 m niżej. Na 4895 mapach było 109 za stromych końców, teraz nie ma żadnego. Poprawka rusza 7% map (także te tuż pod granicą) i tylko dno rampy; poza kanionem nic się nie zmienia. Działa też w dzisiejszym lesie.

### Krok 3: ziemia, skała i grzybnia, szkic

Stan na 2026-12-27: arkusz `art/source/sketches/forest_look_5c_ground.jpg` przyjęty przez autora i wstawiony pod `look=new`.

- **Ziemia:** fiolet z dużymi łatami morskiego mchu o malowanym brzegu. W cieniu ma własne światło odbite (`shade_fill`), więc nie jest czarna; reszta lasu się przez to nie rozjaśnia. **Skała:** szerokie pasy warstw. Shader: `forest_ground.gdshader`.
- **Grzybnia:** nitki wychodzą promieniście z serc i łagodnie się rozwidlają, grubsze przy sercu, włosowate na końcach. Nocą zapala je fala od kroków, a jej plamy na ziemi są o połowę słabsze niż w innych krainach. Rysunek jest zapisany w teksturze (`tools/forest_models/bake_heart.gd`): jeden odczyt na piksel, na arenie cztery.
- **Serce:** niski ciemny guz z korzeniami (`scripts/fx/forest_hearts.gd`) w miejscach `ForestTerrain.hearts`, poza areną i Grotą.
- **Droga do bossa zostaje** (decyzja autora z 2026-11-29, punkt 2): nitki areny grubieją od 70 m, a przy samej arenie są grubymi sznurami, według tej samej krzywej co w dzisiejszej ziemi. Kształt jest nowy: miękkie, kręte esy zamiast sieci. Nocna fala od kroków nie wskazuje bossa.
- **Blaszki nocą** świecą słabo, głównie brzegiem (już pod `look=new`).

Czas karty z `look=new`, stara i nowa ziemia mierzone na przemian:

| Miejsce | Stara ziemia | Nowa |
|---|---|---|
| lądowisko | 16,0 ms | 14,3 ms |
| Polana | 16,4 ms | 13,2 ms |
| grupa stworów | 15,9 ms | 14,3 ms |
| kanion | 15,2 ms | 12,9 ms |
| arena | 12,8 ms | 10,9 ms |
| jak `FO_M`, noc | 11,8 ms | 11,2 ms |

Wszystkie drogie miejsca mieszczą się w 15 ms, stwory stoją. Zrzuty i pomiar: `./tests/_forest_look_run.ps1 ground -Options look=new,measure`.

### Krok 5: nowe jaskinie, propozycja do szkicu

Stan na 2026-12-27. Uwagi autora są w punkcie 4. Narzędzie szkicu jest gotowe, w grze nic się nie zmieniło. Oznaczenia [Z], [K], [P] jak na początku.

**Układ.** Zamiast jednej okrągłej kopuły kilka krzywych komór połączonych zakręcającymi korytarzami. Brzeg jest nierówny, z wypukłościami, głazami i wnękami.

| | Zwykła dziś [K] | Zwykła nowa [Z] | Grota dziś [K] | Grota nowa [Z] |
|---|---|---|---|---|
| komory | 1 okrągła | 3 | 1 okrągła | 4: przednia, wielka sala i dwie odnogi |
| wielkość komór | średnica 17–21 m | ok. 17 × 12, 22 × 17, 12 × 9 m | średnica 27 m | ok. 16 × 12, 28 × 21, 16 × 13, 13 × 10 m |
| podłoga | 220–340 m² | ok. 590 m² | ok. 560 m² | ok. 930 m² |
| wysokość w środku | 5–6 m | 6–8 m | ok. 7,5 m | 6–10,5 m |
| korytarze | brak | 2 i przedsionek, ok. 5 m szerokości, w prześwicie co najmniej 4 m | brak | 3 i przedsionek, tak samo |
| wejście | 8–12 m szerokości, 4,4 m wysokości | ok. 6 × 5 m | jak zwykła | jak zwykła |

**Skały i nacieki.** Ściany łamią się w bryły, a w korytarzach po obu stronach są duże półki i występy. Wierzchy skał są jasne, spody i szczeliny ciemne. Nacieki rosną w kępach po kilka, różnej wysokości i grubości: ok. 80 w zwykłej jaskini, 130–140 w Grocie. Kolumny stoją głównie w największych komorach.

**Pleśń.** Turkusowe języki spływające po skale, z ciemniejszym brzegiem, malowane wprost na niej, tylko we wnękach (12 w zwykłej jaskini, 15 w Grocie, w tym po jednej w każdym korytarzu) i przy wejściu. Grota różni się jaśniejszym, fioletowym powietrzem i wielką salą.

**Rozgrywka**

- **Kamera:** na osi korytarzy i komór ma 4,1–4,5 m z pełnych 4,5 [Z]. Przy ścianie i w ciasnym zakręcie przybliży się jak dziś.
- **Stwory:** `Paths` w `caves.gd` to mapa przejść, a `ForestCreature.way` prowadzi po niej stwora. W próbie idący prosto dochodził do 1 z 4 komór Groty, po mapie do wszystkich 4, najdłużej w 17 s. Korzystają z tego Rotling i Spore Tick; w dzisiejszym lesie nic się nie zmienia. Sporebat lata w jaskini po tej samej mapie.
- **Orientacja:** zwykła jaskinia to jedna droga bez rozwidleń. W Grocie jest jedno rozwidlenie, zawsze w wielkiej sali, a obie odnogi to ślepe komory. Najlepsze znajdźki leżą na końcach.
- **Wejście z zewnątrz:** skalny kopiec wysoki na kilkanaście metrów, zwrócony mniej więcej w stronę lądowiska, z wolnym placem 9 m przed wejściem. Otwór otacza gruby wałek grzyba z pleśnią po bokach.
- **Miejsce na mapie:** na 400 z 400 map mieszczą się Grota i dwie zwykłe [Z]. Nie zachodzą na kanion, doły, wioskę, Polanę, arenę, lądowisko ani na siebie. Teren pod nimi się wyrównuje, a skała stoi na powierzchni, więc nic pod nimi ani nad nimi nie koliduje.
- **Halucynacje:** strefa Groty musi objąć wszystkie cztery komory, a dziś jest jedną kulą. Autor chciał, żeby bez maski było ciężko, ale do przejścia, a droga będzie dłuższa. Licznik trzeba dostroić po próbie w grze.

**Koszt**

- Każda komora to osobny kawałek i można ją schować, gdy jej nie widać. W głębi chowamy też las na zewnątrz. Dziś w Grocie kosztuje on ok. 2,5 ms.
- Najwyżej 4 światła pleśni naraz, wszystkie bez cieni.
- **Czas karty wnętrz: 7,9–8,4 ms** (GTX 1050, 1920 × 1080), sama jaskinia bez lasu na zewnątrz, stworów i interfejsu.
- **Wczytywanie:** `Job` w `caves.gd` liczy jaskinię w tle (Grota ok. 6 s) i dokłada ją po kawałku; najdłuższy krok w głównym wątku trwa 2,8 ms. Gracz nie może dojść do wejścia wcześniej: do sprawdzenia przy wstawianiu do gry.

**Co się przesunie na mapie:** jaskinie staną w nowych miejscach, a razem z nimi znajdźki, które w nich leżą. Olbrzymy i rośliny, które omijają jaskinie, też mogą zmienić miejsca. Kanion, doły, arena, wioska i Polana zostają.

**Układ i wielkość przyjęte przez autora (2026-12-27).** Szkic ze szczegółami: `art/source/sketches/forest_look_3d_caves.jpg`, przyjęty i wstawiony pod `look=new`. `./tests/_forest_look_run.ps1 caves` robi rzut z góry obu jaskiń, wejście, komorę i korytarz zwykłej jaskini oraz komorę i korytarz Groty. Kamera we wnętrzach to prawdziwa kamera gracza. Kształt robi `scripts/fx/forest_cave_gen.gd`; inny układ daje `-Options seed=11`.

## 9a. Pajęczy obszar i Królowa Pająków: plan

**Stan: autor przyjął obszar i Królową (2026-12-30, `forest_look_10b_queen.jpg`). Obszar, trzy Spindlery, Królowa i zadanie są w grze pod `look=new`.** Opis niżej. Trudności względem Puffkinga nie ustalamy. Szkice: `tools/forest_models/spiders.gd`.

Szkic: pająki to żywe wrzeciona z nawiniętego jedwabiu, bez głowy i oczu. Czułym punktem jest jeden świecący, czerwony worek.

- **Wielki pająk:** ok. 4,7 m, pionowe wrzeciono wysoko nad ziemią, na pięciu nierównych, prostych szczudłach.
- **Królowa A, Spindle:** ok. 8,5 m, wielkie wrzeciono z dwoma ramionami tkającymi nad głową. Z daleka przypomina ziemskiego pająka.
- **Królowa B, Veil (poleca krytyk):** ok. 13 m. W spokoju udaje kokon i zdradza ją tylko czerwony żar przy ziemi. Do ataku rozchyla fałdy: w środku ciemność, długie szczudła i rdzeń.
- **Obszar:** grube, obwisłe pasma i do trzech nieprzezroczystych zasłon zamiast pajęczyn w kształcie koła, owinięte trzony, kokony.
- **Koszt** z Królową B i trzema pająkami: +0,5 ms (10,0 ms w dzień, 10,4 w nocy), stwory stoją. Na mapie ze szkicu nie ma w obszarze stromych miejsc.

Autor: część lasu opanowały pająki, grzyby są tam w pajęczynach i pojawiają się wielkie pająki. W wiosce jest zadanie „Kill the Spider Queen”. Decyzje z [Pomysly_notatnik.md](Pomysly_notatnik.md): wioska jest pełna od pierwszej wizyty, a zabicie Królowej odblokowuje Sporekina jako sojusznika.

### Miejsce na mapie

Proponowany obszar to koło o promieniu **22 m** (arena Puffkinga ma 18 m), a wokół niego do ok. 28 m pojedyncze nici, żeby było go widać z daleka. Sprawdzone na układzie 339 map z nowymi jaskiniami, bez okna gry:

| Promień | Mapy, na których się mieści | Gdyby w środku mógł być dół |
|---|---|---|
| 22 m | **100%** | 100% |
| 25 m | 96% | 100% |
| 28 m | 83% | 99,7% |
| 30 m | 52% | 97% |

Odstępy przyjęte w próbie, liczone od brzegu do brzegu: wioska 20 m, arena Puffkinga 15, Polana 10, jaskinie 5, kanion 4, doły 3. Środek lądowiska jest co najmniej 50 m od brzegu obszaru.

- W najluźniejszym miejscu mapy środek obszaru leży zwykle ok. 170 m od wioski, 130 m od areny i 170 m od lądowiska (mediany).
- Obszar losuje się na końcu, z osobnego ziarna, jak nowe jaskinie, więc reszta mapy się nie przesuwa.
- 2 z 339 map nie miały wioski. **Naprawione 2026-12-30** (`_spare_village`, także w zwykłym lesie): wioska jest na 339 z 339.
- **Niesprawdzone:** nachylenie terenu w obszarze. Próba liczyła sam układ, bez wysokości. Przy wdrażaniu miejsce musi przejść też test nachylenia, a to może trochę zmniejszyć liczbę dobrych miejsc.

### Co zmienia się w obszarze

- **Olbrzymy zostają na swoich miejscach**, ale są owinięte jedwabiem. Według średniej gęstości wypadają tam 2–3 (szacunek), więc obszar budują głównie sieci, kokony i owinięte średnie grzyby.
- Zwykłe skupiska roślin, znajdźki i grupy zwykłych stworów omijają obszar.
- **Koszt:** nocą z grupą stworów las ma 14,3 ms, a z nowymi olbrzymami 15,5, przy celu 15. Sieci muszą być więc grubymi, nieprzezroczystymi nićmi, a nie półprzezroczystymi płachtami, i zastępować rośliny, a nie dochodzić do nich. Dokładny koszt da dopiero szkic.

### W grze pod `look=new`: sam obszar, bez Królowej i pająków (2026-12-30)

Kadry z gry: `forest_look_12_webs_ingame.jpg`.

- **Kod:** `scripts/fx/forest_webs.gd`. Grubość wszystkich nici to jedna stała `THREAD`.
- **Miejsce (nieaktualne, od 2026-12-30 kotlina w kanionie, opis niżej):** `ForestTerrain` podaje do 16 kandydatów z osobnego ziarna, a `settle_webs()` wybiera najbardziej otwarte, gdy wiadomo, gdzie stoją trzony. Znalazło się na 281 z 281 map. Teren bywa pochyły: przed tą zmianą wyboru ok. 1/4 obszaru miała ponad 29 stopni, co ma znaczenie dla ruchu Królowej.
- **Przejścia:** na 28 mapach da się przejść prosto na wylot w 8–18 z 24 kierunków, zwykle w 14. Kokony i owinięte grzyby stoją w trzech kępach przy trzonach.
- **Wiszące nici, zasłony i kokony** nie mają kolizji i są co najmniej 3,2 m nad ziemią. Kolizję mają kolce, kokony na ziemi i nóżki owiniętych grzybów.
- Rośliny, dzikie krzaki, znajdźki i zwykłe stwory omijają obszar.
- **Koszt samych sieci:** +0,1–0,2 ms.
- **Migotanie w ruchu** (`spiders -Options look=new,flicker,only=none`): z 30 m skacze 0,26% pikseli (bez sieci 0,09%), z 75 m 0,28% (0,11%). Dwa razy grubsze minimum prawie nic nie daje, więc nitki zostają cienkie. Jak to wygląda w ruchu, musi ocenić autor.

### W grze pod `look=new`: Królowa, Spindlery i zadanie (2026-12-30)

Kadry: `forest_look_13_queen_ingame.jpg`. Wszystkie liczby są w tabelach `TUNE` w `spider_queen.gd` i `spindler.gd`. **To pierwsza wersja, trudność ustali autor.**

- **Spindler** (nazwa robocza): trzy na wyprawę, nikt ich nie dosyła. Rusza, gdy gracz podejdzie na 9 m albo strzeli. Podnosi szczudło, na ziemi jest czerwony krąg, potem bije i na chwilę grzęźnie. Gdy zaczyna się walka z Królową, Spindlery odchodzą na swoje miejsca.
- **Królowa:** wisi jak kokon nad środkiem korony nici. Budzi ją gracz bliżej niż 12 m albo strzał: spada i rozchyla fałdy.
  - *Szczudło:* trzy ciosy ramieniem w czerwony krąg, potem grzęźnie i opuszcza worek niżej.
  - *Nici:* wachlarz pięciu nici, najpierw czerwony ślad, potem jedwab, który 5 s spowalnia. Da się go przeskoczyć.
  - *Spadek* (od połowy zdrowia): zamyka fałdy, wciąga się w górę i spada na gracza.
- **Czuły punkt:** czerwony worek, ×2 także z pistoletu. U Królowej jest dopiero po rozchyleniu fałd.
- **Danger** zapamiętuje się na początku walki. Gdy gracz odejdzie ponad 24 m od brzegu obszaru na 6 s, Królowa wraca na nici i odzyskuje zdrowie.
- **Nogi** (`spider_rig.gd`): stopy stoją na ziemi i przestępują osobno, u Królowej pracują oba stawy. Na zboczu 30 stopni stopa Królowej mija ziemię najwyżej o 6 cm, Spindlera o 25 cm.
- **Zadanie:** tabliczka „Kill the Spider Queen” na placu wioski. Zwycięstwo zapisuje `sporekin_ally`; sam sojusznik to późniejsza praca. Łup: 5 Mycelium Fiber i 2 Glowmoss.
- **Koszt nocą, walka z Królową i trzema Spindlerami:** karta 11,2 ms, cała klatka 11,8 ms (95% klatek do 12,5 ms, pojedyncze do 27 ms).
- **Testy:** `test_spiders` (walka, nogi, zapis) i `test_forest` z `-- look=new` (miejsca, tabliczka). Podgląd: `./tests/_forest_look_run.ps1 queen -Options look=new,shots`.

### Poprawki po graniu autora (2026-12-30)

Autor grał w nowy las, znalazł pająki i poprosił o poprawki. Dotyczą `look=new`; zmiany stworów także starego lasu, bo stwory są wspólne.

- **Sporebat usunięty z lasu**, razem z wpisem w bazie danych. Nic go nie zastępuje. Został tylko w arenie walki (`combat_lab`). Nie był w najazdach, halucynacjach ani przepisach, a jego łup (Mycelium Fiber) dają pozostałe stwory. Stary zapis wczytuje się bez zmian, a baza danych dochodzi do 100%.
- **Reżyser:** kupował, gdy tylko było go na coś stać, więc prawie zawsze wychodził najtańszy Spore Tick (w symulacji ok. 70 na 10 min). W lesie najpierw losuje grupę, a potem na nią zbiera. Punkty rosną o 40% wolniej, naraz żyje najwyżej 6 stworów (było 12), w tym 2 Spore Ticki. Wychodzi ok. 20–25 stworów na 10 min. Bagno i góry kupują po staremu.
- **Spore Tick:** liczby w `SporeTick.TUNE`. Wielkość ×2,4 (ok. 3 m), 90 zdrowia (było 15), 20 obrażeń (było 6), zawsze jeden w grupie (było 1–3). Przysiada na 0,85 s, na ziemi jest czerwony krąg, potem skacze dokładnie w niego i 1 s odpoczywa. Worek na grzbiecie to czuły punkt (×2). Model bez zmian.
- **Spindler:** liczby w `Spindler.TUNE`, atak ten sam. Obudzony budzi pozostałe, krąg wyprzedza biegnącego po prostej, między ciosami krąży. Naraz zamachują się najwyżej dwa, co najmniej 0,45 s po sobie. Gdy walczy Królowa, nadal odchodzą.

| Spindler | przed | po |
|---|---|---|
| zdrowie | 150 | 240 |
| obrażenia | 16 | 22 |
| zapowiedź | 0,85 s | 0,75 s |
| prędkość | 3,4 m/s | 4,8 m/s |
| grzęźnie | 1,1 s | 0,85 s |
| przerwa | 0,7 s | 0,45 s |
| zauważa gracza | 9 m | 12 m |

- **Teren:** pagórki niższe (7,5 zamiast 9 m), grzbiety 3,2 zamiast 5 m, uskoki tarasów da się przejść. Doły płytsze o co najmniej 1/3, z szerokim wyjściem w najłagodniejszą stronę, na którym nie stoją głazy ani kłody. Schody w kanionie stoją w równych odstępach. Kształt kanionu bez zmian.
- **Test pułapek:** `tests/test_forest_traps`. Sprawdza całą mapę co 1 m razem z głazami, trzonami i jaskiniami, a prawdziwe ciało gracza próbuje wejść i wyjść. Na tych samych 18 mapach przed zmianą było 78 miejsc bez zwykłego wyjścia, w tym 2, z których nie dało się wydostać wcale; prawie wszystkie to doły. Po zmianie: 0 na 18 mapach i 0 na dodatkowych 20
- **Polana:** promień 24 m (było 16). Mieści się na 400 z 400 map; na 9 z nich odstępy od wioski, areny albo kanionu są mniejsze niż zwykle (najmniej 28 m od wioski, 21 m od areny, 10 m od kanionu). Pasterz bez zmian, ale budzi się z ok. 22 m, bo liczy to z promienia Polany.
- **Nie ruszamy:** Królowej, Puffkinga i pasterza. Autor uważa ich za bardzo prostych i wróci do nich, gdy będzie miał pomysły na ataki.

**Do decyzji autora: różne ataki pająków poza Królową** (każdy pająk losuje kilka). Tylko pomysły:

1. **Kołowrotek (polecany):** podwija szczudła i toczy się jak szpula wzdłuż czerwonej smugi; odskocz w bok, a wbije się w trzon i ugrzęźnie.
2. **Nożyce (polecane):** rozkłada dwa szczudła szeroko i zamiata nimi przy ziemi; przeskocz.
3. **Kolce z ziemi (polecane):** wbija przednie szczudła, a w stronę gracza biegnie pękająca linia, z której wyskakują szpice; zejdź z linii.
4. **Harpun:** wystrzeliwuje świecącą nić i przyciąga gracza; schowaj się za trzonem albo przestrzel nić.
5. **Kłębki:** rzuca trzy kłębki, które puchną i pękają po 2 s; odejdź albo rozstrzel je wcześniej.
6. **Żagiel:** rozpina sieć między szczudłami i idzie z nią jak ze ścianą; obiegnij ją z boku.

### Królowa w kanionie: w grze pod `look=new` (2026-12-30)

Autor przyjął mapę `forest_look_15_basin_map.jpg`. Kadry z gry: `forest_look_16_basin_ingame.jpg`. Dawny obszar w lesie zniknął, reszta opisu Królowej i Spindlerów wyżej jest aktualna.

- **Miejsce:** pośrodku kanionu, kotlina z równym dnem o średnicy 44 m (`ForestTerrain._layout_basin`). Mieści się na 300 z 300 map, z trzema jaskiniami, wioską, areną i Polaną na każdej. Najniższa ściana na wszystkich mapach ma 7,2 m, zwykle ok. 10 m.
- **Nici** (`forest_webs.gd`): wiszą na ścianach i na krzywych kolcach z jedwabiu na krawędzi, zbiegają się nad Królową, grubsze przecinają oba wejścia. Zawsze ponad głową gracza. Na dnie tylko cztery kolce do schowania się i trzy kępy kokonów.
- **Pająki:** Królowa wisi nad środkiem, Spindlery stoją z dala od obu wejść. Żaden nie wychodzi z kotliny ani nie wchodzi w ściany (półtorej minuty pogoni na każdej z 4 map).
- **Wyjścia:** oba końce kanionu i schody po obu bokach kotliny.
- **Schody w całym nowym lesie** są ułożone od nowa: równe stopnie idą w bok po ścianie, a ostatni jest tuż pod krawędzią. Wcześniej półki bywały jedna nad drugą, a ostatni krok za wysoki na skok. Sprawdza to ciało gracza, które naprawdę skacze (`tests/stair_climb.gd`): na 18 mapach działają wszystkie schody w kotlinie i kanionie. Po jednych schodach w dołach na 3 mapach nie działa; te doły mają zwykłe wyjście.
- **Hammer Capy:** 6 zamiast 7, po trzy na dojściu z każdej strony. **Ulepszenie** leży pod Królową. Innych znajdziek w kotlinie nie ma. Na 300 mapach żaden Hammer Cap nie stoi w kotlinie (najbliższy 29 m od środka, jej krawędź kończy się na 28 m).
- **Bez śladów** prowadzących do Królowej.
- **Test pułapek:** 0 na 18 mapach, już po zmianie schodów.
- **Czas karty w kotlinie** (GTX 1050, 1920 × 1080): dzień 11,3 ms, walka z Królową i trzema Spindlerami 11,5; noc 11,7 i 11,9. Cała klatka w walce do 13,5 ms (95%), pojedyncze do 37 ms.
- **Pełny zestaw testów (2026-12-31):** 33 z 33 przechodzą na gotowym kodzie. Odstępy na 300 mapach sprawdzone na kodzie z gry.
- **Do sprawdzenia w grze:** z krawędzi można strzelać w dół. Spindlery tam nie sięgają, nici Królowej powinny (niesprawdzone). Zajmie się tym agent „Walki”.

### Zadanie

1. W wiosce stoi tabliczka „Kill the Spider Queen”. Drogi nic nie wskazuje poza nią i widokiem pajęczyn.
2. Gracz znajduje obszar i pokonuje Królową.
3. Zapisuje się odblokowanie Sporekina jako sojusznika. **Sam sojusznik to późniejsza praca.**

**Decyzja autora (2026-12-27):** pokonana Królowa wraca na kolejnych wyprawach. Sporekin odblokowuje się tylko za pierwszym razem, potem zostaje sam łup.

Nic, co dziś robią Sporekini, nie znika: bezpieczna strefa, dymki z emocjami, wpis w dzienniku i handlarz (plany Spore Mask i Fungicide, Mushroom Log, Boomshroom Seeds, Glowmoss, a po Puffkingu Marsh Map, która otwiera bagno).

### Pająki i Królowa: zasady

- Obce, nie ziemskie: gruba bryła, inna liczba nóg niż osiem, bez futra i ośmiu oczu. Mają się też różnić od Spore Ticka, który dziś przypomina pająka.
- Mało i wielkie. Mały czuły punkt według [Wrogowie_zasady.md](Wrogowie_zasady.md), np. świecący worek z jedwabiem.
- Siła Królowej według Danger: poziom zapamiętuje się na początku walki.

### Co można użyć ponownie

| Rzecz | Jak |
|---|---|
| Olbrzymy | miejsca, trzony i kapelusze; dochodzi tylko owinięcie jedwabiem. Zwisające nici ze szkicu nr 8 nadają się na zwisające kokony |
| Rośliny (`ForestFlora`) | średnie grzyby i złamane trzony w wersji z siecią; rozsiew umie omijać miejsca |
| Losowanie miejsc jaskiń | ten sam sposób: osobne ziarno i sprawdzanie odstępów |
| Mapa przejść dla stworów | **nie dla Królowej:** działa tylko w jaskiniach i dla ciał do ok. 0,75 m promienia. Obszar jest otwarty, więc pająki mogą iść prosto, ale muszą omijać trzony |
| Walka z Puffkingiem | sen i pobudka, fazy, pasek zdrowia, wstrzymanie zwykłych stworów, poziom Danger zapisany na czas walki |
| `ForestCreature`, `HeadSpot` | życie, obrażenia, łup i czuły punkt |

**Od nowa:** modele i ruch pająków, ataki Królowej, sieci i kokony, tabliczka, zapis zadania, dźwięki (dopisać do [Dzwieki_do_dodania.md](Dzwieki_do_dodania.md) przy szkicu).

### Decyzje autora (2026-12-27)

- Królowa wraca na kolejnych wyprawach.
- Poza nią są **trzy wielkie pająki**, które po zabiciu nie wracają w tej samej wyprawie.
- **Trudność względem Puffkinga jest odłożona** („będą miały inną mechanikę ataków, kiedyś do tego wrócimy”). Nie ustalamy jej i nie pytamy.

## 10. Budżet klatki

Limit to **16,7 ms** na GTX 1050 w 1920 × 1080. Plan wspólnego wyglądu wyznacza **15 ms bez walki**.

| Co wiemy | Czas |
|---|---|
| Scena próbna lasu, pełna jakość | 50,2 ms [Z] |
| Scena próbna lasu, odchudzona (obraz w 75%) | 11,5 ms [Z] |
| Ta sama scena w pełnej rozdzielczości z tańszą poświatą | ok. 13 ms [P] |
| Las w grze, stary wygląd | **12–22 ms** zależnie od miejsca [Z], tabela niżej |

Scena próbna nie ma stworów, interfejsu ani całej mapy. Zapas jest więc mały.

**Pomiar starego lasu [Z]**, 2026-12-22, GTX 1050, 1920 × 1080, z interfejsem, stwory stoją. Czas karty w ms, dwa przebiegi. Cała klatka trwa o ok. 0,6–0,8 ms dłużej.

| Kadr | Dzień | Noc |
|---|---|---|
| jak `FO_M` | 12,6 / 12,0 | 13,5 / 13,8 |
| lądowisko, start | 17,6 / 18,2 | 17,9 / 17,5 |
| kanion | 18,3 / 17,2 | — |
| jaskinia z zewnątrz | 15,7 / 16,3 | — |
| **jaskinia w środku** | **20,7 / 21,6** | — |
| **Grota Zarodników** | **20,3 / 20,9** | — |
| wioska | 16,0 / 15,0 | 16,7 / 17,1 |
| **Polana** | **20,2 / 20,5** | 19,9 / 17,6 |
| arena | 16,1 / 16,4 | 16,9 / 17,3 |
| grupa stworów przy lądowisku | 18,8 / 19,3 | 19,4 / 19,7 |

Koszt części (ms), czyli o ile krótsza jest klatka bez nich. Różnice poniżej ok. 0,5 ms są w granicach błędu.

| Część | jak `FO_M`, dzień | noc | kanion | Grota |
|---|---|---|---|---|
| rysunek ziemi (grzybnia, skała) | 2,3 | 2,3 | **4,2** | 2,4 |
| wszystkie cienie | 2,5 | 2,5 | 2,6 | 2,7 |
| jaskinie | 0,0 | 0,0 | 0,1 | **5,0** |
| olbrzymy i Bellcapy | 0,7 | 0,7 | 1,5 | 1,4 |
| detale | 0,3 | 0,7 | 1,9 | 1,2 |
| poświata | 1,4 | 1,4 | 1,4 | 1,4 |
| góry | 0,7 | 0,5 | 0,3 | 0,2 |
| wygładzanie krawędzi | 0,6 | 0,6 | 0,6 | 0,7 |
| *obraz w 75% boku* | *3,7* | *3,9* | *5,5* | *6,7* |

Co z tego wynika:

- **Najpierw tańsza grzybnia** na ziemi i na ścianach jaskiń. To największy pojedynczy koszt w kanionie i w Grocie.
- **We wnętrzu Groty** rysują się też olbrzymy i detale zza ścian, razem ok. 2,5 ms. Można je tam chować.
- **Cienie** kosztują ok. 2,5 ms, a cel to 2,0.
- **Polana** jest droga, ale jej części nie zmierzono. Podejrzani: trawa (7000 źdźbeł) i cień słupa słońca [P]. Do sprawdzenia przed krokiem 7.
- Glowcapy, zarodniki, stojące stwory i interfejs prawie nic nie kosztują. Ograniczanie ich dla oszczędności nie ma sensu.
- Walka nie jest wliczona.

| Część | Cel [P] |
|---|---|
| Olbrzymy i Bellcapy | ≤ 2,0 |
| Ziemia z grzybnią | ≤ 2,5 |
| Detale i trawa | ≤ 2,5 |
| Cienie | ≤ 2,0 |
| Poświata | ≤ 1,4 |
| Mgła, smugi, zarodniki | ≤ 1,6 |
| Niebo i góry | ≤ 1,0 |
| Farmer, światła, reszta obrazu i zapas | ≤ 2,0 |
| **Razem bez walki** | **≤ 15,0** |

Skąd oszczędności. Miejsca są sprawdzone w kodzie [K], a zysk pokaże dopiero pomiar po zmianie:

- **Grzybnia:** ziemia liczy szum 9 razy na piksel, a ściana jaskini 27 razy. Nowy rysunek zapisany raz w teksturze to 1–3 odczyty. Potrzebna jest dokładniejsza tekstura niż 8-bitowa, bo tamta robiła z nitek szerokie pasy.
- **Kropki na kapeluszach:** 27 obliczeń na piksel na największych powierzchniach w kadrze. Znikają razem z kropkami.
- **Detale:** 9 rodzajów zamiast 15 i mniej odmian to mniej osobnych rysowań. Dziś każdy rodzaj, odmiana i materiał rysuje się osobno w każdym kawałku mapy 48 × 48 m.
- **Olbrzymy:** wszystkie 110 to jedna grupa, więc rysują się też te za plecami. Podział na kawałki mapy pozwoli je pomijać.
- **Zarodniki:** te pod kapeluszami prawie nic nie kosztują [Z], więc zostają. 900 w Grocie nie zmierzono osobno.
- **Trawa i detale** poza kłodami, pniami i głazami nie rzucają cienia.
- Obraz w 75% dopiero w ostateczności.

**Jak powtórzyć krok 0.** Arkusz kadrów: `art/source/sketches/forest_new_0_baseline.jpg`. Zrzuty robi `./tests/_forest_look_run.ps1 shots`, a pomiar `./tests/_forest_look_run.ps1 bench` (`-Options parts` liczy też koszt części). Skrypt pilnuje limitu czasu i zamyka okno także po błędzie. Kadry: jak `FO_M`, start z interfejsem, kanion, jaskinia z zewnątrz i od środka, Grota, wioska, Polana, arena i grupa stworów; miejsca na zewnątrz poza kanionem i wejściem do jaskini także nocą. Ich położenie wybiera pierwsze uruchomienie i zapisuje w `user://forest_look/views.json` (nie kasować do końca prac nad lasem), więc zrzuty przed i po są z tego samego miejsca. Stwory w kadrach stoją, dlatego pomiar pokazuje las **bez walki**. Wspólny `tests/_look_bench.gd` zostaje bez zmian.

## 11. Czego potrzebuję od sesji „Wspólny wygląd”

Do przekazania przez Zarządcę Poziomami:

1. **Zestaw lasu w `LandLook`:** kolory z punktu 6, mgła ok. 10–78 m z kadru jako start. Mapa ma 300 m, a gracz musi widzieć słup światła lądowiska, więc koniec mgły dobierzemy na zrzucie.
2. **Jasna plama zamiast tarczy:** blask za kapeluszami w stałym kierunku i światło od tej strony.
3. **Zastąpienie `DayNight.canopy`** w nowym wyglądzie. Dziś samo przyciemnia światło, otoczenie i mgłę.
4. **Klocki z `look.gdshaderinc`** dla ziemi, trzonów, kapeluszy, detali i jaskiń, z osobną siłą plam i koloru krainy.
5. **Świecenie, które ma cień i bryłę**, ale nie zmienia koloru od fioletu krainy: blaszki, półki, grzybnia, oczy.
6. **Wnętrza jaskiń:** mgła i światło bez jasnej plamy z zewnątrz. Podobny przypadek mają wnętrza na Szczytach.
7. **Polana i wioska:** złoty snop i ciepłe lampy nie mogą zostać przefarbowane na fiolet.
8. **Noc i burza** z punktu 7, w tym fala światła od kroków z kolorem podawanym przez krainę. Burza przychodzi przy wysokim Przebudzeniu także w lesie.
9. **Najwyżej 4 smugi światła** w kadrze i cienka mgła przy ziemi, która nie zasłania dołów ani krawędzi kanionu.
10. **Przełącznik krainy**, który wybiera także stare lub nowe obiekty.

## 12. Co przejmuję

| Od kogo | Co |
|---|---|
| Farma | proste głazy (`RockGen`), przepis na szeroką trawę, prostsze góry, sposób podawania palety przez scenę |
| Łąka | nowe modele Munchera i Lumimotha z ruchem; Thornback wstrzymany |
| Bagno | nowe lądowisko ewakuacji, zasadę osobnych nazw w `DetailGen` |

**Różnica od innych krain:** wielkie grzyby są znakiem lasu. Farma i łąka mają tylko pojedyncze, mniejsze drzewa-grzyby. Drzew z farmy do lasu nie biorę.

## 13. Do sprzątnięcia na koniec (tylko lista)

Dopiero po akceptacji nowego lasu w grze, według [Styl_graficzny.md](Styl_graficzny.md). Każdą rzecz trzeba wtedy sprawdzić jeszcze raz.

- **Modele zastąpione już dziś przez generator:** `fern_a`, `fern_b`, `shrub`, `inkcap_a`, `inkcap_b`, `coral`, `ghost_ground`, `ghost_wall_a`, `ghost_wall_b`, `ruffle`, `oyster`, `shelfcap`, `rock_a`, `rock_b`, `log`, `snag` w `art/models/forest/`. Używa ich jeszcze porównanie w `tests/tree_lab.gd`.
- **Modele zastąpione przez nowe:** stare chatki, `rot_growths`, stare wersje stworów.
- **Wspólne z łąką:** `thornback.glb`, `muncher.glb`, `lumimoth.glb`, gdy las przestanie ich używać. Trzeba sprawdzić też `creature.gd` i `critter.gd`.
- **Kod:** stare rodzaje lasu w `detail_gen.gd`, shadery wpisane w `forest_mushrooms.gd`, `forest_caves.gd` i `forest_glade.gd`, stare materiały w `forest_props.gd`, stary rysunek w `mycelium.gdshaderinc`.
- **Shadery:** stare wejścia `forest_floor`, `forest_prop`, `cave_wall`.
- **Blender:** `mushroom_forest_sketch.py`, `forest_props.py` i niepotrzebne części `stage1_sketch.py`.
- **Zrzuty:** `forest_ingame_*`, `forest_props_*`, `mushroom_1`–`8`, `details_*_forest_*`, `trees_ingame_*_forest*`, `chars_2_forest_*`, `mountains_7_forest*`.
- **Zostają:** szkice projektów stworów `stage1_*` i dokumenty z układem oraz zasadami.
- **Zgłaszam Zarządcy, nie usuwam sam:** `DayNight.canopy`, `CANOPY_*`, `ColorGrade`.

## 14. Ryzyka

| Ryzyko | Co robimy |
|---|---|
| Jaśniejszy las traci tajemnicę, autor chciał półmroku | ciemny przód i jasna dal zamiast rozjaśnienia całości; decyzja na zrzucie w kroku 1 |
| Grubsze trzony blokują drogę albo stwory | środki bez zmian, test przejść, próba z Thornbackiem |
| Fioletowe stwory giną w fioletowym tle | jasna krawędź, turkus lub żółta zieleń na wrogach, zrzut z grupą stworów |
| Nitki grzybni znów wyjdą za grube | szkic w rozdzielczości gry, autor ocenia grubość oddzielnie |
| Usunięcie roślin robi pustą mapę, a autor już to raz zgłosił | mniej sztuk, ale większe; do tego trawa i serca grzybni; ocena podczas chodzenia, nie na jednym kadrze |
| Zmiana `DetailGen` psuje bagno | osobne nazwy, zrzut kontrolny bagna |
| Farma i łąka używają materiałów lasu wcześniej | Mushroom Log i Spore Pod zostają na starym materiale, dopóki ich kraina nie zdecyduje |
| Zmiana kształtu psuje walkę | te same zasięgi i nazwy części, `test_forest`, próba w `combat_lab` |

## 15. Decyzje autora (2026-12-22)

| # | Sprawa | Decyzja |
|---|---|---|
| 1 | Zielone świecące wachlarze | znikają; zastępują je bursztynowe półki i turkusowe Glowcapy |
| 2 | Słoneczna Polana | stare złoto z różem zamiast zieleni |
| 3 | Trzony olbrzymów | grubsze o ok. 1/3, także w kolizji, w tych samych miejscach |
| 4 | Jasność lasu | jaśniejszy, jak w kadrze; jaskinie ciemne. Uwagi autora do jaskiń z 2026-12-27 są w punkcie 4 |
| 5 | Spore Tick | sześć grubych, krótkich odnóży i wielki świecący worek |
| 6 | Chatki Sporekinów | czekają na wybór nowego Sporekina; nowy, pękaty kształt w tych samych miejscach. Bez low poly; tyle szczegółów, ile trzeba, żeby było ładnie |
| 7 | Uwagi po graniu w etap 1 | jest ich mnóstwo, ale najpierw nowa szata graficzna |

**Szczegóły a styl:** najpierw prosta, gruba bryła czytelna jako czarna plama, a na niej szczegóły. Krawędzie mają być obłe, bez widocznych kantów. Dotyczy to też innych modeli lasu.

Pytania o noc i sylwetkę farmera są w [Wspolny_wyglad_plan.md](Wspolny_wyglad_plan.md), punkt 10.
