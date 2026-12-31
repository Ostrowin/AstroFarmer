# Dźwięki do dodania

Lista efektów dźwiękowych, których w grze brakuje albo które gra zastępuje innym dźwiękiem. Nagrania robi autor (ElevenLabs, Suno). Agenci tylko **uzupełniają tę listę**.

Muzyka jest osobno: [Muzyka_zamowienia.md](Muzyka_zamowienia.md).

## Zasady dla agentów

1. **Dodajesz albo zmieniasz coś, co powinno brzmieć?** Sprawdź, czy ma własny dźwięk. Jeśli nie, dopisz wiersz do tabeli swojej krainy w tym samym zadaniu.
2. **W kodzie podepnij dźwięk zastępczy**, który już jest w `audio/sfx/` (np. `Sfx.play(&"roar", pozycja)`), i wpisz go w kolumnie „Teraz gra”. Gdy nic nie pasuje, wpisz „cisza”.
3. **Nie twórz, nie ściągaj i nie miksuj dźwięków.**
4. **Opisz, co słychać, a nie tylko nazwę:** materiał, wielkość, nastrój, długość. Z tego opisu autor zrobi nagranie. Stwory i rośliny są obce, więc nie „ryk lwa”.
5. **Ważna informacja z dźwięku musi być też widoczna** (zapowiedź ataku, nadchodząca woda).
6. **Usuwasz stwora albo rzecz?** Usuń też jej wiersze. Zmieniasz sposób działania? Popraw opis.
7. Zmieniaj tylko tabelę swojej krainy. Gdy autor doda nagranie, wiersz przechodzi do „Zrobione” z nazwą zdarzenia w `audio/sfx/`.

**Kolumny:** *Dźwięk* to krótka nazwa. *Co słychać* to opis dla autora. *Kiedy* mówi, co go wywołuje. *Teraz gra* to dźwięk zastępczy. *Rodzaj*: **krótki**, **pętla** albo **tło**; „3D” znaczy, że słychać go z miejsca w świecie.

> Listę startową zebrał 2026-12-22 Zarządca Poziomami ze starych zamówień i z kodu gry. Kolumna „Teraz gra” pochodzi z kodu albo z zamówień. Opisy w tabeli Frost Peaks to propozycje, poprawi je agent krainy, gdy przyjdzie jego kolej.

## Wspólne: farmer, walka, wyprawa

| Dźwięk | Co słychać | Kiedy | Teraz gra | Rodzaj |
|---|---|---|---|---|
| Nowy poziom Danger | krótki, niepokojący sygnał, np. niski róg albo dziwny akord, 1–2 s; nie może męczyć, bo wraca co 5 minut | co 5 minut wyprawy, gdy rośnie poziom Danger | `alarm` | krótki |
| Bronie z laboratorium walki | osobny strzał i trafienie dla każdej broni, która wejdzie do gry | strzał, trafienie, wybuch | `shot`, `throw`, `boom`, `snap`, `harvest` | krótki, 3D |

## Farma

| Dźwięk | Co słychać | Kiedy | Teraz gra | Rodzaj |
|---|---|---|---|---|
| Dron: lot | cichy szum małego silniczka | dron w powietrzu | cisza | pętla, 3D |
| Dron: podlewanie | drobny, miękki prysznic | podlewanie grządki | `water` | krótki, 3D |
| Dron: tankowanie | bulgot napełniania | przy zbiorniku | `fill` | krótki, 3D |
| Właz rakiety | ciężka, okrągła klapa odchyla się i miękko uderza o lądowisko, z krótkim syknięciem powietrza, ok. 0,5 s | farmer wysiada po lądowaniu | `craft` | krótki, 3D |
| Boomshroom się rozchyla | grube, mięsiste płaty odklejają się z trzaskiem, pod nimi narastający syk żaru, ok. 1 s | farmer podchodzi do dojrzałego grzyba, tuż przed wybuchem | `snap` | krótki, 3D |
| Źródło: kropla | wielka, ciężka kropla spada do glinianej misy z wodą, dźwięczne „plum” z krótkim pogłosem, co kilka sekund, kilka wersji | przy źródle obok domu | cisza | pętla, 3D |
| Napełnianie w źródle i jeziorze | konewka zanurza się w wodzie, gruby bulgot, ok. 1 s | napełnianie konewki | `fill` | krótki, 3D |
| Brzeg jeziora | spokojne, małe fale obmywają piasek, szeroko i cicho, bez szwu, 15–30 s | na plaży nad jeziorem, cichnie z odległością | cisza | pętla, 3D |
| Kroki w płytkiej wodzie | miękkie chlupnięcie buta, woda po kostki, kilka wersji | farmer wchodzi w wodę przy brzegu | zwykłe kroki | krótki, 3D |
| Portal bramy | cichy, miękki szum wiru z niskim, ciepłym pomrukiem, bez szwu, 6–10 s | przy bramie wypraw | cisza | pętla, 3D |
| Wiatr w trawie | delikatny wiatr bez szwu, 20–40 s | tło dnia i nocy, także na łące | brak tej warstwy | tło |

