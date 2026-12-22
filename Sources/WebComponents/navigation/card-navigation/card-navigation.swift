import Constructors
import CSS
import DSL
import HTML
import JS

/// A `NavigationRendering` in the card language (the artifacts.lan header
/// concept): the bar is one floating card (brand, the placed links with the
/// current one marked by a dot, "Meer", the phone, the call to action);
/// "Meer" opens a card under it with every section side by side, the rest
/// under "Verder", a contact card and the scheme control; small screens get
/// a sheet from the right with everything large. Wayfinding is a row of
/// breadcrumbs as small labels and the section row: the section's name as a
/// label, then a switch with its overview and its pages as equals. The
/// footer repeats the sections in columns, with contact and the scheme
/// control.
///
/// Everything it draws reads the theme (`--wc-*`, so a `Theme.Language`
/// restyles it and tones apply); the site gives the content (`Brand`,
/// `Phone`, `action`, `Contact`, `FooterCopy`) and the `ThemeAppearance`.
/// The card draws its own menu button: a site using this rendering places
/// `bar(_:)` (the whole header) and `menu(_:footer:)`, not `menuButton()`.
public struct CardNavigation:
    NavigationRendering,
    ThemedComponent
{
    public static let block = "wc-card-nav"

    public enum Token: String, CaseIterable, Sendable {
        /// The widest the bar, panel and footer get: the theme's layout width.
        case wide
        /// The page's side margin: the theme's layout gutter.
        case gutter
        /// The strip behind the sticky bar, fading out under it: the page's
        /// ground (a page on another ground sets it).
        case band
    }

    public static func fallback(
        _ token: Token
    ) -> TokenDefault {
        switch token {
        case .wide: return .role(.layoutWidth)
        case .gutter: return .role(.layoutGutter)
        case .band: return .role(.color(.surface))
        }
    }

    public struct Copy:
        Sendable,
        Hashable
    {
        public var navigation: String
        public var more: String
        public var menu: String
        public var closeMenu: String
        public var breadcrumbs: String
        /// Put before the section's label ("In deze sectie: Aanbod").
        public var section: String
        /// The section's own page in its row.
        public var overview: String
        /// The group of top-level pages without children.
        public var further: String
        public var contact: String
        /// Put before the number ("Bel 06 …").
        public var call: String
        /// Put after the brand's name ("Hondenmeesters, naar de homepagina").
        public var toHome: String

        public init(
            navigation: String,
            more: String,
            menu: String,
            closeMenu: String,
            breadcrumbs: String,
            section: String,
            overview: String,
            further: String,
            contact: String,
            call: String,
            toHome: String
        ) {
            self.navigation = navigation
            self.more = more
            self.menu = menu
            self.closeMenu = closeMenu
            self.breadcrumbs = breadcrumbs
            self.section = section
            self.overview = overview
            self.further = further
            self.contact = contact
            self.call = call
            self.toHome = toHome
        }

        public static let dutch = Copy(
            navigation: "Hoofdmenu",
            more: "Meer",
            menu: "Menu",
            closeMenu: "Menu sluiten",
            breadcrumbs: "Kruimelpad",
            section: "In deze sectie",
            overview: "Overzicht",
            further: "Verder",
            contact: "Contact",
            call: "Bel",
            toHome: "naar de homepagina"
        )

        public static let english = Copy(
            navigation: "Main",
            more: "More",
            menu: "Menu",
            closeMenu: "Close menu",
            breadcrumbs: "Breadcrumbs",
            section: "In this section",
            overview: "Overview",
            further: "More",
            contact: "Contact",
            call: "Call",
            toHome: "to the home page"
        )
    }

    /// The name, the line under it, and the mark: a one-colour silhouette
    /// (`mark`, an image URL) drawn in the ink through it as a mask, so it
    /// follows the scheme and any tone.
    public struct Brand:
        Sendable,
        Hashable
    {
        public var name: String
        public var tagline: String?
        public var href: String
        public var mark: String?

        public init(
            name: String,
            tagline: String? = nil,
            href: String = "/",
            mark: String? = nil
        ) {
            self.name = name
            self.tagline = tagline
            self.href = href
            self.mark = mark
        }
    }

    /// The visitor's account in the bar: a person icon ("Inloggen" as its
    /// name and tooltip) while signed out, their
    /// initials (opening a short menu: their name, `links`, sign out)
    /// while signed in. A built page can't know which, so both are in the
    /// markup: `state` is the first paint, and the site's session check
    /// switches it with `window.cardNavAccount({ initials, name })` (or
    /// `null` for signed out). Sign out sends `card-nav:sign-out` on
    /// `document` for the site to handle. The small-screen menu shows the
    /// same at its top.
    public struct Account:
        Sendable,
        Hashable
    {
        public struct Link:
            Sendable,
            Hashable
        {
            public var label: String
            public var href: String

            public init(
                _ label: String,
                href: String
            ) {
                self.label = label
                self.href = href
            }
        }

        public enum State: String, Sendable, Hashable {
            case signedOut = "signed-out"
            case signedIn = "signed-in"
        }

        /// Who shows as signed in before the script runs (a preview).
        public struct Person:
            Sendable,
            Hashable
        {
            public var initials: String
            public var name: String

            public init(
                initials: String,
                name: String
            ) {
                self.initials = initials
                self.name = name
            }
        }

        /// Which kind of account this host is for, shown with it: a label
        /// under the initials ("Team") and a line under the name in the
        /// menu ("Teamaccount"). A site whose accounts are all one kind
        /// (staff on a team host) sets it; a client's account leaves it out.
        public struct Tier:
            Sendable,
            Hashable
        {
            public var label: String
            public var detail: String?

            public init(
                _ label: String,
                detail: String? = nil
            ) {
                self.label = label
                self.detail = detail
            }
        }

        public var signIn: Link
        /// The account's own pages, the first being its overview.
        public var links: [Link]
        public var title: String
        public var signOut: String
        public var state: State
        public var person: Person?
        public var tier: Tier?

        public init(
            signIn: Link,
            links: [Link],
            title: String = "Mijn account",
            signOut: String = "Uitloggen",
            state: State = .signedOut,
            person: Person? = nil,
            tier: Tier? = nil
        ) {
            self.signIn = signIn
            self.links = links
            self.title = title
            self.signOut = signOut
            self.state = state
            self.person = person
            self.tier = tier
        }
    }

    public struct Phone:
        Sendable,
        Hashable
    {
        /// As people read it: "06 23 62 13 90".
        public var shown: String
        /// As a `tel:` link dials it: "+31623621390".
        public var dial: String

        public init(
            shown: String,
            dial: String
        ) {
            self.shown = shown
            self.dial = dial
        }
    }

    public struct Action:
        Sendable,
        Hashable
    {
        /// Where the call to action shows.
        public enum Place: String, Sendable, Hashable, CaseIterable {
            case bar
            case panel
            case menu
        }

        public var label: String
        public var href: String
        /// `data-analytics-id` per place (a site's tracking keys on them).
        public var analytics: [Place: String]

        public init(
            label: String,
            href: String,
            analytics: [Place: String] = [:]
        ) {
            self.label = label
            self.href = href
            self.analytics = analytics
        }

        func attributes(
            _ classes: String,
            _ place: Place
        ) -> HTMLAttribute {
            var attributes: HTMLAttribute = ["class": classes]
            if let id = analytics[place] {
                attributes.merge(["data-analytics-id": id])
            }
            return attributes
        }
    }

    /// The card in "Meer" and at the end of the menu.
    public struct Contact:
        Sendable,
        Hashable
    {
        public var label: String
        public var text: String

        public init(
            label: String,
            text: String
        ) {
            self.label = label
            self.text = text
        }
    }

    public struct FooterCopy:
        Sendable,
        Hashable
    {
        /// Under the name.
        public var text: String?
        /// The bottom row's left side (copyright, legal).
        public var legal: String?
        /// Beside it: the legal pages, and actions such as reopening the
        /// cookie settings.
        public var links: [Link]

        /// A link in the bottom row: a page, or an action the page's own
        /// script handles (a button with `data-footer-action="<name>"`).
        public struct Link:
            Sendable,
            Hashable
        {
            public enum Target:
                Sendable,
                Hashable
            {
                case href(String)
                case action(String)
            }

            public var label: String
            public var target: Target

            public init(
                _ label: String,
                href: String
            ) {
                self.label = label
                self.target = .href(href)
            }

            public init(
                _ label: String,
                action: String
            ) {
                self.label = label
                self.target = .action(action)
            }
        }

        /// Under the text, each block on its own lines: the postal
        /// address, opening hours.
        public var details: [Detail]

        /// One block under the text: an optional label above its lines.
        public struct Detail:
            Sendable,
            Hashable
        {
            public enum Kind:
                Sendable,
                Hashable
            {
                /// Contact information (rendered as `<address>`).
                case address
                case plain
            }

            public var label: String?
            public var lines: [String]
            public var kind: Kind

            public init(
                _ label: String? = nil,
                lines: [String],
                kind: Kind = .plain
            ) {
                self.label = label
                self.lines = lines
                self.kind = kind
            }
        }

        public init(
            text: String? = nil,
            details: [Detail] = [],
            legal: String? = nil,
            links: [Link] = []
        ) {
            self.text = text
            self.details = details
            self.legal = legal
            self.links = links
        }
    }

    /// Widths in CSS pixels: the links and "Meer" from `bar` (below it the
    /// menu button), the call to action and the tagline from `action`,
    /// `.secondary` items and the number as text from `wide`.
    public struct Breakpoints:
        Sendable,
        Hashable
    {
        public var bar: Int
        public var action: Int
        public var wide: Int

        public init(
            bar: Int = 768,
            action: Int = 1024,
            wide: Int = 1240
        ) {
            self.bar = bar
            self.action = action
            self.wide = wide
        }
    }

    public var brand: Brand
    public var phone: Phone?
    public var mail: String?
    /// The call to action: in the bar, the panel and the menu.
    public var action: Action?
    public var contact: Contact?
    public var account: Account?
    /// The bell with what needs attention, left of the account.
    public var notifications: Notifications?
    public var footerCopy: FooterCopy
    public var appearance: ThemeAppearance
    public var copy: Copy
    public var breakpoints: Breakpoints
    /// "Meer" and its panel: a site whose links all fit in the bar (a flat
    /// tree, no contact card) leaves it out, and shows the scheme control
    /// elsewhere.
    public var showsMore: Bool
    public var panelID: String
    public var menuID: String

    public init(
        brand: Brand,
        phone: Phone? = nil,
        mail: String? = nil,
        action: Action? = nil,
        contact: Contact? = nil,
        footerCopy: FooterCopy = .init(),
        appearance: ThemeAppearance = .lightOnly,
        copy: Copy = .dutch,
        breakpoints: Breakpoints = .init(),
        panelID: String = "card-nav-panel",
        menuID: String = "card-nav-menu",
        account: Account? = nil,
        notifications: Notifications? = nil,
        showsMore: Bool = true
    ) {
        self.showsMore = showsMore
        self.account = account
        self.notifications = notifications
        self.brand = brand
        self.phone = phone
        self.mail = mail
        self.action = action
        self.contact = contact
        self.footerCopy = footerCopy
        self.appearance = appearance
        self.copy = copy
        self.breakpoints = breakpoints
        self.panelID = panelID
        self.menuID = menuID
    }

    /// `wc-card-nav__bar`.
    static func element(
        _ name: String
    ) -> String {
        block + "__" + name
    }
}

