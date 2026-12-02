"""The "PF2012 original" tab: each Psychic Force 2012 fighter's move data from the Japanese wiki
(pf.swiki.jp), as written there, with the move and field names given in English beside them."""
import json
import urllib.parse
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter

import os
SWIKI = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'pf2012_swiki.json')
FETCHED = '2 Dec 2026'

# The PF2012 fighter -> (their wiki page names, the parsed pages' keys).
PAGES = {
    'Burn Griffiths': (['バーン'], ['burn']),
    'Richard Wong': (['ウォン'], ['wong']),
    'Emilio Michaelov': (['エミリオ'], ['emilio']),
    'Patty Myers': (['パティ'], ['patty']),
    'Keith Evans': (['キース'], ['keith']),
    'Genshin Kenjoh': (['玄信'], ['genshin']),
    'Gudeath': (['ガデス'], ['gudeath']),
    'Regina Belfrond': (['レジーナ'], ['regina']),
    'Wendy Ryan': (['ウェンディー'], ['wendy']),
    'Carlo Belfrond': (['カルロ'], ['carlo']),
    'Might': (['マイト'], ['might']),
    'Gates Oltsman': (['ゲイツ'], ['gates']),
    'Setsuna': (['刹那/通常技', '刹那/超能力技'], ['setsuna_normal', 'setsuna_psy']),
}

FIELDS = {
    'ダメージ': 'Damage', '硬直': 'Recovery', '発生': 'Startup', 'コマンド': 'Command (input)',
    '消費PSY': 'PSY cost', 'PSYゲージ消費': 'PSY cost', '弾速': 'Projectile speed', '誘導能力': 'Homing',
    '方向指定': 'Aim (direction)', '持続': 'Duration', '持続時間': 'Duration', '攻撃持続': 'Active',
    '方向撃ち分け': 'Aim choice (shoot in directions)', '方向補正': 'Turns toward opponent', '削りダメージ': 'Chip damage',
    'その他': 'Other notes', '空振り硬直': 'Recovery on whiff', '発生(通常時)': 'Startup (normal)',
    '発生(クイックダッシュ後)': 'Startup (after quick dash)', '硬直(通常時)': 'Recovery (normal)',
    '硬直(クイックダッシュ後)': 'Recovery (after quick dash)', '段数': 'Hits', '2発目': '2nd hit', '3発目': '3rd hit',
    '4発目': '4th hit', '総ダメージ': 'Total damage', '発生(１射)': 'Startup (1st shot)', '発生(２射)': 'Startup (2nd shot)',
    '発生(３射)': 'Startup (3rd shot)', '弱': 'Light', '強': 'Strong', '技名': 'Move', 'キャラ': 'Character',
}

