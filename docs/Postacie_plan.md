# Postacie: plan (stwory, ludki, generator)

Notatka z 2026-11-29. **Propozycja do akceptacji**, nic z tego nie jest jeszcze w grze.

Cel: postacie i stworzenia na poziomie otoczenia (gęste, żywe, ciągle coś się w nich rusza) i taki sposób ich robienia, żeby kolejne biomy nie zostawiały długu technologicznego. Styl zostaje obecny: miękkie, stylizowane 3D, kolor w wierzchołkach, cel-shading `Stylize`, świecenie nocą. Ulepszamy go, nie zmieniamy kierunku.

## Krótko: czy zaczynać od generatora?

**Nie.** Generator na start to najczęstsze źródło długu: najpierw powstaje narzędzie, a dopiero potem wychodzi, jak ma wyglądać i działać postać. Wtedy przerabia się i narzędzie, i wszystko, co z niego wyszło. Studia robią odwrotnie:

1. ustalają zasady: wygląd, skalę, budżety i kontrakt pliku,
2. robią **jedną postać wzorcową** do końca: model, szkielet, animacje, zachowanie w grze, pomiar,
3. dopiero z niej wyciągają generator, czyli parametryzują to, co ma się różnić,
4. drugi typ ciała pokazuje, co jest naprawdę wspólne (abstrakcja przy drugim przypadku, nie przy pierwszym).

Generator pojawia się w etapie 3. Od etapu 1 piszemy jednak kod tak, żeby nim się stał: biblioteka części zamiast jednorazowego szkicu.

## Stan dziś

| Co | Jak jest | Problem |
|---|---|---|
| Ok. 25 postaci i stworzeń | każde to osobna funkcja w skryptach Blendera; wspólne są tylko klocki (`Builder`, `tube`, `lathe`, `lsphere`, `ellip_tube`) | każdy nowy stwór to kilkaset linii od zera |
| Szkielety | farmer (20 kości, 6 animacji), Thornback (15 kości, 6 animacji); reszta bez szkieletu | różne nazwy kości (`thigh.L` u farmera, `upper_f.L` u Thornbacka); większości stworów nie da się animować porządnie |
| Źródła | Thornback, Pollenbug, Muncher, Lumimoth, Drifter i siatka farmera powstały ręcznie w Blenderze, bez skryptu | nie da się ich odtworzyć ani zmienić parametrem |
| Animacje | w kodzie każdego stwora: obrót `WingL` / `WingR`, `Jaw`, podmiana całych modeli (żaba, sęp) | wygląd splątany z zachowaniem: nowy model = zmiany w AI |
| Punkty na modelu | część na sztywno w kodzie (oczy Bogmawa `EYE_LOCAL`, punkt pyska) | zmiana modelu po cichu psuje rozgrywkę; dobry wzorzec już jest: węzeł `Grip` u Bonepickera |
| Szkice a modele | `marsh_creatures.py` importuje `marsh_stage1_sketch.py` jako bibliotekę | poprawka szkicu może zmienić model w grze |
| Jakość | stwory łąki pochodzą z okresu „low poly” (12.11), Sporekiny mają kanciaste głowy i płaskie poncho | postacie odstają od otoczenia z generatorów |

## Zasady, które chronią przed długiem

1. **Jedno źródło prawdy:** skrypt, ziarno i parametry. Pliki `.glb` i `.blend` to wynik, nigdy nie poprawiamy ich ręcznie (tak jest dziś przy otoczeniu i to działa).
2. **Kontrakt postaci spisany przed pierwszą postacią:** skala, przód, początek układu, nazwy kości, materiałów i gniazd, budżety. Walidator sprawdza go przy eksporcie i w teście Godota.
3. **Rozgrywka nie dotyka siatki.** Skrypt stwora mówi: „idź 3 m/s”, „atak”, „patrz na gracza”, „trafiony”. Jak to wygląda, decyduje wspólny komponent postaci. Wymiana modelu nie rusza AI.
4. **Gniazda zamiast liczb:** punkty w modelu (`Socket_Mouth`, `Socket_WeakSpot`, `Socket_HandR`, `Socket_Head`, `Socket_Back`) zamiast `Vector3(0.82, 2.0, 3.0)` w kodzie.
5. **Jeden szkielet na typ ciała, wspólny zestaw animacji.** Nowy stwór tego typu dostaje animacje za darmo.
6. **Wymiana po kawałku:** nowy model obok starego (przełącznik jak `use_model` w `DetailGen`), porównanie w tym samym kadrze, akceptacja, potem **usunięcie starego** modelu i kodu. Bez martwego kodu.
7. **Budżety mierzone od razu** na GTX 1050, nie na końcu.
8. **Biblioteka oddzielona od szkiców:** nowy pakiet `tools/blender/chars/`; szkice tylko go wołają.
9. **Przypięte wersje narzędzi:** Blender 5.2 i Godot 4.7.2 do końca tej pracy (eksporter glTF i format `.blend` zmieniają się między wersjami). Aktualizacja to osobne, zaplanowane zadanie.
10. **Tylko to, czego potrzebują najbliższe dwie postacie.** Jeśli etap trwa 2x dłużej niż plan, tniemy połowę jego listy (zasada z ToDo).

