/// How wide a label is likely to be, estimated from its characters while
/// rendering, so a row can choose a form that fits without a script.
/// Calibrated on the docs header's links in a browser (a sans at weight
/// 600), a little on the generous side: a wrong guess leaves room.
enum LabelWidth {
    static func estimate(
        _ label: String,
        fontSize: Double
    ) -> Double {
        label.reduce(0) { $0 + em($1) } * fontSize
    }

    private static func em(
        _ character: Character
    ) -> Double {
        switch character {
        case "i", "j", "l", "t", "f", "r", "I", " ", ".", ",", ":", ";", "'", "’", "!", "|", "-", "(", ")":
            return 0.32
        case "m", "w", "M", "W", "—", "…":
            return 0.86
        default:
            return character.isUppercase ? 0.7 : 0.56
        }
    }
}
