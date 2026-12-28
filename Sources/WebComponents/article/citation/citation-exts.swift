import DSL
import HTML
import References

public extension HTML {
    static func cite(
        _ ref: any Referencable,
        locators: [ReferenceLocator] = [],
        comment: String? = nil
    ) -> any HTMLNode {
        Citation(
            ref,
            locators: locators,
            comment: comment
        )
    }

    static func cite(
        _ ref: any Referencable,
        at locator: ReferenceLocator,
        comment: String? = nil
    ) -> any HTMLNode {
        Citation(
            ref,
            at: locator,
            comment: comment
        )
    }

    static func cite(
        _ group: ReferenceGroup,
        comment: String? = nil
    ) -> any HTMLNode {
        HTMLInlineGroup(
            group.references.map { reference in
                Citation(
                    reference,
                    comment: comment
                )
            }
        )
    }
}

public extension Referencable {
    /// Cited by name in the running text, with the card on hover.
    func cited(
        _ label: String,
        to destination: Citation.Presentation.Destination = .source,
        excerpt: Citation.Excerpt? = nil,
        listed: Bool = true,
        comment: String? = nil
    ) -> Citation {
        Citation(
            self,
            comment: comment,
            presentation: .named(
                label,
                to: destination,
                excerpt: excerpt,
                listed: listed
            )
        )
    }

    func cite(
        locators: [ReferenceLocator] = [],
        comment: String? = nil
    ) -> any HTMLNode {
        HTML.cite(
            self,
            locators: locators,
            comment: comment
        )
    }

    func cite(
        at locator: ReferenceLocator,
        comment: String? = nil
    ) -> any HTMLNode {
        HTML.cite(
            self,
            at: locator,
            comment: comment
        )
    }
}

public extension ReferenceGroup {
    func cite(
        comment: String? = nil
    ) -> any HTMLNode {
        HTML.cite(
            self,
            comment: comment
        )
    }
}