## Co generujemy, a co nie

- **Generator:** zwykłe stwory i ludki, czyli wszystko, czego jest dużo (stada, wioski, plemiona, wrogowie reżysera). Warianty z ziarna świata.
- **Ręcznie (skryptem, jak dziś), ale na wspólnym kontrakcie:** bossowie i farmer, czyli postacie-bohaterowie. Mają te same szkielety, gniazda i walidator, ale unikatowy kształt.
- **Gdzie powstaje siatka:** w Blenderze, nie w grze. Remesh i wygładzanie dają gładkie, organiczne ciała (jak farmer z metaball), a Blender sam liczy wagi kości. Pula wariantów trafia do `art/models/chars/`, gra wybiera wariant z ziarna świata, tak jak przy drzewach. Generowanie siatek ze szkieletem w trakcie gry wydłużyłoby wczytywanie (już ok. 6 s przy pierwszej wyprawie) i jest dużo trudniejsze.
- **Ruch:** kilka podstawowych animacji na typ ciała (liczonych w Blenderze jak bieg farmera) plus warstwa liczona w grze: stopy dopasowane do terenu (`TwoBoneIK3D`, `FABRIK3D`), głowa śledząca gracza (`LookAtModifier3D`), sprężyste czułki, ogony, włosy z trzcin i brody mchu (`SpringBoneSimulator3D`). Wszystkie te węzły są w Godocie 4.7.2 (sprawdzone).

## Etapy

Każdy etap kończy się czymś widocznym i akceptacją autora (najpierw szkic, potem wdrożenie).

### Etap 0. Przegląd i zasady wyglądu

- Arkusz wszystkich obecnych postaci w jednym świetle obok farmera (line-up skali).
- Te same postacie jako czarne sylwetki (test sylwetki: czy każdą poznasz po samym cieniu, także w mgle bagna i nocą).
- Widok z kamery gry z 5, 15 i 30 m: czytelność oceniamy z odległości, z jakiej gracz naprawdę patrzy, a nie z bliska.
- **Zasady wyglądu postaci** (krótka „biblia” dopisana do tego dokumentu): proporcje i język kształtów (okrągłe = przyjazne, kolce i trójkąty = groźne, bryły kwadratowe = ciężkie), oczy (rozmiar, błysk, świecenie nocą), paleta na biom, gdzie postać świeci, gęstość detalu (fałdy, brodawki, mech, płytki pancerza), co się w niej stale rusza.
- Pomiar budżetów: 30 stworów ze szkieletem (kopie Thornbacka) na bagnie, czas klatki na GTX 1050.
- **Gotowe, gdy:** arkusze zaakceptowane, budżety wpisane do kontraktu.
- **Stan (2026-11-29):** arkusze, spis, pomiar i zasady gotowe (sekcja „Etap 0: wyniki” niżej), czekają na akceptację.

### Etap 1. Kontrakt, manekin, komponent postaci

- Kontrakt postaci (tabela niżej) uzupełniony i zaakceptowany.
- **Manekin** dla typu „ludek”: szara bryła z docelowym szkieletem i gniazdami. Rozgrywka i animacje mogą powstawać, zanim będzie ładny model.
- Godot: wspólny komponent postaci (nazwa robocza `CharacterVisual`): wczytuje model, buduje drzewo animacji z zestawu animacji typu, dokłada IK stóp, patrzenie i sprężyste kości, odczytuje gniazda. Skrypty stworów rozmawiają tylko z nim.
- Walidator: eksport w Blenderze sprawdza nazwy kości, skalę, liczbę trójkątów i gniazda; test Godota sprawdza wszystkie modele z `art/models/chars/`.
- **Gotowe, gdy:** manekin chodzi po kępach bagna ze stopami na ziemi, odwraca głowę do gracza, test walidatora jest zielony.

