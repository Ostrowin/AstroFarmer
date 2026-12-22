# Kontrakt postaci

> Każdy nowy wróg potrzebuje też małego czułego punktu na obrażenia krytyczne: [Wrogowie_zasady.md](Wrogowie_zasady.md).

Zasady, które spełnia każdy model postaci i stwora w grze. Plan i uzasadnienie: [Postacie_plan.md](Postacie_plan.md) (etap 3). Sprawdzają je: Blender przed eksportem (`tools/blender/chars/contract.py`) i test `tests/test_characters.gd`. Każde odstępstwo jest wpisane niżej jako wyjątek z datą końca.

Liczby kontraktu (budżety, gniazda, wymagane kości, tolerancje) są w jednym pliku: `tools/blender/chars/contract.json`, który czytają Blender i Godot. Nazwy, rodzice i osie kości: `tools/blender/chars/humanoid_profile.json` (zrzut profilu z Godota: `tests/_dump_humanoid_profile.gd`). Tabele niżej są do czytania; przy rozbieżności rację ma JSON.

Wersja 1, 2026-12-06 (etap 3a), uzupełniona w etapach 3b, 4b i 4c.

## Układ i jednostki

| Pole | Ustalenie |
|---|---|
| Jednostki | 1 = 1 m |
| Przód | w Blenderze -Y, w Godocie +Z (eksport glTF z Y w górę) |
| Lewa strona postaci | +X w Godocie |
| Początek układu | na ziemi pod środkiem ciała; dwunożne stoją stopami na Y = 0 (± 3 cm), nic nie wystaje pod ziemię; latacze też mają początek na ziemi, a ciało w pozie spoczynkowej wisi na wysokości lotu (gra stawia każdy model tak samo) |
| Węzeł korzenia | bez obrotu i skali; skala zawsze w siatce |

## Szkielet

**Nazwy kości z profilu humanoida Godota (`SkeletonProfileHumanoid`)**, żeby animacje z bibliotek (Quaternius UAL i inne) przechodziły przy imporcie bez mapy: `Root`, `Hips`, `Spine`, `Chest`, `UpperChest`, `Neck`, `Head`, `LeftShoulder`, `LeftUpperArm`, `LeftLowerArm`, `LeftHand`, `LeftUpperLeg`, `LeftLowerLeg`, `LeftFoot`, `LeftToes` (i to samo z `Right`), palce `LeftThumbMetacarpal`, `LeftThumbProximal`, `LeftThumbDistal`, `LeftIndexProximal`, `LeftIndexIntermediate`, `LeftIndexDistal` (i dalej `Middle`, `Ring`, `Little`), oczy `LeftEye`, `RightEye`, szczęka `Jaw`.

