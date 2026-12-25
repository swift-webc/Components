import Constructors

/// A compendium from a site that keeps release notes: a page's history is
/// the changes that name it (`Change.affects`), and each release is a
/// notice of its own.
public extension DocsCompendium {
    /// `page`'s history from the release notes as record revisions, oldest
    /// first: the release it shipped in on each, and who made it (`authors`
    /// maps the notes' author ids to names). Empty when no change names
    /// the page.
    static func revisions(
        of page: Site.Page,
        in entries: [DocsReleaseNotesPage.Entry],
        releaseNotesHref: String,
        authors: [String: String] = [:]
    ) -> [Revision] {
        DocsRevision.history(of: page, in: entries, releaseNotesHref: releaseNotesHref).reversed().compactMap { revision in
            guard let day = Day(iso: revision.dateValue) else { return nil }
            return Revision(
                day,
                revision.kind,
                revision.text,
                comment: revision.why,
                by: revision.by.map { authors[$0] ?? $0 },
                release: revision.version.map { Release($0, href: revision.releaseHref) }
            )
        }
    }

    /// Each release as a notice: its title and summary, linking to its
    /// entry in the notes.
    static func notices(
        of entries: [DocsReleaseNotesPage.Entry],
        releaseNotesHref: String,
        kind: RecordKind = .release,
        by: [String] = []
    ) -> [Notice] {
        entries.sorted { $0.release < $1.release }.compactMap { entry in
            guard let day = Day(iso: entry.dateValue) else { return nil }
            return Notice(
                day: day,
                kind: kind,
                title: entry.title,
                href: releaseNotesHref + "#" + entry.anchor,
                text: entry.summary,
                by: by,
                release: Release(entry.versionLabel, href: releaseNotesHref + "#" + entry.anchor)
            )
        }
    }
}