### Etap 2. Postać wzorcowa: ludek (Sporekin 2.0)

- Szkic 2-3 kierunków, akceptacja.
- Model w docelowej jakości: gładkie ciało z detalem (plamki, fałdy, mokra skóra), poncho z grubością i plecionką, rosnące grzybki, włosy z trzcin na sprężystych kościach, twarz z mimiką (mrugnięcie, uśmiech, zdziwienie).
- Animacje: oddech i przestępowanie z nogi na nogę, chód, rozmowa z gestem, machanie, emocje z dymków (! ? ♪ ♥).
- W grze: wioska Sporekinów, zrzuty w dzień i w nocy, pomiar.
- **Gotowe, gdy:** autor akceptuje w grze, budżet trzymany.

Dlaczego ludek na start: Sporekiny wyglądają dziś najsłabiej, a widać je z bliska (handlarz). Ten sam typ ciała dostaną plemiona, Glimmerfolk, Rot Shepherd i przyszli NPC. Szkielet ludka zgodny nazwami kości z farmerem pozwala od razu użyć sprawdzonych narzędzi z `player_locomotion.py` (IK, stopy bez ślizgania).

### Etap 3. Generator ludków

- Z postaci wzorcowej wyciągamy parametry: proporcje (wzrost, tusza, głowa, nogi), części z biblioteki (głowy, oczy, uszy, włosy, ubrania, dodatki: lampion, kosz, kostur), palety.
- Ziarno → wariant; pula np. 24 wariantów na gatunek, wersja generatora w nazwie pliku i w manifeście.
- Arkusz 8 wariantów do akceptacji. Pilnujemy „proceduralnej owsianki”: warianty mają się różnić sylwetką, nie tylko kolorem.
- Wioska z różnymi mieszkańcami zamiast 4 kopii w kolorach.
- **Gotowe, gdy:** jedno polecenie tworzy całą pulę, walidator jest zielony, różnorodność zaakceptowana.

### Etap 4. Drugi typ ciała: czworonóg

- Muncher i Rotling, Thornback i Rot Thornback, Basilisk na jednym szkielecie czworonoga.
- Dopiero tu wydzielamy kod wspólny dla obu typów: drugi przypadek pokazuje, co jest naprawdę wspólne.
- **Gotowe, gdy:** nowy czworonóg to głównie parametry i części, a nie nowy kod.

### Etap 5. Kolejne typy, kiedy biom ich potrzebuje

- Owad, ptak, latacz, wąż i kluska, każdy dopiero wtedy, gdy następny etap biomu go wymaga.
- Bossowie dalej robieni ręcznie, ale na kontrakcie (szkielet, gniazda, walidator).

### Etap 6. Wymiana starych modeli

- Po jednym: nowy obok starego, przełącznik, zrzuty z gry, akceptacja, usunięcie starego modelu i kodu animacji ze skryptu stwora.
- Kolejność: najpierw najbardziej widoczne i najsłabsze (Sporekiny już w etapie 2, potem Muncher i Rotling, Thornback, Pollenbug...).
- Farmer to osobna decyzja: najważniejsza postać, najwięcej animacji i testów.

## Etap 0: wyniki (2026-11-29, czekają na akceptację)

Arkusze (w `art/source/sketches/`):
- **Line-up skali:** `chars_0_lineup_meadow.png`, `_forest`, `_marsh`, `_bosses`. Postacie zbudowane klasami z gry, czyli w tych samych skalach i z tymi samymi doczepianymi częściami co w grze. Rzut prostokątny, linie co 0,5 m, farmer na początku każdego rzędu.
- **Sylwetki:** `chars_1_silhouette_*.png`.
- **Kamera gry:** `chars_2_<marsh|forest>_<day|night>_<5|15|30>m.png`. Odległość liczona od farmera, kamera 4,5 m za nim, 1920 × 1080. Bagno: Puffer Frog, Razorwing, Stilt Shoebill, Bog Basilisk. Las: Spore Tick, Sporebat, Rotling, Sporekin, Rot Thornback.

