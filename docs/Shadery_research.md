# Shadery: co możemy jeszcze wykorzystać

Notatka z 2026-12-12. **Do decyzji**, nic z tego nie jest w grze. Każdy pomysł, który coś zmienia na ekranie, najpierw dostaje szkic: zrzut z laboratorium (`tests/tree_lab.tscn`, `tests/style_lab/`) przed i po, jak w [Style_porownanie.md](Style_porownanie.md).

Warunki: Godot 4.7.2, Forward+, cel 60 kl./s na GTX 1050 w 1920 × 1080 (16,6 ms na klatkę). Nasza konwencja zostaje: wzory liczone w shaderze z UV, koloru wierzchołków i szumu, bez plików tekstur. Styl też zostaje: obecny miękki, stylizowany 3D (cel-shading `Stylize`, świecenie nocą), żadnych nowych konturów w stylu komiksu.

## 0. Co już mamy i czego brakuje

Mamy dużo: 26 shaderów w `art/materials/` i ok. 14 w skryptach. Są wśród nich liście liczone z UV, grzybnia o stałej grubości w pikselach, woda bagna z „czytaniem głębokości”, karty mgły z miękkim przecięciem, góry z własną mgłą, lód, zamieć, szron na brzegach ekranu, halucynacje, niebo z dwoma księżycami i obwódka interakcji.

Luki, które widać w kodzie:

- **Noc ustawiana ręcznie.** `set_shader_parameter("night", …)` pada 16 razy w 9 plikach. Każdy nowy świecący shader trzeba dopisać do tej listy.
- **Każdy shader ma własny wiatr.** Nie ma wspólnego kierunku ani porywów, więc zamieć nie może jednym parametrem rozbujać roślin i propsów Szczytów.
- **Świat nie reaguje na gracza.** Trawa się nie odgina, w śniegu i błocie nie zostają ślady, woda się nie marszczy.
- **Błysk trafienia podmienia materiał.** `creature.gd:213` wstawia biały `material_override` na 0,08 s: stworzenie traci kolor i rysunek, a każde trafienie to zamiana materiałów.
- **Szum skopiowany w wielu miejscach.** 10 shaderów ma własne `hash` / `noise` / `fbm`. Wspólny plik jest tylko jeden (`mycelium.gdshaderinc`).
- **Środowisko bez zmian od porównania stylów.** Tonemapper Filmic, bez SSAO, bez gradacji. Kierunek A z porównania stylów (AgX, AO, gradacja) nie jest włączony.

## 1. Fundament: tanie, prawie niewidoczne, upraszcza resztę

### 1.1 Globalne parametry shaderów (`global uniform`)

Parametr definiuje się raz w Ustawieniach projektu (Shader Globals), shader czyta go przez `global uniform float night;`, a skrypt ustawia go raz na klatkę: `RenderingServer.global_shader_parameter_set("night", x)`. Wartość dociera do wszystkich shaderów naraz, także do nieba.

| Parametr | Typ | Kto ustawia | Kto czyta |
|---|---|---|---|
| `night` | float | `DayNight` | wszystko, co świeci |
| `wind_dir`, `wind_strength` | vec2, float | `DayNight` / pogoda biomu | liście, kora, trawa, lampiony, zamieć |
| `player_pos` | vec3 | gracz | trawa, śnieg, grzybnia, woda |
| `frost` | float | `PeaksWeather` | śnieg na propsach (dziś osobne `snow_cover`) |
| `trail_origin` | vec3 | mapa śladów (2.2) | śnieg, błoto, woda, grzybnia |

Zysk: `DayNight` przestaje znać materiały, a nowy shader „wie”, że jest noc, bez żadnego kodu. Koszt na GPU jest zerowy, bo to jeden bufor aktualizowany raz na klatkę.

Uwaga: shader z `global uniform` nie skompiluje się, dopóki parametru nie ma w `project.godot`. Testy headless też go stamtąd biorą, więc działają bez zmian.

