import Assets
import Foundation
import TestFlows
import WebComponents

enum WebComponentsFlowSuite {
    static let suite = TestSuite("web-components", title: "WebComponents flows", children: [
        .suite(WebComponentsPDFImageFlowSuite.suite),
        .suite(PortableDocumentFormatComponentFlowSuite.suite),
        .suite(PortableDocumentFormatRuntimeFlowSuite.suite),
        .suite(EditorialComponentCompositionFlowSuite.suite),
        .suite(QuizComponentCompositionFlowSuite.suite),
        .suite(ShapeFoundationSemanticFlowSuite.suite),
        .suite(ShapeParentSemanticFlowSuite.suite),
        .suite(LegalDocumentFlowSuite.suite),
        .suite(DocumentEnumerationParityFlowSuite.suite),
        .suite(CitationPresentationFlowSuite.suite),
        .suite(SiteMacroFlowSuite.suite),
        .suite(DocsSiteAppFlowSuite.suite),
        .suite(DocsCompendiumFlowSuite.suite),
        .suite(PlanningFlowSuite.suite),
        .suite(FormFlowFlowSuite.suite),
        .suite(SiteBackendFlowSuite.suite),
        .suite(PlatformGuidanceFlowSuite.suite),
        .suite(GuidePassDocsFlowSuite.suite),
        .suite(SiteNavigationFlowSuite.suite),
        .suite(BuildInspectorFlowSuite.suite),
        .suite(ThemedPartsFlowSuite.suite),
    ])
}

enum WebComponentsPDFImageFlowSuite {
    static let suite = TestSuite("web-components-pdf-image", title: "WebComponents PDF image flows", tests: [
        Test(
            "fixture-mark-rgb8",
            title: "A PNG mark converts to PDF RGB8",
            tags: [
                "pdf",
                "image",
                "rgb8",
                "assets"
            ]
        ) {
            let asset = FixtureAssets.mark

            let image = PortableDocumentFormatImage.rgb8(
                asset,
                // width: 64,
                // height: 64
                width: 192,
                height: 192
            )

            let snapshot = RGB8AssetSnapshot.describe(
                asset: asset,
                image: image
            )

            try Expect.snapshot(
                snapshot,
                named: "fixture-mark-rgb8"
            )

            guard let image else {
                throw TestAssertionFailure(
                    label: "rgb8",
                    message: "conversion returned nil",
                    diagnostics: [
                        .field(
                            "snapshot",
                            TestFlowSnapshot.url(
                                named: "fixture-mark-rgb8"
                            ).path
                        )
                    ]
                )
            }

            try Expect.equal(
                image.encoding.rawValue,
                "rgb8",
                "encoding"
            )

            try Expect.equal(
                image.width,
                // 64,
                192,
                "width"
            )

            try Expect.equal(
                image.height,
                // 64,
                192,
                "height"
            )

            let decoded = try Expect.notNil(
                Data(
                    base64Encoded: image.base64
                ),
                "base64"
            )

            try Expect.equal(
                decoded.count,
                // 64 * 64 * 3,
                192 * 192 * 3,
                "rgb8 byte count"
            )

            return [
                .field(
                    "encoding",
                    image.encoding.rawValue
                ),
                .field(
                    "size",
                    "\(image.width)x\(image.height)"
                ),
                .field(
                    "bytes",
                    "\(decoded.count)"
                ),
                .field(
                    "base64",
                    "\(image.base64.count)"
                )
            ]
        }
    ])
}

