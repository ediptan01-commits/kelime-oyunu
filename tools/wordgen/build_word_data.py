#!/usr/bin/env python3
"""Build the game's dictionary, levels and daily puzzles from open word lists.

Inputs (tools/wordgen/source):
  vikisozluk_words.txt   Turkish headwords from Vikisözlük (CC BY-SA)
  frequency_tr_50k.txt   OpenSubtitles frequency list by hermitdave (CC BY-SA 4.0)

Outputs (assets/data):
  dictionary.txt  every accepted word (upper case), used for bonus words
  levels.json     chapters with pre-laid crossword levels, easy to hard
  daily.json      a separate pool of daily puzzles

The output is deterministic: run it again and the files do not change.
Every puzzle is checked: words come from the wheel letters, every word is
in the dictionary, and the crossword is one connected, conflict-free grid.
"""
from __future__ import annotations

import json
import random
import re
from collections import Counter
from itertools import combinations
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = Path(__file__).resolve().parent / "source"
OUT = ROOT / "assets" / "data"

LETTERS = "abcçdefgğhıijklmnoöprsştuüvyz"
VOWELS = set("aeıioöuü")
MAX_COLS, MAX_ROWS = 9, 8

# Never shown or accepted: slurs, profanity and similar words.
BLOCKED = set("""
göt ibne kahpe kaltak kancık orospu pezevenk piç puşt sik sikmek sürtük taşak
yarak dalyarak yavşak deyyus fahişe zina ırz gebermek şerefsiz dangalak
haysiyetsiz kevaşe gavat amcık siktir yarrak godoş dürzü
""".split())
# Valid words that are not nice as puzzle answers (still accepted as bonus).
NOT_AS_ANSWER = set("""
salak aptal meme leş domuz geber ölü öldür kan kanlı ırk ali abd kıç bok
sidik osur osuruk küfür içki rakı şarap bira esrar afyon kumar ölüm öl
sapık ari sör sam ini
edna orgazm seks cinsel kızlık bakire otopsi intihar işkence cinayet tecavüz katil idam
eskort konyak tekila enayi bunak budala kafir faşist dışkı araban adına yanında peşinde
orada oradan oraya burada buradan şurada neresi kalbi aklı devri şekli üstüne yüzden
seninki benimki düşün koşun hisset uğra topla konuş yapış çalış tanış kaçar akar aşar
basar koyar uyur sever ister geçer çeker bilir yatır bağır ayni akli amma anca
mersi martin nova sarpa sara hara hart açan yaran varan kıran evin erin ayın elim
olacak mail ışıl data star oral okumuş yaşasın ölmek ölmez halt gerçi kahrolası kaka manyak kanser anam nesi derken elde eder açar sık adem
""".split())
# Function words and pronoun forms: real words, but dull puzzle answers.
FUNCTION_WORDS = set("""
ben sen biz siz onlar beni seni onu bizi sizi onları bana sana ona bize size onlara
bende sende onda bizde sizde onlarda benden senden ondan bizden sizden onlardan
benim senin onun bizim sizin onların benle senle onla bunu buna bunda bundan bunun
bunlar şunu şuna şunda şundan şunun şunlar şura bura ora orası burası şurası
için gibi kadar değil ile ise ama fakat veya hem her hiç çok daha şey biri birisi
birini birine birinde birinden birinin bir ne neden nasıl hani işte zaten sanki
belki yani peki evet hayır lan ulan alo hey haydi hadi tamam vay nerede nereye
nereden kim kime kimi kimin kimse hepsi herkes bazı diğer öbür öteki şimdi sonra
önce artık hala hâlâ henüz bile sadece yine gene rağmen dolayı göre karşı beri dek
olan olarak ola olsun oldu olur oluyor iken diye mesela tabi tabii falan filan
şöyle böyle öyle hangi hangisi kendi kendin kendine kendini kendisi naber selam
efendim abi abla ağabey moruk hoşça hoş olmaz olmak etmek demek değin
""".split())
# Countries, months and similar entries are fine; drop known abbreviations.
NOT_WORDS = set("abd tbmm tdk".split())