// MARK: - Markup

extension CardNavigation {
    /// The whole header: the bar card and the "Meer" panel under it.
    public func bar(
        _ context: Site.NavigationContext
    ) -> any HTMLNode {
        HTML.el(.header, ["class": Self.block]) {
            card(context)
            if showsMore {
                panel(context)
            }
        }
    }

    /// The header with a row of the page's own under the card (a list's
    /// chips, a contents bar): inside the same sticky header, on its band,
    /// so nothing scrolls through between the two.
    public func bar(
        _ context: Site.NavigationContext,
        below: [any HTMLNode]
    ) -> any HTMLNode {
        HTML.el(.header, ["class": Self.block]) {
            card(context)
            HTML.div(["class": Self.element("below")]) {
                below
            }
            if showsMore {
                panel(context)
            }
        }
    }

    /// The bar card alone (a phone preview shows it without the header).
    public func card(
        _ context: Site.NavigationContext
    ) -> any HTMLNode {
        let e = Self.element
        let placed = context.tree.items.filter { $0.placement != .menu }

        return HTML.div(["class": e("bar")]) {
            HTML.a(brand.href, ["class": e("brand"), "aria-label": "\(brand.name), \(copy.toHome)"]) {
                if brand.mark != nil {
                    HTML.span(["class": e("mark"), "aria-hidden": "true"]) {}
                }
                HTML.span(["class": e("word")]) {
                    HTML.el(.b) { HTML.text(brand.name) }
                    if let tagline = brand.tagline {
                        HTML.el(.small) { HTML.text(tagline) }
                    }
                }
            }
            HTML.nav(["class": e("links"), "aria-label": copy.navigation]) {
                HTML.ul(["role": "list"]) {
                    for item in placed {
                        HTML.li(item.placement == .secondary ? HTMLAttribute.class(e("wide")) : HTMLAttribute()) {
                            HTML.a(item.href, linkAttributes([:], item, context)) {
                                HTML.text(item.label)
                                if case .external = item.target { HTML.raw(Self.arrowOut) }
                            }
                        }
                    }
                    if showsMore {
                        HTML.li {
                            HTML.button(["type": "button", "class": e("more"), "data-card-nav": "more", "aria-expanded": "false", "aria-controls": panelID]) {
                                HTML.text(copy.more)
                                HTML.raw(Self.chevron)
                            }
                        }
                    }
                }
            }
            HTML.div(["class": e("actions")]) {
                if let notifications {
                    notificationsControl(notifications)
                }
                if let account {
                    accountControl(account)
                }
                if let phone {
                    HTML.a("tel:" + phone.dial, ["class": e("tel"), "aria-label": "\(copy.call) \(phone.shown)"]) {
                        HTML.raw(Self.phoneIcon)
                        HTML.span { HTML.text(phone.shown) }
                    }
                }
                if let action {
                    HTML.a(action.href, action.attributes("\(e("button")) \(e("cta"))", .bar)) { HTML.text(action.label) }
                }
                menuButton()
            }
        }
    }

