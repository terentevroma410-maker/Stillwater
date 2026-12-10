extends Node

signal language_changed(language_code: String)
signal settings_changed

const LANGUAGES := ["ru", "en", "es", "pt", "fr", "de", "it", "pl", "tr", "ja", "ko", "zh"]
const LANGUAGE_NAMES := ["Русский", "English", "Español", "Português", "Français", "Deutsch", "Italiano", "Polski", "Türkçe", "日本語", "한국어", "中文"]
const DEFAULT_TRANSLATIONS := {
	"game_title": ["STILLWATER", "STILLWATER", "STILLWATER", "STILLWATER", "STILLWATER", "STILLWATER", "STILLWATER", "STILLWATER", "STILLWATER", "STILLWATER", "STILLWATER", "STILLWATER"],
	"play": ["Играть", "Play", "Jugar", "Jogar", "Jouer", "Spielen", "Gioca", "Graj", "Oyna", "プレイ", "플레이", "开始游戏"],
	"settings": ["Настройки", "Settings", "Ajustes", "Configurações", "Paramètres", "Einstellungen", "Impostazioni", "Ustawienia", "Ayarlar", "設定", "설정", "设置"],
	"exit": ["Выход", "Quit", "Salir", "Sair", "Quitter", "Beenden", "Esci", "Wyjdź", "Çıkış", "終了", "종료", "退出"],
	"continue": ["Продолжить", "Continue", "Continuar", "Continuar", "Continuer", "Fortsetzen", "Continua", "Kontynuuj", "Devam et", "続ける", "계속하기", "继续"],
	"main_menu": ["В меню", "Main Menu", "Menú principal", "Menu principal", "Menu principal", "Hauptmenü", "Menu principale", "Menu główne", "Ana Menü", "メインメニュー", "메인 메뉴", "主菜单"],
	"language": ["Язык", "Language", "Idioma", "Idioma", "Langue", "Sprache", "Lingua", "Język", "Dil", "言語", "언어", "语言"],
	"volume": ["Громкость", "Volume", "Volumen", "Volume", "Volume", "Lautstärke", "Volume", "Głośność", "Ses", "音量", "음량", "音量"],
	"sensitivity": ["Чувствительность мыши", "Mouse Sensitivity", "Sensibilidad del ratón", "Sensibilidade do rato", "Sensibilité de la souris", "Mausempfindlichkeit", "Sensibilità del mouse", "Czułość myszy", "Fare Hassasiyeti", "マウス感度", "마우스 감도", "鼠标灵敏度"],
	"controls": ["Управление", "Controls", "Controles", "Controlos", "Commandes", "Steuerung", "Comandi", "Sterowanie", "Kontroller", "操作", "조작", "控制"],
	"control_boat_hint": ["Те же клавиши «Вперёд/Назад/Влево/Вправо» управляют движением и поворотом лодки.", "The same Forward/Backward/Left/Right keys move you on shore and steer the boat.", "Las mismas teclas adelante/atrás/izquierda/derecha te mueven en tierra y dirigen el barco.", "As mesmas teclas frente/trás/esquerda/direita movem em terra e controlam o barco.", "Les mêmes touches avant/arrière/gauche/droite servent à se déplacer à terre et à diriger le bateau.", "Dieselben Tasten für vor/zurück/links/rechts bewegen dich an Land und steuern das Boot.", "Gli stessi tasti avanti/indietro/sinistra/destra servono per muoversi a terra e guidare la barca.", "Te same klawisze przód/tył/lewo/prawo służą do poruszania się na lądzie i sterowania łodzią.", "Aynı ileri/geri/sol/sağ tuşları karada hareket ve tekneyi yönlendirme için kullanılır.", "前後左右のキーは、陸上の移動とボートの操縦に共通です。", "앞/뒤/왼쪽/오른쪽 키는 육지 이동과 보트 조종에 공통으로 사용됩니다.", "前进/后退/左/右键同时用于岸上移动和操纵船只。"],
	"control_move_forward": ["Вперёд", "Move forward", "Avanzar", "Avançar", "Avancer", "Vorwärts", "Avanti", "Do przodu", "İleri", "前進", "전진", "前进"],
	"control_move_backward": ["Назад", "Move backward", "Retroceder", "Recuar", "Reculer", "Rückwärts", "Indietro", "Do tyłu", "Geri", "後退", "후진", "后退"],
	"control_move_left": ["Влево / поворот влево", "Move / turn left", "Mover / girar a la izquierda", "Mover / virar à esquerda", "Se déplacer / tourner à gauche", "Bewegen / links drehen", "Muovi / gira a sinistra", "Ruch / skręt w lewo", "Sola hareket / dön", "左移動 / 左旋回", "왼쪽 이동 / 회전", "左移 / 左转"],
	"control_move_right": ["Вправо / поворот вправо", "Move / turn right", "Mover / girar a la derecha", "Mover / virar à direita", "Se déplacer / tourner à droite", "Bewegen / rechts drehen", "Muovi / gira a destra", "Ruch / skręt w prawo", "Sağa hareket / dön", "右移動 / 右旋回", "오른쪽 이동 / 회전", "右移 / 右转"],
	"control_fishing_action": ["Забросить / подсечь / тянуть", "Cast / hook / reel", "Lanzar / enganchar / recoger", "Lançar / fisgar / recolher", "Lancer / ferrer / remonter", "Auswerfen / anschlagen / einholen", "Lancia / aggancia / recupera", "Zarzuć / zatnij / holuj", "At / yakala / sar", "投げる / 合わせる / 巻く", "던지기 / 챔질 / 감기", "抛竿 / 扬竿 / 收线"],
	"control_shore_interact": ["Сойти на берег / сесть в лодку", "Disembark / board boat", "Bajar / subir al bote", "Desembarcar / embarcar", "Descendre / remonter dans le bateau", "An Land gehen / ins Boot steigen", "Sbarca / sali in barca", "Zejdź na ląd / wsiądź do łodzi", "Karaya çık / tekneye bin", "上陸 / 乗船", "하선 / 승선", "上岸 / 上船"],
	"control_basket_inspect": ["Осмотреть садок", "Inspect basket", "Revisar cesta", "Ver cesto", "Inspecter le panier", "Fischkorb ansehen", "Ispeziona il cesto", "Obejrzyj kosz", "Sepeti incele", "魚かごを見る", "바구니 확인", "查看鱼篓"],
	"control_pause_game": ["Пауза / назад", "Pause / back", "Pausa / volver", "Pausa / voltar", "Pause / retour", "Pause / zurück", "Pausa / indietro", "Pauza / wstecz", "Duraklat / geri", "一時停止 / 戻る", "일시 정지 / 뒤로", "暂停 / 返回"],
	"control_relight_lantern": ["Зажечь фонарь", "Relight lantern", "Reavivar farol", "Acender lanterna", "Rallumer la lanterne", "Laterne anzünden", "Riaccendi la lanterna", "Zapal latarnię", "Feneri yak", "ランタンを再点灯", "랜턴 다시 켜기", "重新点亮提灯"],
	"control_rebind_hint": ["Выберите действие и нажмите клавишу или кнопку. Esc — отмена; ожидание отменится через 10 секунд.", "Select an action, then press a key or button. Esc cancels; capture ends after 10 seconds.", "Elige una acción y pulsa una tecla o botón. Esc cancela; la captura termina en 10 segundos.", "Escolha uma ação e prima uma tecla ou botão. Esc cancela; a captura termina em 10 segundos.", "Choisissez une action puis appuyez sur une touche ou un bouton. Échap annule ; délai de 10 secondes.", "Aktion wählen und Taste oder Knopf drücken. Esc bricht ab; Abbruch nach 10 Sekunden.", "Scegli un'azione e premi un tasto o pulsante. Esc annulla; acquisizione annullata dopo 10 secondi.", "Wybierz akcję i naciśnij klawisz lub przycisk. Esc anuluje; koniec po 10 sekundach.", "Bir eylem seçip tuşa veya düğmeye basın. Esc iptal eder; 10 saniye sonra sona erer.", "操作を選び、キーまたはボタンを押してください。Escでキャンセル、10秒で解除。", "동작을 선택하고 키 또는 버튼을 누르세요. Esc로 취소, 10초 후 자동 종료.", "选择操作后按下按键或按钮。Esc 取消；10 秒后自动结束。"],
	"control_press_binding": ["Нажмите клавишу или кнопку… (Esc — отмена)", "Press a key or button… (Esc to cancel)", "Pulsa una tecla o botón… (Esc para cancelar)", "Prima uma tecla ou botão… (Esc para cancelar)", "Appuyez sur une touche ou un bouton… (Échap pour annuler)", "Taste oder Knopf drücken… (Esc zum Abbrechen)", "Premi un tasto o pulsante… (Esc per annullare)", "Naciśnij klawisz lub przycisk… (Esc anuluje)", "Bir tuşa veya düğmeye basın… (Esc iptal eder)", "キーまたはボタンを押す…（Escで取消）", "키 또는 버튼을 누르세요… (Esc 취소)", "请按下按键或按钮…（Esc 取消）"],
	"control_binding_conflict": ["Эта кнопка уже назначена другому действию.", "That input is already assigned to another action.", "Esa entrada ya está asignada a otra acción.", "Essa entrada já está atribuída a outra ação.", "Cette entrée est déjà attribuée à une autre action.", "Diese Eingabe ist bereits einer anderen Aktion zugewiesen.", "Questo input è già assegnato a un'altra azione.", "To wejście jest już przypisane do innej akcji.", "Bu girdi başka bir eyleme atanmış.", "この入力は別の操作に割り当て済みです。", "이 입력은 다른 동작에 이미 지정되어 있습니다.", "此输入已分配给其他操作。"],
	"control_unbound": ["Не назначено", "Unassigned", "Sin asignar", "Não atribuído", "Non attribué", "Nicht zugewiesen", "Non assegnato", "Nieprzypisane", "Atanmamış", "未割り当て", "할당되지 않음", "未分配"],
	"control_reset": ["Сбросить управление", "Reset controls", "Restablecer controles", "Repor controlos", "Réinitialiser les commandes", "Steuerung zurücksetzen", "Reimposta comandi", "Przywróć sterowanie", "Kontrolleri sıfırla", "操作をリセット", "조작 초기화", "重置控制"],
	"back": ["Назад", "Back", "Volver", "Voltar", "Retour", "Zurück", "Indietro", "Wstecz", "Geri", "戻る", "뒤로", "返回"],
	"fish_barracuda": ["Глубоководная барракуда", "Deepwater Barracuda", "Barracuda de aguas profundas", "Barracuda das profundezas", "Barracuda des grands fonds", "Tiefseebarrakuda", "Barracuda degli abissi", "Barrakuda głębinowa", "Derin Deniz Baraküdası", "深海バラクーダ", "심해 바라쿠다", "深海梭鱼"],
	"fish_carp": ["Мёртвый карп", "Dead Carp", "Carpa muerta", "Carpa morta", "Carpe morte", "Toter Karpfen", "Carpa morta", "Martwy karp", "Ölü Sazan", "死んだコイ", "죽은 잉어", "死鲤"],
	"fish_catfish": ["Слепой болотный сом", "Blind Marsh Catfish", "Siluro ciego del pantano", "Bagre cego do pântano", "Poisson-chat aveugle des marais", "Blinder Sumpfwels", "Pesce gatto cieco della palude", "Ślepy sum bagienny", "Kör Bataklık Yayın Balığı", "盲目の沼ナマズ", "눈먼 늪 메기", "盲眼沼泽鲶鱼"],
	"fish_clownfish": ["Улыбающаяся рыба-марионетка", "Grinning Puppetfish", "Pez payaso sonriente", "Peixe-palhaço sorridente", "Poisson-clown grimaçant", "Grinsender Clownfisch", "Pesce pagliaccio ghignante", "Uśmiechnięta ryba-marionetka", "Sırıtan Palyaço Balığı", "笑う操り人形魚", "웃는 꼭두각시 물고기", "咧嘴小丑鱼"],
	"fish_perch": ["Костяной окунь", "Bone Perch", "Perca de hueso", "Perca de ossos", "Perche osseuse", "Knochenbarsch", "Persico d'ossa", "Kostny okoń", "Kemikli Levrek", "骨のパーチ", "뼈 농어", "骸骨鲈鱼"],
	"fish_rainbow_trout": ["Радужная форель из тьмы", "Darkwater Rainbow Trout", "Trucha arcoíris de aguas oscuras", "Truta-arco-íris das águas sombrias", "Truite arc-en-ciel des eaux noires", "Regenbogenforelle aus der Finsternis", "Trota iridea delle acque oscure", "Tęczowy pstrąg z mrocznych wód", "Karanlık Suların Gökkuşağı Alabalığı", "暗水のニジマス", "어둠의 무지개송어", "暗水虹鳟"],
	"fish_salmon": ["Бледный лосось", "Pale Salmon", "Salmón pálido", "Salmão pálido", "Saumon pâle", "Blasser Lachs", "Salmone pallido", "Blady łosoś", "Solgun Somon", "青白いサケ", "창백한 연어", "苍白鲑鱼"],
	"fish_tuna": ["Бледный тунец", "Pale Tuna", "Atún pálido", "Atum pálido", "Thon pâle", "Blasser Thunfisch", "Tonno pallido", "Blady tuńczyk", "Solgun Orkinos", "青白いマグロ", "창백한 참치", "苍白金枪鱼"],
	"kg": ["кг", "kg", "kg", "kg", "kg", "kg", "kg", "kg", "kg", "kg", "kg", "千克"],
	"basket_title": ["Садок", "Fish Basket", "Cesta de peces", "Cesto de peixes", "Bourriche", "Fischkorb", "Cesto dei pesci", "Kosz na ryby", "Balık Sepeti", "魚かご", "물고기 바구니", "鱼篓"],
	"total_weight": ["Общий вес", "Total weight", "Peso total", "Peso total", "Poids total", "Gesamtgewicht", "Peso totale", "Łączna waga", "Toplam ağırlık", "合計重量", "총 무게", "总重量"],
	"basket_hint": ["[TAB / E] — Осмотреть садок", "[TAB / E] — Inspect basket", "[TAB / E] — Ver cesta", "[TAB / E] — Ver cesto", "[TAB / E] — Voir la bourriche", "[TAB / E] — Fischkorb ansehen", "[TAB / E] — Ispeziona il cesto", "[TAB / E] — Zobacz kosz", "[TAB / E] — Sepeti incele", "[TAB / E] — 魚かごを見る", "[TAB / E] — 바구니 확인", "[TAB / E] — 查看鱼篓"],
	"basket_empty": ["Садок пуст", "The basket is empty", "La cesta está vacía", "O cesto está vazio", "La bourriche est vide", "Der Fischkorb ist leer", "Il cesto è vuoto", "Kosz jest pusty", "Sepet boş", "魚かごは空です", "바구니가 비어 있습니다", "鱼篓是空的"],
	"ending_text": ["Океан никогда не возвращает то, что забрал.", "The ocean never gives back what it takes.", "El océano nunca devuelve lo que se lleva.", "O oceano nunca devolve o que leva.", "L’océan ne rend jamais ce qu’il prend.", "Der Ozean gibt niemals zurück, was er nimmt.", "L’oceano non restituisce mai ciò che prende.", "Ocean nigdy nie oddaje tego, co zabiera.", "Okyanus aldığı şeyi asla geri vermez.", "海は奪ったものを決して返さない。", "바다는 빼앗은 것을 결코 돌려주지 않는다.", "海洋从不归还它夺走的东西。"],
	"abyss_arrival": ["Вода здесь чернее и глубже. Что-то древнее шевелится на дне.", "The water is darker and deeper here. Something ancient stirs below.", "El agua es más negra y profunda aquí. Algo antiguo se mueve en el fondo.", "A água aqui é mais escura e profunda. Algo antigo se agita no fundo.", "L’eau est plus noire et plus profonde ici. Quelque chose d’ancien remue au fond.", "Das Wasser ist hier schwärzer und tiefer. Etwas Uraltes regt sich am Grund.", "Qui l’acqua è più nera e profonda. Qualcosa di antico si muove sul fondo.", "Woda jest tu czarniejsza i głębsza. Coś pradawnego porusza się na dnie.", "Burada su daha kara ve derin. Dipte kadim bir şey kıpırdıyor.", "ここは水がより黒く、深い。古き何かが海底で蠢いている。", "이곳의 물은 더 어둡고 깊다. 바닥에서 오래된 무언가가 꿈틀댄다.", "这里的海水更加漆黑深邃。某种古老的东西正在海底蠢动。"],
	"abyss_required": ["Здесь больше нечего ловить. Ищите зловещее свечение за горизонтом.", "There is nothing left to catch here. Seek the ominous glow beyond the horizon.", "Aquí ya no queda nada que pescar. Busca el resplandor siniestro más allá del horizonte.", "Não há mais nada para pescar aqui. Procure o brilho sinistro além do horizonte.", "Il n’y a plus rien à pêcher ici. Cherchez la lueur sinistre au-delà de l’horizon.", "Hier gibt es nichts mehr zu fangen. Suche das unheilvolle Leuchten jenseits des Horizonts.", "Qui non c’è più nulla da pescare. Cerca il bagliore sinistro oltre l’orizzonte.", "Nie ma tu już nic do złowienia. Szukaj złowrogiej poświaty za horyzontem.", "Burada yakalanacak başka bir şey yok. Ufkun ötesindeki uğursuz parıltıyı ara.", "ここにはもう釣るものがない。水平線の向こうの不吉な光を探せ。", "이곳에는 더 잡을 것이 없다. 수평선 너머의 불길한 빛을 찾아라.", "这里已经没有东西可钓了。去寻找地平线之外那不祥的微光。"],
	"ending_catches": ["Улов: %d", "Catch: %d", "Capturas: %d", "Pescado: %d", "Prises : %d", "Fang: %d", "Pescato: %d", "Połów: %d", "Av: %d", "釣果：%d", "어획량: %d", "渔获：%d"],
	"relight_lantern": ["Нажмите [F], чтобы зажечь фонарь", "Press [F] to relight lantern", "Pulsa [F] para encender la linterna", "Pressione [F] para reacender a lanterna", "Appuyez sur [F] pour rallumer la lanterne", "Drücke [F], um die Laterne anzuzünden", "Premi [F] per riaccendere la lanterna", "Naciśnij [F], aby zapalić latarnię", "[F] tuşuna basarak feneri yak", "[F] を押してランタンを灯す", "[F]를 눌러 랜턴을 켜세요", "按 [F] 点亮提灯"],
	"abyssal_angler": ["Удильщик Бездны", "Abyssal Angler", "Rape abisal", "Tamboril abissal", "Baudroie abyssale", "Abgrund-Anglerfisch", "Rana pescatrice abissale", "Żabnica otchłani", "Uçurum Fener Balığı", "深淵のアンコウ", "심연 아귀", "深渊鮟鱇"],
	"pale_eel": ["Бледный угорь", "Pale Eel", "Anguila pálida", "Enguia pálida", "Anguille pâle", "Blasser Aal", "Anguilla pallida", "Blady węgorz", "Solgun Yılan Balığı", "蒼白のウナギ", "창백한 장어", "苍白鳗鱼"],
	"void_leviathan_spawn": ["Отродье Бездны", "Void Leviathan Spawn", "Cría del Leviatán del Vacío", "Filhote do Leviatã do Vazio", "Rejeton du Léviathan du Vide", "Brut des Leeren-Leviathans", "Prole del Leviatano del Vuoto", "Pomiot Lewiatana Otchłani", "Boşluk Leviathanı Yavrusu", "虚無のリヴァイアサンの幼体", "공허 리바이어던의 새끼", "虚空利维坦幼体"],
	"rusted_compass": ["Ржавый компас", "Rusted Compass", "Brújula oxidada", "Bússola enferrujada", "Boussole rouillée", "Verrosteter Kompass", "Bussola arrugginita", "Zardzewiały kompas", "Paslı pusula", "錆びたコンパス", "녹슨 나침반", "锈蚀的罗盘"],
	"sunken_logbook": ["Затонувший судовой журнал", "Sunken Logbook", "Bitácora hundida", "Diário de bordo afundado", "Journal de bord englouti", "Versunkenes Logbuch", "Diario di bordo sommerso", "Zatopiony dziennik pokładowy", "Batık seyir defteri", "沈没した航海日誌", "가라앉은 항해일지", "沉没的航海日志"],
	"artifact_compass_msg": ["Стрелка бешено крутится... и указывает строго вниз.", "The needle spins wildly... pointing straight down.", "La aguja gira sin control... y apunta directamente hacia abajo.", "A agulha gira loucamente... apontando direto para baixo.", "L’aiguille tourne follement... et pointe droit vers le bas.", "Die Nadel dreht sich wie wild... und zeigt direkt nach unten.", "L’ago gira vorticosamente... e punta dritto verso il basso.", "Igła wiruje jak szalona... wskazując prosto w dół.", "İbre çılgınca dönüyor... ve dosdoğru aşağıyı gösteriyor.", "針が激しく回り... 真下を指している。", "바늘이 미친 듯이 돌더니... 바로 아래를 가리킨다.", "指针疯狂旋转……直直地指向下方。"],
	"artifact_logbook_msg": ["Последняя запись: «Что бы ни случилось, не давай фонарю погаснуть».", "Last entry: 'Whatever you do, don't let the lantern die.'", "Última entrada: «Pase lo que pase, no dejes que se apague la linterna».", "Última anotação: «Aconteça o que acontecer, não deixe a lanterna apagar».", "Dernière entrée : « Quoi qu’il arrive, ne laissez pas la lanterne s’éteindre. »", "Letzter Eintrag: „Was auch immer geschieht, lass die Laterne nicht ausgehen.“", "Ultima annotazione: «Qualunque cosa accada, non lasciare spegnere la lanterna.»", "Ostatni wpis: „Cokolwiek się stanie, nie pozwól zgasnąć latarni.”", "Son kayıt: “Ne olursa olsun fenerin sönmesine izin verme.”", "最後の記録：「何があっても、ランタンを消すな。」", "마지막 기록: '무슨 일이 있어도 랜턴이 꺼지게 두지 마.'", "最后一条记录：“无论发生什么，都别让提灯熄灭。”"],
	"shore_disembark": ["Сойти на берег", "Disembark", "Bajar a tierra", "Desembarcar", "Descendre à terre", "An Land gehen", "Sbarca", "Zejdź na ląd", "Karaya çık", "上陸する", "해안으로 내리기", "上岸"],
	"shore_embark": ["Вернуться в лодку", "Board the boat", "Volver al bote", "Voltar ao barco", "Remonter dans la barque", "Ins Boot steigen", "Torna alla barca", "Wsiądź do łodzi", "Tekneye bin", "船に戻る", "배에 타기", "回到船上"],
	"shore_cast_blocked": ["Забросьте удочку в воду, а не в скалу.", "Aim the cast into open water, not into the rocks.", "Lanza hacia el agua, no contra las rocas.", "Lance para a água, não contra as rochas.", "Lancez vers l’eau libre, pas vers les rochers.", "Wirf ins offene Wasser, nicht gegen die Felsen.", "Lancia in acqua libera, non contro gli scogli.", "Zarzucaj w otwartą wodę, nie w skały.", "Kayayı değil, açık suyu hedefle.", "岩ではなく、開けた水面に投げてください。", "바위가 아닌 트인 바다를 향해 던지세요.", "请朝开阔水域抛竿，不要对着岩石。"],
	"best_record": ["Рекорд улова", "Best Catch Record", "Récord de captura", "Recorde de pesca", "Record de prise", "Bester Fangrekord", "Miglior record di pesca", "Rekord połowu", "En İyi Av Rekoru", "最高釣果記録", "최고 어획 기록", "最佳捕获纪录"],
	"credits": ["Кредиты", "Credits", "Créditos", "Créditos", "Crédits", "Kredite", "Crediti", "Kredyty", "Kredi", "クレジット", "크레딧", "点数"],
	"sell_catch": ["Продать улов", "Sell catch", "Vender captura", "Vender pescado", "Vendre la prise", "Fang verkaufen", "Vendi il pescato", "Sprzedaj połów", "Avı sat", "釣果を売る", "어획물 판매", "出售渔获"],
	"radar_name": ["Глубоководный радар", "Deep-Sea Radar", "Radar de aguas profundas", "Radar de águas profundas", "Radar des grands fonds", "Tiefseeradar", "Radar per acque profonde", "Radar głębinowy", "Derin Deniz Radarı", "深海レーダー", "심해 레이더", "深海雷达"],
	"radar_buy": ["Купить радар", "Buy radar", "Comprar radar", "Comprar radar", "Acheter le radar", "Radar kaufen", "Acquista radar", "Kup radar", "Radar satın al", "レーダーを購入", "레이더 구매", "购买雷达"],
	"radar_owned": ["Радар установлен", "Radar installed", "Radar instalado", "Radar instalado", "Radar installé", "Radar installiert", "Radar installato", "Radar zainstalowany", "Radar kuruldu", "レーダー設置済み", "레이더 설치됨", "雷达已安装"],
	"radar_hint": ["Экран указывает путь к Острову Бездны.", "The display points toward the Abyss Island.", "La pantalla señala hacia la Isla del Abismo.", "A tela aponta para a Ilha do Abismo.", "L’écran indique la direction de l’Île des Abysses.", "Das Display weist zur Abgrundinsel.", "Il display indica la direzione dell’Isola dell’Abisso.", "Ekran wskazuje drogę na Wyspę Otchłani.", "Ekran Uçurum Adası'nı gösteriyor.", "画面が深淵の島の方角を示す。", "화면이 심연의 섬 방향을 가리킵니다.", "屏幕指向深渊之岛。"]
}