**Zrobione 2026-12-12:**
- `night`, `wind_dir` i `wind_strength` są zadeklarowane w `art/materials/common.gdshaderinc`, a ustawia je `ShaderGlobals` (`scripts/fx/shader_globals.gd`).
- Noc ustawia `DayNight.apply`, kierunek wiatru teren Szczytów, a siłę wiatru laboratorium drzew (klawisz W).
- Wspólny plik dołącza 19 shaderów z `art/materials` i 3 shadery w kodzie. Zniknęły ustawianie nocy w 9 skryptach i kopie szumu z 11 miejsc.
- Kontrakt pilnuje `tests/test_shaders.gd`.
- `player_pos`, `frost` i `trail_origin` dojdą razem z pierwszym efektem, który je czyta (2.1, 2.2), żeby nie było parametrów bez odbiorcy.

### 1.2 Parametry na egzemplarz (`instance uniform`)

`instance uniform float hit;` w shaderze, a w skrypcie `mesh.set_instance_shader_parameter("hit", 1.0)`. Jeden wspólny materiał, a każdy obiekt ma własną wartość. Dziś niektóre miejsca robią `.duplicate()` materiału (np. `hammer_cap.gd:243`), żeby jeden obiekt mógł świecić inaczej. Działa na każdym `GeometryInstance3D`. W MultiMesh każdy egzemplarz dalej korzysta z `INSTANCE_CUSTOM`, jak teraz.

### 1.3 Shader Baker (od 4.5)

Opcja eksportu: edytor przegląda sceny i kompiluje shadery z góry do formatu sterownika docelowej platformy. Skraca to pierwsze uruchomienie gry. Notatki o wczytywaniu w ToDo wspominają „rozrzut od kompilacji shaderów”, więc warto zmierzyć pierwsze uruchomienie wersji eksportowanej z tą opcją i bez niej. Opcja działa tylko w eksporcie, w edytorze nic nie zmienia.

### 1.4 Bufor szablonu (stencil, od 4.5)

`StandardMaterial3D` ma tryby Stencil: **Outline** i **X-Ray**. Własny shader może pisać i porównywać szablon (`stencil_mode`).

- **X-Ray dla farmera.** Gdy gracz schowa się za trzonem Towercapa, kapeluszem, ścianą jaskini albo w zamieci, widać jego sylwetkę jednolitym kolorem. W kamerze TPP przy dużych obiektach to bardzo pomaga i jest standardem w grach z widokiem z góry (np. seria Diablo).
- **Obwódka interakcji.** Mogłaby zastąpić odwróconą skorupę z `outline.gd`: szablon rysuje obwódkę tylko na zewnątrz sylwetki, więc nie wchodzi na sam obiekt.
- **Ograniczenia.** Materiały piszące do szablonu rysują się w przebiegu przezroczystym, więc obowiązuje sortowanie. Przy przecięciach z innymi bryłami obwódka wygląda inaczej niż dzisiejsza. Odczyt szablonu działa tylko w przebiegu przezroczystym, a CompositorEffect nie ma do niego dostępu. Najpierw test na kilku obiektach.

### 1.5 Środowisko: nie shader, ale największy zysk za najmniej pracy

- **AgX zamiast Filmic.** Od 4.6 AgX ma regulację bieli i kontrastu. Mocno nasycone światła nie zmieniają odcienia (turkus nie ucieka w błękit), za to bardzo jasne miejsca idą w biel. Do sprawdzenia na nocnej bioluminescencji.
- **Gradacja z LUT.** `Environment.adjustment_color_correction` przyjmuje teksturę 3D (LUT). Każdy biom i noc mogą mieć własną gradację, np. turkusowe cienie i ciepłe światła. Kosztuje praktycznie zero, bo to jeden odczyt w przebiegu tonemappera. Sposób pracy: neutralny pasek LUT wkleja się obok zrzutu z gry, cały obraz koryguje się w Krita / Photoshopie / Resolve, potem wycina się pasek i importuje jako Texture3D (warstwy). Tak gradację robi się w filmie i w większości gier.
- **SSAO w połowie rozdzielczości.** Daje cienie kontaktowe pod grzybami, głazami i kłodami. Zmierzyć na GTX 1050 osobno w każdym biomie.
- **Glow.** Od 4.6 miesza się przed tonemapperem (domyślnie tryb Screen). Gra jest już na 4.7, więc to działa, ale przy zmianie tonemappera trzeba na nowo przejrzeć `glow_intensity` w biomach.

## 2. Ruch i reakcja na gracza („niech wszystko faluje”)