    /// "Meer": every section with its pages, the top-level pages without
    /// children under "Verder", the contact card, and the scheme control.
    func panel(
        _ context: Site.NavigationContext
    ) -> any HTMLNode {
        let e = Self.element
        let sections = context.tree.items.filter { !$0.children.isEmpty }
        let further = context.tree.items.filter { $0.children.isEmpty }

        return HTML.div(["id": panelID, "class": e("panel")]) {
            HTML.div(["class": e("panel-grid"), "data-groups": String(sections.count + (further.isEmpty ? 0 : 1))]) {
                for section in sections {
                    group(section, context)
                }
                if !further.isEmpty {
                    HTML.div(["class": e("group")]) {
                        HTML.p(["class": "\(e("group-label")) \(e("group-label--plain"))"]) { HTML.text(copy.further) }
                        HTML.ul(["role": "list"]) {
                            for item in further {
                                HTML.li {
                                    HTML.a(item.href, linkAttributes([:], item, context)) {
                                        HTML.text(item.label)
                                        if case .external = item.target { HTML.raw(Self.arrowOut) }
                                    }
                                }
                            }
                        }
                    }
                }
                if contact != nil {
                    contactCard("panel")
                }
                if let toggle = appearance.toggle() {
                    HTML.div(["class": e("panel-foot")]) { toggle.node() }
                }
            }
        }
    }