var language_code := "ru"
var master_volume := 0.8
var mouse_sensitivity := 0.0025
var _settings := ConfigFile.new()
var _save := ConfigFile.new()
var best_weight := 0.0
var credit_balance := 0
var radar_purchased := false
const CONTROL_ACTIONS: Array[String] = [
	"move_forward",
	"move_backward",
	"move_left",
	"move_right",
	"fishing_action",
	"shore_interact",
	"basket_inspect",
	"pause_game",
	"relight_lantern"
]

func _ready() -> void:
	var error := _settings.load("user://settings.cfg")
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_error("Unable to load settings.cfg: %s" % error_string(error))
	language_code = String(_settings.get_value("settings", "language", "en"))
	if not LANGUAGES.has(language_code):
		language_code = "en"
	master_volume = clampf(float(_settings.get_value("settings", "master_volume", 0.8)), 0.0, 1.0)
	mouse_sensitivity = clampf(float(_settings.get_value("settings", "mouse_sensitivity", 0.0025)), 0.0005, 0.01)
	var save_error := _save.load("user://save.cfg")
	if save_error != OK and save_error != ERR_FILE_NOT_FOUND:
		push_error("Unable to load save.cfg: %s" % error_string(save_error))
	_configure_controls()
	var saved_best_weight := float(_save.get_value("records", "best_weight", 0.0))
	if is_finite(saved_best_weight):
		best_weight = maxf(saved_best_weight, 0.0)
	credit_balance = maxi(int(_save.get_value("economy", "credits", 0)), 0)
	radar_purchased = bool(_save.get_value("equipment", "deep_sea_radar", false))
	_apply_volume()