- **Wymagane dla dwunożnych:** `Hips`, `Spine`, `Chest`, `Neck`, `Head`, bark (`Shoulder`), ramię (`UpperArm`, `LowerArm`, `Hand`) i noga (`UpperLeg`, `LowerLeg`, `Foot`) z obu stron.
- **Zalecane:** `Root`, `UpperChest`, `Toes`, palce (bez palców trzymane przedmioty obracają się źle przy animacjach z bibliotek; test 2026-12-05). Oczy i szczęka, gdy postać ma twarz.
- **Poza spoczynkowa: T** (ramiona poziomo), stopy równolegle, przodem do +Z. Model w pozie A potrzebuje przy imporcie poprawki sylwetki (`fix_silhouette`).
- **Osie kości dokładnie jak w pozie referencyjnej profilu** (budowniczy `tools/blender/chars/skeleton.py` bierze je z `humanoid_profile.json`): +Y wzdłuż kości, a obrót o dodatni kąt wokół +X przesuwa koniec kości w stronę jej osi Z, czyli zgina staw jak skurcz mięśnia: udo do przodu, kolano do tyłu, stopa palcami w górę, łokieć do przodu, ramię w dół, kręgosłup i szyja do przodu, palce do dłoni. Stopa leży poziomo do przodu (jak w profilu), a palce stopy zaczynają się niżej, w nasadzie palców. Walidator sprawdza osie X i Y każdej kości (tolerancja w JSON). Przy takich osiach opcja importu „Overwrite Axis” niczego nie zmienia (sprawdzone na surowym GLB manekina: 0,000°).
- **Armatura w Blenderze nazywa się `Rig`** (po imporcie: `Rig/Skeleton3D`, potem `%GeneralSkeleton`).
- **Kości dodatkowe** (sprężyste, mechaniczne) mają przedrostek: `Spring_<Nazwa>_<nr>` (łańcuchy od nasady, oś Y w stronę następnej kości, np. `Spring_Backpack_01`, `Spring_Hat_01`, `Spring_Hose_01`), `Mech_<Nazwa>` (sztywne części ruchome, np. żuchwa stwora). Gra rozpoznaje je po przedrostku.
- **Nie-humanoidy** (tocznik, promienisty, trójnóg...): własny profil typu ciała (`SkeletonProfile`) z nazwami w tym samym stylu (`Body`, `Limb1_Upper`...). Profil każdego typu dopisujemy tu przy pierwszym stworze tego typu.
- **Starsze modele z innymi nazwami** dostają mapę na profil w kodzie postaci (słownik `BONES`: nazwa z profilu → nazwa w modelu). Gra zawsze pyta o kość nazwą z profilu.
- **Wagi skóry:** ciało z wag liczonych z odległości od kości (z listą kości dla części ciała) i wygładzonych (`tools/blender/chars/skin.py`). Części leżące na ciele (szelki, łaty, guziki, szwy, pas) dostają wagi najbliższego punktu ciała (`transfer_weights`), więc ruszają się z tkaniną. Sztywne na jednej kości są tylko części naprawdę sztywne (hełm, gadżety na nadgarstkach) i części na kościach sprężystych.
- **Pacha:** bok tułowia pod stawem barkowym nie ma wag ramienia ani barku (`skin.move_weights`, przechodzą na `UpperChest`). Model stoi w pozie T, a gra opuszcza ręce; przy mieszaniu pozycji (skinning liniowy) wierzchołek z częścią wagi ramienia wychodzi wtedy na zewnątrz i przebija to, co na nim leży (farmer v2: koszula przez szelkę plecaka). Ramię chowa się w tułowiu.
- **Jedna siatka:** części postaci połączone w jedną siatkę, jedna powierzchnia na materiał.

## Gniazda

Punkty zaczepienia to puste węzły `Socket_<Nazwa>` przypięte w Blenderze do kości. Po imporcie Godot zamienia je na dzieci `BoneAttachment3D`. Kod pyta o gniazdo nazwą (`CharacterVisual.socket(&"HandR")`), nigdy o współrzędne.

| Gniazdo | Kość | Do czego |
|---|---|---|
| `Socket_HandR`, `Socket_HandL` | `RightHand`, `LeftHand` | trzymany przedmiot, wylot pistoletu |
| `Socket_Head` | `Head` | czubek głowy: kapelusz, dymek, znacznik |
| `Socket_Lamp` | `Head` | latarka na hełmie |
| `Socket_Back` | `UpperChest` (bez niej `Chest`) | plecak, ładunek |
| `Socket_Mouth` | `Head` albo `Jaw` | stwory: atak, efekty |
| `Socket_WeakSpot` | dowolna | stwory: słaby punkt (oczy Bogmawa) |

## Materiały i kolor

- Kolor w wierzchołkach (atrybut `Col`, kolor liniowy) mnoży kolor każdego materiału postaci; alfa koloru to maska świecenia. Części, które mają pokazać sam kolor materiału (skorupa hełmu, wizjer, słoma, blask), mają w wierzchołkach biel. Dzięki temu wiele kolorów mieści się w jednym materiale (farmer v2: tkanina i twarde części), a ślady zużycia (brud, kurz, wytarcia) są za darmo.
- Importer glTF Godota włącza kolor z wierzchołków niekonsekwentnie, więc włącza go skrypt po imporcie (`tests/char_post_import.gd`) we wszystkich materiałach postaci.
- Materiały rozpoznawane po nazwie (przedrostek modelu, np. `PL_` farmer). Dziś cieniowanie nakłada autoload `Stylize` (stary wygląd); docelowy wygląd określa [Styl_graficzny.md](Styl_graficzny.md), sposób wdrożenia jeszcze nieustalony.
- Świecenie: materiał z emisją albo maska w alfie; świeci to, co ma znaczenie w grze (zasady wyglądu v2).
- **Części w UV2:** drugi kanał UV (`Parts` w Blenderze, `TEXCOORD_1` w glTF, UV2 w Godocie) ma w x numer części ubrania, które gra może przemalować bez osobnego materiału; 0 = reszta. Farmer: 1 ogrodniczki (ciało, napierśnik, szelki, mankiety, łaty), 2 buty (`farmer.PART_*` w Blenderze, `Player.PART_*` w grze). Użycie: woderki z Bagien Mgieł (`Player.set_waders`: trójkąty części 1 i 2 idą do osobnej powierzchni z gumą). Plamy farby z `Stylize` liczą UV2 trójplanarnie z położenia, więc kanał w siatce jest wolny. Każda siatka ma przed złączeniem te same dwa kanały (`UVMap`, `Parts`), więc `Parts` jest zawsze drugi.