    /// A section with its pages: the section's label as a link, its pages
    /// under it.
    func group(
        _ section: Site.NavigationTree.Item,
        _ context: Site.NavigationContext
    ) -> any HTMLNode {
        let e = Self.element
        return HTML.div(["class": e("group")]) {
            HTML.a(section.href, linkAttributes(["class": e("group-label")], section, context)) { HTML.text(section.label) }
            HTML.ul(["role": "list"]) {
                for child in section.children {
                    HTML.li { HTML.a(child.href, linkAttributes([:], child, context)) { HTML.text(child.label) } }
                }
            }
        }
    }

    func contactCard(
        _ variant: String
    ) -> any HTMLNode {
        let e = Self.element
        return HTML.div(["class": "\(e("contact")) \(e("contact--\(variant)"))"]) {
            if let contact {
                HTML.p(["class": e("contact-label")]) { HTML.text(contact.label) }
                HTML.p(["class": e("contact-text")]) { HTML.text(contact.text) }
            }
            if let action {
                HTML.a(action.href, action.attributes(e("button"), variant == "menu" ? .menu : .panel)) { HTML.text(action.label) }
            }
            lines
        }
    }

    /// The phone and the mail as icon lines.
    var lines: any HTMLNode {
        HTML.div(["class": Self.element("lines")]) {
            if let phone {
                HTML.a("tel:" + phone.dial, [:]) {
                    HTML.raw(Self.phoneIcon)
                    HTML.span { HTML.text(phone.shown) }
                }
            }
            if let mail {
                HTML.a("mailto:" + mail, [:]) {
                    HTML.raw(Self.mailIcon)
                    HTML.span { HTML.text(mail) }
                }
            }
        }
    }