func add_credits(amount: int) -> void:
	if amount <= 0:
		push_error("Credit reward must be positive")
		return
	credit_balance += amount
	_save_progression()

func purchase_deep_sea_radar(cost: int) -> bool:
	if cost <= 0:
		push_error("Radar cost must be positive")
		return false
	if radar_purchased or credit_balance < cost:
		return false
	credit_balance -= cost
	radar_purchased = true
	_save_progression()
	return true

func record_best_weight(weight: float) -> void:
	if not is_finite(weight) or weight <= best_weight:
		return
	best_weight = weight
	_save.set_value("records", "best_weight", best_weight)
	var error := _save.save("user://save.cfg")
	if error != OK:
		push_error("Unable to save best catch record: %s" % error_string(error))

func _save_progression() -> void:
	_save.set_value("economy", "credits", credit_balance)
	_save.set_value("equipment", "deep_sea_radar", radar_purchased)
	var error := _save.save("user://save.cfg")
	if error != OK:
		push_error("Unable to save progression to save.cfg: %s" % error_string(error))

func tr_key(key: String) -> String:
	var values: Array = DEFAULT_TRANSLATIONS.get(key, [])
	if values.is_empty():
		push_warning("Missing localization key: %s" % key)
		return key
	return String(values[LANGUAGES.find(language_code)])

