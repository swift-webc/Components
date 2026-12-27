enum PortableDocumentFormatRuntimeSource {
    static let source = [
        PortableDocumentFormatRuntimeShell.open,
        PortableDocumentFormatRuntimeTheme.source,
        PortableDocumentFormatRuntimeCore.source,
        PortableDocumentFormatRuntimeEncoding.source,
        PortableDocumentFormatRuntimeTypography.source,
        PortableDocumentFormatRuntimePage.source,
        PortableDocumentFormatRuntimeDocument.source,
        PortableDocumentFormatRuntimeBlocks.source,
        PortableDocumentFormatRuntimeLayout.source,
        PortableDocumentFormatRuntimeAPI.source,
        PortableDocumentFormatRuntimeShell.close
    ].joined(separator: "\n\n")
}