private enum RGB8AssetSnapshot {
    static func describe(
        asset: ImageAsset,
        image: PortableDocumentFormatImage?
    ) -> String {
        let compact = asset.base64.compact
        let data = asset.data
        let bytes = data.map(Array.init) ?? []
        let ihdr = pngIHDR(bytes)
        let chunks = pngChunks(bytes)

        return [
            "asset.identifier: \(asset.identifier.value)",
            "asset.filetype: \(asset.filetype)",
            "asset.base64.compact.count: \(compact.count)",
            "asset.data.count: \(data?.count.description ?? "nil")",
            "png.signature: \(hasPNGSignature(bytes) ? "ok" : "missing")",
            "",
            "png.ihdr.width: \(ihdr?.width.description ?? "nil")",
            "png.ihdr.height: \(ihdr?.height.description ?? "nil")",
            "png.ihdr.bitDepth: \(ihdr?.bitDepth.description ?? "nil")",
            "png.ihdr.colorType: \(ihdr?.colorType.description ?? "nil")",
            "png.ihdr.compression: \(ihdr?.compression.description ?? "nil")",
            "png.ihdr.filter: \(ihdr?.filter.description ?? "nil")",
            "png.ihdr.interlace: \(ihdr?.interlace.description ?? "nil")",
            "",
            "png.chunks:",
            chunks
                .map { "  \($0.type) \($0.length)" }
                .joined(separator: "\n"),
            "",
            "rgb8.result: \(image == nil ? "nil" : "ok")",
            "rgb8.encoding: \(image?.encoding.rawValue ?? "nil")",
            "rgb8.width: \(image?.width.description ?? "nil")",
            "rgb8.height: \(image?.height.description ?? "nil")",
            "rgb8.base64.count: \(image?.base64.count.description ?? "nil")",
            // "rgb8.bytes.expected: \(64 * 64 * 3)",
            "rgb8.bytes.expected: \(192 * 192 * 3)",
            "rgb8.bytes.actual: \(image.flatMap { Data(base64Encoded: $0.base64)?.count }.map(String.init) ?? "nil")"
        ].joined(separator: "\n")
    }

    private static func hasPNGSignature(
        _ bytes: [UInt8]
    ) -> Bool {
        bytes.prefix(8).elementsEqual([
            137,
            80,
            78,
            71,
            13,
            10,
            26,
            10
        ])
    }

    private static func pngIHDR(
        _ bytes: [UInt8]
    ) -> IHDR? {
        guard
            hasPNGSignature(bytes),
            bytes.count >= 33,
            string(
                bytes,
                start: 12,
                count: 4
            ) == "IHDR"
        else {
            return nil
        }

        return IHDR(
            width: Int(readUInt32(bytes, at: 16)),
            height: Int(readUInt32(bytes, at: 20)),
            bitDepth: bytes[24],
            colorType: bytes[25],
            compression: bytes[26],
            filter: bytes[27],
            interlace: bytes[28]
        )
    }

    private static func pngChunks(
        _ bytes: [UInt8]
    ) -> [Chunk] {
        guard hasPNGSignature(bytes) else {
            return []
        }

        var result: [Chunk] = []
        var offset = 8

        while offset + 12 <= bytes.count {
            let length = Int(
                readUInt32(
                    bytes,
                    at: offset
                )
            )

            let type = string(
                bytes,
                start: offset + 4,
                count: 4
            ) ?? "????"

            result.append(
                Chunk(
                    type: type,
                    length: length
                )
            )

            offset += 12 + length

            if type == "IEND" {
                break
            }
        }

        return result
    }

    private static func readUInt32(
        _ bytes: [UInt8],
        at offset: Int
    ) -> UInt32 {
        guard offset + 3 < bytes.count else {
            return 0
        }

        return UInt32(bytes[offset]) << 24
            | UInt32(bytes[offset + 1]) << 16
            | UInt32(bytes[offset + 2]) << 8
            | UInt32(bytes[offset + 3])
    }

    private static func string(
        _ bytes: [UInt8],
        start: Int,
        count: Int
    ) -> String? {
        guard start + count <= bytes.count else {
            return nil
        }

        return String(
            bytes: bytes[start ..< start + count],
            encoding: .ascii
        )
    }

    private struct IHDR {
        let width: Int
        let height: Int
        let bitDepth: UInt8
        let colorType: UInt8
        let compression: UInt8
        let filter: UInt8
        let interlace: UInt8
    }

    private struct Chunk {
        let type: String
        let length: Int
    }
}

/// A generated 64×64 RGBA mark (a gradient disc on transparency).
enum FixtureAssets {
    static let mark = ImageAsset(
        identifier: .init(
            namespace: "fixture",
            name: "mark"
        ),
        filetype: .png,
        base64: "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",
        alt: "Fixture mark",
        size: .init(
            width: 50
        )
    )
}