## Łąka

Na razie brak wpisów poza wiatrem w trawie z tabeli „Farma”. Uzupełni agent łąki, zwłaszcza własne głosy stworzeń.

## Bagna Mgieł

| Dźwięk | Co słychać | Kiedy | Teraz gra | Rodzaj |
|---|---|---|---|---|
| Tło bagna, dzień | odległe głosy stworów, bzyczenie, plusk, bulgot gazu, wiatr w trzcinach, 30–60 s | dzień | tło łąki | tło |
| Tło bagna, noc | rzadsze nawoływania, kapanie, cisza nad wodą, 30–60 s | noc | tło łąki | tło |
| Kroki w płyciźnie | lekki chlupot, kilka wersji | chodzenie po płytkiej wodzie | kroki po trawie | krótki |
| Brodzenie | ciężki, powolny chlupot | głębsza woda | kroki po trawie | krótki |
| Wynurzenie z wody | bąble, potem plusk | stwór wychodzi z wody | `water`, `fill` | krótki, 3D |
| Pijawki | mlaśnięcie przyssania i odpadnięcia | atak roju | `bite` | krótki, 3D |
| Razorwing: lot | suche bzyczenie skrzydeł | lot | cisza | pętla, 3D |
| Razorwing: cięcie | bzyczenie rośnie w górę (ok. 0,5 s), potem szybki, ostry świst | zawis przed atakiem i atak | `bite` | krótki, 3D |
| Puffer Frog: sus | ciężkie, mokre plaśnięcie dużego worka | skok | `step_soil` | krótki, 3D |
| Puffer Frog: nadymanie | napinająca się skóra i bulgot, coraz wyżej, ok. 1 s | zapowiedź | `stun` | krótki, 3D |
| Toksyczna chmura | mokre pęknięcie, potem długi syk gazu, ok. 4 s | chmura | `boom` | krótki, 3D |
| Stilt Shoebill: atak | suchy klekot, potem ciężkie uderzenie | zapowiedź i dziobnięcie | `snap`, `bite` | krótki, 3D |
| Stilt Shoebill: ucieczka | chrapliwy, urwany okrzyk i kilka ciężkich machnięć, ok. 1,5 s | spłoszony strzałem odlatuje | `roar` | krótki, 3D |
| Bog Basilisk: atak | syk i mokre, szybkie kłapnięcie | ugryzienie | `bite` | krótki, 3D |
| Bog Basilisk: bieg | drobne, bardzo szybkie plaskanie po wodzie | bieg | cisza | pętla, 3D |
| Bog Basilisk: spojrzenie | niski, drżący ton, który lekko „ciągnie” w dół | gracz patrzy mu w oczy i zwalnia | cisza | pętla |
| Bog Iron | ręka szukająca w mule | wydobycie spod wody | `water` | krótki |
| Bonepicker: krzyk | ochrypły, suchy krzyk | przebudzenie, zapowiedź nurkowania | `roar` | krótki, 3D |
| Bonepicker: nurkowanie | narastający świst | nurkowanie | `roar` (sam krzyk) | krótki, 3D |
| Bonepicker: skrzydła | łopot ciężkich skrzydeł z falą powietrza | start, bicie skrzydłami | `dash` | krótki, 3D |
| Bonepicker: lądowanie i śmierć | ciężkie uderzenie, szelest piór; przy śmierci długi, gasnący skrzek | początek fazy 2, pokonanie | `roar` (lądowanie), `death` (śmierć) | krótki, 3D |
| Gniazdo oddaje łupy | trzask gałęzi i grzechot wypadających rzeczy | po pokonaniu Bonepickera | cisza | krótki, 3D |
| Bonepicker: kradzież | brzęk i szelest z plecaka | kradzież | cisza | krótki |
| Rzucona kość | klekot w locie i rozbicie | rzut, trafienie | `throw` | krótki, 3D |
| Bogmaw: ryk | głęboki, mokry ryk z falą | przebudzenie, wyskok, ryk | `roar` | krótki, 3D |
| Bogmaw: paszcza | ciężkie kłapnięcie, mlaśnięcie chwytu | atak | `bite` | krótki, 3D |
| Bogmaw: pod błotem | bulgot, który krąży wokół gracza | krążenie pod powierzchnią | cisza | pętla, 3D |
| Bogmaw: fala ryku | niski pomruk, który przesuwa się po ziemi, ok. 2 s | fala po ryku | cisza | krótki, 3D |
| Bogmaw: szarpanie | mokre szarpnięcie, przy uwolnieniu głośne mlaśnięcie | dash w paszczy | `dash` (sam dash gracza) | krótki, 3D |
| Bogmaw: złapany | zaskoczony, stłumiony skowyt | Snapper łapie go przy wyskoku | `stun` | krótki, 3D |
| Bogmaw: śmierć | długi, gasnący bulgot i wielki plusk | pokonanie | `death` | krótki, 3D |
| Błotna wysepka | ssanie błota przy tonięciu, bulgot przy wynurzeniu | faza 2 Bogmawa | cisza | krótki, 3D |
| Bogmaw: wybrzuszenie | narastający bulgot błota | przed wyskokiem | `boom` | krótki, 3D |
| Bogmaw: zanurzenie | ciężki plusk | koniec ataku | cisza | krótki, 3D |
| Bańki gazu | pojedyncze bulgoty | na wodzie | cisza | krótki, 3D |
| Zatopiona skrzynia | mokry zgrzyt wieka i bąble | otwarcie skrzyni | `water` | krótki, 3D |
| Tęczowy kożuch | cichutkie, szklane migotanie | blisko Bog Iron | cisza | pętla, 3D |
| Blizny olbrzyma | głęboki, wolny puls, jak uśpione serce | noc, blisko pnia | cisza | pętla, 3D |
| Olbrzym: konary | niskie, powolne trzeszczenie ogromnego drewna | na konarach i pod nimi | cisza | tło, 3D |
| Kroki po korzeniu i hubie | miękki, głuchy stuk po drewnie i mchu | chodzenie po olbrzymie | kroki po trawie | krótki |
| Kurhan | wiatr gwiżdżący między żebrami | na Kościanym Kurhanie | cisza | pętla, 3D |
| Ogniki | cichy, ciepły szum | blisko ognika | cisza | pętla, 3D |
| Martwe pnie | skrzypienie starego drewna | na wietrze | cisza | krótki, 3D |