    /// The bar's account control: the sign-in link and the signed-in
    /// initials with their menu; the state attribute shows one.
    func accountControl(
        _ account: Account
    ) -> any HTMLNode {
        let e = Self.element
        let menuID = self.menuID + "-account"
        return HTML.div(["class": e("account"), "data-card-nav-account": account.state.rawValue]) {
            HTML.a(account.signIn.href, ["class": e("sign-in"), "title": account.signIn.label]) {
                HTML.raw(Self.personIcon)
                HTML.span { HTML.text(account.signIn.label) }
            }
            HTML.div(["class": account.tier == nil ? e("me") : "\(e("me")) \(e("me--tier"))"]) {
                HTML.button(["type": "button", "class": e("me-button"), "data-card-nav": "account", "aria-expanded": "false", "aria-controls": menuID, "aria-label": account.tier.map { "\(account.title), \($0.label)" } ?? account.title]) {
                    HTML.span(["class": e("initials"), "data-card-nav-initials": ""]) { HTML.text(account.person?.initials ?? "") }
                    if let tier = account.tier {
                        HTML.span(["class": e("tier"), "aria-hidden": "true"]) { HTML.text(tier.label) }
                    }
                }
                HTML.div(["id": menuID, "class": e("me-menu")]) {
                    HTML.p(["class": e("me-name"), "data-card-nav-name": ""]) { HTML.text(account.person?.name ?? "") }
                    if let tier = account.tier {
                        tierLine(tier)
                    }
                    HTML.ul(["role": "list"]) {
                        for link in account.links {
                            HTML.li { HTML.a(link.href, [:]) { HTML.text(link.label) } }
                        }
                    }
                    HTML.button(["type": "button", "class": e("sign-out"), "data-card-nav": "sign-out"]) { HTML.text(account.signOut) }
                }
            }
        }
    }