### 2.1 Odginanie roślin

W shaderze trawy i krzaków przesunięcie wierzchołka od gracza: kierunek `normalize(wp.xz - player_pos.xz)`, siła maleje z odległością i rośnie z wysokością źdźbła (kwadratowo, jak wiatr). Gracz przez `global uniform`, stworzenia przez mapę śladów (2.2).

Obcy akcent: dotknięte źdźbło nocą rozjaśnia czubek, zwija się i po kilku sekundach powoli rozwija. Pasuje do świecących śladów stóp z bioluminescencji. Koszt: kilka instrukcji na wierzchołek.

### 2.2 Mapa śladów (trail texture)

**Stan (2026-12-19):** zrobione dla gracza na śniegu, w grzybni i w trawie (`scripts/fx/trail_map.gd`): pojedyncze krzywe owale, gasną w 10 s. Reszta punktu (błoto, woda, stworzenia) czeka.

`SubViewport` z kamerą ortograficzną nad graczem (np. okno 64 × 64 m w 512 × 512 px) rysuje na osobnej warstwie same „pędzle”: kółka pod stopami gracza i stworzeń. Poprzednia klatka powoli blednie, więc ślady same zanikają. Shadery czytają teksturę przez pozycję świata względem `trail_origin`.

Do czego:

- **Śnieg Szczytów.** Wgniecione ślady, w których prześwituje lód, z czasem zasypywane przez zamieć (`frost`).
- **Błoto bagna.** Ciemniejsze, mokre ślady, które powoli zalewa woda.
- **Woda bagna.** Zmarszczki od gracza, pijawek i skoków. Klasyka z gier: równanie falowe liczone w dwóch teksturach na zmianę (ping-pong), 256 × 256 wystarczy.
- **Grzybnia lasu.** Ścieżka gracza jaśnieje i gaśnie po kilku sekundach.
- **Trawa.** Stworzenia też ją rozgarniają.

Lekcja z projektu śniegu na dużym terenie w Godocie (80.lv): odkształcanie wierzchołków dużej siatki terenu nie wystarcza, bo siatka jest za rzadka. Działa dopiero gęsta łata siatki wokół gracza. U nas siatka terenu bagna ma krok 2 m (komentarz w `marsh_water.gdshader`), więc najpierw tylko kolor i normalna, a prawdziwe wgniecenie dopiero z gęstej łaty. Ślady są tylko na karcie graficznej, kolizje o nich nie wiedzą.

### 2.3 Wspólny wiatr z falami porywów

`wind_dir` i `wind_strength` jako parametry globalne. W shaderach szum przesuwany po świecie w kierunku wiatru, dzięki czemu porywy widać jako fale przechodzące przez łąkę, a nie jako wszystko kołyszące się naraz. Zamieć Szczytów podkręca jeden parametr i rusza się cały biom. Morze Nucącej Trawy (biom 8) właściwie stoi na tym efekcie.

Z branży: w Ghost of Tsushima trawa, drzewa, ubrania i cząsteczki korzystają z jednego pola wiatru. Twórcy mówili na GDC 2021, że postawili na skalę i heurystyki zamiast wierności fizyce. Ich „wiatr prowadzący” wskazuje też cele, czego my nie robimy: u nas wiatr jest tylko klimatem i nigdzie nie prowadzi.

### 2.4 Stada i roje: animacja w shaderze albo z tekstury (VAT)

Dokumentacja Godota („Animating thousands of fish”) pokazuje wzór: jedna siatka w MultiMesh, ruch liczony w shaderze wierzchołków, faza z `INSTANCE_CUSTOM`. Gdy ruch jest za trudny na wzór, animację z Blendera zapisuje się do tekstury (Vertex Animation Texture; jest dodatek MIT do Godota 4 i narzędzie do Blendera). Do czego: rój pijawek (`leech_swarm.gd`), ławice zarodnikowych „pływaków” w powietrzu, stada w Morzu Trawy. Jedno wywołanie rysowania na rój, tysiące osobników.

### 2.5 Futro, mech i żywe dywany z warstw (shell texturing)