## Grzybowy Las

| Dźwięk | Co słychać | Kiedy | Teraz gra | Rodzaj |
|---|---|---|---|---|
| Tło lasu, dzień | wilgotna cisza, kapanie, skrzypienie olbrzymów jak stare statki, 30–60 s | dzień | tło łąki | tło |
| Tło lasu, noc | to samo, rzadsze i głębsze | noc | tło łąki | tło |
| Tło jaskini | głuche kapanie z długim echem, niski szum powietrza, 20–40 s | w zwykłej jaskini | tło łąki | tło |
| Tło Groty Zarodników | gęsta, duszna cisza, drobne szepczące trzaski, powolny oddech, 20–40 s | w Grocie Zarodników | tło łąki | tło |
| Tło pajęczego obszaru | cisza, ciche skrzypienie napiętych nici, daleki stukot szczudeł, 20–40 s | gracz wchodzi między sieci w lesie | tło lasu | tło |
| Spindler: pobudka | suchy, narastający stukot szczudeł i napięcie jedwabnej szpuli, ok. 1 s | zauważa gracza | `roar` | krótki, 3D |
| Spindler: kroki | lekki, nierówny stuk twardych szpiców o miękką ziemię | chodzi | cisza | krótki, 3D, kilka wersji |
| Spindler: zamach | skrzypienie napinanej liny, rośnie przez 0,8 s | szczudło w górze, czerwony krąg na ziemi | `dash` | krótki, 3D |
| Spindler: uderzenie | ostre wbicie grubego kolca w wilgotną ziemię | cios, szczudło grzęźnie | `snap` | krótki, 3D |
| Wielkie pająki: śmierć | trzask łamanych szczudeł i miękkie osunięcie zwoju jedwabiu | pokonanie Spindlera albo Królowej | `death` | krótki, 3D |
| Królowa: wisi | powolne skrzypienie ciężkiego kokonu na niciach, w środku głuchy puls | śpi nad obszarem | cisza | pętla, 3D |
| Królowa: przebudzenie | drżenie i szelest fałd, potem niski, obcy jęk z wnętrza, ok. 1,1 s | gracz podszedł albo strzelił | `roar` | krótki, 3D |
| Królowa: zerwanie nici | kilka grubych strun pęka naraz | kokon spada | `snap` | krótki, 3D |
| Królowa: fałdy | ciężki, mokry szelest rozchylanej zasłony | otwiera się i zamyka | cisza | krótki, 3D |
| Królowa: kroki | głęboki stuk olbrzymich kolców, czuć ciężar | chodzi | cisza | krótki, 3D, kilka wersji |
| Królowa: zamach ramieniem | długie, narastające skrzypienie i świst | ramię w górze, czerwony krąg | `dash` | krótki, 3D |
| Królowa: uderzenie ramieniem | potężne wbicie kolca, sypie się ziemia | trzy ciosy z rzędu | `snap` | krótki, 3D |
| Królowa: nici, ślad | cienkie, drżące struny, coraz wyżej, 1 s | na ziemi czerwone linie | `throw` | krótki, 3D |
| Królowa: nici, jedwab | nagłe naprężenie wielu strun naraz | linie zmieniają się w jedwab | `snap` | krótki, 3D |
| Królowa: struny, drżenie | wiele grubych strun nad głową drży coraz szybciej i wyżej, 1,5 s | nici czerwienieją, na ziemi czerwone pasy | `throw` | krótki, 3D |
| Królowa: struny, sygnał | jedno krótkie, ostre szarpnięcie i cisza; gracz ma je rozpoznać bez patrzenia, 0,15 s | Królowa zastyga tuż przed uderzeniem | `snap` | krótki, 3D |
| Królowa: struny, uderzenie | ciężkie liny spadają naraz na ziemię, niski pomruk | nici spadają na pasy | `boom` | krótki, 3D |
| Królowa: kosa, zapowiedź | ciężkie ramię szoruje po ziemi, a napięcie rośnie, 1,2 s | ramię w bok, czerwone koło ze strzałkami | `dash` | krótki, 3D |
| Królowa: kosa, sygnał | krótki, suchy trzask stawu, inny niż przy strunach, 0,15 s | Królowa zastyga tuż przed obrotem | `snap` | krótki, 3D |
| Królowa: kosa, obrót | niski, szeroki świst, który okrąża gracza, 1,5 s | ramię zamiata dookoła | `throw` | krótki, 3D |
| Królowa: kokon, zapowiedź | szybkie, mokre nawijanie jedwabiu na kłębek, coraz ciaśniej, 1,3 s | czerwony pas idzie za graczem | `throw` | krótki, 3D |
| Królowa: kokon, sygnał | krótkie, ostre naciągnięcie jednej grubej liny, inne niż przy strunach i kosie, 0,15 s | Królowa zastyga tuż przed strzałem | `snap` | krótki, 3D |
| Królowa: kokon, strzał | niski świst grubej liny | nić leci środkiem pasa | `dash` | krótki, 3D |
| Królowa: kokon, pudło | tępe wbicie w ziemię i drżenie napiętej liny | nić mija gracza | `snap` | krótki, 3D |
| Królowa: kokon, złapanie | miękkie, szybkie owinięcie i szarpnięcie | trzy zwoje na farmerze | `snap` | krótki, 3D |
| Królowa: kokon, ciągnięcie | szuranie po ziemi i trzeszcząca lina, coraz głośniej, do 2,5 s | farmer jedzie do Królowej | cisza | pętla, 3D |
| Królowa: kokon, zerwanie zwoju | suche darcie jedwabiu, każde następne wyższe | każdy dash w kokonie | `snap` | krótki, 3D, trzy wersje |
| Królowa: kokon, cios na końcu | ciężkie uderzenie ramieniem z bliska | gracz się nie wyrwał | `boom` | krótki, 3D |
| Królowa: w górę | szybkie nawijanie liny i łopot fałd | wciąga się nad gracza | `dash` | krótki, 3D |
| Królowa: spadek | ogromne, miękkie uderzenie i podmuch | spada na ziemię | `boom` | krótki, 3D |
| Kroki w jaskini | te same kroki, ale z krótkim, mokrym echem od skał | farmer idzie w nowej jaskini | zwykłe kroki | krótki, kilka wersji |
| Kroki po miękkiej ziemi | stłumione, wilgotne ugięcie jak po gąbce, kilka wersji | chodzenie po lesie | kroki po trawie | krótki |
| Kroki po Shelfcapie | sprężysty, głuchy stuk po grubym kapeluszu | wchodzenie po półkach | kroki po trawie | krótki |
| Fala w grzybni | cichutkie, szklane mrowienie, które przebiega obok | fala światła z serca grzybni, blisko gracza | cisza | krótki, 3D |
| Kokon: wzrost | miękkie przebijanie ziemi i szelest nitek, wyraźnie z kierunku, ok. 1,5 s | kokon wyrasta i drży | `plant` | krótki, 3D |
| Kokon: pęknięcie | mokre rozdarcie włókien | stwór wychodzi | `snap` | krótki, 3D |
| Sporebat (tylko arena walki, niepilne): lot | miękki trzepot błoniastych skrzydeł | krążenie nad graczem | cisza | pętla, 3D |
| Sporebat: zapowiedź | cienki, drżący pisk, który rośnie | zawis przed nurkowaniem | `bite` | krótki, 3D |
| Sporebat: nurkowanie | krótki świst w dół | nurkowanie | cisza | krótki, 3D |
| Sporebat: śmierć | urwany pisk i miękkie pacnięcie | pokonanie | cisza | krótki, 3D |
| Rotling: bieg | szybkie, miękkie plaskanie i chlupot w środku | bieg do gracza | cisza | pętla, 3D |
| Rotling: ugryzienie | krótki bulgot przy podskoku, potem mokre kłapnięcie | zapowiedź i trafienie | `bite` (tylko trafienie) | krótki, 3D |
| Pęknięcie narośli | mokre „puf” i drobny syk zarodników | śmierć Rotlinga i Rot Thornbacka | `boom` | krótki, 3D |
| Spore Tick: chód | ciężki, suchy chrobot po skale | ruch, także po ścianach | cisza | pętla, 3D |
| Spore Tick: przysiad | napinane, trzeszczące odnóża i narastający syk, 0,8 s | wielki kleszcz szykuje skok, czerwony krąg na ziemi | `bite` | krótki, 3D |
| Spore Tick: skok | mocne odbicie i świst ciężkiego ciała | skok w krąg | `dash` | krótki, 3D |
| Spore Tick: lądowanie | ciężkie, miękkie uderzenie w ziemię i syk zarodników | koniec skoku | `snap` | krótki, 3D |
| Spore Tick: śmierć | pęknięcie dużego worka i pył | pokonanie | cisza | krótki, 3D |
| Rot Thornback: zapowiedź | chrapliwy wdech i drapanie ziemi, ok. 0,8 s | przed szarżą | `roar` | krótki, 3D |
| Rot Thornback: szarża | ciężki, szybki tętent po miękkiej ziemi | szarża | cisza | pętla, 3D |
| Rot Thornback: zmęczenie | mokre, ciężkie sapanie | po szarży, dobry moment na strzał | cisza | krótki, 3D |
| Hammer Cap: zamach | narastające skrzypienie napiętego trzonu | odchylenie, spód świeci na bursztynowo | cisza | krótki, 3D |
| Hammer Cap: uderzenie | tępe, ciężkie uderzenie wielkiego kapelusza, potem niska fala po ziemi | uderzenie w dno kanionu | `boom` | krótki, 3D |
| Rot Shepherd: przebudzenie | długi, chory wdech i głęboki pomruk | wejście na Polanę | `roar` | krótki, 3D |
| Rot Shepherd: kostur | świst grubego kija i głuche trafienie | cios z bliska | cisza | krótki, 3D |
| Rot Shepherd: przywołanie | stuknięcie kosturem i szelest nitek pod ziemią | nowy kokon | `plant` | krótki, 3D |
| Rot Shepherd: zapowiedź pierścienia | drżący, narastający ton zarodni, ok. 1,2 s | unosi kostur, słaby punkt świeci | cisza | krótki, 3D |
| Rot Shepherd: pierścień | uderzenie w ziemię i syk, który oddala się na boki | pierścień zgnilizny | `boom` | krótki, 3D |
| Rot Shepherd: śmierć | gasnące westchnienie i osypujące się włókna | pokonanie | `boom` | krótki, 3D |
| Polana się oczyszcza | zgnilizna cofa się z szelestem, wraca ciepły, jasny ton, ok. 4 s | po pokonaniu Pasterza | cisza | krótki |
| The Puffking: sen | wolny, głęboki oddech wielkiego worka | śpi na arenie | cisza | pętla, 3D |
| The Puffking: przebudzenie | głęboki, dudniący ryk z pustego wnętrza | wejście na arenę | `roar` | krótki, 3D |
| The Puffking: przysiad | skrzypienie naciąganej skóry i warkot, ok. 0,7 s | przed toczeniem | cisza | krótki, 3D |
| The Puffking: toczenie | ciężki, miękki łoskot ogromnej kuli | toczy się na gracza | `roar` (tylko na starcie) | pętla, 3D |
| The Puffking: wdech | świszczące nabieranie powietrza, coraz wyżej, ok. 1 s | otwory rozbłyskują, słaby punkt | cisza | krótki, 3D |
| The Puffking: chmura | potężne, miękkie „puff” i długi syk zarodników | wydmuchuje chmurę | `boom` | krótki, 3D |
| The Puffking: pęknięcie | rozdarcie wielkiej skóry i trzy odskakujące plaśnięcia | początek fazy 2 | `boom` | krótki, 3D |
| Puffling: pogoń | szybkie, gumowe podskoki i złośliwe posapywanie | goni gracza | cisza | pętla, 3D |
| Puffling: wybuch | krótkie, suche „puf” z pyłem, wyższe niż u Puffkinga | wybuch przy dotyku lub po trafieniu | `boom` | krótki, 3D |
| Halucynacje | dźwięki lasu odpływają, wchodzi falujący, rozstrojony ton | obraz zaczyna falować | cisza | pętla |
| Fałszywa znajdźka | odwrócony, rozmywający się dzwonek | podniesienie złudzenia, „Not real” | `deny` | krótki |
| Fantom znika | cichy szept i podmuch | strzał w fantoma | cisza | krótki, 3D |
| Sporekini: mowa | krótkie, miękkie, pytające dźwięki-emocje, kilka wersji | dymek z emocją, rozmowa i handel | cisza (handel: `craft`, `deny`) | krótki, 3D |
| Sporekini: śpiew | krótka, ciepła melodyjka bez słów, jak nucenie w pustej tykwie, ok. 2,5 s, każda odmiana na innej wysokości | dymek z nutą, płaszcz otwarty | `chime` | krótki, 3D, kilka wersji |
| Sporekini: strach | cichy pisk i nagły szelest liści, potem cisza | chowa się w płaszcz i udaje krzaczek | `plant` | krótki, 3D |
| Sporekini: kroki | drobne, miękkie dreptanie i szelest liści | spacer po placu | cisza | krótki, 3D, kilka wersji |
| Dziadek krzak: mowa | niski, powolny pomruk i trzeszczenie starych gałęzi | dymek z emocją, handel | cisza (handel: `craft`, `deny`) | krótki, 3D |
| Wioska | trzask małego ogniska, bujające się lampiony, ciche pomruki | na placu wioski | cisza | pętla, 3D |
| Lantern Moth | delikatny, ciepły trzepot z cichym brzękiem | krąży nad graczem | cisza | pętla, 3D |

