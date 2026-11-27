# El Diablo – pokyny pro Claude

Akční RPG v izometrickém pohledu (2D, Godot 4.3, GDScript). Postava prochází procedurálně generovanými
patry dungeonu, bojuje, sbírá loot a získává úrovně. Bez externích pluginů a bez .NET.
Cíl: PC (Windows, Linux) a Steam Deck – ovládání myší s klávesnicí i gamepadem.

Hra je vlastní dílo v žánru „akční RPG / dungeon crawler“. Mechaniky žánru jsou v pořádku, ale
**nepřebírej nic konkrétního z existujících her** – názvy, postavy, příběh, svět, vzhled rozhraní,
zvuky, hudbu ani předměty. Všechno je původní.

## Co má hra splnit (proč je žánr zábavný)

Každou změnu poměřuj těmito body. Když je funkce nepodporuje, nejspíš do hry nepatří.

1. **Souboj je příjemný sám o sobě.** Útok reaguje okamžitě, zásah je vidět i cítit (záblesk,
   odhození, číslo poškození, otřes kamery u silných ran). Bez toho nezachrání hru žádný loot.
2. **Krátká smyčka „boj → odměna“.** Každých pár vteřin něco padne nebo přibude. Patro trvá
   3–6 minut, takže jedna hra je možná i na chvilku.
3. **Čitelné nebezpečí.** Nepřítel dá před silným útokem znamení (nápřah, barva, zvuk). Hráč, který
   dává pozor, se dokáže vyhnout – zásah má být jeho chyba, ne náhoda.
4. **Úskok je hlavní obrana.** Krátká nezranitelnost a odpočet; vyplatí se ho načasovat.
5. **Každý druh nepřítele mění hraní.** Liší se chováním, ne jen čísly (útočník na blízko, střelec,
   odolný kolos). Nový druh má hráče přinutit hrát jinak.
6. **Rozhodování při postupu.** Úroveň, předměty a později dovednosti nabízejí volbu, ne jen
   automatické zvýšení čísel. Dvě postavy na stejném patře mohou hrát odlišně.
7. **Riziko a odměna.** Hlouběji = silnější nepřátelé, ale lepší loot. Hráč si sám volí, kdy
   riskovat (např. lektvary jsou omezené).
8. **Rozmanitost pater.** Náhodné rozložení, ale s pravidly: start daleko od schodiště, žádné
   nedosažitelné místnosti, postupně nové prvky (pasti, truhly, elitní nepřátelé).
9. **Pozvolná křivka.** Nový druh nepřítele nebo mechaniky se objeví nejdřív samostatně a v malém
   počtu, teprve další patra prvky kombinují.

Texty ve hře jsou česky, v neutrálním tónu (bez vykřičníků, žertů a oslovování hráče).

## Jak pracovat (šetři kód i tokeny)

1. **Než něco napíšeš, najdi, jestli to už neexistuje.** Grepni název nebo podobnou funkci.
2. **Nejmenší změna, která funguje.** Žádné refaktory, přejmenovávání ani „úklid“, o které nikdo
   nežádal. Nepřidávej abstrakce pro jedno použití.
3. **Žádné pluginy, addony ani C#.** Projekt musí jít otevřít v čistém Godotu 4.3.
4. **Nečti celé velké soubory.** Grepni název funkce a čti jen okolí (Read s offset/limit).
5. **Nikdy nečti** `.godot/` (cache editoru), `gfx/`, `sounds/` ani soubory `*.import`.
6. **Čísla laď na jednom místě.** Statistiky postav a jejich střel jsou v `scripts/data.gd`, nepřátel
   v `Enemy.setup`, škálování pater v `main.gd` / `dungeon.gd`. Až jich přibude, přesuň je do
   `scripts/data.gd` – úprava obtížnosti nemá vyžadovat zásah do logiky.
7. Když zadání jde udělat jednodušeji, než bylo popsáno, řekni to dřív, než začneš psát.
8. **Pomocné agenty (levnější modely) jen na úzké, samostatné úkoly**, které jde ověřit testem
   nebo náhledem a nezasahují do souborů, na kterých se zrovna pracuje: např. sada nepřátel podle
   hotové šablony, zvuky, kontrola výkonu, nezávislá revize změn. Návrh, propojování systémů
   a hledání chyb zůstává v hlavním vlákně. Výsledek agenta vždy projdi a otestuj.

## Struktura

**Logika a vykreslování jsou oddělené.** Hra počítá na rovné mapě shora („svět“): pozice, kolize,
AI, dosah útoku. Herní uzly samy nic nekreslí – každý má `IsoVisual` (dítě s `top_level`), který ho
vykreslí v izometrii a voláním `draw_visual(ci)` nechá objekt nakreslit se. Nový viditelný objekt =
`IsoVisual.attach(self)` v `_ready` a metoda `draw_visual(ci: CanvasItem)` kreslící do `ci`.
Kreslení na zem (stín, oblouk úderu) jde přes `ci.draw_set_transform_matrix(Iso.MATRIX)`, vzpřímené
části (postava) bez transformace, s nohama v počátku.

