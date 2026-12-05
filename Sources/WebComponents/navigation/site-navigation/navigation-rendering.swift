import Constructors
import CSS
import HTML
import JS

/// How a design language draws a site's navigation.
///
/// Constructors gives the data: `Site.NavigationContext`, the navigation
/// tree of the build seen from one page (current page, trail, section). An
/// implementation decides markup, styles and behaviour. A theme picks one,
/// so a different look for navigation never touches a site's pages.
public protocol NavigationRendering:
    Sendable
{
    /// The header bar: the placed top-level items, then a "more" control
    /// with everything the bar has no room for.
    func bar(
        _ context: Site.NavigationContext
    ) -> any HTMLNode

    /// The button that opens the small-screen menu.
    func menuButton() -> any HTMLNode

    /// The small-screen menu; `footer` (call to action, contact) goes at
    /// its end.
    func menu(
        _ context: Site.NavigationContext,
        footer: [any HTMLNode]
    ) -> any HTMLNode

    /// The way back from a page two or more levels deep; nothing above
    /// that.
    func breadcrumbs(
        _ context: Site.NavigationContext
    ) -> any HTMLNode

    /// The pages of the current page's section; nothing outside one.
    func sectionLinks(
        _ context: Site.NavigationContext
    ) -> any HTMLNode

    var stylesheets: [CSSStyleSheet] { get }

    var scripts: [JSScript] { get }
}