## Animacje

- W miejscu: postać przesuwa gra, a prędkość odtwarzania dopasowuje się do prędkości ruchu.
- Nazwy wspólne dla typu ciała: `Idle`, `Walk`, `Run`, `Sprint`, `Jump`, `Dash`, `Attack`, `Hit`, `Stunned`, `Death`, plus własne gatunku. Przyrostek `_Loop` w pliku źródłowym = zapętlona; import Godota obcina go i sam zapętla.
- 30 kl./s w plikach z bibliotek, 24 kl./s w animacjach liczonych w Blenderze (farmer v1).
- Skrypty postaci nie obracają części modelu same; mówią `CharacterVisual`, co ma się dziać.
- Animacje z bibliotek dołącza `CharacterVisual.libraries` (np. cała biblioteka UAL). Ścieżki `%GeneralSkeleton:<kość>` trafiają w każdy model z kontraktu, a ruch bioder przelicza się na wzrost postaci (import: `normalize_position_tracks`).
- Ruch po animacji robią modyfikatory szkieletu w `CharacterVisual`, w tej kolejności: warstwy ciała (`BodyLayers`: pochylenie z przyspieszenia, oddech po wysiłku, przysiad po lądowaniu), stopy na terenie (`FootPlanter`: teren, długość kroku, pochylenie całego ciała wokół stóp, stopy w miejscu z krokami przy obrocie), patrzenie (`LookAtModifier3D` na szyi i głowie), kości sprężyste (`SpringBoneSimulator3D`). Godot po każdej klatce przywraca pozę z animacji; pozę końcową widać w `Skeleton3D.skeleton_updated` i w gniazdach (`BoneAttachment3D`).
- **Klipy kroku** (`Walk`, `Run`, `Sprint` i podobne) mają dla każdego modelu dwie liczby w kodzie postaci, sprawdzane testem (`tests/clip_measure.gd`): prędkość, przy której klip nie ślizga stóp (średnia prędkość nasady palców opartej stopy), i fazę, w której lewa stopa jest najdalej z przodu (znacznik synchronizacji). Gra dobiera klip do prędkości, różnicę dzieli między szybkość odtwarzania i długość kroku, a przejście między cyklami zaczyna nowy klip w tej samej fazie kroku (`CharacterVisual.sync`).
- Siedzenie w pojeździe: klip (`CharacterVisual.seat_state`), model podniesiony tak, żeby biodra były na wysokości z pozy spoczynkowej (miejsca w pojazdach liczone od bioder stojącej postaci).
- **Własne klipy** (bieg w ośmiu kierunkach, chód, start, stop): przepisy w `tools/blender/farmer_clips.py`, generator kroku i zapis w `tools/blender/chars/anim.py`, wynik `art/models/anims/farmer_clips.glb` (sam szkielet z kontraktu i klipy, 60 klatek na sekundę; opcje importu z `tests/_setup_char_imports.tscn`). Klipy jednego rodzaju (kierunki biegu) mają ten sam czas i fazę, żeby dało się je mieszać (`CharacterVisual.spaces`: stan z kilku klipów mieszanych po kierunku ruchu względem przodu modelu).
- **Filtr akcji** na części ciała bierze ścieżki z klipu tej akcji (`CharacterVisual._bone_paths`), bo Godot porównuje je napis w napis. Akcja może mieć pozę trzymaną pod spodem (`hold`), a tułów celuje niezależnie od miednicy (`CharacterVisual.set_aim`).
- Zasobów (bibliotek animacji, scen) nie trzymamy w zmiennych statycznych skryptów: Godot 4.7 zwalnia je przy wyjściu po zamknięciu systemu zasobów i proces się wywraca. Pamięć podręczną daje `load()`.

## Import w Godocie

Każdy model w `art/models/chars/` ma te same opcje importu (`tests/_setup_char_imports.tscn`, kod: `tests/char_import.gd`): mapa kości 1:1 do profilu (`art/models/chars/humanoid_bone_map.tres`), szkielet przemianowany na `GeneralSkeleton` z unikalną nazwą, osie z profilu (Overwrite Axis), pozycje bioder w animacjach względem wzrostu, ścieżki kości spoza mapy usunięte, skrypt po imporcie `tests/char_post_import.gd` (kolor w wierzchołkach). Po nowym modelu: `--import`, ta scena, `--import`.