Scéna je jedna (`scenes/main.tscn`) a všechny uzly se vytvářejí v kódu. Každý skript má
`class_name`, takže se instancuje přes `Třída.new()`. Nový soubor = nová třída v `scripts/`.

- `scripts/main.gd` – herní smyčka: mapování vstupu (`_setup_input`), generování patra
  (`_new_floor`), spawn nepřátel a lootu, odměny za zabití, přechod schodištěm, smrt a restart,
  `spawn_text` a `show_message`. Pořadí uzlů = pořadí kreslení: `Dungeon`, `Stairs`, `entities`,
  `Player`, `CanvasLayer` s `Hud`.
- `scripts/iso.gd` – `Iso`: projekce svět ↔ obrazovka (`to_screen`, `to_world`, `MATRIX`), převod
  směru vstupu (`screen_dir_to_world`), hloubka kreslení (`depth`), kreslení postavy a stínu.
- `scripts/iso_visual.gd` – `IsoVisual`: vizuál objektu, každý snímek přepočítá pozici a `z_index`.
- `scripts/dungeon.gd` – `Dungeon`: mřížka (`grid`, `WALL`/`FLOOR`), místnosti (`rooms`, první je
  start; schodiště a Kolos v místnosti nejdál od startu, viz `main._new_floor`), chodby, kolize zdí (sloučené řádky v jednom `StaticBody2D`),
  `is_wall_at`, `has_line_of_sight`. Kreslí podlahu (kosočtverce) a zdi jako bloky po diagonálách
  (`TileLayer`, `z_index` podle `x + y`); zdi před postavou (`focus`) zprůhlední.
- `scripts/data.gd` – `Data`: postavy (`CLASSES`, `CLASS_ORDER`) a parametry jejich střel.
- `scripts/class_select.gd` – `ClassSelect`: výběr postavy; hra je do výběru pozastavená
  (`main.start_game`). Po smrti se scéna načte znovu a výběr se ukáže s předvolbou `last_choice`.
- `scripts/player.gd` – `Player`: postava podle `Data.CLASSES` (`apply_class`), pohyb, útok
  (`melee` oblouk / `fireball` / `arrow`), kritické zásahy, úskok, lektvary, zkušenosti a úrovně,
  signál `died`. `draw_hero` kreslí postavu ve hře i ve výběru.
- `scripts/enemy.gd` – `Enemy`: druhy `ghoul`, `spitter`, `brute` (statistiky v `setup`), AI
  (aggro, přiblížení / odstup / úkrok), útok, odhození, signál `died`.
- `scripts/projectile.gd` – `Projectile`: střely nepřátel (`spit`) i postav (`friendly`: ohnivá
  koule s výbuchem `splash`, šíp s průstřelem `pierce`); `scripts/burst.gd` – efekt výbuchu.
- `scripts/pickup.gd` – `Pickup`: zlato a lektvar, přitahování k hráči.
- `scripts/touch_controls.gd` – `TouchControls`: joystick a tlačítka na dotykové obrazovce, převádí
  dotyky na stejné akce jako klávesnice; při dotyku zapne `Player.auto_aim`.
- `scripts/stairs.gd` – `Stairs`; `scripts/hud.gd` – `Hud`; `scripts/floating_text.gd` – `FloatingText`.
- `tests/smoke.gd` – automatický test herní smyčky.

Nová postava = záznam v `Data.CLASSES` + `CLASS_ORDER`, případně nový druh útoku v `Player._attack`
a vzhled v `Player.draw_hero`. Nový druh nepřítele = nová větev v `Enemy.setup` a případně v AI, ne nová třída, dokud se chování
neliší zásadně. Nové předměty = rozšíření `Pickup.kind` a `Player.collect`.

Souřadnice světa: x a y v rovině mapy, jednotky **pixely**, dlaždice 32 px (`Dungeon.TILE`).
Obrazovka: `Iso.to_screen` (dlaždice = kosočtverec 64 × 32). Pořadí kreslení: `z_index` =
`Iso.depth` (součet x + y), zem −1, texty a obrys postavy za zdí 4000.
Vstup z klávesnice a joysticku je ve směru **obrazovky** (W = nahoru), `Player` ho převádí do světa;
myš se převádí `Iso.to_world(get_global_mouse_position())`. V herní logice nikdy nepočítej
se souřadnicemi obrazovky.

## Fyzika a kolize