MOVES = {
    '弱攻撃': 'Light attack', 'ダッシュ弱攻撃': 'Dash light attack', '強攻撃': 'Strong attack',
    'ダッシュ強攻撃': 'Dash strong attack', '弱打撃': 'Light attack', '強打撃': 'Strong attack',
    '弱ショット': 'Light shot', 'バリアブレイク': 'Barrier Break', 'つかみ': 'Catch (grab)', 'つかみ技': 'Catch (grab)',
    'PSYインパルス': 'PSY Impulse', 'PSYインパルス・弱': 'PSY Impulse (light)', 'PSYインパルス・強': 'PSY Impulse (strong)',
    '弱・弱・弱': 'String: L, L, L', '弱・強': 'String: L, S', '弱・弱・強': 'String: L, L, S',
    '弱・弱・弱・弱': 'String: L, L, L, L', '弱・強・弱': 'String: L, S, L', 'コンボ集': 'Combo list', '技名': 'Moves (table)',
    # Burn
    '弱ショット 【技名：スピットファイア】': 'Light shot: Spitfire', 'つかみ技 【技名：ブレイズコア】': 'Catch: Blaze Core',
    'フレイムシュート': 'Flame Shoot', 'バーニングトレイル': 'Burning Trail', 'エクスプローダー': 'Exploder',
    'トライアングルヒート': 'Triangle Heat', 'ノヴァフレア': 'Nova Flare',
    'ノヴァフレアショット（ノヴァフレア発生時）': 'Nova Flare Shot (while Nova Flare is out)', 'バーストエンド': 'Burst End',
    'ゴッドフェニックス': 'God Phoenix',
    # Carlo
    'ハイドロスパイラル': 'Hydro Spiral', 'ハイドロブレード': 'Hydro Blade', 'アクアジャベリン': 'Aqua Javelin',
    'ハイドロトラップ': 'Hydro Trap', 'アクアギムレット': 'Aqua Gimlet', 'バブルマイン': 'Bubble Mine',
    'サーペントプレス': 'Serpent Press',
    # Emilio
    '弱ショット（フォトンライン）': 'Light shot: Photon Line', 'つかみ（ルミナスジャッジメント）': 'Catch: Luminous Judgment',
    'シャイニングアロー': 'Shining Arrow', 'プリズムシール': 'Prism Seal', 'シーカーレイ': 'Seeker Ray',
    'プリズムリフレクター': 'Prism Reflector', 'リフレクターダッシュ': 'Reflector Dash', 'エンゼルハイロウ': 'Angel Halo',
    'トリニティレイ': 'Trinity Ray', 'アークエンゼル': 'Archangel',
    # Gates
    'TOWミサイル': 'TOW Missile', 'スタンコレダー': 'Stun Collider (Stun Spark)', 'プラズマカノン': 'Plasma Cannon',
    'Gクラッカー': 'G-Cracker', 'ブーストアーム': 'Boost Arm', '【追加入力】パイルバンカー': '> Pile Bunker (follow-up)',
    '【追加入力】ダブルブースト': '> Double Boost (follow-up)', 'オールレンジミサイル': 'All Range Missile',
    # Genshin
    '弱ショット 【技名：飛燕符】': 'Light shot: Hien-fu', 'つかみ技 【技名：封滅渇 】': 'Catch: Fumetsukatsu',
    '鬼火魂': 'Kikakon', '連炎符': 'Ren-enhu', '護法脚 【連炎符・追加入力】': '> Gohoukyaku (Ren-enhu follow-up)',
    '金剛輪': 'Kingourun', '轟雷珠': 'Gouraishyu', '符護術': 'Hugoshyutsu', '呪縛殺': 'Jyuubakusatsu',
    # Gudeath
    'プレッシャーダスト（弱ショット）': 'Light shot: Pressure Dust', 'リパルションウェイブ（つかみ）': 'Catch: Repulsion Wave',
    'グラビティーブリット': 'Gravity Bullet', 'メテオハンマー': 'Meteor Hammer',
    # Keith
    'フリジットランス': 'Frigid Lance', 'フリジットプリズン': 'Frigid Prison', 'フリジットスパイン': 'Frigid Spine',
    'フリジットスピアー': 'Frigid Spear', 'フリジットシェル': 'Frigid Shell', 'ブリザードトゥース': 'Blizzard Tooth',
    # Might
    'エレクトリッガー': 'Electrigger', 'ライトニングハウンド': 'Lightning Hound', 'マグネットアンカー': 'Magnet Anchor',
    'ライトニングソード': 'Lightning Sword', 'サンダーブレイク': 'Thunder Break', 'エクスキュージョン': 'Execution',
    # Patty
    '弱ショット 【技名：ディスコード】': 'Light shot: Discord', 'つかみ技 【技名：ハウルエチュード】': 'Catch: Howl Etude',
    'ホーリーウィスパー': 'Holy Whisper', 'プレリュードキー': 'Prelude Key',
    'エターナルハープ 【プレリュードキー・追加入力】': '> Eternal Harp (Prelude Key follow-up)', 'スイートトーン': 'Sweet Tone',
    '共鳴 【スイートトーン・追加入力】': '> Resonance (Sweet Tone follow-up)', 'ソニックラプソディー': 'Sonic Rhapsody',
    'リバースノイズ': 'Reverse Noise', 'ホーリーパージ': 'Holy Purge', 'セイントレクイエム': 'Saint Requiem',
    # Regina
    '弱ショット 【技名：ヒートルージュ】': 'Light shot: Heat Rouge', 'つかみ技 【技名：ヴェスタルヘヴン】': 'Catch: Vestal Heaven',
    'ブレイズショット': 'Blaze Shot', 'スパークレイン': 'Spark Rain', 'フレアブラスト': 'Flare Blast',
    'バーストウィップ': 'Burst Whip', 'ハイパーナパーム': 'Hyper Napalm', 'フレイムチェイサー': 'Flame Chaser',
    'アトミックバーナー': 'Atomic Burner',
    # Setsuna
    'シャドウフレア（ 弱ショット ）': 'Light shot: Shadow Flare', 'ナイトメアスラスト（ つかみ ）': 'Catch: Nightmare Thrust',
    'ダークサイドソウル（ 強ショット ）': 'Strong shot: Dark Side Soul', 'ダークウェッジ': 'Dark Wedge',
    'ミラーズコフィン': "Mirror's Coffin", 'ネガティブドレイン': 'Negative Drain', 'ダガーズシャドウ': "Dagger's Shadow",
    'ブラックサン': 'Black Sun', 'シェイディークラウド': 'Shady Cloud', 'ザ・ダークネス': 'The Darkness',
    # Wendy
    '弱ショット（エアカッター）': 'Light shot: Air Cutter', '掴み（サイクロンブレイク）': 'Catch: Cyclone Break',
    'エアクレセント（強ショット）': 'Strong shot: Air Crescent', 'エアスラッシャー': 'Air Slasher',
    'トライクレセント': 'Tri-Crescent', 'ボルテックスストリーム': 'Vortex Stream', 'アースゲイル': 'Earth Gale',
    'シルフィードダンス': 'Sylphid Dance', 'ミラージュステップ': 'Mirage Step',
    # Wong
    '咎めの烙印（ 弱ショット ）': 'Light shot: Brand of Blame', '時空の舞踏（ つかみ ）': 'Catch: Dance of Space-Time',
    '幻惑の軌跡（ 強ショット ）': 'Strong shot: Trail of Illusion', '【追加入力】相手の背後から出現': '> Appear behind them (follow-up)',
    '次元の瞬き': 'Blink of Dimension', '【追加入力】フェイント': '> Feint (follow-up)', '運命の選択': 'Choice of Fate',
    '虚空の幻影': 'Phantom of the Void', '戒めの洗礼': 'Baptism of Admonition', '【追加入力】剣12本追加': '> 12 more swords (follow-up)',
    '戦慄の伏線': 'Foreshadowing of Terror', '完全な世界': 'Perfect World', '悠久の誘い': 'Invitation to Eternity',
}

