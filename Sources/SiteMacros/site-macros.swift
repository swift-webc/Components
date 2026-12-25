@_exported import Constructors
import FileTypes
import Primitives

/// A site: its pages are the `@Index`, `@Page` and `@Section` members of
/// the type, nested as the types nest.
///
///     @Site("example.com")
///     public enum example {
///         @Index(title: "Example") static var home: Site.Page
///
///         @Section(title: "Offer")                  // /offer/ (its `index`)
///         public enum offer {
///             @Page(title: "Consult") static var consult: Site.Page   // /offer/consult/
///             @Page("private-lesson", title: "Private lesson") static var privateLesson: Site.Page
///         }
///     }
///
/// Sites and sections are nested enums named like the domain
/// (`Sites.docs_example`). A member's name is its route segment
/// (camelCase and snake_case become kebab-case);
/// a string argument overrides it. Generates the `Site.Declaring` conformance, `host`
/// and `declaredPages` (and `pages`, unless the type declares its own to
/// add pages from data); two pages on one route are a compile error.
@attached(member, names: named(host), named(declaredPages), named(pages))
@attached(extension, conformances: Site.Declaring)
public macro Site(
    _ host: String
) = #externalMacro(
    module: "SiteMacrosPlugin",
    type: "SiteMacro"
)

/// The site's root page (`/`), declared directly in the `@Site` type.
@attached(accessor)
public macro Index(
    title: String,
    summary: String? = nil,
    audience: Audience = .everyone,
    listing: Site.Listing = .listed,
    kind: Site.Page.Kind? = nil,
    terms: [String] = [],
    published: Site.Profile.Day? = nil,
    modified: Site.Profile.Day? = nil
) = #externalMacro(
    module: "SiteMacrosPlugin",
    type: "PageMacro"
)

/// A page; its segment is the member's name unless given. `listing:
/// .unlisted` keeps it out of the sitemap and `llms.txt` (and adds
/// `noindex`) while it stays reachable. `audience:
/// .internal` makes it exist only in builds with internal content (local,
/// test);
/// `file` makes it a file page (`file: .text(.html)`: `/contact.html`, the
/// URL form existing sites keep) instead of a directory page (`/contact/`).
/// `published` and `modified` (`"2026-12-25"`) are when the content came and
/// last really changed: the sitemap's `lastmod`. Unknown ones stay out.
@attached(accessor)
public macro Page(
    _ segment: String? = nil,
    title: String,
    summary: String? = nil,
    audience: Audience = .everyone,
    listing: Site.Listing = .listed,
    file: AnyFileType? = nil,
    kind: Site.Page.Kind? = nil,
    terms: [String] = [],
    published: Site.Profile.Day? = nil,
    modified: Site.Profile.Day? = nil
) = #externalMacro(
    module: "SiteMacrosPlugin",
    type: "PageMacro"
)

/// A section: a type whose members are its pages, and which is a page
/// itself (its generated `index`).
@attached(member, names: named(index))
public macro Section(
    _ segment: String? = nil,
    title: String,
    summary: String? = nil,
    audience: Audience = .everyone,
    listing: Site.Listing = .listed,
    kind: Site.Page.Kind? = nil,
    terms: [String] = [],
    published: Site.Profile.Day? = nil,
    modified: Site.Profile.Day? = nil
) = #externalMacro(
    module: "SiteMacrosPlugin",
    type: "SectionMacro"
)