func fish_name(fish_key: String) -> String:
	return tr_key("fish_" + fish_key.to_snake_case())

func set_language(code: String) -> void:
	if not LANGUAGES.has(code):
		push_error("Unsupported language code: %s" % code)
		return
	if language_code == code:
		return
	language_code = code
	_save_settings()
	language_changed.emit(language_code)

func set_master_volume(value: float) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	_apply_volume()
	_save_settings()
	settings_changed.emit()

func set_mouse_sensitivity(value: float) -> void:
	mouse_sensitivity = clampf(value, 0.0005, 0.01)
	_save_settings()
	settings_changed.emit()

func get_control_actions() -> Array[String]:
	return CONTROL_ACTIONS.duplicate()

func get_control_events(action: StringName) -> Array[InputEvent]:
	if not CONTROL_ACTIONS.has(String(action)) or not InputMap.has_action(action):
		push_error("Unknown configurable control action: %s" % action)
		return []
	return InputMap.action_get_events(action)

func get_control_binding_text(action: StringName) -> String:
	var binding_parts := PackedStringArray()
	for event in get_control_events(action):
		binding_parts.append(event.as_text())
	return ", ".join(binding_parts) if not binding_parts.is_empty() else tr_key("control_unbound")

func set_control_binding(action: StringName, event: InputEvent) -> bool:
	if not CONTROL_ACTIONS.has(String(action)):
		push_error("Unknown configurable control action: %s" % action)
		return false
	if not _is_supported_control_event(event):
		push_error("Unsupported input event for control action: %s" % action)
		return false
	for other_action in CONTROL_ACTIONS:
		if other_action == String(action):
			continue
		for existing_event in InputMap.action_get_events(other_action):
			if event.is_match(existing_event, true):
				return false
	InputMap.action_erase_events(action)
	InputMap.action_add_event(action, event)
	_save_settings()
	settings_changed.emit()
	return true