Kilka do kilkunastu kopii siatki odsuniętych wzdłuż normalnej, każda wycina piksele losowo według progu wysokości. Tak robiono futro m.in. w Shadow of the Colossus i Star Fox Adventures. Do czego: futro Rimecata, mech na głazach i kłodach lasu, „dywany” z rzęsek, które falują jak u obcego organizmu i świecą nocą na końcach. Koszt to nakładanie się pikseli (overdraw razy liczba warstw), więc tylko z bliska (do ok. 15 m), 8–16 warstw. Pod kątem widać pojedyncze warstwy na brzegach sylwetki.

## 3. Powierzchnie i materiały

### 3.1 Lód z głębią (paralaksa warstw)

**Stan (2026-12-19):** zrobione w Szczytach i zaakceptowane (`art/materials/ice_depth.gdshaderinc`), razem z zatopionymi kawałkami robotów. Kryształy i Frost Core czekają.

`peaks_ice.gdshader` udaje głębię tylko kątem patrzenia. Dodatkowe 2–3 warstwy szumu odczytywane z przesunięciem wzdłuż kierunku patrzenia dają pęcherze i pęknięcia „w środku” i ciemny rdzeń, który przesuwa się przy ruchu kamery. Lód zostaje nieprzezroczysty, więc bez kłopotów z sortowaniem. Ten sam trik nadaje się do wnętrza kryształów (Kryształowe Kaniony) i Frost Core.

### 3.2 Iskrzenie: śnieg, szkło, kryształy (glints)

**Stan (2026-12-19):** zrobione na śniegu Szczytów: złote iskry w dzień, zielone i fioletowe nocą.

Z branży: piasek w Journey (GDC 2013, „Sand Rendering in Journey”) iskrzy dzięki losowym normalnym w drobnym szumie i osobnemu odblaskowi pod ostrym kątem, a mipmapy dobrano tak, żeby z daleka nie migotał. U nas: komórki w przestrzeni świata, każda z losową normalną, rozbłysk, gdy odbity kierunek patrzenia trafia w słońce. Z daleka wygaszane przez `fwidth`, jak grzybnia.

Gdzie: śnieg Szczytów w słońcu, Szklana Pustynia, Starfall Shard, szron. Nocą iskry od dwóch księżyców w dwóch kolorach, białym i fioletowym, czyli obcy akcent za darmo.

### 3.3 Fałszywe wnętrza (interior mapping)