Skrypty: `tests/_char_shots.tscn` (arkusze, zrzuty i spis) i `tests/_char_bench.tscn` (pomiar).

### Spis postaci

| Postać | Wys. m | Dł. m | Trójkąty | Materiały | Kości |
|---|---|---|---|---|---|
| Farmer | 1,95 | 0,65 | 32 400 | 18 | 20 |
| Thornback | 1,35 | 2,81 | 6 700 | 5 | 14 |
| Muncher | 0,76 | 0,78 | 2 000 | 5 | – |
| Pollenbug | 0,56 | 0,82 | 1 700 | 4 | – |
| Lumimoth | 0,27 | 0,77 | 1 800 | 4 | – |
| Drifter | 2,36 | 1,00 | 2 100 | 3 | – |
| Sporekin (handlarz / zwykły) | 1,75 / 1,72 | 0,9 | 7 400 / 7 100 | 12 / 9 | – |
| Rot Thornback | 1,56 | 3,24 | 14 700 | 8 | 14 |
| Rotling | 1,33 | 1,22 | 4 700 | 8 | – |
| Spore Tick | 0,57 | 0,91 | 5 500 | 3 | – |
| Sporebat | 0,40 | 0,51 | 2 600 | 3 | – |
| Lantern Moth | 0,19 | 0,54 | 1 800 | 4 | – |
| Puffling | 1,34 | 1,91 | 4 700 | 6 | – |
| Stilt Shoebill | 3,12 | 1,83 | 3 400 | 4 | – |
| Bog Basilisk | 2,78 | 5,90 | 7 500 | 5 | – |
| Puffer Frog | 0,57 | 0,91 | 3 100 | 3 | – |
| Razorwing | 0,50 | 1,86 | 2 700 | 3 | – |
| Leech | ok. 0,12 | 0,59 | 700 | 1 | – |
| Rot Shepherd (boss) | 3,72 | 1,97 | 15 800 | 6 | – |
| Bonepicker (boss; w locie rozpiętość 10,3 m) | 3,21 | 2,85 | 8 400 | 5 | – |
| Hammer Cap | 4,95 | 4,60 | 2 700 | 3 | – |
| The Puffking (boss) | 6,31 | 7,69 | 9 500 | 6 | – |
| Bogmaw Elder (boss) | 3,01 | 11,45 | 27 900 | 7 | – |

### Co widać

1. **Skala.** Na 17 zwykłych postaci 8 ma do 0,6 m. W kadrze z gry drobne giną: Puffer Frog we mgle bagna jest niewidoczny już z 15 m, a Razorwing z 30 m to dwa świecące punkty. Sporekiny mają 1,7 m, prawie tyle co farmer z kapeluszem (1,95 m), choć w opisie to „krępe ludki”.
2. **Sylwetki.** Mocne: farmer (bańka i kapelusz), Thornback i Basilisk (kolce, grzebień), Shoebill (szczudła i dziób), Drifter, Bonepicker, Rot Shepherd (kapelusz i kostur), Hammer Cap. Słabe:
   - Muncher, Rotling, Puffling i Puffer Frog to ta sama sylwetka: koło.
   - Puffling to bezkształtny wielokąt, z daleka wygląda jak kamień.
   - Rot Thornback ma sylwetkę zwykłego Thornbacka z naroślami.
   - Drobne latacze (Sporebat, Lumimoth, Lantern Moth, Razorwing) widziane z ukosa to płaskie smugi.
   - Handlarza od zwykłego Sporekina odróżnia tylko lampion.
3. **Jakość z trzech epok.**
   - Łąka (12.11): gładkie, pastelowe, bez detalu (Thornback liliowy, Muncher prawie biały).
   - Las: duże, kanciaste ścianki (Puffking, Puffling, głowy Sporekinów, trzon Hammer Capa) i płaskie poncho.
   - Bagno: lepsze ciała, ale nogi Basiliska i Shoebilla to proste pręty, bez stawów i mięśni.
   - Poprzeczkę wyznaczają Bonepicker (pióra ułożone jak dachówki) i Bogmaw (płyty, zęby, oczy): kilka warstw detalu i wzór w kolorze wierzchołków.