    /// The tier under the name: its label as a chip, then the detail.
    func tierLine(
        _ tier: Account.Tier
    ) -> any HTMLNode {
        let e = Self.element
        return HTML.p(["class": e("me-tier"), "data-card-nav-tier": ""]) {
            HTML.span(["class": e("tier")]) { HTML.text(tier.label) }
            if let detail = tier.detail {
                HTML.text(" " + detail)
            }
        }
    }

    /// The account at the top of the small-screen menu.
    func accountBlock(
        _ account: Account
    ) -> any HTMLNode {
        let e = Self.element
        return HTML.div(["class": e("menu-account"), "data-card-nav-account": account.state.rawValue]) {
            HTML.a(account.signIn.href, ["class": "\(e("button")) \(e("menu-sign-in"))"]) {
                HTML.raw(Self.personIcon)
                HTML.span { HTML.text(account.signIn.label) }
            }
            HTML.div(["class": e("menu-me")]) {
                HTML.div(["class": e("menu-me-head")]) {
                    HTML.span(["class": e("initials"), "data-card-nav-initials": ""]) { HTML.text(account.person?.initials ?? "") }
                    HTML.p(["class": e("me-name"), "data-card-nav-name": ""]) { HTML.text(account.person?.name ?? "") }
                }
                if let tier = account.tier {
                    tierLine(tier)
                }
                HTML.ul(["role": "list"]) {
                    for link in account.links {
                        HTML.li { HTML.a(link.href, [:]) { HTML.text(link.label) } }
                    }
                }
                HTML.button(["type": "button", "class": e("sign-out"), "data-card-nav": "sign-out"]) { HTML.text(account.signOut) }
            }
        }
    }

    public func menuButton() -> any HTMLNode {
        HTML.button(["type": "button", "class": Self.element("menu-button"), "popovertarget": menuID, "aria-controls": menuID]) {
            HTML.text(copy.menu)
            HTML.raw(Self.burger)
        }
    }

    /// The small-screen menu: a sheet from the right with the whole tree,
    /// large, the contact card, `footer`, and the scheme control at the end.
    public func menu(
        _ context: Site.NavigationContext,
        footer: [any HTMLNode]
    ) -> any HTMLNode {
        let e = Self.element
        return HTML.div(["id": menuID, "class": e("menu"), "popover": "auto", "data-card-nav": "menu"]) {
            HTML.div(["class": e("menu-head")]) {
                HTML.p(["class": e("menu-title")]) { HTML.text(copy.menu) }
                HTML.button(["type": "button", "class": e("close"), "popovertarget": menuID, "popovertargetaction": "hide", "aria-label": copy.closeMenu]) {
                    HTML.raw(Self.cross)
                }
            }
            menuContents(context, footer: footer)
        }
    }

    /// The menu's contents, for a preview of the open menu (no popover).
    public func menuContents(
        _ context: Site.NavigationContext,
        footer: [any HTMLNode] = []
    ) -> [any HTMLNode] {
        let e = Self.element
        let items = (context.tree.home.map { [$0] } ?? []) + context.tree.items
        var nodes: [any HTMLNode] = account.map { [accountBlock($0)] } ?? []
        nodes += [
            HTML.nav(["aria-label": copy.menu]) {
                HTML.ul(["class": e("menu-list"), "role": "list"]) {
                    for item in items {
                        HTML.li {
                            HTML.a(item.href, linkAttributes(["class": e("big")], item, context)) {
                                HTML.text(item.label)
                                if case .external = item.target { HTML.raw(Self.arrowOut) }
                            }
                            if !item.children.isEmpty {
                                HTML.ul(["class": e("subs"), "role": "list"]) {
                                    for child in item.children {
                                        HTML.li { HTML.a(child.href, linkAttributes([:], child, context)) { HTML.text(child.label) } }
                                    }
                                }
                            }
                        }
                    }
                }
            },
        ]
        if contact != nil || action != nil || phone != nil || mail != nil {
            nodes.append(contactCard("menu"))
        }
        nodes += footer
        if let toggle = appearance.toggle() {
            nodes.append(HTML.div(["class": e("menu-foot")]) { toggle.node() })
        }
        return nodes
    }

