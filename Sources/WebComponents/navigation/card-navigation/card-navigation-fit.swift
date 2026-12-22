import Constructors
import DSL

extension CardNavigation {
    /// Whether the wide bar fits where it first shows: at a window
    /// `breakpoints.wide` px wide, the bar is the theme's content width
    /// there (`Layout.content(at:)`); its brand, links, number and call to
    /// action must fit inside it, or the brand's name is cut short.
    public struct Fit:
        Sendable,
        Hashable
    {
        /// What the bar's content needs, px (an estimate, see `needed(_:)`).
        public let needed: Double
        /// The room inside the bar at the breakpoint, px.
        public let available: Double

        public var fits: Bool {
            needed <= available
        }
    }

    /// The wide bar's fit in `layout` for `context`'s navigation.
    public func wideFit(
        _ context: Site.NavigationContext,
        layout: Theme.Tokens.Layout
    ) -> Fit {
        let window = Double(breakpoints.wide)
        // the bar's own padding: 14px left, 8px right
        let available = layout.content(at: window) - 22
        return Fit(needed: needed(context), available: available)
    }

    /// This rendering with its wide breakpoint raised, in steps of 10px,
    /// to the first window where the wide bar fits `layout` with
    /// `context`'s labels; unchanged when it fits already. A site's longer
    /// labels or number then show their wide bar later, instead of cutting
    /// the brand's name short. A bar wider than the frame itself can't be
    /// helped this way: `wideFit` keeps saying so.
    public func fitted(
        _ context: Site.NavigationContext,
        layout: Theme.Tokens.Layout
    ) -> CardNavigation {
        var fitted = self
        let needed = needed(context)
        // past the window where the content reaches its full width, a wider window adds no room
        while layout.content(at: Double(fitted.breakpoints.wide)) - 22 < needed,
              layout.content(at: Double(fitted.breakpoints.wide)) < layout.width {
            fitted.breakpoints.wide += 10
        }
        return fitted
    }

    /// The wide bar's content width, from its labels: text at an average
    /// glyph width (0.5em for these sans-serif faces; 0.55em for digits and
    /// the bold name), plus the paddings, gaps and icons the rules set. An
    /// estimate, calibrated on the Hondenmeesters header: its bar
    /// overflowed with 1106px of room and fit with 1204px; this puts it at
    /// about 1124px. A browser measures; this catches a layout that cannot
    /// fit before anyone sees it.
    func needed(
        _ context: Site.NavigationContext
    ) -> Double {
        func text(_ string: String, rem: Double, per: Double = 0.5) -> Double {
            Double(string.count) * rem * 16 * per
        }
        let placed = context.tree.items.filter { $0.placement != .menu }
        // brand: the mark, its gap, the name (the tagline gives way first)
        let brand = (brand.mark != nil ? 38.0 + 10 : 0) + text(brand.name, rem: 1.02, per: 0.55)
        // links: 14px each side, 2px between, the arrow on external ones
        let links = placed.reduce(0.0) { sum, item in
            var external = false
            if case .external = item.target { external = true }
            return sum + 28 + text(item.label, rem: 0.95) + (external ? 17 : 0) + 2
        }
        let more = 28 + text(copy.more, rem: 0.95) + 6 + 12
        // the number with its icon, the call to action
        let tel = phone.map { 24 + 16 + 8 + text($0.shown, rem: 0.92, per: 0.55) } ?? 0
        let cta = action.map { 44 + text($0.label, rem: 0.95) } ?? 0
        // the account: the sign-in icon or the initials, 44px either way
        let signIn: Double = account == nil ? 0 : 44
        // the bell, 44px, whenever it can show
        let bell: Double = notifications == nil ? 0 : 44 + 6
        let actions = bell + signIn + tel + cta + (signIn > 0 ? 6 : 0) + (tel > 0 && cta > 0 ? 6 : 0)
        // the bar's two gaps between brand, links and actions
        return brand + links + more + actions + 24
    }
}