Promień z kamery „odbija się” w shaderze od ścian wyobrażonego pudełka za płaską powierzchnią, więc za szybą widać pokój z głębią bez żadnej geometrii (Joost van Dongen 2008; okna Nowego Jorku w Marvel's Spider-Man). Do czego:

- **Roboty.** Wnętrza kadłubów przez wybite płyty, kokpit zamarzniętego olbrzyma, świecące komory. Pasuje do kluczowej roli robotów w świecie.
- **Ruiny Kolonii.** Okna z pokojami, nocą część świeci.
- **Stworzenia.** Przezroczyste worki z „organami” w głębi, a materiał zostaje nieprzezroczysty i tani.

Koszt: kilkanaście instrukcji na piksel.

### 3.4 Skóra stworzeń: wzory, które mówią o stanie

Po skórze wędrują pasy i plamy koloru (ruch jak „przepływające chmury” u mątwy, ale wzór i barwy obce). Tempo i kolor zależą od stanu, a stan przychodzi przez `instance uniform float mood`:

- spokój: rzadkie, wolne pasy,
- czujność: szybsze,
- atak: jaskrawe pulsowanie,
- rana: migotanie i przygasanie.

Gracz czyta zamiar stworzenia ze skóry, a to jest ta jedna „znajoma” wskazówka, która zostaje dla czytelności. Wzór może pochodzić z reakcji-dyfuzji (Gray-Scott, wzory Turinga) policzonej raz w generatorze do tekstury 16-bitowej na gatunek. Animuje się wtedy tylko próg.

### 3.5 Prześwit i podpowierzchnia

Spatial shader ma `BACKLIGHT` (tani, liczony na światło) i `SSS_STRENGTH` (ekranowy, droższy). Do czego: kapelusze grzybów pod słońce, błony, worki i płetwy stworzeń. Liście mają już własny parametr `translucency`. Do sprawdzenia, jak `BACKLIGHT` współgra z `diffuse_toon` z `Stylize`.

### 3.6 Płynięcie (flow maps): lawa, rzęsa, strumienie

Z branży: Valve w Portalu 2 (SIGGRAPH 2010) przesuwało UV wzdłuż kierunku przepływu w dwóch fazach przesuniętych o pół cyklu i przenikało je, żeby ukryć moment powrotu. Kierunek nie musi być malowany: u nas da się go liczyć ze spadku tekstury wysokości terenu, więc ciecz sama płynie w dół.

Gdzie: Jaskinie Lawowe (płyty skorupy dryfują, szczeliny świecą emisją), Kraterowisko (świeży krater stygnie: emisja gaśnie z czasem), rzęsa na bagnie dryfująca wzdłuż kanału, wodospady Lewitujących Wysp.

### 3.7 Woda biomów wodnych (Pływowe Rozlewiska)

- **Fale Gerstnera** w shaderze wierzchołków (3–4 fale).
- **Piana przy brzegu** z tekstury wysokości terenu, jak dziś na bagnie. Taniej i stabilniej niż z bufora głębi.
- **Kaustyki** w shaderze dna pod wodą: ruchomy wzór Voronoi zależny od głębokości, bez projektora.
- **Przypływ** jako `global uniform float tide`: woda się podnosi, a piasek tuż nad linią wody jest ciemny i błyszczący, czyli mokry.

Pułapka: od Godota 4.3 bufor głębi ma odwrócone Z, więc wzory na głębię ze starszych poradników trzeba poprawić.

### 3.8 Farma: shadery dla głównej pętli

Na farmie gracz spędza najwięcej czasu, a jej shadery są dziś najprostsze.

- **Mokra gleba.** Po podlaniu ziemia ciemnieje, błyszczy (niższa szorstkość) i przez kilka minut wysycha.
- **Dojrzałość.** Roślina gotowa do zbioru lekko pulsuje i ma jasną krawędź, więc widać ją z drugiego końca pola.
- **Wzrost.** Przy przejściu etapu krótki „pop”: skala z lekkim przestrzeleniem i drganiem w shaderze wierzchołków. Dziś model po prostu się podmienia.
- **Pragnienie.** Roślina opada i blaknie.
- **Mutacja.** Opalizacja, jak w liściach (`iridescence`).

Dane dla całego pola w jednej małej teksturze, jeden piksel na grządkę (np. 32 × 32, kanały: wilgoć, nawóz, mutacja, wzrost), aktualizowanej przy zmianie. Shader gleby i roślin czyta ją po pozycji świata.

## 4. Walka i stworzenia

### 4.1 Błysk trafienia bez podmiany materiału

Wspólny shader nakładki z `instance uniform float hit`: biała krawędź (Fresnel) i rozjaśnienie, które gaśnie w 0,1 s. Model zachowuje kolory i rysunek, materiał się nie zmienia. Uwaga: `material_overlay` zajmuje już obwódka interakcji (`outline.gd`). Albo jeden shader nakładki robi obie rzeczy (dwa parametry na egzemplarz), albo błysk idzie przez `next_pass`.

### 4.2 Rozpad (dissolve)

Próg szumu wycina piksele, a pas tuż przy progu świeci. Do czego: fantomy halucynacji rozwiewające się po strzale, śmierć stworzenia (rozpada się w zarodniki albo kryształki), pojawianie się i znikanie gracza w promieniu ewakuacji, zbiór rośliny.

### 4.3 Zapowiedź ataku na ziemi

Węzeł `Decal` przyjmuje tylko tekstury, a zapowiedź powinna się wypełniać w czasie. Rozwiązanie: pudełko z shaderem, który z bufora głębi odtwarza pozycję ziemi i rysuje na niej pierścień (tzw. decal z głębi). Działa na nierównym terenie i w wodzie. Do czego: uderzenia bossów (Bogmaw Elder, Steamtusk) i ataki obszarowe. W grach akcji to standard czytelności, od WoW po Hades.

### 4.4 Tarcze i pola siłowe

Fresnel, miękkie świecenie tam, gdzie pole przecina ziemię (z bufora głębi), i fala od punktu trafienia (`instance uniform vec3 hit_pos`). Do czego: roboty, obrona bazy.

## 5. Cały ekran (post-process)

Dwie drogi:

- **Prostokąt na cały ekran** z `hint_screen_texture`, `hint_depth_texture` i `hint_normal_roughness_texture`. Najprostsza, tak działają halucynacje i szron.
- **`CompositorEffect`** z compute shaderem (Forward+ i Mobile). Więcej kontroli: wybór momentu w klatce (np. przed przezroczystymi), dostęp do buforów.

W 4.7 `hint_screen_texture` jest zabronione w typach shaderów, które go nie obsługują.

### 5.1 Skaner

Z bufora głębi odtwarza się pozycję świata (opisane w dokumentacji „Advanced post-processing”), a od gracza rozchodzi się pierścień. Na pierścieniu widać poziomice terenu, a znajdźki i stworzenia w zasięgu rozbłyskują (np. trybem X-Ray z 1.4). Mechanika: skan dla Codexu, który odkrywa gatunki i próbki w pobliżu. Zasięg jest ograniczony i skan nie zaznacza bossa. Z branży: tak działa skaner w No Man's Sky i Odradek w Death Stranding.

### 5.2 Drgające powietrze (heat haze)

Obraz pod małą kartą przesunięty ruchomym szumem. Tylko nad otworami, lawą i gejzerami (`ember_vent.gd`, `geyser.gd`), bo mała karta kosztuje mało, a cały ekran dużo. Szklana Pustynia: miraż na horyzoncie. Pod ostrym kątem i daleko ziemia przechodzi w drgające odbicie nieba, liczone w shaderze ziemi.

### 5.3 Stany gracza

Są już szron i halucynacje. Można dodać niskie zdrowie (pulsujące, wyblakłe brzegi), przegrzanie w lawie, krótkie rozmycie promieniste i lekkie rozszczepienie kolorów przy zrywie (0,15 s). Z branży: każdy efekt zniekształcający ekran ma w ustawieniach wyłącznik, bo części graczy powoduje mdłości. To dziś standard menu dostępności.

## 6. Niebo, mgła, światło

### 6.1 Mgła z własnym shaderem (`FogVolume` + `shader_type fog`)

Mgła wolumetryczna jest już włączona na bagnie i przy szczycie. `FogVolume` z własnym shaderem liczy `DENSITY`, `ALBEDO` i `EMISSION` w każdej komórce siatki mgły, z `WORLD_POSITION`, `UVW` i odległości od brzegu bryły (`SDF`). Do czego:

- **Grota Zarodników.** Fioletowa, świecąca od środka mgła (emisja) dokładnie w strefie `spore_fog`, więc widać, gdzie zaczyna się halucynacja.
- **Bagno.** „Koc na wodzie”: gęstość od wysokości nad wodą razy dryfujący szum 3D. Ogniki (`marsh_lights.gd`) same oświetlą go objętościowo, bo mgła wolumetryczna bierze światła.
- **Ujemna gęstość.** Czyste powietrze w jaskini albo schronieniu w środku mgły biomu.

Koszt zależy od rozdzielczości siatki (`volumetric_fog/volume_size`, `volume_depth`), a nie od liczby brył. Zmierzyć na GTX 1050.

### 6.2 Chmury

- **Tanio:** warstwy szumu 2D w shaderze nieba z podświetlonymi brzegami (udawana objętość).
- **Drogo:** chmury liczone promieniem (dodatki Sunshine Clouds, Mahamaya, w połowie rozdzielczości). Na GTX 1050 raczej nie.
- **Lewitujące Wyspy:** morze chmur pod wyspami to płaszczyzna z warstwami paralaksy i miękkim przecięciem, jak karty mgły.

### 6.3 Cienie chmur na ziemi

**Stan (2026-12-19):** w grze na farmie i łące, zaakceptowany styl chmur `ribbons`. Zamiast funkcji w każdym materiale jeden prostokąt na ekranie mnoży gotowy obraz (punkt świata z bufora głębi), więc działa na wszystkim naraz i daje się wyłączyć.

Wspólna funkcja `cloud_shadow(wp)`: szum rzutowany wzdłuż kierunku słońca i przesuwany wiatrem, mnożony w dzień przez kolor ziemi i propsów. Mapy 400 × 400 m nabierają skali i ruchu, a koszt jest znikomy. W grach z otwartym światem to standard. Ten sam szum powinien rysować chmury na niebie, żeby cień zgadzał się z chmurą.

### 6.4 Zorza i obce niebo

Zasłony zorzy w shaderze nieba (szum 2D, kilka kroków) w noce na Szczytach, w kolorach obcych tej planecie. Wymaga szkicu i decyzji o lore.

### 6.5 AreaLight3D (nowość 4.7)

Prostokątne źródło światła: ekrany i panele robotów, Ruiny Kolonii, świecące ściany kryształów. Droższe od zwykłego światła punktowego, więc oszczędnie i z pomiarem.

## 7. Wydajność: zasady dla GTX 1050

**Zmierzone (2026-12-19):** shader nieba z `TIME` przy domyślnych ustawieniach przelicza całą kostkę odbić co klatkę i kosztuje 1,7-1,9 ms w każdym kadrze. Każde nowe niebo: `Sky.PROCESS_MODE_INCREMENTAL` i kostka 128 albo mniejsza. Szum 3D liczony w shaderze zastępuje `lattice3()` (jeden odczyt tekstury), ale nie tam, gdzie z długiej fali bierze się pochodną: filtr ma 256 stopni i widać schodki.

- **Nakładanie się pikseli to wróg numer jeden** kart mgły, warstw futra i cząsteczek. Widok „Display Overdraw” w oknie 3D edytora pokazuje to od razu.
- **Szum w teksturze 16-bitowej.** Grzybnia liczy szum w shaderze, bo 8-bitowa tekstura dawała schodki. Tekstura `Image.FORMAT_RH` (16 bit) policzona raz przy starcie daje jeden odczyt zamiast kilku haszy i nie ma schodków. Zysk zmierzyć.
- **Detal tylko tam, gdzie go widać.** Zasada z gór (`detail_fog`, wygaszanie przez `fwidth`) powinna obowiązywać każdy nowy efekt.
- **Drogie przebiegi w połowie rozdzielczości** (chmury, SSAO, ewentualny CompositorEffect).
- **Warianty shaderów.** Każda kombinacja `render_mode` to osobny potok. Ubershadery Godota usuwają przycięcia, ale pierwsza kompilacja kosztuje, na co pomaga Shader Baker (1.3).
- **Pomiar.** Visual Profiler w debuggerze pokazuje ms GPU na przebieg. RenderDoc działa z Godotem i daje koszt pojedynczego wywołania rysowania.

## 8. Z branży: jak studia trzymają shadery w ryzach

- **Biblioteka wspólnych funkcji.** W Unrealu to „material functions”, u nas pliki `.gdshaderinc`. Wspólny `common.gdshaderinc` z haszem, szumem, nocą i wiatrem już jest (2026-12-12). Kolejne funkcje (mgła odległości, cień chmur) trafią tam przy pierwszym użyciu.
- **Poziomy jakości.** Jeden `global uniform int quality` i rozgałęzienia w shaderach. Rozgałęzienie po parametrze jest tanie, bo wszystkie piksele idą tą samą drogą. Ustawienia Niskie / Średnie / Wysokie przełączają warstwy futra, iskrzenie i detal mgły.
- **Widoki diagnostyczne.** `global uniform int debug_view` pokazuje maski zamiast koloru: wilgoć, fazę wiatru, mapę śladów, świecenie. Każde studio ma takie widoki, bo bez nich strojenie masek to zgadywanie.
- **Scena do oceny materiałów (look-dev).** Stałe światło dnia i nocy, szara i lustrzana kula, rząd próbek materiałów. Każdy nowy shader ocenia się tam w tych samych warunkach, zanim trafi do biomu. Mamy `tree_lab`, brakuje rzędu kul.

## 9. Od czego zacząć

| # | Co | Gdzie | Co daje graczowi | Praca | Koszt GPU |
|---|---|---|---|---|---|
| 1 | Parametry globalne (noc, wiatr, gracz, mróz) + `common.gdshaderinc` | wszędzie | nic widocznego, fundament | mała | ~0 |
| 2 | AgX + gradacja LUT + test SSAO | wszędzie | duża zmiana nastroju | mała | niski |
| 3 | Farma: mokra gleba, dojrzałość, „pop” wzrostu | baza | czytelność głównej pętli | mała | ~0 |
| 4 | Odginanie roślin + mapa śladów (śnieg, błoto, woda, grzybnia) | wszystkie biomy | „żywy świat” | średnia | niski–średni |
| 5 | Skóra stworzeń ze stanami + błysk na nakładce + rozpad | wyprawy | czytelność walki | średnia | niski |
| 6 | Iskrzenie i lód z głębią | Szczyty, potem Pustynia i Kaniony | dużo za mało | mała | niski |
| 7 | Mgła z shaderem (Grota, koc na bagnie) | las, bagno | klimat, widać strefy | mała–średnia | średni |
| 8 | Skaner dla Codexu | wszędzie | nowa mechanika | średnia | niski |
| 9 | Cienie chmur + chmury warstwowe | otwarte biomy | skala map | mała | niski |
| 10 | Futro z warstw, roje z VAT | stworzenia, Morze Trawy | detal | średnia | średni |

Przy nowych biomach: Jaskinie Lawowe (płynięcie, drgające powietrze), Pływowe Rozlewiska (Gerstner, kaustyki, przypływ), Ruiny Kolonii (fałszywe wnętrza, AreaLight3D).

**Moja rekomendacja:** zacząć od 1 (bez widocznej zmiany, ale każdy następny punkt staje się prostszy), potem 2 i 3 jako szybkie wygrane, potem 4 i 5. Punkty od 2 w górę najpierw jako zrzuty przed i po do akceptacji.

## Źródła (sprawdzone 2026-12-12)

- Godot: [stencil w spatial shaderach (4.7)](https://docs.godotengine.org/en/4.7/tutorials/shaders/shader_reference/spatial_shader.html), [wydanie 4.5 (Shader Baker, SMAA, okluzja odblasków)](https://godotengine.org/releases/4.5/), [wydanie 4.6 (SSR, glow, AgX)](https://godotengine.org/releases/4.6/), [wydanie 4.7 (AreaLight3D, HDR)](https://godotengine.org/releases/4.7/), [Compositor](https://docs.godotengine.org/en/4.7/tutorials/rendering/compositor.html), [mgła wolumetryczna i FogVolume](https://docs.godotengine.org/en/4.7/tutorials/3d/volumetric_fog.html), [parametry globalne i na egzemplarz](https://godotengine.org/article/godot-40-gets-global-and-instance-shader-uniforms), [Advanced post-processing](https://docs.godotengine.org/en/stable/tutorials/shaders/advanced_postprocessing.html), [tysiące ryb w MultiMesh](https://docs.godotengine.org/en/4.7/tutorials/performance/vertex_animation/animating_thousands_of_fish.html), [kolizje cząsteczek](https://docs.godotengine.org/en/4.5/tutorials/3d/particles/collision.html)
- Techniki: [śnieg na dużym terenie w Godocie (80.lv)](https://80.lv/articles/creating-snow-deformation-system-for-large-terrains-in-godot), [GDQuest: efekty interaktywne](https://deepwiki.com/gdquest-demos/godot-shaders/4.2-interactive-effects), [shell texturing w Godocie](https://godotshaders.com/shader/fur-grass-with-shell-texturing/), [dodatek VAT](https://awesome.ecosyste.ms/projects/github.com%2Fantzgames%2Fgodot_vertex_animation_textures_plugin), [impostory oktaedryczne](https://godotengine.org/asset-library/asset/5528), [interior mapping](https://godotengine.org/asset-library/asset/1564), [skaner](https://godotshaders.com/shader/sci-fi-scanner-pulse-godot-4-update/), [chmury: Sunshine Clouds](https://store.godotengine.org/asset/bonkahe/sunshine-clouds/), [Mahamaya](https://forum.godotengine.org/t/mahamaya-sky-shader-a-totally-procedural-and-realtime-sky-shader-for-godot-4/143941), [woda z piana i kaustykami](https://godotshaders.com/shader/stylized-water-for-godot-4-x)
- Branża: [trawa w Ghost of Tsushima (GDC)](https://gdcvault.com/play/1027214/contactUs), [wiatr w Ghost of Tsushima (GDC)](https://gdcvault.com/play/1027350/Blowing-from-the-West-Simulating), [roślinność w Godocie (GodotFest 2025)](https://media.ccc.de/v/godotfest2025-plants-polygons-and-pixels-large-scale-vegetation-rendering-in-godot)
