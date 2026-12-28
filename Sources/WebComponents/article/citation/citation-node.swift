import DSL
import HTML
import References

public struct Citation: HTMLNode {
    public let reference: any Referencable
    public let locators: [ReferenceLocator]
    public let comment: String?
    public let presentation: Presentation

    public init(
        _ reference: any Referencable,
        locators: [ReferenceLocator] = [],
        comment: String? = nil,
        presentation: Presentation = .numbered
    ) {
        self.reference = reference
        self.locators = locators
        self.comment = comment
        self.presentation = presentation
    }

    public init(
        _ reference: any Referencable,
        at locator: ReferenceLocator,
        comment: String? = nil,
        presentation: Presentation = .numbered
    ) {
        self.init(
            reference,
            locators: [locator],
            comment: comment,
            presentation: presentation
        )
    }

    public func render(
        options: HTMLRenderOptions,
        indent: Int
    ) -> String {
        if case .text = presentation.label {
            // no resolver has seen it: a link, without a card
            return ReferencePreviewLink.bareLink(self)
                .render(options: options, indent: indent)
        }

        let id = reference.public_name_or_id
        let locatorText = locators
            .map(\.rendered)
            .joined(separator: ", ")

        var anchorAttrs: HTMLAttribute = [
            "href": "#ref-\(id)",
            "data-ref": id,
            "aria-label": locatorText.isEmpty
                ? "Citation: Reference \(id)"
                : "Citation: Reference \(id), \(locatorText)"
        ]

        if !locatorText.isEmpty {
            anchorAttrs.merge([
                "data-ref-locators": locatorText
            ])
        }

        return HTMLElement(
            .sup,
            attrs: [
                "class": "cite"
            ],
            children: [
                HTMLElement(
                    .a,
                    attrs: anchorAttrs,
                    children: []
                )
            ]
        ).render(options: options, indent: indent)
    }
}
