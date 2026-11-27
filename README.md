# El Diablo

Akční RPG v izometrickém pohledu v Godotu 4.3. Postava prochází procedurálně generovanými patry dungeonu, bojuje s nepřáteli, sbírá zlato a lektvary a získává úrovně.

## Hrát v prohlížeči

Webové demo (PC i mobil, na šířku): https://zarybjir.github.io/El-Diablo/

Po každém pushi do `main` ho GitHub Actions (`.github/workflows/web.yml`) otestuje, vyexportuje
a nasadí do větve `gh-pages`. Na mobilu se ovládá joystickem vlevo a tlačítky vpravo; útok míří
na nejbližšího nepřítele.

## Spuštění v Godotu

1. Nainstaluj [Godot 4.3](https://godotengine.org/download) (stačí standardní verze, ne .NET).
2. V Godotu zvol **Import** a vyber soubor `project.godot`.
3. Spusť klávesou **F5**.

## Postavy

Na začátku každé hry se vybírá jedna ze tří postav (klávesy 1–3, myš nebo klepnutí):

| Postava | Zbraň | Styl |
| --- | --- | --- |
| Válečník | meč | útok na blízko v oblouku, nejvíc zdraví |
| Čaroděj | ohnivá koule | výbuch zasáhne všechny v okolí, nejméně zdraví |
| Amazonka | luk | rychlé šípy, každý prostřelí až dva nepřátele, nejrychlejší pohyb |

Statistiky postav jsou v `scripts/data.gd`.

## Ovládání

| Akce | Klávesa |
| --- | --- |
| Pohyb (ve směru obrazovky) | WASD / šipky |
| Útok (směrem ke kurzoru) | levé tlačítko myši |
| Počítadlo fps | F3 |
| Úskok | mezerník |
| Lektvar | Q |
| Nová hra po smrti | R / klepnutí |

## Herní smyčka

- Každé patro je nový dungeon z místností a chodeb.
- Po poražení všech nepřátel se otevře schodiště v poslední místnosti.
- Každé další patro je větší a nepřátelé jsou silnější.
- Zkušenosti zvyšují úroveň: víc zdraví, víc poškození, plné vyléčení.

## Nepřátelé

- **Ghúl**: útočí na blízko.
- **Plivač**: drží si odstup a střílí.
- **Kolos**: pomalý a odolný, hlídá schodiště.

## Struktura

```
scenes/main.tscn        hlavní scéna
scripts/main.gd         herní smyčka, patra, spawn, loot
scripts/iso.gd          izometrická projekce
scripts/iso_visual.gd   vykreslení objektu v izometrii
scripts/dungeon.gd      generátor dungeonu, kolize a kreslení zdí
scripts/data.gd         statistiky postav a střel
scripts/class_select.gd výběr postavy
scripts/player.gd       postava hráče
scripts/enemy.gd        nepřátelé a jejich AI
scripts/projectile.gd   střely (nepřátel i postav)
scripts/burst.gd        efekt výbuchu
scripts/pickup.gd       předměty na zemi
scripts/stairs.gd       schodiště
scripts/hud.gd          rozhraní
scripts/floating_text.gd  čísla poškození a zprávy
```

Grafika je zatím kreslená kódem (`_draw`), takže projekt nepotřebuje žádné assety.
