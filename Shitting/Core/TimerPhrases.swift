/// 四组动静交替出现。只在开局时打乱，避免每次刷新数字都换词。
struct TimerPhrases {
    private let groups = [
        // 使劲
        ["吭哧吭哧…", "嗯——！", "嘿咻！嘿咻！", "哼哧、哼哧…", "呼——哈！", "唔…嗯！",
         "吭——唷！", "一二三，嗯——！", "唔——嗯！", "嘶——呼——",
         "HNNNGH!", "Heave… ho!", "One more push!", "Here goes nothing!", "Full steam ahead!"],
        // 放气
        ["噗——", "噗叽！", "噗、噗噗！", "噗嗤！", "噗……咦？", "嘶——噗！",
         "噗噜噗噜…", "噗嘟！", "噗嘶——", "嘟——嘟——",
         "Pffft… Who, me?", "Toot toot!", "BRAAAP!", "Poot… excuse me!", "Pfrrrt!"],
        // 掉落与水声
        ["噗通！", "扑通扑通！", "咚！咚咚！", "啪嗒、啪嗒！", "啵！", "哗啦——",
         "哗啦啦！", "稀里哗啦…", "咚咚咚——！", "啪叽！",
         "Ker-PLUNK!", "Plop! Nailed it.", "Bombs away!", "Ker-splash!", "Bloop bloop!"],
        // 肚子叫
        ["咕噜咕噜…", "咕嘟咕嘟…", "咕——噜？", "叽里咕噜…", "咕叽咕叽…", "咕咚、咕咚…",
         "咕噜噜——", "咕嘟——咕嘟——", "咕噜？咕噜！", "咕咕咕…",
         "Grrrumble…", "Gurgle… uh-oh.", "Code brown!", "Rumbly tumbly…", "Uh-oh. Incoming!"]
    ].map { $0.shuffled() }

    /// 全部拟声词（已打乱）。
    var allPhrases: [String] { groups.flatMap { $0 } }

    func phrase(at seconds: Int) -> String {
        let step = max(0, seconds) / 4
        let group = groups[step % groups.count]
        return group[(step / groups.count) % group.count]
    }
}