CHAPTERS = [
    ("Sultanahmet Camii", "1609–1616 yılları arasında Sedefkâr Mehmed Ağa tarafından yapıldı. İç mekânındaki mavi İznik çinileri nedeniyle dünyada \"Mavi Cami\" olarak da tanınır."),
    ("Süleymaniye Camii", "Mimar Sinan'ın Kanuni Sultan Süleyman için 1550–1557 yıllarında inşa ettiği külliye, Haliç'e bakan tepesiyle İstanbul siluetinin simgelerindendir."),
    ("Ortaköy Camii", "Sultan Abdülmecid'in yaptırdığı cami 1856'da tamamlandı. Boğaz kıyısındaki zarif barok çizgileriyle şehrin en çok fotoğraflanan yapılarındandır."),
    ("Ayasofya", "537 yılında tamamlanan yapı, yaklaşık bin yıl boyunca dünyanın en büyük kapalı mekânlarından biri oldu. Dev kubbesi mimarlık tarihinin dönüm noktalarındandır."),
    ("Galata Kulesi", "Cenevizliler tarafından 1348'de inşa edilen kule, yüzyıllar boyunca yangın gözetleme kulesi olarak kullanıldı ve bugün eşsiz bir şehir manzarası sunar."),
    ("Sultanahmet ve Haliç", "Haliç, tarihi yarımadayı Beyoğlu'ndan ayıran yaklaşık 7,5 km uzunluğunda doğal bir limandır. Bizans ve Osmanlı döneminde şehrin en önemli limanıydı."),
    ("Dolmabahçe Sarayı", "Sultan Abdülmecid döneminde 1843–1856 yıllarında yapıldı. Atatürk, 10 Kasım 1938'de bu sarayda hayata gözlerini yumdu."),
    ("Galata Manzarası", "Galata Köprüsü Haliç üzerinde Karaköy ile Eminönü'nü birbirine bağlar. Köprüdeki oltacılar şehrin vazgeçilmez manzaralarındandır."),
    ("Boğaz ve Camiler", "İstanbul Boğazı yaklaşık 31 km uzunluğundadır ve Karadeniz'i Marmara Denizi'ne bağlar. Kıyıları tarihi camiler, yalılar ve korularla çevrilidir."),
    ("Boğaziçi Köprüsü", "1973'te açılan köprü, Avrupa ile Asya'yı bağlayan ilk köprüdür. 2016'dan bu yana resmî adı 15 Temmuz Şehitler Köprüsü'dür."),
    ("Topkapı Sarayı", "Fatih Sultan Mehmed'in yaptırdığı saray, yaklaşık 400 yıl boyunca Osmanlı padişahlarının yaşadığı ve devletin yönetildiği merkezdi."),
    ("İstanbul Tarihi Kıyıları", "İstanbul'un Tarihi Alanları 1985 yılında UNESCO Dünya Mirası Listesi'ne alındı."),
    ("Ortaköy Sahili", "Boğaz kıyısındaki Ortaköy; meydanı, sanat atölyeleri ve kumpiriyle bilinir. Farklı inançlara ait ibadethaneler burada yan yana yer alır."),
    ("Kız Kulesi", "Üsküdar açıklarındaki küçük bir adacık üzerinde yükselen kule, tarih boyunca deniz feneri ve gözetleme kulesi olarak kullanıldı. Pek çok efsaneye konu olmuştur."),
    ("Ayasofya Meydanı", "Ayasofya ile Sultanahmet Camii arasındaki meydanın hemen yanında, Bizans döneminin Hipodromu olan At Meydanı ve Dikilitaş bulunur."),
    ("Boğaz Köprüsü Gece", "Köprü, geceleri renk değiştiren binlerce LED ışıkla aydınlatılır ve Boğaz'ın karanlık sularına yansır."),
    ("Boğaziçi Gün Batımı", "İstanbul, toprakları hem Avrupa hem de Asya kıtasında bulunan dünyanın sayılı büyük şehirlerinden biridir."),
    ("İstanbul Camileri", "İstanbul'da 3.000'den fazla cami bulunur. Tepelere yayılan kubbe ve minareler şehre eşsiz siluetini kazandırır."),
]
LEVELS_PER_CHAPTER = 16
DAILY_COUNT = 366