func reset_control_bindings() -> void:
	_install_default_control_bindings()
	_save_settings()
	settings_changed.emit()

func _apply_volume() -> void:
	var master_bus := AudioServer.get_bus_index("Master")
	if master_bus < 0:
		push_error("Audio bus 'Master' does not exist")
		return
	AudioServer.set_bus_volume_db(master_bus, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_mute(master_bus, is_zero_approx(master_volume))

func _save_settings() -> void:
	_settings.set_value("settings", "language", language_code)
	_settings.set_value("settings", "master_volume", master_volume)
	_settings.set_value("settings", "mouse_sensitivity", mouse_sensitivity)
	for action in CONTROL_ACTIONS:
		var saved_events: Array[Dictionary] = []
		for event in InputMap.action_get_events(action):
			var event_data := _serialize_control_event(event)
			if not event_data.is_empty():
				saved_events.append(event_data)
		_settings.set_value("controls", action, saved_events)
	var error := _settings.save("user://settings.cfg")
	if error != OK:
		push_error("Unable to save settings.cfg: %s" % error_string(error))

func _configure_controls() -> void:
	_install_default_control_bindings()
	for action in CONTROL_ACTIONS:
		if not _settings.has_section_key("controls", action):
			continue
		var stored_events: Variant = _settings.get_value("controls", action)
		if not stored_events is Array:
			push_error("Invalid saved control bindings for action: %s" % action)
			continue
		var restored_events: Array[InputEvent] = []
		for event_data in stored_events:
			if not event_data is Dictionary:
				push_error("Invalid saved input event for action: %s" % action)
				continue
			var event := _deserialize_control_event(event_data)
			if event != null:
				restored_events.append(event)
		if not restored_events.is_empty():
			InputMap.action_erase_events(action)
			for event in restored_events:
				InputMap.action_add_event(action, event)

func _install_default_control_bindings() -> void:
	for action in CONTROL_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
	_add_default_key("move_forward", KEY_W, true)
	_add_default_key("move_forward", KEY_UP)
	_add_default_key("move_backward", KEY_S, true)
	_add_default_key("move_backward", KEY_DOWN)
	_add_default_key("move_left", KEY_A, true)
	_add_default_key("move_left", KEY_LEFT)
	_add_default_key("move_right", KEY_D, true)
	_add_default_key("move_right", KEY_RIGHT)
	var fishing_event := InputEventMouseButton.new()
	fishing_event.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("fishing_action", fishing_event)
	_add_default_key("shore_interact", KEY_G, true)
	_add_default_key("basket_inspect", KEY_TAB, true)
	_add_default_key("basket_inspect", KEY_E, true)
	_add_default_key("pause_game", KEY_ESCAPE)
	_add_default_key("relight_lantern", KEY_F, true)

func _add_default_key(action: StringName, keycode: Key, physical: bool = false) -> void:
	var event := InputEventKey.new()
	if physical:
		event.physical_keycode = keycode
	else:
		event.keycode = keycode
	InputMap.action_add_event(action, event)

func _is_supported_control_event(event: InputEvent) -> bool:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return key_event.keycode != KEY_ESCAPE \
			and key_event.physical_keycode != KEY_ESCAPE \
			and key_event.keycode not in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META] \
			and key_event.physical_keycode not in [KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_META]
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		return mouse_event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]
	return event is InputEventJoypadButton