    /// From two levels deep: the way back as small labels, the current
    /// page last and not a link.
    public func breadcrumbs(
        _ context: Site.NavigationContext
    ) -> any HTMLNode {
        guard context.showsBreadcrumbs else { return HTML.blank() }
        let crumbs = (context.tree.home.map { [$0] } ?? []) + context.trail

        return HTML.nav(["class": Self.element("crumbs"), "aria-label": copy.breadcrumbs]) {
            HTML.ol(["role": "list"]) {
                for item in crumbs {
                    HTML.li {
                        if context.isCurrent(item) {
                            HTML.span(["aria-current": "page"]) { HTML.text(item.label) }
                        } else {
                            HTML.a(item.href, [:]) { HTML.text(item.label) }
                        }
                    }
                }
            }
        }
    }

    /// On a section's page and on its pages: the section's name as a
    /// label, then a switch with its overview and its pages as equals, the
    /// current one filled.
    public func sectionLinks(
        _ context: Site.NavigationContext
    ) -> any HTMLNode {
        guard let section = context.section else { return HTML.blank() }
        let e = Self.element

        return HTML.div(["class": e("section")]) {
            HTML.span(["class": e("section-label"), "aria-hidden": "true"]) { HTML.text(section.label) }
            HTML.nav(["class": e("switch"), "aria-label": "\(copy.section): \(section.label)"]) {
                HTML.a(section.href, linkAttributes([:], section, context, currentOnly: true)) { HTML.text(copy.overview) }
                for child in section.children {
                    HTML.a(child.href, linkAttributes([:], child, context, currentOnly: true)) { HTML.text(child.label) }
                }
            }
        }
    }

    /// The breadcrumbs and the section row in one row under the header.
    public func wayfinding(
        _ context: Site.NavigationContext
    ) -> any HTMLNode {
        Wayfinding(
            context,
            copy: .init(label: copy.breadcrumbs, overview: copy.overview, pages: copy.section)
        ).element
    }