def tr_upper(word: str) -> str:
    return word.replace("i", "İ").replace("ı", "I").upper()


def normalize(word: str) -> str:
    return word.replace("â", "a").replace("î", "i").replace("û", "u")


def load_words():
    dictionary: set[str] = set()
    pattern = re.compile(f"^[{LETTERS}âîû]+$")
    for line in (SOURCE / "vikisozluk_words.txt").read_text(encoding="utf8").splitlines():
        word = line.strip()
        if not pattern.match(word):  # skips phrases, proper nouns, foreign letters
            continue
        word = normalize(word)
        if not 3 <= len(word) <= 8 or word in BLOCKED or word in NOT_WORDS:
            continue
        if not VOWELS & set(word):
            continue
        dictionary.add(word)
    freq: dict[str, int] = {}
    for line in (SOURCE / "frequency_tr_50k.txt").read_text(encoding="utf8").splitlines():
        word, count = line.split()
        freq.setdefault(normalize(word), int(count))
    return dictionary, freq


SUFFIXES = sorted("""
ı i u ü yı yi yu yü nı ni nu nü sı si su sü ın in un ün nın nin nun nün
a e ya ye na ne da de ta te nda nde dan den tan ten ndan nden
ları leri lar ler ım im um üm ımız imiz umuz ümüz
ına ine una üne ında inde unda ünde ını ini unu ünü yken
""".split(), key=len, reverse=True)


def is_inflected(word, dictionary, freq):
    """True when the word looks like a suffixed form of a more common word."""
    count = freq.get(word, 0)
    if word[-2:-1] in ("d", "t") and word[-1] in "ıiuü":
        stem = word[:-2]
        if stem + "mak" in dictionary or stem + "mek" in dictionary:
            return True  # past tense verb such as "bindi"
    for suffix in SUFFIXES:
        stem = word[: -len(suffix)]
        if word.endswith(suffix) and len(stem) >= 3 and stem in dictionary:
            if freq.get(stem, 0) > count:
                return True
    return False


def answer_pool(dictionary, freq, minimum=400):
    """Common, friendly words that can be a puzzle answer."""
    pool = {}
    for word in sorted(dictionary):
        count = freq.get(word, 0)
        # short words must be clearly common, or obscure three-letter words creep in
        need = {3: 2500, 4: 900}.get(len(word), minimum)
        if count < need or word in NOT_AS_ANSWER or word in FUNCTION_WORDS:
            continue
        if is_inflected(word, dictionary, freq):
            continue
        if len(word) >= 4 and word[-2:] in ("ma", "me") and word + "k" in dictionary:
            continue  # verbal nouns such as "bakma": accepted, but only as bonus
        if len(word) > 5 and (word.endswith("mak") or word.endswith("mek")):
            continue  # prefer nouns/adjectives over infinitives as answers
        pool[word] = count
    return pool


def by_letters(words):
    index: dict[str, list[str]] = {}
    for word in sorted(words):
        index.setdefault("".join(sorted(word)), []).append(word)
    return index


def sub_words(root: str, index) -> set[str]:
    found: set[str] = set()
    seen: set[str] = set()
    for size in range(3, len(root) + 1):
        for combo in combinations(sorted(root), size):
            key = "".join(combo)
            if key in seen:
                continue
            seen.add(key)
            found.update(index.get(key, ()))
    return found


# ---------------------------------------------------------------- layout
def cells_of(slot):
    word, x, y, vertical = slot
    return [((x, y + i) if vertical else (x + i, y), ch) for i, ch in enumerate(word)]


def grid_of(slots):
    grid = {}
    for slot in slots:
        for cell, ch in cells_of(slot):
            grid[cell] = ch
    return grid


def fits(slot, slots, grid):
    word, x, y, vertical = slot
    dx, dy = (0, 1) if vertical else (1, 0)
    before = (x - dx, y - dy)
    after = (x + dx * len(word), y + dy * len(word))
    if before in grid or after in grid:
        return False
    same_direction = {c for s in slots if s[3] == vertical for c, _ in cells_of(s)}
    crossed = 0
    for i, ch in enumerate(word):
        cell = (x + dx * i, y + dy * i)
        if cell in grid:
            if grid[cell] != ch or cell in same_direction:
                return False
            crossed += 1
        else:
            side_a = (cell[0] - dy, cell[1] - dx)
            side_b = (cell[0] + dy, cell[1] + dx)
            if side_a in grid or side_b in grid:
                return False
    return crossed > 0