- Pohyb postav přes `CharacterBody2D.move_and_slide()` v `_physics_process`. Nepiš vlastní kolize.
- Vrstvy: **1** zdi, **2** hráč, **4** nepřátelé. Hráč maskuje 1 | 4, nepřítel 1 | 2 | 4.
  Střely a předměty nejsou fyzikální tělesa – kontrolují vzdálenost a `Dungeon.is_wall_at`.
- Zásahy na blízko se počítají vzdáleností a úhlem v `Player._attack`, ne fyzikálními oblastmi.
- Nezranitelnost (`_invuln`) po zásahu a při úskoku – nový zdroj poškození ji musí respektovat
  (volej `take_damage`, neubírej `hp` napřímo).
- Uzly přidávané během fyzikálního kroku (loot, texty) přidávej přes `add_child.call_deferred`.

## Grafika a zvuk

- Zatím vše kreslí kód v `draw_visual` (tvary, polygony). Až přibudou sprity, patří do `gfx/` (PNG, pixel
  art nebo kreslené – jeden styl pro celou hru), zvuky do `sounds/` (OGG).
- Silueta hráče, nepřítele, střely a předmětu se nesmí plést – každý druh má jinou barvu i tvar.
- Podlaha se kreslí jen po vygenerování; pásy zdí jen ty blízko před postavou (průhlednost).
- **Výkon na webu hlídá počet volání kreslení, ne GDScript.** Opakované tvary (dlaždice, zdi)
  skládej do jednoho pole trojúhelníků (`Dungeon.TriBatch` → `canvas_item_add_triangle_array`),
  ne `draw_colored_polygon` po kusech – tisíce samostatných polygonů ve WebGL sekaly hru.
- `IsoVisual` dopočítává pozici mezi fyzikálními kroky (displeje 90–120 Hz). Teleport objektu =
  zavolat `visual.sync()`, jinak se vizuál „přiklouže“.
- Počítadlo fps: F3, na webu parametr `?fps` v adrese (vypisuje i do konzole prohlížeče).
- Rozlišení 1280×720, `stretch mode = canvas_items`, kamera (dítě vizuálu hráče) se zoomem 1,15. Cíl 60 fps i na Steam Decku.

## Ovládání

- Akce se mapují v `main.gd` (`_setup_input`): `move_*`, `attack`, `dash`, `potion`, `restart`.
  Herní kód čte jen akce, nikdy přímo klávesy – nový vstup (gamepad) = jen další událost v mapě.
- Myš a klávesnice: WASD/šipky, levé tlačítko útok ke kurzoru, mezerník úskok, Q lektvar, R restart.
- Dotyk: joystick v levé polovině obrazovky, vpravo Útok, Úskok, Lektvar; klepnutí po smrti = nová
  hra. Emulace myši z dotyku je vypnutá (jinak by každý dotyk útočil).
- Gamepad (zatím chybí): levá páčka pohyb, pravá páčka míření (bez páčky se útočí ve směru pohybu),
  RT útok, A úskok, X lektvar, Start restart.

## Ukládání

Zatím se neukládá nic. Až přibude, použij `user://el-diablo.json` (`FileAccess` + `JSON`).
Při změně formátu doplň chybějící pole výchozí hodnotou, ať se starší uložená hra načte.

## Spuštění a ověření

- Editor: Godot 4.3 → Import → `project.godot` → F5.
- Bez okna (cloud): `godot --headless --path .` spustí hru; poprvé spusť
  `godot --headless --editor --quit --path .`, aby se vytvořila cache tříd (`class_name`).
- **Po každé změně spusť `godot --headless --path . -s res://tests/smoke.gd`** (pár vteřin).
  Prochází patro, poškození, vyčištění, loot, úrovně, schodiště, lektvar a smrt; končí `OK`
  a návratovým kódem 0. Chyby skriptů se vypisují jako `SCRIPT ERROR` – výstup vždy zkontroluj.
- **Když opravíš chybu nebo přidáš mechaniku, přidej k ní kontrolu** do `tests/smoke.gd`.

## Webové demo

- Export „Web“ v `export_presets.cfg`, bez vláken (`variant/thread_support=false`), takže běží na
  GitHub Pages i na mobilech bez zvláštních hlaviček.
- `.github/workflows/web.yml` po pushi do `main` spustí test, vyexportuje hru a nasadí ji do větve
  `gh-pages` → https://zarybjir.github.io/El-Diablo/. Větev `gh-pages` se přepisuje, ručně do ní necommituj.
- Lokálně: `godot --headless --path . --export-release "Web" build/web/index.html`, pak
  `python3 -m http.server -d build/web` (potřebuje webovou šablonu Godotu 4.3).

## Styl

- Texty ve hře, komentáře v kódu, README i commity česky.
- GDScript s typy (`var x := …`, `-> void`), odsazení tabulátorem, krátké funkce.
  Sekce v delších souborech odděluj `# ---------- název ----------`.
- Když přibude nebo se změní funkce viditelná pro hráče, uprav i `README.md`.