    /// The footer: the brand, the sections in columns, contact, and a
    /// bottom row with the legal line and the scheme control.
    public func footer(
        _ context: Site.NavigationContext
    ) -> any HTMLNode {
        let e = Self.element
        let sections = context.tree.items.filter { !$0.children.isEmpty }

        return HTML.el(.footer, ["class": e("footer")]) {
            HTML.div(["class": e("footer-in")]) {
                HTML.div(["class": e("footer-grid"), "data-groups": String(sections.count)]) {
                    HTML.div(["class": e("footer-brand")]) {
                        if brand.mark != nil {
                            HTML.span(["class": e("mark"), "aria-hidden": "true"]) {}
                        }
                        HTML.p(["class": e("footer-name")]) { HTML.text(brand.name) }
                        if let text = footerCopy.text {
                            HTML.p(["class": e("footer-text")]) { HTML.text(text) }
                        }
                        for detail in footerCopy.details where !detail.lines.isEmpty {
                            HTML.el(detail.kind == .address ? .address : .div, ["class": e("footer-detail")]) {
                                if let label = detail.label {
                                    HTML.span(["class": e("footer-detail-label")]) { HTML.text(label) }
                                }
                                for line in detail.lines {
                                    HTML.span(["class": e("footer-detail-line")]) { HTML.text(line) }
                                }
                            }
                        }
                    }
                    for section in sections {
                        group(section, context)
                    }
                    if phone != nil || mail != nil {
                        HTML.div(["class": e("group")]) {
                            HTML.p(["class": "\(e("group-label")) \(e("group-label--plain"))"]) { HTML.text(copy.contact) }
                            lines
                        }
                    }
                }
                HTML.div(["class": e("footer-bottom")]) {
                    if footerCopy.legal != nil || !footerCopy.links.isEmpty {
                        HTML.div(["class": e("footer-start")]) {
                            if let legal = footerCopy.legal {
                                HTML.p(["class": e("footer-legal")]) { HTML.text(legal) }
                            }
                            if !footerCopy.links.isEmpty {
                                HTML.ul(["class": e("footer-links")]) {
                                    for link in footerCopy.links {
                                        HTML.li {
                                            switch link.target {
                                            case .href(let href):
                                                HTML.a(["class": e("footer-link"), "href": href]) { HTML.text(link.label) }
                                            case .action(let name):
                                                HTML.button(["type": "button", "class": e("footer-link"), "data-footer-action": name]) { HTML.text(link.label) }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    if let toggle = appearance.toggle() {
                        toggle.node()
                    }
                }
            }
        }
    }

    /// `aria-current`: `page` on the current page; on the way to it `true`
    /// (the bar marks the section a page is in), unless `currentOnly`.
    func linkAttributes(
        _ base: HTMLAttribute,
        _ item: Site.NavigationTree.Item,
        _ context: Site.NavigationContext,
        currentOnly: Bool = false
    ) -> HTMLAttribute {
        var attributes = base
        if context.isCurrent(item) {
            attributes.merge(["aria-current": "page"])
        } else if !currentOnly, context.isInTrail(item) {
            attributes.merge(["aria-current": "true"])
        }
        if case .external = item.target {
            attributes.merge(["rel": "noopener"])
        }
        return attributes
    }
}

// MARK: - Icons

extension CardNavigation {
    static let chevron = #"<svg class="wc-card-nav__chev" width="12" height="12" viewBox="0 0 24 24" aria-hidden="true"><path d="m6 9 6 6 6-6" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/></svg>"#
    static let arrowOut = #"<svg class="wc-card-nav__out" width="11" height="11" viewBox="0 0 24 24" aria-hidden="true"><path d="M7 17 17 7M8 7h9v9" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/></svg>"#
    static let personIcon = #"<svg width="18" height="18" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="8.5" r="3.75" fill="none" stroke="currentColor" stroke-width="2"/><path d="M4.75 19.5c1.2-3.3 4-5 7.25-5s6.05 1.7 7.25 5" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"/></svg>"#
    static let burger = #"<svg width="18" height="18" viewBox="0 0 24 24" aria-hidden="true"><path d="M4 8h16M4 16h16" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/></svg>"#
    static let cross = #"<svg width="18" height="18" viewBox="0 0 24 24" aria-hidden="true"><path d="M6 6l12 12M18 6 6 18" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"/></svg>"#
    static let phoneIcon = #"<svg width="16" height="16" viewBox="0 0 24 24" aria-hidden="true"><path d="M6.62 10.79a15.05 15.05 0 0 0 6.59 6.59l2.2-2.2a1 1 0 0 1 1.01-.24c1.12.37 2.33.57 3.58.57a1 1 0 0 1 1 1V21a1 1 0 0 1-1 1C10.3 22 2 13.7 2 3a1 1 0 0 1 1-1h3.5a1 1 0 0 1 1 1c0 1.25.2 2.46.57 3.58a1 1 0 0 1-.24 1.01l-2.21 2.2z" fill="currentColor"/></svg>"#
    static let mailIcon = #"<svg width="16" height="16" viewBox="0 0 24 24" aria-hidden="true"><path d="M20 4H4a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V6a2 2 0 0 0-2-2zm0 4-8 5L4 8V6l8 5 8-5v2z" fill="currentColor"/></svg>"#
}