4. **Oczy.** Każdy stwór ma inną konwencję: kreskówkowe z błyskiem u Sporekinów, świecące szparki u Puffkinga, żółte pierścienie u Basiliska, turkusowe fasetki u Razorwinga, a u Thornbacka, Munchera i Shoebilla oczu prawie nie widać. Nocą i we mgle widać właśnie oczy i świecące akcenty: z 15 m nocą Basiliska i Razorwinga rozpoznajesz po oczach, Shoebilla i żaby nie widać wcale.
5. **Kolor a tło.** Stwory bagna są ciemnozielone i szare i giną we mgle. Stwory lasu są fioletowo-brązowe na fioletowym tle, więc w dzień pod kapeluszami kontrast jest słaby, a nocą czyta się tylko świecenie. Farmer nocą w lesie to czarna sylwetka ze świecącym plecakiem.
6. **Ruch (z kodu, na zrzutach nie widać).** Szkielet mają tylko farmer i Thornback (z nim Rot Thornback). Reszta przesuwa części albo kołysze się cała.

### Pomiar budżetu

GTX 1050, 1920 × 1080, bagno przy lądowisku, kopie Thornbacka (6,7 tys. trójkątów, 5 materiałów, 14 kości, animacja Walk) 6–40 m przed farmerem:

| Stwory w kadrze | GPU ms | CPU (rysowanie) ms | Trójkąty w klatce | Wywołania rysowania |
|---|---|---|---|---|
| 0 | 16,8 | 1,6 | 1494 tys. | 371 |
| 10 | 16,9 | 2,0 | 1512 tys. | 471 |
| 30 | 16,8 | 2,4 | 1560 tys. | 671 |
| 60 | 17,4 | 3,3 | 1627 tys. | 972 |
| 100 | 17,8 | 3,8 | 1706 tys. | 1371 |
| 100, animacje stoją | 17,5 | 3,7 | 1706 tys. | 1371 |
| 100, bez cieni stworów | 17,6 | 3,4 | 1600 tys. | 871 |
| 100, ta sama siatka bez szkieletu | 17,3 | 1,9 | 1706 tys. | 412 |

- **GPU nie jest problemem.** 100 animowanych stworów to ok. +1 ms. Godot sam upraszcza odległe siatki: średnio ok. 2,1 tys. trójkątów na stwora zamiast 6,7 tys. Klatkę bagna ogranicza otoczenie (ok. 16,8 ms GPU).
- **Liczą się wywołania rysowania.** Stwór ze szkieletem kosztuje 2 wywołania na każdy materiał (kolor i cień), czyli ok. 0,023 ms CPU przy 5 materiałach. Te same siatki bez szkieletu Godot łączy w jedno wywołanie (100 sztuk: +41 wywołań), ze szkieletem nie potrafi.
- **Animacja i skinning przy 14 kościach mieszczą się w szumie pomiaru.**
- **Wniosek:** budżet postaci liczymy przede wszystkim w materiałach, a nie w trójkątach. Farmer ma 18 materiałów (36 wywołań), najwięcej w grze; do odchudzenia przy okazji.

### Zasady wyglądu postaci (propozycja do akceptacji)

1. **Styl obecny, detal jak u Bonepickera i Bogmawa.** Kolor w wierzchołkach, cel-shading `Stylize`, świecenie nocą. Każda postać ma trzy skale detalu: bryłę (sylwetka), średni detal (płyty, pióra, fałdy, kolce) i drobny (wzór w kolorze: plamki, pasy, brodawki, mech). Bez widocznych płaskich ścianek na krzywiznach. Nogi i ręce mają stawy i mięśnie, a nie pręty.
2. **Sylwetka.** Każdy stwór da się poznać po samym cieniu, z ukosa i z boku. Każdy ma jeden wyróżnik kształtu (kolce, grzebień, szczudła, kapelusz, czułki). Okrągła „kluska” najwyżej raz na biom. Wariant (zarażony, elitarny) zmienia sylwetkę, nie tylko kolor.
3. **Język kształtów.** Przyjazne i neutralne: koła, miękkie krzywe, duże głowy. Groźne: trójkąty, kolce, zęby, ostre końcówki. Ciężkie: bryły na szerokiej podstawie. „Trochę strasznie, trochę uroczo”: miły kształt z jednym ostrym akcentem albo groźny z jednym zabawnym (wielkie oczy).
4. **Skala.** W każdym biomie trzy klasy:
   - drobne (do 0,6 m): zawsze ze świecącym akcentem albo wyraźnym dźwiękiem, bo z 15 m znikają,
   - średnie (0,7–1,8 m): główni wrogowie i NPC,
   - duże (2–4 m): jedna albo dwie na biom, widoczne z daleka jak punkt orientacyjny.