def bounds(slots):
    cells = [c for s in slots for c, _ in cells_of(s)]
    xs = [c[0] for c in cells]
    ys = [c[1] for c in cells]
    return min(xs), min(ys), max(xs) - min(xs) + 1, max(ys) - min(ys) + 1


def layout(words, rng):
    """Greedy crossword placement; returns (slots, cols, rows) or None."""
    first = words[0]
    slots = [(first, 0, 0, rng.random() < 0.25)]
    for word in words[1:]:
        grid = grid_of(slots)
        best, best_score = None, None
        for old in slots:
            for i, a in enumerate(old[0]):
                for j, b in enumerate(word):
                    if a != b:
                        continue
                    ox, oy = (old[1], old[2] + i) if old[3] else (old[1] + i, old[2])
                    vertical = not old[3]
                    slot = (word, ox - (0 if vertical else j), oy - (j if vertical else 0), vertical)
                    if not fits(slot, slots, grid):
                        continue
                    _, _, w, h = bounds(slots + [slot])
                    if w > MAX_COLS or h > MAX_ROWS:
                        continue
                    crossings = sum(1 for c, _ in cells_of(slot) if c in grid)
                    score = w * h + abs(w - h) * 2 - crossings * 6 + rng.random()
                    if best_score is None or score < best_score:
                        best, best_score = slot, score
        if best is None:
            return None
        slots.append(best)
    min_x, min_y, w, h = bounds(slots)
    clean = [(s[0], s[1] - min_x, s[2] - min_y, s[3]) for s in slots]
    return clean, w, h


