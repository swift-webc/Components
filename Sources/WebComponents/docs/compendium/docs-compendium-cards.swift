import HTML

// Our own pages as they show on hover: what a record, an entry, an inquiry
// or a claim is, without leaving the page that leans on it.

internal extension DocsCompendium {
    static func card(
        _ record: Record
    ) -> HoverPreview {
        let origin = record.origin
        return preview(
            [record.kind.label, origin?.form],
            record.title,
            record.page.summary ?? "",
            tags: (origin.map { $0.by + [$0.year.map(String.init)].compactMap { $0 } + $0.details } ?? []),
            variant: .concept
        )
    }

    static func card(
        _ entry: InquiryEntry,
        _ copy: Copy
    ) -> HoverPreview {
        preview(
            [copy.inquiries.entry, copy.inquiries.kinds[entry.kind.rawValue]],
            entry.title,
            cropped(entry.text.first ?? "", to: 260),
            tags: [entry.authorship.signature, entry.day.label(copy)],
            variant: .article
        )
    }

    static func card(
        _ inquiry: Inquiry,
        _ copy: Copy
    ) -> HoverPreview {
        preview(
            [copy.inquiries.inquiry, standing(inquiry, copy)],
            inquiry.title,
            inquiry.page.summary ?? inquiry.why ?? "",
            variant: .problem
        )
    }

    func card(
        _ claim: Claim,
        _ copy: Copy
    ) -> HoverPreview {
        Self.preview(
            [copy.claims.claim, standing(claim, copy)],
            claim.title,
            claim.page.summary ?? claim.why ?? "",
            variant: .definition
        )
    }

    static func card(
        _ held: StudyPage,
        _ copy: Copy
    ) -> HoverPreview {
        preview(
            [copy.studies.study, standing(held, copy)],
            held.title,
            held.page.summary ?? held.study.plan?.question ?? "",
            tags: [designName(held.study.design, copy)],
            variant: .process
        )
    }

    /// What an entry rests on, by name, each with its card: the works
    /// outside, then our own records. `listed` puts the works in the page's
    /// references.
    func worksLine(
        _ entry: InquiryEntry,
        listed: Bool = true
    ) -> HTMLFragment {
        let works: HTMLFragment = entry.cites.map { cite in
            if let work = cite.work {
                return work.cited(work.shortName, listed: listed, comment: cite.place)
            }
            let words = cite.reference + (cite.place.map { ", \($0)" } ?? "")
            guard let url = cite.url else { return HTML.text(words) }
            return HTML.a(url) { HTML.text(words) }
        }
        return works + entry.rests.compactMap(\.record).compactMap { record($0) }.map { record in
            HoverPreviewLink(href: record.page.href, label: [HTML.text(record.title)], preview: Self.card(record)).node()
        }
    }

    private static func preview(
        _ eyebrow: [String?],
        _ title: String,
        _ summary: String,
        tags: [String] = [],
        variant: HoverPreview.Variant
    ) -> HoverPreview {
        HoverPreview(
            eyebrow: eyebrow.compactMap { $0 }.joined(separator: " · "),
            title: title,
            summary: { [HTML.text(summary)] },
            tags: tags,
            variant: variant
        )
    }
}