5. **Oczy.** Wrogowie mają świecące oczy albo świecący akcent widoczny z 15 m nocą i we mgle. NPC i przyjaciele mają duże oczy z białkiem, źrenicą i błyskiem, mrugają i noszą ciepłe światło (lampion). Jedna konwencja na klasę (wróg albo przyjaciel), a nie na każdego stwora osobno.
6. **Kolor.** Planeta to turkus, mięta, fiolet i magenta. Ciepłe akcenty (bursztyn, pomarańcz) ostrzegają: żądło, wybuch, zapowiedź ataku. Kamuflaż (zasadzka: żaba, pijawka, Basilisk) to świadomy wybór i zawsze ma coś, co go zdradza (oczy, bąble, dźwięk). Bryła stwora jest jaśniejsza albo ciemniejsza od tła biomu co najmniej o jeden wyraźny stopień.
7. **Świecenie.** Maska w alfie koloru wierzchołków (jak dziś), nocą mocniejsza. Świeci to, co ma znaczenie w grze: oczy, słaby punkt, zapowiedź ataku.
8. **Ruch.** Nic nie stoi nieruchomo: oddech, mrugnięcie, rozglądanie się, sprężyste czułki, ogony, włosy, mech. Zapowiedź ataku (poza i błysk) jest czytelna z 15 m.

**Do decyzji autora:**
- Wzrost ludków: Sporekin zostaje przy 1,7 m czy robimy go krępym, ok. 1,1–1,3 m (niższym od farmera)?
- Farmer nocą w lesie to czarna sylwetka. Czy doświetlić go (np. sierp światła od plecaka i latarki)? To sprawa światła, poza samym modelem.

## Kontrakt postaci (zarys, uzupełniany w etapie 1)

| Pole | Ustalenie |
|---|---|
| Jednostki | 1 = 1 m |
| Przód | -Y w Blenderze = +Z w Godocie (jak dziś) |
| Początek układu | między stopami, na ziemi; latacze: środek ciała |
| Kości | jeden szkielet na typ ciała; nazwy w stylu farmera (`root`, `hips`, `spine`, `chest`, `neck`, `head`, `upper_arm.L`, `forearm.L`, `hand.L`, `thigh.L`, `shin.L`, `foot.L`...) |
| Gniazda | węzły `Socket_*` przypięte do kości |
| Materiały | rozpoznawane po nazwie (jak dziś), kolor w wierzchołkach `Col`, alfa = maska świecenia |
| Animacje | w miejscu (gra przesuwa postać); nazwy wspólne dla typu: `Idle`, `Walk`, `Run`, `Attack`, `Hit`, `Stunned`, `Death`, plus własne gatunku |
| Budżety (z pomiaru w etapie 0) | zwykły stwór: do 12 tys. trójkątów i do 4 materiałów; ludek i NPC: do 15 tys. i do 5 materiałów; boss: do 40 tys. i do 8 materiałów; do 40 kości; odległe poziomy szczegółów liczy Godot. Do 30 stworów ze szkieletem w kadrze bez zauważalnego kosztu (zmierzone 100: +1 ms GPU, +2,3 ms CPU). Materiały ważniejsze niż trójkąty: każdy to 2 wywołania rysowania na stwora |
| Pliki | `art/models/chars/<typ>/<gatunek>_<wariant>.glb` + manifest JSON z wersją generatora; źródło `tools/blender/chars/` |

## Decyzje do podjęcia

1. Pierwszy typ ciała: ludek (propozycja) czy czworonóg?
2. Stare stwory: wymieniamy po etapie 4 czy na razie generator robi tylko nowe postacie?
3. Farmer: na razie bez zmian (propozycja), później ewentualnie na standard ludka?
4. Blender na żywo przy szkicach: podgląd (`look`) wymaga aktualizacji dodatku MCP (`uvx mcp-for-blender install-addon`, potem włączyć dodatek w Blenderze i Start MCP Server). Bez tego wszystko działa z linii poleceń, tylko wolniej się iteruje.