## Frost Peaks

Poprawione przez agenta Szczytów 2026-12-22. Kolumna „Teraz gra” sprawdzona w kodzie. Najważniejsze na początek: tło, zamieć, kroki po śniegu i lodzie, lawina, trzeszczący lodowiec i Hjaltar.

| Dźwięk | Co słychać | Kiedy | Teraz gra | Rodzaj |
|---|---|---|---|---|
| Tło Szczytów, dzień | rzadki, zimny wiatr między skałami, daleki trzask lodu, chwile ciszy; bez szwu, 30–60 s | dzień | tło łąki | tło |
| Tło Szczytów, noc | ciszej, wiatr niższy, delikatne, szklane brzęczenie zorzy; bez szwu, 30–60 s | noc | tło łąki | tło |
| Tło tunelu | głucha cisza lodu, wolne kapanie, daleki jęk lodowca; 30 s | w tunelu | tło łąki | tło |
| Tło Arki | niski pomruk uśpionych maszyn, trzeszczący metal, pojedyncze piknięcie; niepokojące, 30–60 s | w Arce | tło łąki | tło |
| Kroki: śnieg | suche, miękkie skrzypnięcie, kilka wersji | chodzenie po śniegu | kroki po trawie | krótki |
| Kroki: lód | twarde stuknięcie z lekkim poślizgiem, kilka wersji | lodowiec, strumień, płyta | kroki po trawie | krótki |
| Kroki: metal | stuk o kratę, z pogłosem | Arka | kroki po trawie | krótki |
| Wychłodzenie | szczękanie i drżący oddech, potem trzask szronu na szybie hełmu | ciepło poniżej 35, odmrożenie | cisza | krótki |
| Ciepło | miękki, ciepły szum, jak ulga | wejście w zasięg źródła ciepła | cisza | pętla, 3D |
| Zamieć: zapowiedź | wiatr rośnie i świszczy coraz wyżej, 5 s | przed zamiecią | cisza | krótki |
| Zamieć | gęsty, szumiący wiatr z porywami, bez szwu, 20–40 s | zamieć i śnieżyca w kotle | cisza | pętla |
| Napięcie śniegu | ciche, głuche „wumf” i skrzypienie pod nogami, z czasem częstsze | strzał lub wybuch przy nawisie | cisza | krótki, 3D |
| Lawina: oderwanie | głośny trzask płyty śniegu, 1 s | nawis pęka | `boom` | krótki, 3D |
| Lawina: fala | rosnący, sypki huk, który przetacza się i cichnie, 6–8 s | lawina na stoku i w hali | `roar` | krótki, 3D |
| Zasypanie i odkopanie | świat cichnie pod śniegiem; potem sypki wyrzut | pod lawiną, dash na wolność | cisza | krótki |
| Śnieg pęka, wychodzi stwór | grudy i chrzęst, potem wyrzut śniegu | pojawienie się stworów | `step_soil`, `stun` | krótki, 3D |
| Cienki lód | szybkie, cienkie trzaski, potem tafla idzie w kawałki | wejście na lód, pęknięcie po 1,5 s | `snap` | krótki, 3D |
| Wydobycie Frost Core | dzwoniące stuknięcia w kryształ, na końcu czyste pęknięcie | przytrzymane E przy żyle | `step_soil`, potem `pickup` | krótki, 3D |
| Wspinaczka po lodospadzie | czekan wbija się w lód, chrzęst | Ice Pick na lodospadzie | cisza | krótki |
| Gejzer | narastające bulgotanie, potem syczący wyrzut wrzątku | bąble i erupcja | `fill`, `boom` | krótki, 3D |
| Rzucony Thermal Pepper | suche pęknięcie, trzask żaru i syk na śniegu | wybuch strąka | `boom` | krótki, 3D |
| Shardskipper | szklane, dźwięczne odbicie od lodu, przy śmierci garść odłamków | odbicie, skok, trafienie | `step_soil`, `dash`, `stun` | krótki, 3D |
| Gale Piper: wdech | powietrze wciągane przez puste rury, ton idzie w górę, 1 s | zapowiedź podmuchu | `alarm` | krótki, 3D |
| Gale Piper: podmuch | nagły, szeroki podmuch z niskim gwizdem | podmuch | `dash` | krótki, 3D |
| Driftroller: toczenie | ciężka kula zgrzyta po śniegu, głośniej, gdy jest blisko | toczy się na gracza | cisza | pętla, 3D |
| Driftroller: rozbicie | śnieżna skorupa pęka, potem cienki syk gazu | rozbita kula | `boom` | krótki, 3D |
| Cagefrond | sprężysty trzask zamykanych liści; otwarcie luźniejsze | złapanie, uwolnienie | `snap` | krótki, 3D |
| Steamtusk: zapowiedź | ciśnienie rośnie pod łuskami, syk coraz wyższy, bez gwizdka fabryki | przed szarżą | `alarm` | krótki, 3D |
| Steamtusk: szarża | szybkie, ciężkie kroki i bijąca para | szarża | `dash` | krótki, 3D |
| Rimecat | szelest tysięcy igieł szronu i krótki, suchy klekot | skok | `dash` | krótki, 3D |
| Hoarfrost: wycie | długi, zimny ton jak wiatr w pękniętym lodzie; potem śnieżyca gęstnieje | wycie matki | `alarm` | krótki, 3D |
| Hoarfrost: cięcie i pancerz | ostry świst; pancerz narasta z trzaskiem i rozpada się | szarża, uderzenie, pancerz | `dash`, `boom` | krótki, 3D |
| Frostskater | ostrze sunie po lodzie, przy ataku krótkie cięcie; rozdarcie żagla | ślizg, atak, trafiony żagiel | `snap`; ślizg: cisza | krótki, 3D |
| Echoveil: fałszywe echo | te same dźwięki co farmera, ale z obcym pogłosem, lekko odwrócone | wabienie w zamieci | kroki, `shot`, `chime` (celowo) | krótki, 3D |
| Echoveil: owinięcie | szelest błon, wszystko przygłuszone | owija farmera | cisza | krótki |
| Drzewo Songglass | czysty, długi ton z drżeniem; przy rozbiciu kaskada szkła | strzał w drzewo, zniszczenie | `chime`, `snap` | krótki, 3D |
| Prism Warden: rezonans | głęboki, kryształowy dźwięk, który długo wybrzmiewa (wtedy można go ranić) | po tupnięciu i od drzewa | `chime`, `boom` | krótki, 3D |
| Prism Warden: odbicie i promień | krótki rykoszet; promień to napięte, szklane brzęczenie | odbita kula, omiatający promień | `snap`; promień: cisza | krótki, 3D |
| Avalanche Matron: miech i ryk | skórzasty wór nadyma się 2,5 s, potem ogromny, niski ryk z podmuchem | zapowiedź lawiny | `roar`; nadymanie: cisza | krótki, 3D |
| Avalanche Matron: głaz i tupnięcie | świst głazu, uderzenie w śnieg, dzwonienie sopli pod sklepieniem | rzut, tupnięcie | `boom`, `snap` | krótki, 3D |
| Młode Matrony | wysokie, chropawe pomruki i szuranie tarczą | bieg, atak | cisza | krótki, 3D |
| Lodowiec trzeszczy | ogromny, daleki jęk lodu, potem coraz szybsze trzaski, 4 s | zapowiedź przesunięcia | `snap` | krótki, 3D |
| Szczelina się otwiera | potężne rozdarcie lodu i spadające bryły | przesunięcie lodowca | `boom` | krótki, 3D |
| Serak | skrzypienie przechyłu 1,5 s, potem ciężki upadek | serak się przewraca, kruszy | `snap`, `boom` | krótki, 3D |
| Thawborer | syk topionego lodu pod nogami, 1 s, potem wyskok jak z rozgrzanej lunety | zapowiedź i wyjście | `snap`, `boom` | krótki, 3D |
| Rimeweaver | dzwoniące przędzenie; nić strzela z krótkim brzękiem i pęka przy dashu | sieć, uwiązanie | `chime`, `snap` | krótki, 3D |
| Hjaltar pod lodem | dudnienie nadchodzi przez ściany 4 s, potem ogrom sunie tuż obok | przejście przez tunel, okno | cisza | krótki, 3D |
| Skorupa Mimika | trzask szronu i syk zimnej mgły | pusta skorupa pęka | `snap` | krótki, 3D |
| Rdzeń przeskakuje | światła gasną z opadającym buczeniem, w ciemności szelest wstęg, 1,5 s | co 90 obrażeń w rdzeń | cisza | krótki |
| Mimic: wstęgi i echo strzału | wstęgi sztywnieją i tną powietrze; echo to strzał farmera puszczony od tyłu | atak, 0,6 s po strzale | `dash`, `shot` | krótki, 3D |
| Wentyl reaktora | mocny wyrzut gorącej pary, 2 s | strzał w reaktor | `water` | krótki, 3D |
| Hjaltar: głos | niski, szklany ryk, jakby śpiewał cały lodowiec | przebudzenie, wyskok, śmierć | `roar` | krótki, 3D |
| Hjaltar: wyskok i upadek | lód wybrzusza się i pęka, bryły lecą w wodę | wyskok, strącenie, ugryzienie kry | `snap`, `boom` | krótki, 3D |
| Hjaltar: oddech i wdech | oddech to lodowaty, sypki strumień; wdech wciąga powietrze i śnieg, 2 s (wtedy można go strącić) | stożek, przelot, wdech | `roar`; wdech: cisza | krótki, 3D |
| Lodowy grób | lód zamyka się z trzaskiem i wycisza ogień; potem się rozpada | zamrożona szczelina, rozbicie | cisza, `snap` | krótki, 3D |
| Kry i woda | bryły obijają się o siebie, chlupot; plusk i zduszony oddech w wodzie | faza 4, wpadnięcie do jeziora | `boom`; woda: cisza | krótki, 3D |
| Cryo Rifle | krótki, zimny wystrzał z kryształowym ogonem | strzał | `shot` (wyższy) | krótki, 3D |
| Zamrożenie | lód szybko obrasta stwora; po chwili pęka | 3 trafienia Cryo Rifle | `stun` | krótki, 3D |
| Resonance Harp, Cryo Pylon | harfa: miękki akord siedmiu strun; pylon: niskie, zimne buczenie z trzaskiem szronu | obrona bazy w najeździe | cisza | krótki, 3D |

## Łąka: Weepstalker

W grze tylko z nowym wyglądem łąki (F5).

| Dźwięk | Opis | Kiedy | Teraz gra | Uwagi |
|---|---|---|---|---|
| Weepstalker: przebudzenie | szelest setek wstęg i skrzypienie pnia, który wstaje, ok. 1,3 s | zauważa farmera | `roar` | krótki, 3D |
| Weepstalker: krok | ciężkie, miękkie stąpnięcie jak pień upuszczony na trawę | każda z trzech nóg | cisza | krótki, 3D |
| Weepstalker: zamach i cios | narastający świst wstęg 0,8 s, potem mokre smagnięcie | atak | zamach: cisza; trafienie: `bite` | krótki, 3D |
| Weepstalker: śmierć | drzewo osuwa się z długim szelestem | pada | `death` | krótki, 3D |

## Nowe krainy

Szklana Pustynia, Pływowe Rozlewiska, Kryształowe Kaniony, Jaskinie Lawowe, Lewitujące Wyspy i Morze Nucącej Trawy są wstrzymane. Każdy agent doda tu tabelę swojej krainy, gdy wróci do pracy.

## Zrobione

(na razie nic)