func _serialize_control_event(event: InputEvent) -> Dictionary:
	if event is InputEventKey:
		var key_event := event as InputEventKey
		return {
			"type": "key",
			"keycode": key_event.keycode,
			"physical_keycode": key_event.physical_keycode,
			"shift": key_event.shift_pressed,
			"ctrl": key_event.ctrl_pressed,
			"alt": key_event.alt_pressed,
			"meta": key_event.meta_pressed
		}
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		return {"type": "mouse_button", "button_index": mouse_event.button_index}
	if event is InputEventJoypadButton:
		var joy_event := event as InputEventJoypadButton
		return {"type": "joy_button", "button_index": joy_event.button_index, "device": joy_event.device}
	return {}

func _deserialize_control_event(event_data: Dictionary) -> InputEvent:
	match String(event_data.get("type", "")):
		"key":
			var key_event := InputEventKey.new()
			key_event.keycode = int(event_data.get("keycode", 0)) as Key
			key_event.physical_keycode = int(event_data.get("physical_keycode", 0)) as Key
			key_event.shift_pressed = bool(event_data.get("shift", false))
			key_event.ctrl_pressed = bool(event_data.get("ctrl", false))
			key_event.alt_pressed = bool(event_data.get("alt", false))
			key_event.meta_pressed = bool(event_data.get("meta", false))
			return key_event if _is_supported_control_event(key_event) else null
		"mouse_button":
			var mouse_event := InputEventMouseButton.new()
			mouse_event.button_index = int(event_data.get("button_index", 0)) as MouseButton
			return mouse_event if _is_supported_control_event(mouse_event) else null
		"joy_button":
			var joy_event := InputEventJoypadButton.new()
			joy_event.button_index = int(event_data.get("button_index", -1)) as JoyButton
			joy_event.device = int(event_data.get("device", -1))
			return joy_event if _is_supported_control_event(joy_event) else null
	return null