## Budżety (pomiar z etapu 0)

| Klasa | Trójkąty | Materiały | Kości |
|---|---|---|---|
| zwykły stwór (`creature`) | do 12 tys. | do 4 | do 40 |
| ludek, NPC (`npc`) | do 15 tys. | do 5 | do 70 (z palcami) |
| farmer (`farmer`) | do 40 tys. (bohater: zawsze w kadrze, z bliska, jeden) | do 8 | do 80 (z palcami i kośćmi sprężystymi) |
| boss (`boss`) | do 40 tys. | do 8 | do 80 |

Materiały liczone jako powierzchnie siatek. Odległe poziomy szczegółów liczy Godot. Najwięcej kosztują materiały: każdy to 2 wywołania rysowania na postać (kolor i cień), a postaci ze szkieletem silnik nie łączy w jedno wywołanie.

## Pliki i eksport

- Model: `art/models/chars/<klasa>/<gatunek>_<wariant>.glb`, gdzie klasa to klasa budżetu: `creature`, `npc`, `farmer`, `boss` (z niej walidator bierze budżet). Źródło: skrypt w `tools/blender/` korzystający z biblioteki `tools/blender/chars/`. Pliki `.glb` i `.blend` to wynik; nie poprawiamy ich ręcznie.
- Eksport glTF (`tools/blender/chars/export.py`): GLB, Y w górę, kolor wierzchołków `Col`; animacje ze ścieżek NLA tylko dla postaci z własnymi animacjami (postać na animacjach z bibliotek eksportuje sam model z gniazdami).
- Przed eksportem `contract.require()` sprawdza model w Blenderze (nazwy, wymagane kości, osie, poza T, transformacje obiektów, każdy wierzchołek przypięty do kości, podłoga, budżet, gniazda) i przy błędzie przerywa skrypt.
- Pula wariantów z generatora: plik na wariant + manifest JSON z wersją generatora.

## Walidator

`tests/test_characters.gd` sprawdza każdy `.glb` w `art/models/chars/` (sam go znajduje) i starsze modele z listy wyjątków. Kody problemów:

| Kod | Co sprawdza |
|---|---|
| `no_skeleton` | dokładnie jeden `Skeleton3D` |
| `names` | każda kość ma nazwę z profilu albo przedrostek `Spring_` lub `Mech_`; model z mapą nazw zawsze dostaje ten kod |
| `map` | mapa starszego modelu: klucze z profilu, wartości istnieją w szkielecie |
| `required` | wymagane kości dwunożnych |
| `rest_pose` | poza T: ramię od barku do łokcia poziomo (lewe w stronę +X, prawe w stronę -X) |
| `facing` | lewe udo po stronie +X, stopa w stronę +Z |
| `bone_axes` | kość wskazana w profilu jako koniec leży na osi +Y kości-rodzica |
| `bone_roll` | osie X i Y każdej kości jak w pozie referencyjnej profilu |
| `ground`, `below_ground` | dół siatki na Y = 0 (dwunożne), nic poniżej -3 cm (wszystkie) |
| `root_transform` | korzeń i jego dzieci bez obrotu i skali |
| `sockets` | gniazda z listy, każde w `BoneAttachment3D` |
| `import` | szkielet po imporcie to `%GeneralSkeleton` (opcje importu postaci) |
| `vertex_color` | każdy materiał mnoży kolor przez kolor z wierzchołków (skrypt po imporcie) |
| `location` | plik w `art/models/chars/<klasa>/` ze znaną klasą |
| `tris`, `materials`, `bones` | budżet klasy |

Wyjątek, który przestał być potrzebny, też jest błędem testu: usuwamy go z listy w teście i z tabeli niżej.

## Wyjątki (do usunięcia)

| Model | Odstępstwo | Do kiedy |
|---|---|---|
| `art/models/player.glb` (farmer v1) | `names` (mapa `PlayerAnimatorV1.BONES`), `rest_pose` (poza A), `bone_roll` (osie z Blendera, inaczej skręcone dłonie), `materials` (20), `location` (poza `art/models/chars/`); poza tym 20 kości bez `UpperChest` i palców, bez gniazd (zalecane, nie wymagane), bez części w UV2 (woderki na osobnych materiałach). W grze już tylko do porównania (F7) | etap 4d (usunięcie razem z `PlayerAnimatorV1`) |
| stwory etapów 0–1 | bez szkieletu albo z własnymi nazwami, części obracane w skryptach | wymiana w etapach 5–8 |