GLOSSARY = [
    ('F', 'frames (60 = 1 second)'),
    ('弱 / 強', 'Light (our Physical, X) / Strong (our Ranged, Y)'),
    ('→ ← ↓ in commands', 'forward (toward them) / back (away) / to the side; ←↓→ = back, side, forward'),
    ('QD / クイックダッシュ', 'quick dash'),
    ('ND', 'normal dash'),
    ('通常時', 'normally (not after a dash)'),
    ('BB', 'Barrier Break'),
    ('あり / なし', 'yes / no'),
    ('Damage', "the arcade's damage units (not ours: their health bars are a different size)"),
]

HEAD = Font(name='Arial', bold=True, color='FFFFFF')
HEAD_FILL = PatternFill('solid', start_color='2F3B52')
MOVE_FILL = PatternFill('solid', start_color='DDE3EE')
BOLD = Font(name='Arial', bold=True)
PLAIN = Font(name='Arial')
BOX = Border(*(Side(style='thin', color='C8CCD4'),) * 4)

_data = None


def add_tab(wb, pf):
    """Adds the PF2012 original tab (after the frame data) for fighter `pf`. Nothing if no page."""
    global _data
    if pf not in PAGES:
        return
    if _data is None:
        _data = json.load(open(SWIKI, encoding='utf-8'))
    names, keys = PAGES[pf]
    ws = wb.create_sheet(('PF2012 ' + pf)[:31])
    r = 1
    ws.cell(row=r, column=1, value='%s: original Psychic Force 2012 move data' % pf).font = Font(name='Arial', bold=True, size=14)
    r += 1
    for n in names:
        url = 'https://pf.swiki.jp/index.php?' + urllib.parse.quote(n)
        c = ws.cell(row=r, column=1, value='Source: the Japanese strategy wiki, ' + url)
        c.hyperlink = url
        c.font = Font(name='Arial', color='0563C1', underline='single')
        r += 1
    ws.cell(row=r, column=1, value=('Copied on %s exactly as the wiki writes it (Japanese values kept). The move and field names '
                                    'are translated in the English columns. These are the ARCADE game\'s numbers, for comparing '
                                    'with ours: they are not in our game.') % FETCHED).font = PLAIN
    r += 2
    ws.cell(row=r, column=1, value='Key').font = BOLD
    r += 1
    for k, v in GLOSSARY:
        ws.cell(row=r, column=1, value=k).font = PLAIN
        ws.cell(row=r, column=2, value=v).font = PLAIN
        r += 1
    r += 1
    heads = ['Move (English)', 'Move (Japanese)', 'Field (English)', 'Field (Japanese)', 'Value', 'Value 2', 'Value 3', 'Value 4']
    widths = [34, 30, 30, 20, 60, 22, 22, 22]
    for c, (h, w) in enumerate(zip(heads, widths), start=1):
        cell = ws.cell(row=r, column=c, value=h)
        cell.font = HEAD
        cell.fill = HEAD_FILL
        cell.border = BOX
        ws.column_dimensions[get_column_letter(c)].width = w
    ws.freeze_panes = 'A%d' % (r + 1)
    r += 1
    for key in keys:
        for m in _data[key]:
            jp = m['heading']
            en = MOVES.get(jp, '')
            first = True
            for row in m['rows']:
                label = row[0]
                vals = row[1:] if len(row) > 1 else []
                if first:
                    for c in range(1, len(heads) + 1):
                        ws.cell(row=r, column=c).fill = MOVE_FILL
                    ws.cell(row=r, column=1, value=en).font = BOLD
                    ws.cell(row=r, column=2, value=jp).font = BOLD
                    first = False
                ws.cell(row=r, column=3, value=FIELDS.get(label, '')).font = PLAIN
                ws.cell(row=r, column=4, value=label).font = PLAIN
                for i, v in enumerate(vals[:4]):
                    cell = ws.cell(row=r, column=5 + i, value=("'" + v) if v.startswith('=') else v)
                    cell.font = PLAIN
                    cell.alignment = Alignment(wrap_text=True, vertical='top')
                for c in range(3, len(heads) + 1):
                    ws.cell(row=r, column=c).border = BOX
                r += 1