def best_layout(words, rng, attempts=40):
    best = None
    for attempt in range(attempts):
        order = sorted(words, key=lambda w: (-len(w), rng.random()))
        if attempt % 3 == 2:  # sometimes start from a middle-length word
            head = order[: max(1, len(order) // 3)]
            rng.shuffle(head)
            order = head + order[len(head):]
        result = layout(order, rng)
        if result is None:
            continue
        slots, w, h = result
        score = w * h + abs(w - h) * 3
        if best is None or score < best[0]:
            best = (score, result)
    return best[1] if best else None


# ---------------------------------------------------------------- puzzles
def choose_answers(root, candidates, pool, low, high, rng):
    """Pick the root plus the most common words, then lay them out."""
    others = sorted((w for w in candidates if w != root), key=lambda w: (-pool[w], w))
    for count in range(high, low - 1, -1):
        picked = [root] + others[: count - 1]
        if len(picked) < low:
            return None
        result = best_layout(picked, rng)
        if result:
            return picked, result
        # try dropping the hardest-to-cross word instead of the least common
        for drop in range(len(picked) - 1, 0, -1):
            alt = picked[:drop] + picked[drop + 1:] + others[count - 1: count]
            if len(alt) >= low:
                result = best_layout(alt, rng, attempts=20)
                if result:
                    return alt, result
    return None


def make_puzzle(root, pool_index, pool, dictionary_index, low, high, rng):
    candidates = sub_words(root, pool_index)
    chosen = choose_answers(root, candidates, pool, low, high, rng)
    if not chosen:
        return None
    answers, (slots, cols, rows) = chosen
    letters = list(root)
    rng.shuffle(letters)
    bonus = sorted(sub_words(root, dictionary_index) - set(answers))
    return {
        "letters": tr_upper("".join(letters)),
        "words": [tr_upper(s[0]) for s in slots],
        "slots": [[tr_upper(s[0]), s[1], s[2], 1 if s[3] else 0] for s in slots],
        "cols": cols,
        "rows": rows,
        "bonusCount": len(bonus),
    }


def band(level):
    """(root length, minimum words, maximum words) for each level index."""
    if level < 10:
        return 4, 3, 4
    if level < 40:
        return 5, 4, 5
    if level < 110:
        return (5 if level % 3 else 6), 5, 7
    if level < 200:
        return 6, 6, 8
    return 7, 7, 9


def root_candidates(pool, length):
    roots = [w for w in pool if len(w) == length]
    roots.sort(key=lambda w: (-pool[w], w))
    return roots


def check(puzzle, dictionary_upper):
    letters = Counter(puzzle["letters"])
    for word in puzzle["words"]:
        assert word in dictionary_upper, word
        assert not Counter(word) - letters, (word, puzzle["letters"])
    slots = [(s[0], s[1], s[2], bool(s[3])) for s in puzzle["slots"]]
    grid = {}
    for slot in slots:
        for cell, ch in cells_of(slot):
            assert grid.get(cell, ch) == ch, ("conflict", puzzle)
            grid[cell] = ch
            assert 0 <= cell[0] < puzzle["cols"] and 0 <= cell[1] < puzzle["rows"]
    # connectivity: flood fill over shared cells
    seen = {0}
    stack = [0]
    sets = [set(c for c, _ in cells_of(s)) for s in slots]
    while stack:
        i = stack.pop()
        for j in range(len(slots)):
            if j not in seen and sets[i] & sets[j]:
                seen.add(j)
                stack.append(j)
    assert len(seen) == len(slots), ("disconnected", puzzle)
    assert len(set(puzzle["words"])) == len(puzzle["words"])


def main():
    rng = random.Random(20261206)
    dictionary, freq = load_words()
    pool = answer_pool(dictionary, freq)
    pool_index = by_letters(pool)
    dictionary_index = by_letters(dictionary)
    dictionary_upper = {tr_upper(w) for w in dictionary}

    used_keys: set[str] = set()
    roots_by_length = {n: root_candidates(pool, n) for n in range(4, 8)}
    cursor = {n: 0 for n in roots_by_length}

    def next_puzzle(length, low, high, skip_rate=0.0):
        roots = roots_by_length[length]
        while cursor[length] < len(roots):
            root = roots[cursor[length]]
            cursor[length] += 1
            key = "".join(sorted(root))
            if key in used_keys or rng.random() < skip_rate:
                continue
            puzzle = make_puzzle(root, pool_index, pool, dictionary_index, low, high, rng)
            if puzzle:
                used_keys.add(key)
                return puzzle
        raise SystemExit(f"Out of {length}-letter roots")

    levels = []
    total = len(CHAPTERS) * LEVELS_PER_CHAPTER
    for level in range(total):
        length, low, high = band(level)
        levels.append(next_puzzle(length, low, high))

    # Daily puzzles: medium difficulty, never the same root as a level.
    daily = []
    for day in range(DAILY_COUNT):
        length = (5, 6, 6, 7)[day % 4]
        low, high = (5, 7) if length < 7 else (6, 8)
        daily.append(next_puzzle(length, low, high))
    daily_rng = random.Random(7)
    daily_rng.shuffle(daily)

    for puzzle in levels + daily:
        check(puzzle, dictionary_upper)

    chapters = []
    for c, (name, fact) in enumerate(CHAPTERS):
        chapters.append({
            "name": name,
            "fact": fact,
            "photo": f"assets/backgrounds/level_{c + 1:02}.jpg",
            "levels": levels[c * LEVELS_PER_CHAPTER:(c + 1) * LEVELS_PER_CHAPTER],
        })

    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "dictionary.txt").write_text(
        "\n".join(sorted(dictionary_upper)) + "\n", encoding="utf8")
    (OUT / "levels.json").write_text(
        json.dumps({"version": 2, "chapters": chapters}, ensure_ascii=False, separators=(",", ":")),
        encoding="utf8")
    (OUT / "daily.json").write_text(
        json.dumps({"version": 1, "puzzles": daily}, ensure_ascii=False, separators=(",", ":")),
        encoding="utf8")
    print(f"dictionary {len(dictionary_upper)} words, answers pool {len(pool)}")
    print(f"levels {len(levels)}, daily {len(daily)}")
    for i in (0, 9, 10, 39, 40, 109, 110, 199, 200, total - 1):
        p = levels[i]
        print(i + 1, p["letters"], len(p["words"]), f'{p["cols"]}x{p["rows"]}', p["words"], "bonus", p["bonusCount"])


if __name__ == "__main__":
    main()
